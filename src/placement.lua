-- Only a still-owned rectangle, stylesheet and bottom margin may be restored.
local function ours()
  local g=state.rect
  if not g then return false end
  local x,y,w,h,window,limit=getMainCommandLineGeometry()
  return window=="main" and x==g.x and y==g.y and w==g.w and h==g.h and limit==g.limit
end
local theme=[[QPlainTextEdit { background: #172335; color: #f1f5ff; border: 1px solid #53677f;
 selection-background-color: #9dcaff; selection-color: #112234; } QPlainTextEdit:focus {border-color: #7fdcc6;}]]
local function style(custom)
  if state.applied and getCmdLineStyleSheet("main")~=theme then
    state.applied,state.previous,state.styleLost=nil,nil,true
  end
  if custom and not state.applied and not state.styleLost then
    if not (getCmdLineStyleSheet and setCmdLineStyleSheet) then error("Style API unavailable.") end
    state.previous=getCmdLineStyleSheet("main")
    if type(state.previous)~="string" or not setCmdLineStyleSheet("main",theme) then error("Cannot apply style.") end
    state.applied=true
  elseif not custom and state.applied then
    setCmdLineStyleSheet("main",state.previous)
    state.previous,state.applied=nil,nil
  end
end
local function reserve(h)
  if state.reserved==h then return end
  if state.host then
    state.reserved=h
    local ok,result=pcall(state.host.reserve,h)
    if not ok or result==false then error("Host could not reserve input space.") end
  else
    local b=getBorderSizes().bottom
    if b~=state.base+(state.reserved or 0) then error("Bottom border changed externally.") end
    if not setBorderBottom(state.base+h) then error("Cannot reserve input space.") end
    state.reserved=h
  end
end
local function removeLabel()
  local l=state.label
  state.label=nil
  if l then
    if l.delete and pcall(l.delete,l) then return end
    pcall(l.hide,l)
    pcall(Geyser.remove,Geyser,l)
    pcall(deleteLabel,l.name)
  end
end
function impl.release(reason,external)
  if state.releasing then return end
  state.releasing=true
  local active,host=state.active,state.host
  state.active=false
  cancel()
  unlisten(false)
  impl.stopCapture()
  removeLabel()
  if not external and state.rect then
    local ok,owned=pcall(ours)
    if ok and owned then
      local called,result=pcall(resetMainCommandLineGeometry)
      if not called or not result then note("Use Compact input line to restore the footer.") end
    end
  end
  pcall(style,false)
  if host then
    if state.reserved then pcall(host.reserve,0) end
  elseif state.reserved then
    pcall(function()
      if getBorderSizes().bottom==state.base+state.reserved then setBorderBottom(state.base) end
    end)
  end
  for _,k in ipairs({"rect","base","height","reserved","host","applied","previous","styleLost",
      "failed","variant","last","cache","dirty"}) do state[k]=nil end
  state.reason=reason
  if active and not state.starting then fire("Disabled",reason) end
  state.releasing=nil
end
local function yieldLine(reason,external)
  local standalone=not state.host
  if standalone then prefs.enabled=false end
  impl.release(reason,external)
  if standalone then impl.save() end
end
local function bounds()
  if state.host then
    local ok,x,y,w,h=pcall(state.host.bounds)
    if not ok then error("Host bounds unavailable.") end
    return x,y,w,h
  end
  local w,h=getMainWindowSize()
  local b=getBorderSizes()
  if b.bottom~=state.base+(state.reserved or 0) then error("Bottom border changed externally.") end
  return b.left,b.top,w-b.left-b.right,h-state.base-b.top
end
local function position()
  local g,l=state.rect,state.label
  if not g then return end
  local height=state.height or g.h
  if not l then return reserve(height) end
  local top=math.max(0,math.floor(((g.h-5)%g.row)/2)+3)
  local css=g.css.." padding: "..top.."px 0px 0px 5px; }"
  if state.cache.sheet~=css then l:setStyleSheet(css) state.cache.sheet=css end
  l:move(g.x-g.prefix,g.y+g.h-height)
  l:resize(g.prefix,height)
  l:show()
  reserve(height)
end
local function measurePrompt(content,compact,width,font,size)
  if content==false then
    removeLabel()
    state.variant="hidden"
    state.cache={prefix=0,shown=false}
    return state.cache
  end
  if not state.label then
    state.label=Geyser.Label:new({name="PromptLine.prefix."..tostring(state):gsub("%W",""),
      x=0,y=0,width=1,height=1,hidden=true})
    state.cache={}
  end
  local l,c=state.label,state.cache
  local css=string.format([[QLabel { qproperty-indent: 0; qproperty-alignment: 'AlignLeft | AlignTop';
   font-family: "%s"; font-size: %dpt; background-color: %s; color: %s;]],
    font:gsub('[";{}]',""),size,state.applied and "#172335" or "#101010",state.applied and "#7fdcc6" or "#eeeeee")
  if c.html~=content or c.compact~=compact or c.css~=css or c.w~=width then
    if c.css~=css then l:setStyleSheet(css.." padding: 0px 0px 0px 5px; }") c.sheet=nil end
    local function measure(s)
      echo(l.name,"<span>"..s.."</span>")
      return math.ceil(getLabelSizeHint(l.name))+3
    end
    local room=width-math.max(58,math.min(180,math.floor(width/2)))
    local shown,prefix=content,measure(content)
    state.variant="full"
    local shortened=prefix>room
    if shortened and compact then
      shown,prefix,state.variant=compact,measure(compact),"compact"
    end
    if prefix>room then
      shown,prefix,state.variant=fallback,measure(fallback),"fallback"
    end
    if prefix>room then error("Too little room for prompt.") end
    l:setToolTip(shortened and ("<span>"..content.."</span>") or "")
    c.prefix,c.html,c.compact,c.shown,c.css,c.w=prefix,content,compact,shown,css,width
  end
  return c
end
local function layout(content,compact)
  local x,y,width,height=bounds()
  if not state.active then return end
  local function valid(v)
    return type(v)=="number" and v>=0 and v<=100000
  end
  if not (valid(x) and valid(y) and valid(width) and valid(height)) then error("Invalid layout bounds.") end
  x,y,width,height=math.floor(x),math.floor(y),math.floor(width),math.floor(height)
  if width<(content==false and 50 or 80) or height<32 then error("Too little room for input.") end
  local font,size=getFont("main"),getFontSize("main")
  local _,row=calcFontSize(size,font)
  row=math.max(1,math.ceil(row))
  local h=math.min(height,math.max(30,row+10))
  local limit=math.min(height,h+4*(row+2))
  local c=measurePrompt(content,compact,width,font,size)
  local g={x=x+c.prefix,y=y+height-h,w=width-c.prefix,h=h,limit=limit,prefix=c.prefix,css=c.css,row=row}
  local old=state.rect
  if old and not ours() then error("Placement changed.") end
  if not old and getMainCommandLineGeometry()~=nil then error("Input is occupied.") end
  if not old or old.x~=g.x or old.y~=g.y or old.w~=g.w or old.h~=h or old.limit~=limit then
    state.moving=true
    local ok,placed=pcall(setMainCommandLineGeometry,"main",g.x,g.y,g.w,h,limit)
    state.moving=nil
    if not ok or not placed then
      if getMainCommandLineGeometry()==g.x then
        state.rect=g
        if not ours() then state.rect=old end
      end
      error("Native placement failed.")
    end
    state.rect=g
    if not ours() then error("Placement changed.") end
  else state.rect=g end
  position()
end
local function update()
  if not state.active or state.updating then return end
  state.updating=true
  local ok,why=pcall(function()
    if state.rect and not ours() then error("Placement changed.") end
    style((state.host and state.host.style or prefs.style)=="custom")
    local value,compact=impl.content()
    if not state.active then return end
    state.dirty=nil
    layout(value,compact)
    -- Removing the native footer can resize the console synchronously.
    if state.active and state.dirty then state.dirty=nil layout(value,compact) end
    if state.active and not state.host and prefs.enabled
        and (state.base~=prefs.base or state.reserved~=prefs.reserved) then
      impl.save()
    end
    if state.active and state.last~=state.cache.shown then
      state.last=state.cache.shown
      fire("PromptChanged")
    end
  end)
  state.updating=nil
  if not ok and state.active then
    local msg=tostring(why):match("([^:]+)$") or ""
    if not msg:match("^%s*[%a ]+%.$") then msg="Display unavailable." end
    yieldLine(msg)
    return nil,msg
  end
  return true
end
function api.refresh()
  if state.dead or not state.active then return nil,"PromptLine is off." end
  if not state.updating then later("draw",update) end
  return true
end
local function labelVisible()
  local label=state.label.name
  return ours() and windowVisible(label)==true and getLabelText(label)=="<span>"..state.cache.shown.."</span>"
end
function impl.visible()
  if not state.active or not state.label then return false end
  local ok,visible=pcall(labelVisible)
  return ok and visible==true
end
function impl.renderHost(host)
  cancelDraw()
  local ok,err=update()
  if not ok then return nil,err end
  if state.host~=host or not state.active then return nil,"Host no longer attached." end
  if state.variant=="hidden" then return false,"hidden" end
  if not impl.visible() then return nil,"Prompt is not visible." end
  if state.failed then return false,"fallback" end
  return state.variant=="full",state.variant
end
local function resize()
  if state.updating then state.dirty=true else api.refresh() end
end
function impl.begin(host,resume)
  if state.dead or state.releasing or state.starting or state.updating then return nil,"PromptLine is unavailable." end
  if state.active then
    if host or state.host then return nil,"Another owner is active." end
    return true
  end
  local why=required(host)
  if not why and getMainCommandLineGeometry()~=nil then why="Input is already placed. Release its current owner first." end
  if why then state.reason=why return nil,why end
  state.starting=true
  state.host,state.active,state.reason=host,true,nil
  local ok,err=pcall(function()
    if not host then
      state.base=getBorderSizes().bottom
      -- Profile XML can retain the bottom margin even though the native
      -- placement itself is transient. Reuse only an exact saved reservation.
      if resume and prefs.reserved and state.base==prefs.base+prefs.reserved then
        state.base,state.reserved=prefs.base,prefs.reserved
      end
    end
    listen("sysWindowResizeEvent",resize,true)
    listen("sysFontChangeEvent",function(_,window)
      if not window or window=="main" then resize() end
    end,true)
    listen("sysMainCommandLineHeightChanged",function(_,h)
      if type(h)=="number" and h>0 and state.height~=h then state.height=h resize() end
    end,true)
    listen("sysMainCommandLineMoved",function()
      if not state.moving then yieldLine("Input moved externally.",true) end
    end,true)
    assert(impl.capture(state.rule))
    assert(update())
  end)
  if not ok and state.active then impl.release("Activation failed.") end
  state.starting=nil
  if not state.active then return nil,state.reason end
  fire("Enabled")
  if not state.active or state.host~=host then return nil,"Placement released during activation." end
  return true
end
