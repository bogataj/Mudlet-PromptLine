local eq, checks = T.eq, T.checks
local named, timers = {}, {}

-- Keep the five-second example timer separate from immediate package redraws.
function registerNamedEventHandler(owner, key, event, fn)
  local k = owner .. "/" .. key
  if named[k] then killAnonymousEventHandler(named[k]) end
  named[k] = registerAnonymousEventHandler(event, fn)
  return true
end
function deleteNamedEventHandler(owner, key)
  local k = owner .. "/" .. key
  if not named[k] then return false end
  killAnonymousEventHandler(named[k])
  named[k] = nil
  return true
end
function registerNamedTimer(owner, key, seconds, fn, repeating)
  eq(seconds, 5)
  assert(not repeating)
  timers[owner .. "/" .. key] = fn
  return true
end
function deleteNamedTimer(owner, key)
  timers[owner .. "/" .. key] = nil
  return true
end

-- Loading a second time must replace the script's hooks even before install.
examples.literal()
examples.party()
eq(T.count(timers), 0)
examples.clock()
examples.clock()
eq(T.count(T.events), 1)
installRuntime()
T.pump()
local p = PromptLine
eq(p.status().active, false)
assert(p.enable())
T.pump()
assert(T.html:match("%d%d:%d%d"))
assert(deleteNamedEventHandler("ExampleClock", "ready"))
examples.literal()
T.pump()
assert(T.html:find("Ready"))

-- Load after Ready, then keep the script alive across a package reinstall.
local before = T.count(T.events)
examples.event()
examples.event()
eq(T.count(T.events), before + 2)
T.pump()
raiseEvent("MyGame.Health", 18)
T.pump()
assert(T.html:find("18%%") and T.html:find("#ff9191"))
raiseEvent("MyGame.Health", 18)
raiseEvent("MyGame.Health", "invalid")
raiseEvent("MyGame.Health", 101)
eq(T.count(T.timers), 0)
assert(p.disable())
raiseEvent("sysUninstallPackage", "PromptLine")
eq(T.count(T.events), 2)
raiseEvent("MyGame.Health", 82)
installRuntime()
T.pump()
p = PromptLine
eq(p.status().active, false)
assert(p.enable())
T.pump()
assert(T.html:find("82%%") and T.html:find("#79e3ab"))
raiseEvent("MyGame.Health", 18)
T.pump()
assert(T.html:find("18%%") and T.html:find("#ff9191"))

examples.party()
local previous = timers["ExampleParty/update"]
examples.party()
T.pump()
eq(T.count(timers), 1)
assert(previous and timers["ExampleParty/update"] ~= previous)
assert(T.html:find("2:85%%"))
timers["ExampleParty/update"]()
eq(T.count(timers), 0)
T.pump()
assert(T.html:find("2:18%%"))

-- A standalone script must not trigger a redraw after handoff to a UI.
examples.party()
assert(p.disable())
local ui = {left=10, top=20, right=35, bar=11, caption="<red>Party"}
function ui.layout() setBorderBottom(ui.bar + ui.inputHeight) end
local attach = examples.host()
local handle = assert(attach(ui))
T.pump()
eq(T.border,41)
assert(T.html:gsub("<[^>]+>", ""):find("&lt;red&gt;Party",1,true))
eq(T.geo[1]+T.geo[3],T.width-ui.right)
examples.clock()
examples.event()
raiseEvent("MyGame.Health", 50)
timers["ExampleParty/update"]()
eq(T.count(timers), 0)
eq(T.count(T.timers), 0)
eq(p.status().source, "host")
ui.right = T.width - ui.left - 175
assert(handle.refresh())
T.pump()
eq(p.status().variant,"compact")
assert(handle.setPrompt("Away >"))
T.pump()
assert(T.html:find("Away"))
assert(handle.detach())
eq(T.border,11)
assert(deleteNamedEventHandler("ExampleClock", "ready"))
assert(deleteNamedEventHandler("ExampleHealth", "hp"))
assert(deleteNamedEventHandler("ExampleHealth", "ready"))
eq(T.count(named), 0)
raiseEvent("sysUninstallPackage","PromptLine")
eq(attach(ui),nil)
eq(T.count(T.events),0)
print("All five examples passed (" .. (T.checks - checks) .. " checks plus assertions)")
