local path = getMudletHomeDir() .. "/PromptLine.settings.json"
-- Lua 5.1 returns the C error number. Only ENOENT means an absent file.
-- An inaccessible file must never be treated as a fresh profile.
local function exists(file)
  local f,_,code=io.open(file,"rb")
  if not f then return code~=2 end
  f:close()
  return true
end
local function readPrefs()
  local backup=path..".previous"
  local invalid="Settings unreadable or newer. Preserved without changes."
  if not (yajl and yajl.to_string and yajl.to_value) then return "JSON settings unavailable." end
  local f,_,code=io.open(path,"rb")
  if not f and code~=2 then return invalid end
  if not f and exists(backup) then
    if not os.rename(backup,path) then return "Settings recovery failed." end
    f=io.open(path,"rb")
    if not f then return invalid end
  end
  if not f then return end
  local data=f:read(16385)
  f:close()
  if not data or #data>16384 then return invalid end
  local ok,p=pcall(yajl.to_value,data)
  if not ok or type(p)~="table" or p.schema~=1 or type(p.enabled)~="boolean"
      or (p.style~="default" and p.style~="custom") then return invalid end
  if not fields(p,{schema=true,enabled=true,style=true,text=true,rule=true,base=true,reserved=true}) then
    return invalid
  end
  if p.base~=nil or p.reserved~=nil then
    if not p.enabled or type(p.base)~="number" or type(p.reserved)~="number"
        or p.base%1~=0 or p.reserved%1~=0 or math.abs(p.base)>1000000
        or p.reserved<1 or p.reserved>100000 or p.base+p.reserved>1000000 then return invalid end
  end
  if p.text~=nil and not format(p.text) then return invalid end
  if p.rule~=nil then
    local parts=ruleParts(p.rule)
    if not parts then return invalid end
    state.rule=parts
  end
  prefs=p
end
local function persist()
  if state.storageError then return nil,state.storageError end
  local tmp,prev=path..".new",path..".previous"
  local f=io.open(tmp,"wb")
  if not f then return nil,"Cannot write settings." end
  local ok=f:write(yajl.to_string(prefs))
  if not f:close() or not ok then os.remove(tmp) return nil,"Cannot finish settings." end
  local original=exists(path)
  if original then
    if exists(prev) or not os.rename(path,prev) then os.remove(tmp) return nil,"Settings backup unavailable." end
  end
  if not os.rename(tmp,path) then
    if original then os.rename(prev,path) end
    os.remove(tmp)
    return nil,"Cannot replace settings."
  end
  if original then os.remove(prev) end
  return true
end
function impl.save()
  if not prefs.enabled then
    prefs.base,prefs.reserved=nil,nil
  elseif state.active and not state.host then
    prefs.base,prefs.reserved=state.base,state.reserved
  end
  local ok,err=persist()
  state.writeError=err
  if not ok and not state.reported then note(err) state.reported=true end
  return ok,err
end
