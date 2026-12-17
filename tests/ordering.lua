-- Isolated experiment. Only this fixture removes a known synthetic marker.
-- Compare two readers around one synchronous deletion with a keep-only pass.
local record="HP 42/100 >"
local pattern="^HP 42/100 >$"
local triggers={}
local function watch(fn)
  local id=tempRegexTrigger(pattern,fn)
  assert(id and id~=-1)
  triggers[#triggers+1]=id
end
local before,after,erase,removed=0,0,false,false
local function check()
  endpoint()
  equal(before,2)
  assert(removed,"fixture did not exercise deletion")
  local lines=table.concat(getLines(0,getLineCount()),"\n")
  assert(lines:find("Keep this question?",1,true),"neighbouring line missing")
  report("later reader received original record "..tostring(after==2))
  report("marker remains in console "..tostring(lines:find(record,1,true)~=nil))
  for _,id in ipairs(triggers) do killTrigger(id) end
  remove()
  report("DONE")
end
local function control()
  endpoint()
  equal(before,1)
  equal(after,1)
  local s=PromptLine.status()
  assert(s.matched and s.variant=="full" and s.scrollback=="keep")
  assert(not PromptLine.setScrollback("hide"))
  assert(table.concat(getLines(0,getLineCount()),"\n"):find(record,1,true))
  report("keep preserved both readers")
  clearWindow()
  erase=true
  report("order erase")
  step("order erase",check,0.9)
end
connectToServer("127.0.0.1",port,true)
step("order control",function()
  endpoint()
  baseline=getBorderSizes().bottom
  assert(installPackage(archive))
  watch(function() if getCurrentLine()==record then before=before+1 end end)
  assert(PromptLine.enable())
  watch(function()
    if not erase or getCurrentLine()~=record then return end
    local s=PromptLine.status()
    if s.active and s.matched and s.variant=="full" and not s.failed then
      removed=true
      deleteLine()
    end
  end)
  watch(function() if getCurrentLine()==record then after=after+1 end end)
  report("order control")
  step("order control result",control,0.9)
end,1.5)
