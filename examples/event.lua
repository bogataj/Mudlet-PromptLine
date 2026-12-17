-- Save as a separate script. Test with raiseEvent("MyGame.Health", 18).
local hp = 100
local function configure()
  PromptLine.setPrompt(function()
    local colour = hp > 30 and "<green>" or "<red>"
    return colour .. "HP " .. hp .. "%<reset> >"
  end)
end
local function health(_, value)
  local n = tonumber(value)
  if n and n >= 0 and n <= 100 then
    hp = math.floor(n)
    if PromptLine then PromptLine.refresh() end
  end
end
registerNamedEventHandler("ExampleHealth", "hp", "MyGame.Health", health)
registerNamedEventHandler("ExampleHealth", "ready", "PromptLine.Ready", configure)
if PromptLine and PromptLine.status().ready then configure() end
