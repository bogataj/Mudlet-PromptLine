-- Run once after installation. The player enables docking separately.
local p = PromptLine
if type(p) == "table" and type(p.setPrompt) == "function" then
  p.setPrompt("<green>Ready<reset> >")
end
