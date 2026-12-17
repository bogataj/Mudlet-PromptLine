-- The runner copies the four standalone examples into this offline fixture.
local _, _, connected = getConnectionInfo()
assert(not connected and not PromptLine)
baseline = getBorderSizes().bottom

local function prefix()
  for key in pairs(Geyser.windowList) do
    if key:match("^PromptLine%.prefix%.") then
      assert(windowVisible(key))
      return getLabelText(key)
    end
  end
  error("missing prefix")
end

local function updated()
  assert(prefix():find("2:18%%") and prefix():find("#ff9191"))
  equal(#getNamedTimers("ExampleParty"), 0)
  report("party updated once and released its timer")
  assert(PromptLine.reset())
  remove()
  report("DONE")
end

local function partyDemo()
  assert(prefix():find("Ready"))
  dofile(lab .. "/party.lua")
  dofile(lab .. "/party.lua")
  equal(#getNamedTimers("ExampleParty"), 1)
  step("initial party", function()
    assert(prefix():find("2:85%%"))
    step("updated party", updated, 5.2)
  end)
end

local function clockDemo()
  assert(prefix():find("18%%") and prefix():find("#ff9191"))
  assert(deleteNamedEventHandler("ExampleHealth", "hp"))
  assert(deleteNamedEventHandler("ExampleHealth", "ready"))
  equal(#getNamedEventHandlers("ExampleHealth"), 0)
  report("health before and after install OK")
  dofile(lab .. "/clock.lua")
  step("clock", function()
    assert(prefix():match("%d%d:%d%d"))
    assert(deleteNamedEventHandler("ExampleClock", "ready"))
    dofile(lab .. "/literal.lua")
    step("literal", partyDemo)
  end)
end

dofile(lab .. "/event.lua")
dofile(lab .. "/event.lua")
equal(#getNamedEventHandlers("ExampleHealth"), 2)
raiseEvent("MyGame.Health", 82)
assert(installPackage(archive))
assert(not PromptLine.status().active)
assert(PromptLine.enable())
step("health on ready", function()
  assert(prefix():find("82%%"))
  dofile(lab .. "/event.lua")
  equal(#getNamedEventHandlers("ExampleHealth"), 2)
  raiseEvent("MyGame.Health", 18)
  step("health update", clockDemo)
end)
