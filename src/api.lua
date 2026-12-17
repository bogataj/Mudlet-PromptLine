local function standalone()
  if state.dead or state.releasing or state.updating then return nil,"Busy or unloaded." end
  if state.host then return nil,"Detach the host or type promptline off first." end
  return true
end
function api.status()
  return {version=version,ready=state.ready,active=state.active,source=source(),connected=state.connected,
    placement=state.host and "host" or state.active and "standalone" or "released",
    scrollback="keep",style=state.applied and "custom" or "default",
    match=state.rule and "rule" or "marker",matched=not not state.matched,
    variant=state.failed and "fallback" or state.variant,shortened=state.variant=="compact" or state.variant=="fallback",
    reason=state.reason or required(state.host),storage=state.storageError or state.writeError,failed=not not state.failed}
end
function api.enable()
  local ok,why=impl.begin()
  if not ok then return nil,why end
  prefs.enabled=true
  impl.save()
  return true
end
function api.disable()
  if state.dead or state.releasing or state.updating then return nil,"Busy or unloaded." end
  prefs.enabled=false
  impl.release("Disabled.")
  impl.save()
  return true
end
function api.reset()
  if state.dead or state.releasing or state.updating then return nil,"Busy or unloaded." end
  impl.release("Reset.")
  state.rule,state.provider=nil,nil
  prefs=defaults()
  return impl.save()
end
function api.setPrompt(p)
  local ok,why=standalone()
  if not ok then return nil,why end
  local provider,err=impl.preparePrompt(p)
  if not provider then return nil,err end
  if type(p)~="string" then
    state.provider=provider
  else
    state.provider,prefs.text=nil,p
    impl.save()
  end
  state.failed=nil
  api.refresh()
  return true
end
function api.resetPrompt()
  local ok,why=standalone()
  if not ok then return nil,why end
  state.provider,prefs.text,state.failed=nil,nil,nil
  impl.save()
  api.refresh()
  return true
end
function api.setStyle(s)
  local ok,why=standalone()
  if not ok then return nil,why end
  if s~="default" and s~="custom" then return nil,"Use style default or style custom." end
  if s=="custom" and not (getCmdLineStyleSheet and setCmdLineStyleSheet) then return nil,"Style API unavailable." end
  prefs.style=s
  state.styleLost=nil
  impl.save()
  api.refresh()
  return true
end
function api.setMatch(s)
  local ok,why=standalone()
  if not ok then return nil,why end
  local parts
  if s~=nil then
    parts,why=ruleParts(s)
    if not parts then return nil,why end
  end
  local started,err=impl.capture(parts)
  if not started then return nil,err end
  state.rule,prefs.rule=parts,s
  impl.save()
  api.refresh()
  return true
end
function api.setScrollback(mode)
  if mode=="keep" then return true end
  if mode=="hide" then return nil,"Hiding can prevent other triggers from reading the prompt. All output kept." end
  return nil,"Use promptline keep."
end
function api.attach(options)
  if type(options)~="table" or type(options.bounds)~="function" or type(options.reserve)~="function" then
    return nil,"Provide bounds and reserve functions and a prompt."
  end
  local prompt,why=impl.hostPrompt(options.prompt)
  if not prompt then return nil,why end
  local packageName=options.packageName
  if packageName~=nil and (not safe(packageName) or not packageName:find("%S") or packageName==name) then
    return nil,"Provide the host's installed package name."
  end
  local handle={}
  local owner={handle=handle,packageName=packageName,bounds=options.bounds,reserve=options.reserve,
    prompt=prompt,style=options.style or "default"}
  if owner.style~="default" and owner.style~="custom" then return nil,"Invalid style." end
  local ok,err=impl.begin(owner)
  if not ok then return nil,err end
  -- Stale handles should not keep the host's UI or provider alive.
  local function attached()
    return state.host and state.host.handle==handle and not state.releasing
  end
  function handle.refresh()
    if not attached() then return nil,"Host no longer attached." end
    return api.refresh()
  end
  function handle.visible()
    return not not (attached() and impl.visible())
  end
  function handle.render()
    if not attached() or state.updating then return nil,"Host inactive or busy." end
    return impl.renderHost(state.host)
  end
  function handle.setPrompt(value)
    if not attached() or state.updating then return nil,"Host inactive or busy." end
    local nextPrompt,err=impl.hostPrompt(value)
    if not nextPrompt then return nil,err end
    state.host.prompt=nextPrompt
    state.failed=nil
    return api.refresh()
  end
  function handle.detach()
    if not attached() or state.updating then return nil,"Host inactive or busy." end
    impl.release("Host detached.")
    return true
  end
  return handle
end

local help=[[
PromptLine   Alpha

Start here
  1  promptline on                          Dock input
  2  promptline text <green>Ready<reset> >  Set a prefix
  3  promptline off                         Restore footer

Display
  promptline game            Mirror marked prompts
  promptline match ^HP %d+/%d+ >$
                             Match a whole line instead
  promptline match clear     Use prompt markers again
  promptline style custom    Apply the optional theme
  promptline style default   Restore your input style

Checks and recovery
  promptline status          Check placement and matching
  promptline keep            All output stays visible
  promptline reset           Turn off and clear choices
  Compact input line also releases the dock.
  Ctrl+F or Cmd+F opens the floating Find bar.

Colours
  <green>  <red>  <blue>  <cyan>  <white>  <yellow>
  <orange>  <purple>  <#RRGGBB>  <reset>  << for <
]]
local routes={
  on={api.enable,"Enabled."},off={api.disable,"Disabled."},game={api.resetPrompt,"Game display selected."},
  keep={function() return api.setScrollback("keep") end,"Keeping all output."},
  hide={function() return api.setScrollback("hide") end},reset={api.reset,"Preferences reset."},
  text={api.setPrompt,"Text selected."},style={api.setStyle,"Style selected."},
  match={function(s) if s=="clear" then return api.setMatch(nil) end return api.setMatch(s) end,
    "Detection updated. Check promptline status after a sample."}
}
function api.command(text)
  if text~=nil and type(text)~="string" then return nil,"Expected a command string." end
  local key,value=(text or ""):match("^%s*(%S*)%s*(.*)$")
  key=key:lower()
  if key=="" or key=="status" then
    local s=api.status()
    local rows={table.concat({s.active and "On" or "Off",s.source,s.placement,s.style},"  |  ")}
    local match=s.match..(s.matched and " matched" or " waiting")
    if s.placement=="host" then match="host provides the prompt" end
    rows[#rows+1]="Scrollback kept  |  "..match
    if s.reason then rows[#rows+1]=s.reason end
    if s.storage then rows[#rows+1]=s.storage end
    if s.failed then rows[#rows+1]="Prompt function failed. Showing >." end
    if s.variant=="hidden" then rows[#rows+1]="Host has hidden the prefix." end
    if s.shortened then
      rows[#rows+1]=s.variant=="compact" and "Compact prompt shown." or "Prompt shortened to leave typing room."
    end
    note(table.concat(rows,"\n  "))
    return true
  end
  if key=="help" then echo("\n"..help) return true end
  local r=routes[key]
  if not r or (value~="" and key~="text" and key~="style" and key~="match") then
    note("Unknown option. Try promptline help.")
    return nil,"Unknown option."
  end
  local ok,reason=r[1](value)
  note(ok and r[2] or reason)
  return ok,reason
end
