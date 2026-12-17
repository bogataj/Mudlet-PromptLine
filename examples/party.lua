-- Run once after "promptline on". Start typing during the five second pause.
-- All four values are synthetic. Re-running replaces the example's provider.
local p = PromptLine
if not p or not p.status().active or p.status().placement ~= "standalone" then return end
local hp = 85
p.setPrompt(function()
  local member = {text="2:" .. hp .. "%", fg=hp > 30 and "green" or "red"}
  return {
    full = {"[1:100% ", member, " 3:42% 4:98%] > "},
    compact = {"[", member, "] > "}
  }
end)
tempTimer(5, function()
  hp = 18
  if PromptLine == p and p.status().active then p.refresh() end
end)
