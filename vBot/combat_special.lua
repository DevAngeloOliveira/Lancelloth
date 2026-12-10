-- COMBAT-01 / NDBO-01: existing special policy, session-local attempt throttle.
local M={}
local function finite(n) return type(n)=='number' and n==n and math.abs(n)<math.huge end
local function integer(n,a,b) return finite(n) and n%1==0 and n>=a and n<=b end
function M.validate(v)
  if type(v)~='table' then return nil,'invalid special config' end
  local c={enabled=v.enabled,spell=v.spell,hp=v.hp,range=v.range,cooldownMs=v.cooldownMs}
  for k in pairs(v) do if c[k]==nil then return nil,'unknown field: '..tostring(k) end end
  if type(c.enabled)~='boolean' or type(c.spell)~='string' or #c.spell>160 or c.spell:find('%c') or not integer(c.hp,1,100) or not integer(c.range,1,12) or not integer(c.cooldownMs,150,3600000) then return nil,'invalid special fields' end
  c.spell=c.spell:match('^%s*(.-)%s*$')
  if c.enabled and c.spell=='' then return nil,'configure a spell' end
  return c
end
function M.fromLegacy(raw)
  if raw==nil then return {enabled=false,spell='',hp=30,range=5,cooldownMs=3000} end
  if type(raw)~='table' or type(raw.enabled)~='boolean' then return nil,'invalid legacy config' end
  local c,err=M.validate(raw.special)
  if not c then return nil,err end
  c.enabled=raw.enabled and c.enabled
  return c
end
function M.new(config)
  local cfg=assert(M.validate(config))
  local api,scope,identity,previous,due={},nil,nil,nil,0
  function api.config() return M.validate(cfg) end
  function api.configure(value)
    local c,err=M.validate(value);if not c then return false,err end
    cfg=c;scope,identity,previous,due=nil,nil,nil,0;return true
  end
  function api.sync(s,id,t)
    if not s or not id or not finite(t) then scope,identity,previous,due=nil,nil,nil,0;return false end
    if scope~=s or identity~=id or (previous and t<previous) then scope,identity,due=s,id,t+5000 end
    previous=t;return true
  end
  function api.ready(state,t)
    return scope~=nil and cfg.enabled and finite(t) and t>=due and type(state)=='table' and state.pz==false and state.sameFloor==true and finite(state.hp) and state.hp>=0 and state.hp<=cfg.hp and finite(state.distance) and state.distance>=0 and state.distance<=cfg.range
  end
  function api.tick(state,t,allowed,cast)
    if not api.ready(state,t) then return false,'not_ready' end
    local ok,reason=allowed(cfg.spell)
    if not ok then return false,reason end
    due=t+cfg.cooldownMs -- reserve before native call, even if dispatch is inconclusive
    local success,sent,why=pcall(cast,cfg.spell)
    if not success then return false,'dispatch_failed' end
    return sent==true,why
  end
  return api
end
Lancelloth=Lancelloth or {};Lancelloth.combatSpecial=M
return M
