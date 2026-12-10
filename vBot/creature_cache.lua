-- Same-cycle spectator snapshots. Do not cache creature attributes or persist userdata.
local M={}
local function finite(n) return type(n)=='number' and n==n and math.abs(n)<math.huge end
local function validPos(p) return type(p)=='table' and finite(p.x) and finite(p.y) and finite(p.z) end
local function copy(list)
  local out={};for i,v in ipairs(list) do out[i]=v end;return out
end
function M.new(scan)
  assert(type(scan)=='function')
  local api,entry={},nil
  local hits,scans,invalidations,failures=0,0,0,0
  function api.invalidate()
    if entry then invalidations=invalidations+1 end
    entry=nil
  end
  function api.get(id,p,t)
    if not id or not validPos(p) or not finite(t) then api.invalidate();return nil,'invalid_context' end
    if entry and entry.id==id and entry.t==t and entry.x==p.x and entry.y==p.y and entry.z==p.z then
      hits=hits+1;return copy(entry.list)
    end
    entry=nil;scans=scans+1
    local ok,list=pcall(scan)
    if not ok or type(list)~='table' then failures=failures+1;return nil,'scan_failed' end
    if #list<=1024 then entry={id=id,t=t,x=p.x,y=p.y,z=p.z,list=copy(list)} end
    return copy(list)
  end
  function api.status()
    return {hits=hits,scans=scans,invalidations=invalidations,failures=failures,retained=entry and #entry.list or 0}
  end
  return api
end
-- The injected boundary is also used by the native adapter tests.
function M.bind(env)
  assert(type(env.context)=='function' and type(env.scan)=='function')
  local cache=M.new(env.scan)
  local api={status=cache.status,invalidate=cache.invalidate}
  local enabled=true
  function api.setEnabled(v) enabled=v==true;cache.invalidate() end
  function api.get()
    if not enabled then return nil,'disabled' end
    local ok,id,p,t=pcall(env.context)
    if not ok then cache.invalidate();return nil,'context_failed' end
    return cache.get(id,p,t)
  end
  -- If visibility invalidation is unavailable, do not enable reuse.
  for _,register in ipairs({env.appear or false,env.disappear or false,env.position or false}) do
    if type(register)~='function' then api.setEnabled(false)
    else
      local ok,result=pcall(register,cache.invalidate)
      if not ok or result==false then api.setEnabled(false) end
    end
  end
  local compatible=enabled
  local set=api.setEnabled
  function api.setEnabled(v) set(compatible and v==true);return compatible and v==true end
  return api
end
function M.install(namespace)
  if namespace.Creatures then return namespace.Creatures end
  local api=M.bind({scan=function() return getSpectators() end,
    context=function()
      if not g_game.isOnline() then return nil end
      local p=g_game.getLocalPlayer()
      if not p then return nil end
      return p,p:getPosition(),now
    end,
    appear=onCreatureAppear,disappear=onCreatureDisappear,position=onCreaturePositionChange})
  namespace.Creatures=api;return api
end
Lancelloth=Lancelloth or {};Lancelloth.creatureCache=M
return M
