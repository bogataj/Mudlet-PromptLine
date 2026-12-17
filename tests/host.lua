-- Install the public host example in both orders. Only the lab drives input.
local ui={packageName="LabHost",left=18,right=60,top=10,inputHeight=0,caption="Garden <A>"}
function ui.layout()
  assert(setBorderBottom(ui.bar+ui.inputHeight))
end
local handle,ready
local function attach()
  handle=assert(LabHost(ui))
end
local function installHost()
  assert(installPackage(lab.."/LabHost.xml"))
  assert(type(LabHost)=="function")
  ready=registerAnonymousEventHandler("PromptLine.Ready",attach)
  if PromptLine and PromptLine.status().ready then attach() else assert(not LabHost(ui)) end
end
local function checkReading(variant)
  local complete,shown=handle.render()
  equal(shown,variant)
  equal(complete,variant=="full")
  equal(handle.visible(),variant~="hidden")
  local x,y,w,h,window=getMainCommandLineGeometry()
  local width,height=getMainWindowSize()
  equal(window,"main")
  equal(x+w,width-ui.right)
  equal(y+h,height-ui.bar)
  equal(getBorderSizes().bottom,ui.bar+ui.inputHeight)
  local label
  for key in pairs(Geyser.windowList) do
    if key:match("^PromptLine%.prefix%.") then
      assert(not label,"duplicate prefix")
      label=key
    end
  end
  if variant=="hidden" then
    equal(label,nil)
    equal(x,ui.left)
    return
  end
  assert(label and windowVisible(label))
  local lx,ly,lw,lh=getWindowGeometry(label)
  equal(lx,ui.left)
  equal(lx+lw,x)
  equal(ly+lh,y+h)
  equal(lh,ui.inputHeight)
  local text=getLabelText(label)
  assert(text:find("#82e6f4",1,true))
  local literal=text:gsub("<[^>]+>","")
  assert(literal:find(variant=="full" and "&lt;A&gt;" or "T&nbsp;&gt;",1,true))
end
local function removeHost()
  checkReading("full")
  killAnonymousEventHandler(ready)
  uninstallPackage(ui.packageName)
  LabHost=nil
  equal(ui.inputHeight,0)
  equal(PromptLine.status().placement,"released")
  assert(not handle.refresh())
  assert(setBorderBottom(baseline))
  cleaned()
  assert(PromptLine.enable())
  docked()
  remove()
  report("host removal and standalone fallback OK")
  report("DONE")
end
local function reinstall()
  endpoint()
  equal(getCmdLine("main"),"")
  local previous=handle
  assert(previous.refresh())
  uninstallPackage("PromptLine")
  assert(not PromptLine and not previous.refresh() and not LabHost(ui))
  equal(getMainCommandLineGeometry(),nil)
  equal(ui.inputHeight,0)
  equal(getBorderSizes().bottom,ui.bar)
  assert(installPackage(archive))
  step("remove host",removeHost)
end
local function finish()
  endpoint()
  equal(getCmdLine("main"),"look")
  report("submit")
  step("reinstall",reinstall,0.8)
end
local function typing()
  endpoint()
  equal(getCmdLine("main"),"lo")
  ui.right=getMainWindowSize()-ui.left-180
  checkReading("compact")
  assert(handle.setPrompt(false))
  checkReading("hidden")
  assert(handle.setPrompt(function()
    return {full={{text="Updated <A>",fg="cyan"}," >"}}
  end))
  ui.right=60
  checkReading("full")
  equal(getCmdLine("main"),"lo")
  report("host label, compact, hidden and restored while typing OK")
  report("low")
  step("complete command",finish,0.8)
end
local function installed()
  endpoint()
  equal(PromptLine.status().placement,"host")
  assert(not PromptLine.enable() and not LabHost(ui))
  checkReading("full")
  report("type")
  step("partial command",typing,0.8)
end
local function install()
  endpoint()
  equal(getCmdLine("main"),"")
  assert(not PromptLine and not LabHost)
  baseline=getBorderSizes().bottom
  ui.bar=baseline+24
  ui.layout()
  if mode=="host-first" then installHost() end
  assert(installPackage(archive))
  if mode=="host-last" then installHost() end
  step("installed",installed)
end
connectToServer("127.0.0.1",port,true)
step("baseline",function()
  endpoint()
  report("baseline")
  step("install",install,1)
end,1.5)
