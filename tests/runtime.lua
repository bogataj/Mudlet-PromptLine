local eq=T.eq
local function start()
  installRuntime()
  raiseEvent("sysInstallPackage","PromptLine")
  T.pump()
  eq(PromptLine.status().ready,true)
  eq(T.count(T.aliases),1)
  return PromptLine
end
local function uninstall()
  raiseEvent("sysUninstallPackage","Other")
  assert(PromptLine)
  raiseEvent("sysUninstallPackage","PromptLine")
  T.pump()
  eq(PromptLine,nil)
  for _,list in ipairs({T.events,T.triggers,T.labels,T.timers,T.aliases}) do eq(T.count(list),0) end
end
local function footer()
  eq(T.geo,nil)
  eq(T.border,11)
  eq(T.count(T.labels),0)
  eq(T.count(T.triggers),0)
end

local geometry=setMainCommandLineGeometry
local foreignNamespace={_unload=function() error("foreign cleanup") end}
PromptLine=foreignNamespace
installRuntime()
eq(PromptLine,foreignNamespace)
eq(T.count(T.aliases),0)
PromptLine=nil
installRuntime()
raiseEvent("sysConnectionEvent")
assert(PromptLine.disable())
T.pump()
eq(PromptLine.status().ready,true)
uninstall()
setMainCommandLineGeometry=nil
local p=start()
eq(p.enable(),nil)
footer()
assert(p.status().reason:find("setMainCommandLineGeometry"))
uninstall()
setMainCommandLineGeometry=geometry
p=start()
assert(not p.status().active)
assert(p.command("on"))
assert(p.enable())
eq(T.count(T.triggers),1)
eq(T.geo[2]+T.geo[4],680-11)
eq(T.x+T.w,T.geo[1])
eq(T.geo[1]+T.geo[3],840)
eq(T.border,41)
raiseEvent("sysMainCommandLineHeightChanged",72)
T.pump()
eq(T.y+T.h,669)
eq(T.border,83)
raiseEvent("sysMainCommandLineHeightChanged",30)
T.pump()
eq(T.border,41)
eq(p.command("hide"),nil)
eq(p.status().scrollback,"keep")
eq(p.command("bogus"),nil)
assert(p.command("help"))
assert(p.command("status"))
local calls=T.calls
for _,msg in ipairs({"","Password:","Name?","Continue?","Menu >","HP 5/10 > more","<green>Fake >",
  "[HP 4/6 >", "HP 1/5] >", "Welcome HP 5/10 >","Press enter","HP 5/10","HP 5/10 >\n","[more]","HP 5/10 >?"}) do
  T.record(msg,true)
  eq(p.status().matched,false)
end
eq(calls,T.calls)
T.record("HP 5/10 >",false)
eq(p.status().matched,false)
T.record("[HP 4/5 MP: 3/7] >",true)
eq(p.status().matched,true)
T.record("HP 5/10 >",true)
eq(p.status().matched,true)
assert(T.html:find("HP") and T.html:find("5/10"))
calls=T.calls
local clock=os.clock()
for i=1,1000 do T.record("HP 5/10 >",true) end
eq(T.calls,calls)
print(string.format("1000 identical prompts %.2f ms, zero extra placements",(os.clock()-clock)*1000))
local previousTrigger=select(2,next(T.triggers))[2]
do
  local regex,saved=tempRegexTrigger,T.stored
  for _,failure in ipairs({function() error("failed") end,function() return -1 end}) do
    tempRegexTrigger=failure
    eq(p.setMatch("^Energy %d+ >$"),nil)
    eq(T.stored,saved)
    eq(T.count(T.triggers),1)
    eq(p.status().matched,true)
    eq(p.status().match,"marker")
    eq(p.status().active,true)
  end
  tempRegexTrigger=regex
end
assert(p.setMatch("^Energy %d+ >$"))
T.line="Energy 42 >"
previousTrigger()
eq(p.status().matched,false)
for _,s in ipairs({"^$","^%d+$","^.*$","foo","^(%d+)$","^%d+%d+$","^.$\n"}) do eq(p.setMatch(s),nil) end
T.record("chat: Energy 10 >",false)
eq(p.status().matched,false)
T.record("Energy 10 >",false)
eq(p.status().matched,true)
assert(p.command("match clear"))
eq(T.count(T.triggers),1)
assert(p.setMatch("^<green>%d+ >$"))
T.record("<green>77 >",true)
assert(T.html:find("&lt;green&gt;77",1,true))
assert(p.setMatch(nil))
assert(p.setPrompt("<green>Ready<reset> <#ab12ff>好 & É é 🙂 >  "))
T.pump()
assert(T.html:find("#ab12ff",1,true) and T.html:find("&amp;",1,true) and T.html:find("&nbsp;&nbsp;",1,true))
for _,s in ipairs({"<bad>","<script>alert()","<red>","x\ny","\0","\255","\192\128","\237\160\128",
                   "\244\144\128\128",string.rep("x",513),"<#123>"}) do eq(p.setPrompt(s),nil) end
assert(p.setPrompt(p.escape("<img src='/foo'>&<red>")))
T.pump()
assert(not T.html:find("<img") and T.html:find("&lt;red&gt;",1,true))
T.width=240
raiseEvent("sysWindowResizeEvent")
T.pump()
eq(p.status().shortened,true)
assert(T.tip:find("&lt;img",1,true))
T.width=920
raiseEvent("sysWindowResizeEvent")
T.pump()
eq(p.status().shortened,false)
eq(T.tip,"")
local errors=#T.out
local bad=true
local last,visits
assert(p.setPrompt(function(snapshot)
  visits=(visits or 0)+1
  last=snapshot.text
  snapshot.text="mutated"
  p.refresh()
  if bad then error("private diagnostic") end
  return "<cyan>Stage 2 >"
end))
T.pump()
for i=1,4 do p.refresh() end
T.pump()
eq(visits,2)
eq(#T.out,errors+1)
assert(not T.out[#T.out]:find("private diagnostic"))
eq(p.status().failed,true)
bad=false
T.record("HP 3/10 >",true)
p.refresh()
T.pump()
eq(last,"HP 3/10 >")
eq(p.status().failed,false)
assert(T.html:find("Stage"))
raiseEvent("sysDisconnectionEvent")
T.pump()
eq(last,nil)
eq(p.status().connected,false)
raiseEvent("sysConnectionEvent")
T.pump()
eq(p.status().connected,true)
assert(p.resetPrompt())
T.pump()
assert(p.setStyle("custom"))
T.pump()
assert(T.style~="original")
T.style="someone else"
resetMainCommandLineGeometry()
T.pump()
eq(T.style,"someone else")
eq(p.status().active,false)
footer()
T.style="original"
assert(p.enable())
T.border=74
raiseEvent("sysWindowResizeEvent")
T.pump()
eq(T.border,74)
eq(T.style,"original")
eq(p.status().active,false)
T.border=11
assert(p.setStyle("default"))
T.width=150
eq(p.enable(),nil)
footer()
T.width=920
T.refuse=true
eq(p.enable(),nil)
footer()
T.refuse=nil
T.errorAfter=true
eq(p.enable(),nil)
footer()
T.errorAfter=nil
setMainCommandLineGeometry("main",12,20,300,30)
eq(p.enable(),nil)
eq(T.geo[1],12)
resetMainCommandLineGeometry()
assert(p.enable())
setMainCommandLineGeometry("main",7,60,280,30)
T.pump()
eq(T.geo[1],7)
eq(T.border,11)
eq(p.status().active,false)
resetMainCommandLineGeometry()
assert(p.command("text <blue>Blue<reset> >"))
assert(p.enable())
T.pump()
local old=p
p=start()
assert(p~=old)
eq(p.status().active,true)
eq(T.count(T.triggers),1)
eq(p.status().source,"text")
eq(old.enable(),nil)
assert(p.disable())
footer()

-- A saved profile may include the old reservation. Reapply it exactly once,
-- even if the command was wrapped at save time. Respect unrelated borders.
do
  local function reloadWithBorder(bottom)
    raiseEvent("sysExitEvent")
    eq(PromptLine,nil)
    T.border=bottom
    installRuntime()
    raiseEvent("sysLoadEvent")
    T.pump()
    p=PromptLine
  end
  assert(p.enable())
  eq(T.stored.base,11)
  eq(T.stored.reserved,30)
  raiseEvent("sysMainCommandLineHeightChanged",73)
  T.pump()
  eq(T.stored.reserved,73)
  reloadWithBorder(84)
  eq(T.border,41)
  eq(T.stored.reserved,30)
  reloadWithBorder(41)
  eq(T.border,41)
  reloadWithBorder(19)
  eq(T.border,49)
  eq(T.stored.base,19)
  reloadWithBorder(19)
  eq(T.border,49)
  resetMainCommandLineGeometry()
  eq(T.border,19)
  eq(T.stored.base,nil)
  eq(T.stored.reserved,nil)
  reloadWithBorder(11)
  eq(p.status().active,false)
  footer()
end

-- A script can offer two measured presentations. All section text is data,
-- even strings that would be tags in a single-string prompt.
do
  local prompt={
    full={"Party ",{text="<red>A & B",fg="#AB12fd",bg="blue"}," <img src='x'> >"},
    compact={{text="A",bg="#010203"}," >"}
  }
  local saved=T.stored
  assert(p.setPrompt(prompt))
  eq(T.stored,saved)
  prompt.full[2].text="mutated"
  local changes=0
  local observer=registerAnonymousEventHandler("PromptLine.PromptChanged",function(_,extra)
    eq(extra,nil)
    changes=changes+1
  end)
  assert(p.enable())
  eq(p.status().source,"script")
  eq(p.status().variant,"full")
  eq(p.status().shortened,false)
  assert(T.html:find("&lt;red&gt;A&nbsp;&amp;",1,true) and not T.html:find("<img"))
  assert(T.html:find("color:#AB12fd;background-color:#9abfff",1,true))
  local full=T.html
  local malformed={
    {}, {full=""}, {full="valid",compact="<invalid>"}, {full="ok",unknown=true},
    {full={}}, {full={"first",[3]="third"}}, {full={abc=1}},
    {full={{text="ok",fg="red;background:blue"}}}, {full={{text="ok",bg="reset"}}},
    {full={{text="ok",fg=false}}}, {full={{text="ok",style="<img>"}}},
    {full={{text=1}}}, {full={function() end}}, {full={"bad\nline"}},
    {full={"bad\255"}}, {full={string.rep("x",257),string.rep("y",256)}},
    {full=setmetatable({},{__index=function() error("metamethod") end})}
  }
  local many={}
  for i=1,33 do many[i]="X" end
  malformed[#malformed+1]={full=many}
  for _,value in ipairs(malformed) do eq(p.setPrompt(value),nil) end
  T.pump()
  eq(T.html,full)
  local function resizeTo(w)
    T.width=w
    raiseEvent("sysWindowResizeEvent")
    T.pump()
    eq(T.x+T.w,T.geo[1])
    assert(T.geo[3]>=58)
  end
  resizeTo(270)
  eq(p.status().variant,"compact")
  eq(p.status().shortened,true)
  assert(T.html:find("background-color:#010203",1,true))
  eq(T.tip,full)
  resizeTo(270)
  eq(changes,2)
  resizeTo(176)
  eq(p.status().variant,"fallback")
  eq(T.html,"<span>&gt;&nbsp;</span>")
  resizeTo(900)
  eq(p.status().variant,"full")
  eq(T.html,full)
  eq(T.tip,"")
  eq(changes,4)
  killAnonymousEventHandler(observer)
  assert(p.disable())
  eq(p.status().variant,nil)
  eq(T.stored.text,"<blue>Blue<reset> >")
  p=start()
  eq(p.status().source,"text")
  footer()
end

local width,reserved=400,nil
local host={bounds=function() return 55,12,width,310 end,
  reserve=function(h) reserved=h end, prompt=function() return "<yellow>Team >" end}
local h=assert(p.attach(host))
eq(T.count(T.triggers),0)
eq(T.border,11)
eq(T.geo[1]+T.geo[3],455)
eq(reserved,30)
eq(p.attach(host),nil)
eq(p.setPrompt("overwrite"),nil)
width=350
h.refresh()
T.pump()
eq(T.geo[1]+T.geo[3],405)
raiseEvent("sysMainCommandLineHeightChanged",58)
T.pump()
eq(reserved,58)
assert(h.detach())
eq(reserved,0)
eq(p.status().source,"text")
local another=assert(p.attach(host))
eq(h.detach(),nil)
eq(h.refresh(),nil)
eq(h.setPrompt("stale"),nil)
assert(another.detach())

do
  local options={bounds=host.bounds,reserve=host.reserve,prompt=false}
  local current=assert(p.attach(options))
  eq(current.visible(),false)
  eq(p.status().shortened,false)
  eq(p.status().failed,false)
  eq(T.geo[1],55)
  eq(T.geo[3],width)
  eq(T.count(T.labels),0)
  raiseEvent("sysMainCommandLineHeightChanged",62)
  T.pump()
  eq(reserved,62)
  local visits=0
  local content="HP 23 >"
  assert(current.setPrompt(function()
    visits=visits+1
    eq(current.render(),nil)
    return content
  end))
  local function render(full,variant,visible)
    assert(current.refresh())
    local ok,how=current.render()
    eq(ok,full)
    eq(how,variant)
    eq(p.status().variant,variant)
    eq(current.visible(),visible)
    local calls=visits
    T.pump()
    eq(visits,calls)
  end
  render(true,"full",true)
  eq(visits,1)
  T.hidden=true
  eq(current.visible(),false)
  eq(current.render(),nil)
  T.hidden=nil
  local expected=T.html
  T.html="replaced"
  eq(current.visible(),false)
  eq(current.render(),nil)
  T.html=expected
  eq(current.visible(),true)
  content=false
  render(false,"hidden",false)
  eq(T.geo[3],width)
  eq(T.count(T.labels),0)
  content=nil
  render(false,"fallback",true)
  eq(p.status().failed,true)
  content={full=string.rep("H",80),compact="H >"}
  render(false,"compact",true)
  content="OK >"
  render(true,"full",true)
  assert(current.setPrompt(false))
  render(false,"hidden",false)
  assert(current.detach())
  eq(current.render(),nil)
  eq(current.visible(),false)
  eq(p.setPrompt(false),nil)
  footer()
end

do
  for _,bad in ipairs({"","  ","PromptLine",false,42}) do
    host.packageName=bad
    eq(p.attach(host),nil)
  end
  host.packageName="Example UI"
  local installed=assert(p.attach(host))
  assert(installed.refresh())
  raiseEvent("sysUninstallPackage","Other")
  eq(p.status().placement,"host")
  raiseEvent("sysUninstallPackage","Example UI")
  T.pump()
  eq(p.status().reason,"Host uninstalled.")
  eq(reserved,0)
  eq(installed.refresh(),nil)
  eq(p.command({}),nil)
  host.packageName=nil
  footer()
end

do
  local saved=T.stored
  local reserveCalls=0
  local ui={
    bounds=host.bounds,style="custom",prompt={full="Fixed >"},
    reserve=function(h)
      reserved=h
      reserveCalls=reserveCalls+1
      raiseEvent("sysWindowResizeEvent")
    end
  }
  local trigger,border=tempPromptTrigger,setBorderBottom
  tempPromptTrigger,setBorderBottom=nil,nil
  local owner=assert(p.attach(ui))
  eq(p.status().reason,nil)
  tempPromptTrigger,setBorderBottom=trigger,border
  eq(p.status().style,"custom")
  assert(T.html:find("Fixed"))
  eq(owner.setPrompt({full="valid",compact={}}),nil)
  local broken=true
  local seen
  local function provider(snapshot)
    seen=snapshot
    assert(not owner.detach() and not p.disable() and not p.reset() and not owner.setPrompt(">"))
    assert(owner.refresh())
    if broken then return {full={{text="bad",fg="fake"}}} end
    return {full={{text="Team <blue>",fg="green"}," >"},compact="OK >"}
  end
  assert(owner.setPrompt(provider))
  T.pump()
  eq(seen.source,"host")
  eq(seen.text,nil)
  eq(p.status().failed,true)
  eq(p.status().variant,"fallback")
  broken=false
  assert(owner.refresh())
  T.pump()
  eq(p.status().failed,false)
  assert(T.html:find("&lt;blue&gt;",1,true))
  width=140
  assert(owner.refresh())
  T.pump()
  eq(p.status().variant,"compact")
  assert(T.html:find("OK"))
  local moves=T.calls
  assert(owner.setPrompt({full=string.rep("X",40),compact="AB >"}))
  T.pump()
  eq(T.calls,moves)
  assert(T.html:find("AB"))
  eq(reserveCalls,1)
  assert(owner.setPrompt("pending >"))
  resetMainCommandLineGeometry()
  raiseEvent("sysWindowResizeEvent")
  T.pump()
  eq(reserved,0)
  eq(reserveCalls,2)
  eq(T.style,"original")
  eq(T.stored,saved)
  eq(owner.setPrompt(">"),nil)
  footer()
  width=400
  ui.prompt="Test >"
  ui.reserve=function(h) reserved=h if h>0 then error("sensitive details.") end end
  local failed,why=p.attach(ui)
  eq(failed,nil)
  assert(not why:find("sensitive"))
  eq(reserved,0)
  eq(T.style,"original")
  footer()
  ui.reserve=function(h) reserved=h return false end
  eq(p.attach(ui),nil)
  eq(reserved,0)
  footer()
  ui.reserve=host.reserve
  ui.bounds=function() error("private message.") end
  eq(p.attach(ui),nil)
  assert(not p.status().reason:find("private"))
  footer()
  ui.bounds=host.bounds
  local active=assert(p.attach(ui))
  T.geo[6]=T.geo[6]+1 -- Other owner changed only maxHeight, no move event.
  local foreign=T.geo
  assert(active.refresh())
  T.pump()
  eq(p.status().active,false)
  eq(T.geo,foreign)
  eq(reserved,0)
  eq(T.stored,saved)
  resetMainCommandLineGeometry()
  footer()
end

host.prompt=function() error("fixture") end
local token=assert(p.attach(host))
eq(p.status().failed,true)
uninstall()
eq(reserved,0)
eq(token.refresh(),nil)
footer()
local ready=registerAnonymousEventHandler("PromptLine.Ready",function()
  token=assert(PromptLine.attach(host))
end)
p=start()
killAnonymousEventHandler(ready)
eq(p.status().source,"host")
assert(token.detach())
assert(p.reset())
assert(not T.stored.enabled and not T.stored.text and not T.stored.rule)
uninstall()
local path="memory/PromptLine.settings.json"
for _,data in ipairs({"future","malformed","badmargin"}) do
  T.files[path]=data
  p=start()
  assert(p.status().storage)
  p.reset()
  eq(T.files[path],data)
  uninstall()
end
T.denied=path
p=start()
assert(p.status().storage)
eq(p.reset(),nil)
eq(T.files[path],"badmargin")
uninstall()
T.denied=nil
T.files[path]=nil
p=start()
assert(p.setPrompt("ok >"))
local original=T.files[path]
T.failWrite=true
p.setPrompt("unsaved >")
assert(p.status().storage)
eq(T.files[path],original)
T.failWrite=false
assert(p.reset())
eq(p.status().storage,nil)
uninstall()
local previous=path..".previous"
T.files[path],T.files[previous]=nil,original
p=start()
eq(p.status().source,"text")
eq(T.files[previous],nil)
eq(T.files[path],original)
assert(p.reset())
uninstall()
print("Passed "..T.checks.." explicit checks plus assertions")
