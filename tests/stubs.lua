-- A deterministic profile with synchronous geometry events and deferred redraws.
T={events={},aliases={},triggers={},timers={},labels={},files={},out={},ids=0,
   calls=0,border=11,width=900,style="original",checks=0}
function T.eq(a,b)
  T.checks=T.checks+1
  assert(a==b,debug.traceback().." expected "..tostring(b)..", got "..tostring(a))
end
function T.count(t) local n=0 for _ in pairs(t) do n=n+1 end return n end
local function reg(t,x) T.ids=T.ids+1 t[T.ids]=x return T.ids end
function registerAnonymousEventHandler(e,f) return reg(T.events,{e,f}) end
function killAnonymousEventHandler(id) T.events[id]=nil end
function raiseEvent(e,...)
  local fs={}
  for _,v in pairs(T.events) do if v[1]==e then fs[#fs+1]=v[2] end end
  for _,f in ipairs(fs) do f(e,...) end
end
function tempTimer(_,f) return reg(T.timers,f) end
function killTimer(id) T.timers[id]=nil end
function T.pump()
  for i=1,20 do
    local tasks=T.timers
    if not next(tasks) then return end
    T.timers={}
    for _,f in pairs(tasks) do f() end
  end
  error("timer storm")
end
function tempAlias(s,f) return reg(T.aliases,{s,f}) end
function killAlias(id) T.aliases[id]=nil end
function tempPromptTrigger(f) return reg(T.triggers,{true,f}) end
function tempRegexTrigger(_,f) return reg(T.triggers,{false,f}) end
function killTrigger(id) T.triggers[id]=nil end
function getCurrentLine() return T.line end
function T.record(s,marker)
  T.line=s
  for _,v in pairs(T.triggers) do if marker or not v[1] then v[2]() end end
  T.pump()
end
function getConnectionInfo() return "example",0,true end
function getMudletHomeDir() return "memory" end
function getMainWindowSize() return T.width,T.geo and 680 or 640 end
function getBorderSizes() return {top=20,left=30,right=60,bottom=T.border} end
function setBorderBottom(h) T.border=h return true end
function getMainCommandLineGeometry() if T.geo then return unpack(T.geo) end end
function setMainCommandLineGeometry(window,x,y,w,h,limit)
  if T.refuse then return nil end
  T.calls=T.calls+1
  T.geo={x,y,w,h,window,limit}
  raiseEvent("sysWindowResizeEvent")
  raiseEvent("sysMainCommandLineMoved","placed")
  if T.errorAfter then error("partial failure") end
  return true
end
function resetMainCommandLineGeometry()
  T.geo=nil
  raiseEvent("sysWindowResizeEvent")
  raiseEvent("sysMainCommandLineMoved","footer")
  return true
end
function getCmdLineStyleSheet() return T.style end
function setCmdLineStyleSheet(_,s) T.style=s return true end
function getFont() return "Monospace" end
function getFontSize() return 12 end
function calcFontSize() return 10,18 end
function setLabelToolTip() end
function windowVisible(name) return T.labels[name]==true and not T.hidden end
function getLabelText(name) if T.labels[name] then return T.html end end
function getLabelSizeHint()
  local s=T.html:gsub("<[^>]+>",""):gsub("&%a+;"," ")
  return #s*9+5,20
end
function echo(a,b)
  if b then assert(T.labels[a]) T.html=b else T.out[#T.out+1]=a end
end
function deleteLabel(name) T.labels[name]=nil end
Geyser={Label={}}
function Geyser:remove(l) T.removed=l.name end
function Geyser.Label:new(o)
  assert(not T.labels[o.name])
  T.labels[o.name]=true
  function o:setToolTip(tip) T.tip=tip end
  function o:setStyleSheet(s) T.css=s end
  function o:move(x,y) T.x,T.y=x,y end
  function o:resize(w,h) T.w,T.h=w,h end
  function o:hide() end
  function o:show() end
  return o
end
-- Replace the filesystem only in this test state.
function io.open(file,mode)
  if mode=="rb" and T.denied==file then return nil,"access denied",13 end
  if mode=="rb" and not T.files[file] then return nil,"absent",2 end
  return {read=function() return T.files[file] end,
    write=function(_,bytes) T.files[file]=bytes return true end,
    close=function() return true end}
end
function os.remove(file) T.files[file]=nil end
function os.rename(from,to)
  if T.failWrite and from:match("%.new$") then return nil end
  if T.files[to] or not T.files[from] then return nil end
  T.files[to],T.files[from]=T.files[from],nil
  return true
end
local copies={}
yajl={}
function yajl.to_string(p)
  local k=tostring(#copies+1)
  local t={}
  for a,b in pairs(p) do assert(type(b)~="function") t[a]=b end
  T.stored=t
  copies[#copies+1]=t
  return k
end
function yajl.to_value(s)
  if s=="future" then return {schema=2} end
  if s=="badmargin" then return {schema=1,enabled=true,style="default",base=11,reserved=-1} end
  local t={}
  for k,v in pairs(assert(copies[tonumber(s)])) do t[k]=v end
  return t
end
