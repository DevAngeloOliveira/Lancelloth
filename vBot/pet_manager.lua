-- Shared Pet/Summon policy. No native actions or persistent runtime state.
local M={}
local function int(v,a,b) return type(v)=='number' and v>=a and v<=b and v%1==0 end
local function text(v) if type(v)=='string' and #v<=160 and not v:find('%c') then return v:match('^%s*(.-)%s*$') end end
local function norm(v) return v:lower() end
local function summon() return {enabled=false,name='',spell='',count=1,absentMs=1500,cooldownMs=3000} end
function M.defaults()
  return {enabled=false,loginProtectionMs=5000,summonPriorityMs=1800,pet={enabled=false,name='',item=0,absentMs=2000,cooldownMs=5000,waitMs=5000},summon1=summon(),summon2=summon(),summon3=summon()}
end
local bounds={loginProtectionMs={0,60000},summonPriorityMs={500,60000},absentMs={500,60000},cooldownMs={150,3600000},waitMs={1000,60000},count={1,10},item={0,65535}}
local function validate(v,shape)
  if type(v)~='table' then return nil,'invalid object' end
  local out={}
  for k in pairs(v) do if shape[k]==nil then return nil,'unknown field '..tostring(k) end end
  for k,d in pairs(shape) do
    local x=v[k]
    if type(d)=='table' then local y,why=validate(x,d);if not y then return nil,k..': '..why end;out[k]=y
    elseif type(d)=='string' then out[k]=text(x);if out[k]==nil then return nil,'invalid '..k end
    elseif type(d)=='number' then local b=bounds[k];if not int(x,b[1],b[2]) then return nil,'invalid '..k end;out[k]=x
    elseif type(x)==type(d) then out[k]=x else return nil,'invalid '..k end
  end
  return out
end
local keys={'pet','summon1','summon2','summon3'}
function M.validate(v)
  local c,why=validate(v,M.defaults());if not c then return nil,why end
  local names,spells={},{}
  for _,k in ipairs(keys) do
    local r=c[k]
    if r.enabled then
      if r.name=='' or (k=='pet' and r.item<100) or (k~='pet' and r.spell=='') then return nil,'configure '..k end
      local name=norm(r.name);if names[name] then return nil,'duplicate creature name' end;names[name]=true
      if r.spell then local spell=norm(r.spell);if spells[spell] then return nil,'duplicate summon spell' end;spells[spell]=true end
    end
  end
  return c
end
-- Input is the validated NDBO catalog; preserve the master switch and flags.
function M.migrate(ndbo)
  local c=M.defaults()
  if ndbo==nil then return c end
  c.enabled=ndbo.enabled
  for _,k in ipairs(keys) do
    if type(ndbo[k])~='table' then return nil,'invalid legacy '..k end
    for field in pairs(c[k]) do if ndbo[k][field]~=nil then c[k][field]=ndbo[k][field] end end
  end
  return M.validate(c)
end
function M.new(raw)
  local cfg=assert(M.validate(raw))
  local api,scope,id,clock,readyAt,missing,due,spellDue,nextSummon,cursor={},nil,nil,nil,0,{},{},{},0,1
  local legacySignature
  local function reset()
    scope,id,clock,readyAt,missing,due,spellDue,nextSummon,cursor,legacySignature=nil,nil,nil,0,{},{},{},0,1,nil
  end
  function api.config() return M.validate(cfg) end
  function api.configure(v)
    local c,why=M.validate(v);if not c then return false,why end
    cfg=c;missing={};cursor=1;return true
  end
  function api.sync(s,p,t)
    if type(s)~='string' or s=='' or not p or type(t)~='number' or t~=t or math.abs(t)==math.huge then reset();return false end
    if scope~=s or id~=p or (clock and t<clock) then reset();scope,id,readyAt=s,p,t+cfg.loginProtectionMs end
    clock=t;return true
  end
  local function rules(legacy)
    local out={}
    if cfg.enabled then for _,k in ipairs(keys) do if cfg[k].enabled then out[k]=cfg[k] end end end
    local r=type(legacy)=='table' and validate(legacy,summon())
    if r and r.enabled and r.name~='' and r.spell~='' then
      local duplicate=false
      for _,v in pairs(out) do if norm(v.name)==norm(r.name) or (v.spell and norm(v.spell)==norm(r.spell)) then duplicate=true end end
      if not duplicate then out.legacy=r end
    end
    return out
  end
  function api.active(legacy) for _ in pairs(rules(legacy)) do return true end;return false end
  function api.tick(counts,legacy,allowed,dispatch)
    if not scope or clock<readyAt then return false,'login_protection' end
    if type(counts)~='table' then missing={};return false,'unknown_visibility' end
    local active=rules(legacy)
    local signature=active.legacy and (norm(active.legacy.name)..'\n'..norm(active.legacy.spell))
    if signature~=legacySignature then missing.legacy=nil;legacySignature=signature end
    for k,deadline in pairs(spellDue) do if clock>=deadline then spellDue[k]=nil end end
    for _,k in ipairs({'pet','summon1','summon2','summon3','legacy'}) do
      local r=active[k]
      if not r or (counts[norm(r.name)] or 0)>=(r.count or 1) then missing[k]=nil
      else missing[k]=missing[k] or clock end
    end
    local function attempt(k)
      local r=active[k]
      if not r or not missing[k] or clock-missing[k]<r.absentMs or clock<(due[k] or 0) then return false end
      local spell=r.spell and norm(r.spell)
      if spell and (clock<nextSummon or spellDue[spell]) then return false end
      if not allowed(k,r) then return false end
      due[k]=clock+r.cooldownMs;missing[k]=nil
      if spell then spellDue[spell]=due[k];nextSummon=clock+cfg.summonPriorityMs end
      local ok,sent=pcall(dispatch,k,r)
      if k=='pet' and ok and sent==true then due[k]=math.max(due[k],clock+r.waitMs) end
      return true,ok and sent==true and 'dispatched' or 'unconfirmed'
    end
    local attempted,why=attempt('pet');if attempted then return true,why end
    local slots={'summon1','summon2','summon3','legacy'}
    for offset=0,3 do
      local i=(cursor+offset-1)%4+1
      attempted,why=attempt(slots[i]);if attempted then cursor=i%4+1;return true,why end
    end
    return false,'not_ready'
  end
  return api
end
Lancelloth=Lancelloth or {};Lancelloth.petManager=M
return M
