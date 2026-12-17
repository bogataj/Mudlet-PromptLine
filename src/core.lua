-- One chunk keeps implementation details local across the ordered modules.
local name, version = "PromptLine", "@VERSION@"
if PromptLine ~= nil then
  if type(PromptLine) ~= "table" or type(rawget(PromptLine, "_unload")) ~= "function"
      or type(rawget(PromptLine, "attach")) ~= "function" or type(rawget(PromptLine, "setScrollback")) ~= "function" then
    echo("\nPromptLine could not start because its name is in use.\n")
    return
  end
  PromptLine._unload("reload")
end
local api, impl = {}, {}
local function defaults()
  return {schema = 1, enabled = false, style = "default"}
end
local prefs = defaults()
local state = {handlers = {}, timers = {}, ready = false, active = false, connected = false}
local function note(message)
  echo("\nPromptLine  " .. message .. "\n")
end
local function fire(event, reason)
  if reason then raiseEvent(name .. "." .. event, reason) else raiseEvent(name .. "." .. event) end
end
local function later(key, fn)
  if state.dead or state.timers[key] then return end
  local id
  id = tempTimer(0, function()
    if state.dead or state.timers[key] ~= id then return end
    state.timers[key] = nil
    fn()
  end)
  state.timers[key] = id
end
local function cancel()
  local pending = state.timers
  state.timers = {}
  -- A connection event or early disable must not swallow deferred readiness.
  if not state.dead and not state.ready then
    state.timers.ready,pending.ready=pending.ready,nil
  end
  for _, id in pairs(pending) do pcall(killTimer, id) end
end
local function cancelDraw()
  local id=state.timers.draw
  state.timers.draw=nil
  if id then pcall(killTimer,id) end
end
local function listen(event, fn, active)
  local id
  id = registerAnonymousEventHandler(event, function(...)
    if not state.dead and state.handlers[id] then fn(...) end
  end)
  if not id then error("event registration failed") end
  state.handlers[id] = active and "active" or "control"
end
local function unlisten(all)
  for id, kind in pairs(state.handlers) do
    if all or kind == "active" then
      pcall(killAnonymousEventHandler, id)
      state.handlers[id] = nil
    end
  end
end
local function required(host)
  local function missing(keys)
    for _,key in ipairs(keys) do
      if type(_G[key])~="function" then return "Missing "..key..". Use a compatible Mudlet test build." end
    end
  end
  local why=missing({
    "setMainCommandLineGeometry", "getMainCommandLineGeometry", "resetMainCommandLineGeometry",
    "getFont", "getFontSize",
    "calcFontSize", "getLabelSizeHint", "deleteLabel", "setLabelToolTip", "tempTimer", "killTimer",
    "registerAnonymousEventHandler", "killAnonymousEventHandler"
  })
  if why then return why end
  if host then
    why=missing({"getLabelText","windowVisible"})
    if why then return why end
  else
    why=missing({"getMainWindowSize","getBorderSizes","setBorderBottom","tempPromptTrigger",
      "tempRegexTrigger","killTrigger","getCurrentLine"})
    if why then return why end
  end
  if not (Geyser and Geyser.Label and Geyser.Label.new and Geyser.remove) then return "Geyser labels unavailable." end
end
local function source()
  if state.host then return "host" end
  if state.provider then return "script" end
  if prefs.text then return "text" end
  return "game"
end
