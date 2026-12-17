-- Run after "promptline on". All four values are synthetic.
-- Re-running the example replaces both the display and its pending timer.
local p = PromptLine
if type(p) ~= "table" or type(p.status) ~= "function" or p.status().placement ~= "standalone" then return end

local hp = 85
local function display()
  local member = {text = "2:" .. hp .. "%", fg = hp > 30 and "green" or "red"}
  return {
    full = {"[1:100% ", member, " 3:42% 4:98%] > "},
    compact = {"[", member, "] > "},
  }
end
if not p.setPrompt(display) then return end

registerNamedTimer("ExampleParty", "update", 5, function()
  deleteNamedTimer("ExampleParty", "update")
  if PromptLine ~= p then return end
  local status = p.status()
  if status.placement ~= "standalone" or status.source ~= "script" then return end
  hp = 18
  p.refresh()
end)
