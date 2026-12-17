-- Save as a profile script. Each refresh samples the local clock.
-- Use a timer owned by your script if you want to refresh on a schedule.
local function configure()
  PromptLine.setPrompt(function()
    return os.date("<cyan>%H:%M<reset> >")
  end)
end
registerNamedEventHandler("ExampleClock", "ready", "PromptLine.Ready", configure)
if PromptLine and PromptLine.status().ready then configure() end
