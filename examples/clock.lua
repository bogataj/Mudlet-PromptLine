-- Sample the local clock on each redraw. This example starts no timer.
local function configure()
  local p = PromptLine
  if type(p) ~= "table" or type(p.status) ~= "function" or type(p.setPrompt) ~= "function" then return end
  local status = p.status()
  if not status.ready or status.placement == "host" then return end

  p.setPrompt(function()
    return os.date("<cyan>%H:%M<reset> >")
  end)
end

registerNamedEventHandler("ExampleClock", "ready", "PromptLine.Ready", configure)
configure()
