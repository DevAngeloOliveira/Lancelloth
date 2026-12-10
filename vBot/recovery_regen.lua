-- REC-01 / NDBO-01: single-owner dual regeneration, no native API dependency.
local M={}
local function clean(s) return s:match('^%s*(.-)%s*$') end
local function finite(n) return type(n)=='number' and n==n and math.abs(n)<math.huge end
local function integer(n,a,b) return finite(n) and n%1==0 and n>=a and n<=b end
function M.validate(raw)
  if type(raw)~='table' then return nil,'invalid regen config' end
  local c={enabled=raw.enabled,big=raw.big,resurrection=raw.resurrection,hp=raw.hp,bigMs=raw.bigMs,resurrectionMs=raw.resurrectionMs}
  for k in pairs(raw) do if c[k]==nil then return nil,'unknown or missing field: '..tostring(k) end end
  if type(c.enabled)~='boolean' or not integer(c.hp,1,100) or not integer(c.bigMs,150,3600000) or not integer(c.resurrectionMs,150,3600000) then return nil,'invalid thresholds or intervals' end
  for _,k in ipairs({'big','resurrection'}) do
    if type(c[k])~='string' or #c[k]>160 or c[k]:find('%c') then return nil,'invalid spell' end
    c[k]=clean(c[k])
  end
  if c.enabled and c.big=='' and c.resurrection=='' then return nil,'configure at least one spell' end
  if c.big~='' and c.big:lower()==c.resurrection:lower() then return nil,'spells must be distinct' end
  return c
end
function M.fromLegacy(raw)
  local defaults={enabled=false,big='',resurrection='',hp=99,bigMs=1000,resurrectionMs=2000}
  if raw==nil then return defaults end
  if type(raw)~='table' or type(raw.enabled)~='boolean' or type(raw.regen)~='table' then return nil,'invalid legacy regen config' end
  local c,err=M.validate(raw.regen);if not c then return nil,err end
  c.enabled=raw.enabled and c.enabled
  return c
end
function M.new(config)
  local cfg=assert(M.validate(config))
  local api,scope,identity,clock,due,pending,step={}
  function api.reset() scope,identity,clock,due,pending,step=nil,nil,nil,0,nil,1 end
  api.reset()
  function api.config() return M.validate(cfg) end
  function api.configure(value)
    local nextCfg,why=M.validate(value);if not nextCfg then return false,why end
    cfg=nextCfg;api.reset();return true
  end
  function api.sync(s,id,t)
    if not s or not id or not finite(t) then api.reset();return false end
    if scope~=s or identity~=id or (clock and t<clock) then api.reset();scope,identity=s,id;due=t+5000 end
    clock=t
    if pending and t>pending.expires then pending=nil end
    return true
  end
  function api.select(hp,t)
    if not cfg.enabled or not finite(hp) or hp>cfg.hp or not finite(t) or t<due or pending then return nil end
    if cfg.big=='' or (cfg.resurrection~='' and step==3) then return cfg.resurrection,cfg.resurrectionMs end
    return cfg.big,cfg.bigMs
  end
  function api.attempt(hp,t,cast)
    local spell,ms=api.select(hp,t);if not spell then return false end
    due=t+300
    local p={spell=spell:lower(),ms=ms,expires=t+2000};pending=p
    local ok,sent=pcall(cast,spell)
    if (not ok or sent~=true) and pending==p then pending=nil end
    return true -- local attempt, never proof of server effect
  end
  function api.echo(text,t)
    if not pending or not finite(t) or t>pending.expires or type(text)~='string' or clean(text):lower()~=pending.spell then return false end
    due=t+pending.ms;pending=nil
    step=(cfg.big~='' and cfg.resurrection~='') and (step%3+1) or 1
    return true
  end
  return api
end
Lancelloth=Lancelloth or {};Lancelloth.recoveryRegen=M
return M
