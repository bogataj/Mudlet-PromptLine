-- Save as a profile script. Test with raiseEvent("MyGame.Health", 18).
-- Choose a unique owner name if you adapt this example.
local owner = "ExampleHealth"
local hp = 100

local function configure()
  local p = PromptLine
  if type(p) ~= "table" or type(p.status) ~= "function" or type(p.setPrompt) ~= "function" then return end
  local status = p.status()
  if not status.ready or status.placement == "host" then return end

  p.setPrompt(function()
    local colour = hp > 30 and "<green>" or "<red>"
    return colour .. "HP " .. hp .. "%<reset> >"
  end)
end

local function health(_, value)
  local n = tonumber(value)
  if not (n and n >= 0 and n <= 100) then return end
  n = math.floor(n)
  if hp == n then return end
  hp = n

  local p = PromptLine
  if type(p) ~= "table" or type(p.status) ~= "function" or type(p.refresh) ~= "function" then return end
  local status = p.status()
  if status.placement == "standalone" and status.source == "script" then p.refresh() end
end

-- The event covers a later install. The direct call covers an existing one.
registerNamedEventHandler(owner, "hp", "MyGame.Health", health)
registerNamedEventHandler(owner, "ready", "PromptLine.Ready", configure)
configure()
