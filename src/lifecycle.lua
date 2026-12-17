local function session(connected)
  state.connected=connected
  state.text,state.matched,state.failed=nil,nil,nil
  cancel()
  api.refresh()
end
function api._unload(reason)
  if state.dead then return end
  state.dead,state.ready=true,false
  impl.release(reason or "Uninstalled.")
  unlisten(true)
  if state.alias then pcall(killAlias,state.alias) end
  state.provider=nil
  if PromptLine==api then PromptLine=nil end
end
local function start(event)
  if state.dead or state.ready then return end
  state.ready=true
  if getConnectionInfo then
    local _,_,connected=getConnectionInfo()
    state.connected=connected==true
  end
  fire("Ready")
  if prefs.enabled and not state.active then
    local ok,err=impl.begin(nil,event~="sysInstallPackage")
    if not ok then prefs.enabled=false impl.save() note(err) end
  end
end
PromptLine=api
state.storageError=readPrefs()
state.alias=tempAlias([[^promptline(?:\s+(.*))?$]],function()
  if not state.dead then api.command(matches[2]) end
end)
listen("sysConnectionEvent",function() session(true) end)
listen("sysDisconnectionEvent",function() session(false) end)
listen("sysLoadEvent",start)
listen("sysInstallPackage",function(_,pkg)
  if pkg~=name then return end
  start("sysInstallPackage")
  note((required() or "Ready.").."\n  promptline on  |  promptline help  |  promptline off")
end)
listen("sysUninstallPackage",function(_,pkg)
  if pkg==name then
    api._unload()
  elseif pkg and state.host and state.host.packageName==pkg then
    impl.release("Host uninstalled.")
  end
end)
listen("sysExitEvent",function() api._unload("Profile closed.") end)
later("ready",start)
