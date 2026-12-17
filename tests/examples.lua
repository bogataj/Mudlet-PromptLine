local eq = T.eq
local p
local named = {}
function registerNamedEventHandler(owner, key, event, fn)
  local k = owner .. "/" .. key
  if named[k] then killAnonymousEventHandler(named[k]) end
  named[k] = registerAnonymousEventHandler(event, fn)
end
examples.clock()
installRuntime()
T.pump()
p = PromptLine
assert(p.enable())
T.pump()
assert(T.html:match("%d%d:%d%d"))
examples.literal()
T.pump()
assert(T.html:find("Ready"))
examples.event()
raiseEvent("MyGame.Health", 18)
T.pump()
assert(T.html:find("18%%") and T.html:find("#ff9191"))
local timer, change = tempTimer
tempTimer = function(seconds, fn)
  if seconds == 5 then change = fn return end
  return timer(seconds, fn)
end
examples.party()
tempTimer = timer
T.pump()
assert(T.html:find("2:85%%"))
change()
T.pump()
assert(T.html:find("2:18%%"))
assert(p.disable())
local ui = {left=10, top=20, right=35, bar=11, caption="<red>Party"}
function ui.layout() setBorderBottom(ui.bar + ui.inputHeight) end
local attach = examples.host()
local handle = assert(attach(ui))
T.pump()
eq(T.border,41)
assert(T.html:gsub("<[^>]+>", ""):find("&lt;red&gt;Party",1,true))
eq(T.geo[1]+T.geo[3],T.width-ui.right)
ui.right = T.width - ui.left - 175
assert(handle.refresh())
T.pump()
eq(p.status().variant,"compact")
assert(handle.setPrompt("Away >"))
T.pump()
assert(T.html:find("Away"))
assert(handle.detach())
eq(T.border,11)
raiseEvent("sysUninstallPackage","PromptLine")
for _,id in pairs(named) do killAnonymousEventHandler(id) end
eq(attach(ui),nil)
eq(T.count(T.events),0)
print("All five examples passed")
