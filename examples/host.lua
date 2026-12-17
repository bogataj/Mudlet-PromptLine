-- Put this function in the UI that already manages the bottom status bar.
-- Call attachInput(ui) on explicit handoff and keep the returned handle.
local function attachInput(ui)
  local p = PromptLine
  if type(p) ~= "table" or type(p.attach) ~= "function" or type(p.status) ~= "function" or not p.status().ready then
    return nil, "Keep the normal footer."
  end
  return p.attach({
    packageName = ui.packageName, -- Optional. Pass the exact installed name for uninstall cleanup.
    bounds = function()
      local width, height = getMainWindowSize()
      return ui.left, ui.top, width - ui.left - ui.right, height - ui.top - ui.bar
    end,
    reserve = function(h)
      ui.inputHeight = h
      ui.layout() -- Reserve ui.bar + h at the bottom, including when h is zero.
    end,
    prompt = function()
      -- A caption can include tag-like text. Sections always display it literally.
      return {
        full = {{text = ui.caption or "Team", fg = "cyan"}, " >"},
        compact = "<cyan>T<reset> >",
      }
    end,
  })
end

return attachInput
