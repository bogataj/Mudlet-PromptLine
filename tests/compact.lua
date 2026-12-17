-- Use the real Toolbox action in the isolated English PTB. No server.
local _,_,connected=getConnectionInfo()
assert(not connected and not PromptLine)
equal(getMudletVersion("string"),"5.1.0-ptb-2026-12-15-ed4ada3")
baseline=getBorderSizes().bottom
local reserved,handle
local function verify()
  equal(getCmdLine("main"),"dasd")
  cleaned()
  assert(not PromptLine.status().active)
  for key in pairs(Geyser.windowList) do assert(not key:match("^PromptLine%.prefix%.")) end
end
local function hosted()
  verify()
  equal(reserved,0)
  assert(not handle.visible() and not handle.refresh())
  report("Compact released hosted placement")
  report("footer")
  step("return to footer",function()
    verify()
    remove()
    report("DONE")
  end)
end
local function attach()
  verify()
  report("Compact released standalone placement")
  handle=assert(PromptLine.attach({
    bounds=function() return 14,10,520,380 end,
    reserve=function(h) reserved=h end,
    prompt="Host >"
  }))
  assert(handle.visible() and reserved>0)
  report("compact-host")
  step("host Compact",hosted,1.3)
end
assert(installPackage(archive))
printCmdLine("main","dasd")
assert(PromptLine.enable())
docked()
report("compact-standalone")
step("standalone Compact",attach,1.3)
