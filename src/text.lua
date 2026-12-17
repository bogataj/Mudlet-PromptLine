-- Validate bytes even where the host has no utf8 library. Reject malformed
-- sequences, control characters, surrogates and overrides of text direction.
local function safe(s)
  if type(s) ~= "string" or #s > 512 or s:find("[%z\1-\31\127]") or s:find("\226\128[\168-\174]") then return false end
  local i = 1
  while i <= #s do
    local b = s:byte(i)
    local n = b < 128 and 0 or b >= 194 and b <= 223 and 1 or b >= 224 and b <= 239 and 2 or b >= 240 and b <= 244 and 3
    if not n or i+n > #s then return false end
    for j = 1, n do
      local c = s:byte(i+j)
      if c < 128 or c > 191 then return false end
    end
    local second = s:byte(i+1)
    if (b==194 and second<160) or (b==224 and second<160) or (b==237 and second>=160)
        or (b==240 and second<144) or (b==244 and second>=144) then return false end
    i = i+n+1
  end
  return true
end
local function html(s)
  return (s:gsub("&","&amp;"):gsub("<","&lt;"):gsub(">","&gt;"):gsub(" ","&nbsp;"))
end
function api.escape(s)
  if not safe(s) then return nil, "Expected one UTF-8 line of at most 512 bytes." end
  return (s:gsub("<","<<"))
end
local palette = {green="#79e3ab", red="#ff9191", yellow="#ffe28b", blue="#9abfff",
  cyan="#82e6f4", white="#ffffff", orange="#ffbd80", purple="#d7afff"}
local function lookupColour(token)
  if type(token)=="string" and #token<=7 then
    return palette[token] or token:match("^#%x%x%x%x%x%x$")
  end
end
local function span(s,fg,bg)
  local css = fg and ("color:"..fg) or ""
  if bg then css=css..(fg and ";" or "").."background-color:"..bg end
  if css=="" then return html(s) end
  return '<span style="'..css..'">'..html(s)..'</span>'
end
local function format(text)
  if not safe(text) then return nil, "Use a single UTF-8 line, at most 512 bytes." end
  local pos, segments, colour, plain = 1, {}, nil, ""
  local function add(s)
    plain = plain .. s
    if s == "" then return end
    segments[#segments+1] = span(s,colour)
  end
  while pos <= #text do
    local i = text:find("<",pos,true)
    if not i then add(text:sub(pos)) break end
    add(text:sub(pos,i-1))
    if text:sub(i+1,i+1) == "<" then
      add("<")
      pos = i+2
    else
      local token, after = text:match("^<([^<>]+)>()",i)
      if not token then return nil, "Use << for a literal <." end
      colour = lookupColour(token)
      if not colour and token~="reset" then return nil, "Use a named colour, <#RRGGBB>, <reset> or <<." end
      pos = after
    end
  end
  if not plain:find("%S") then return nil, "Enter visible prompt text." end
  return table.concat(segments) .. (plain:match(" $") and "" or "&nbsp;")
end

-- A script can group literal data into runs. Only colours become CSS. Never
-- feed a run back through the personal prompt tag parser, even in a tooltip.
local function fields(value,allowed)
  if type(value)~="table" or getmetatable(value)~=nil then return false end
  for k in next,value do if not allowed[k] then return false end end
  return true
end
local function variant(value)
  if type(value)=="string" then return format(value) end
  local invalid="Provide a string or 1 to 32 consecutive prompt sections."
  if type(value)~="table" or getmetatable(value)~=nil then return nil,invalid end
  local n=0
  for k in next,value do
    if type(k)~="number" or k<1 or k>32 or k%1~=0 then return nil,invalid end
    n=n+1
  end
  if n==0 then return nil,invalid end
  local out,plain={},""
  for i=1,n do
    local s,fg,bg=value[i]
    if fields(s,{text=true,fg=true,bg=true}) then
      fg,bg=lookupColour(s.fg),lookupColour(s.bg)
      if (s.fg~=nil and not fg) or (s.bg~=nil and not bg) then
        return nil,"Use a colour name or #RRGGBB."
      end
      s=s.text
    end
    if not safe(s) or #plain+#s>512 then return nil,"Use one UTF-8 line of at most 512 bytes per variant." end
    plain=plain..s
    out[i]=span(s,fg,bg)
  end
  if not plain:find("%S") then return nil,"Enter visible prompt text." end
  return table.concat(out)..(plain:match(" $") and "" or "&nbsp;")
end
local function renderPrompt(value)
  if type(value)=="string" then return format(value) end
  if not fields(value,{full=true,compact=true}) or value.full==nil then
    return nil,"Provide prompt text or a table with full and optional compact."
  end
  local full,err=variant(value.full)
  if not full or value.compact==nil then return full,err end
  local compact,why=variant(value.compact)
  if not compact then return nil,why end
  return full,compact
end
function impl.preparePrompt(value)
  if type(value)=="function" then return value end
  local full,compact=renderPrompt(value)
  if not full then return nil,compact end
  -- Keep only validated output, independent of later edits to the table.
  return {full=full,compact=compact}
end
function impl.hostPrompt(value)
  if value==false then return {full=false} end
  return impl.preparePrompt(value)
end
local fallback = "&gt;&nbsp;"
function impl.content()
  local provider = state.host and state.host.prompt or state.provider
  if not provider then
    if prefs.text then return format(prefs.text) end
    if state.text then return html(state.text) .. (state.text:match(" $") and "" or "&nbsp;") end
    return fallback
  end
  if type(provider)=="table" then return provider.full,provider.compact end
  local ok, text = pcall(provider, {text=state.text, source=source(), connected=state.connected})
  if ok then
    if state.host and text==false then state.failed=nil return false end
    local full,compact=renderPrompt(text)
    if full then state.failed = nil return full,compact end
  end
  if not state.failed then
    state.failed = true
    later("diagnostic",function()
      if state.active and state.failed then note("Prompt function failed. Showing > until a valid refresh.") end
    end)
  end
  return fallback
end

-- Only literal text and decimal runs are allowed. The anchored matcher consumes
-- each byte once, even on a line deliberately chosen to fail at the end.
local function ruleParts(rule)
  if not safe(rule) or #rule>128 or rule:sub(1,1)~="^" or rule:sub(-1)~="$" then
    return nil, "Use ^ and $ around a literal or a rule like ^HP %d+/%d+ >$."
  end
  local parts, pos, body = {}, 1, rule:sub(2,-2)
  if not body:find("%S") then return nil,"A rule cannot be empty." end
  while pos<=#body do
    local a,b = body:find("%d+",pos,true)
    local literal = body:sub(pos,a and a-1 or -1)
    if literal:find("[%%%^%$%*%?%(%)%+]") or (pos>1 and (literal=="" or literal:match("^%d"))) then
      return nil,"Use literal text and separated %d+ fields only."
    end
    if literal~="" then parts[#parts+1]=literal end
    if not a then break end
    parts[#parts+1]=false
    pos=b+1
  end
  if not body:gsub("%%d%+",""):find("%S") then return nil,"Include fixed text in the rule." end
  return parts
end
local function matchesRule(s,parts)
  local pos=1
  for _,part in ipairs(parts) do
    if part then
      if s:sub(pos,pos+#part-1)~=part then return false end
      pos=pos+#part
    else
      local _,last=s:find("^%d+",pos)
      if not last then return false end
      pos=last+1
    end
  end
  return pos==#s+1
end
local function accept(s)
  if not safe(s) or not s:find("%S") or s:find("?",1,true) then return false end
  if state.rule then return matchesRule(s,state.rule) end
  -- A record marker may also end a password request, menu or pager. Accept
  -- only the simple marker and a narrow family of numeric status records.
  local trimmed=s:match("^%s*(.-)%s*$")
  if trimmed==">" then return true end
  local body=trimmed:match("^%[(.-)%]%s*>$") or trimmed:match("^(.-)%s*>$")
  if not body then return false end
  local count=0
  while body~="" do
    local key,rest=body:match("^(%a+):?%s*%d+/%d+%s*(.*)$")
    if not key or not ({HP=true,MP=true,SP=true,MV=true})[key:upper()] then return false end
    count,body=count+1,rest
  end
  return count>0
end
function impl.stopCapture()
  state.text, state.matched = nil,nil
  if state.trigger then pcall(killTrigger,state.trigger) state.trigger=nil end
end
function impl.capture(rule)
  if not state.active or state.host then return true end
  local ok,id
  local function record()
    if state.dead or not state.active or state.host or state.trigger~=id then return end
    local s=getCurrentLine()
    if not accept(s) or state.text==s then return end
    state.text,state.matched=s,true
    api.refresh()
  end
  -- Commit the switch only once the new trigger exists. A registration
  -- failure must leave the previous detector and its sample in place.
  if rule then ok,id=pcall(tempRegexTrigger,"^.+$",record) else ok,id=pcall(tempPromptTrigger,record) end
  if not ok or not id or id==-1 then return nil,"Detection unavailable." end
  impl.stopCapture()
  state.trigger=id
  return true
end
