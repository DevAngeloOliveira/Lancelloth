-- Same-cycle dispatch arbitration for integrated auxiliary movement producers.
-- This is not a path planner or a server acknowledgement.
local M={}
local owners={legacy_follow=true,legacy_follow_attack=true,ndbo_follow=true,ndbo_stairs=true,ndbo_dodge=true,attack_follow_total=true}
local function finite(t) return type(t)=='number' and t==t and math.abs(t)<math.huge end
function M.new()
  local api,id,tick,lastOwner,busy={},nil,nil,nil,false
  local attempts,denied,errors=0,0,0
  function api.reset() if not busy then id,tick,lastOwner=nil,nil,nil end end
  local function eligible(ctx,owner)
    if busy then return false,'reentrant' end
    if type(ctx)~='table' or not ctx.id or not finite(ctx.time) then api.reset();return false,'offline' end
    if id~=ctx.id or tick~=ctx.time then id,tick,lastOwner=ctx.id,ctx.time,nil end
    if not owners[owner] then return false,'invalid_owner' end
    if owner:sub(1,5)=='ndbo_' then
      if ctx.routeBusy~=false then return false,'route_busy' end
      if ctx.nativeFollow~=false then return false,'native_follow' end
      if owner=='ndbo_follow' and ctx.legacyFollow~=false then return false,'legacy_follow' end
      if owner=='ndbo_follow' and ctx.attackFollow==true then return false,'attack_follow' end
    elseif owner=='attack_follow_total' then
      if ctx.routeBusy~=false then return false,'route_busy' end
      if ctx.nativeFollow~=false then return false,'native_follow' end
      if ctx.legacyFollow~=false then return false,'legacy_follow' end
      if ctx.attackFollow~=true then return false,'attack_follow_disabled' end
    elseif owner=='legacy_follow_attack' and ctx.nativeFollow==true then return false,'native_follow' end
    if lastOwner then return false,'same_cycle' end
    return true
  end
  function api.dispatch(ctx,owner,fn,...)
    local ok,why=eligible(ctx,owner)
    if not ok then denied=denied+1;return false,why end
    if type(fn)~='function' then denied=denied+1;return false,'invalid_callback' end
    lastOwner,busy=owner,true;attempts=attempts+1
    local success,result=pcall(fn,...)
    busy=false
    if not success then errors=errors+1;return false,'dispatch_failed' end
    return true,result
  end
  function api.status() return {attempts=attempts,denied=denied,errors=errors,lastOwner=lastOwner} end
  return api
end
function M.bind(context)
  assert(type(context)=='function')
  local gate=M.new()
  local enabled=true
  local api={status=gate.status}
  function api.isEnabled() return enabled end
  function api.setEnabled(v) enabled=v==true;gate.reset() end
  function api.dispatch(owner,fn,...)
    if not enabled then return false,'disabled' end
    local ok,ctx=pcall(context)
    if not ok then ctx=nil end
    return gate.dispatch(ctx,owner,fn,...)
  end
  return api
end
local function flag(fn)
  if type(fn)~='function' then return nil end
  local ok,v=pcall(fn)
  if ok and type(v)=='boolean' then return v end
end
function M.install(namespace)
  if namespace.Movement then return namespace.Movement end
  local api=M.bind(function()
    if not g_game.isOnline() then return nil end
    local p=g_game.getLocalPlayer()
    if not p then return nil end
    local cave,target=flag(CaveBot and CaveBot.isOn),flag(TargetBot and TargetBot.isOn)
    local routeBusy
    if cave==true or target==true then routeBusy=true
    elseif cave==false and target==false then routeBusy=false end
    return {id=p,time=now,routeBusy=routeBusy,nativeFollow=flag(g_game.isFollowing),legacyFollow=flag(namespace.LegacyFollowActive),attackFollow=flag(namespace.AttackFollow and namespace.AttackFollow.active)}
  end)
  namespace.Movement=api;return api
end
Lancelloth=Lancelloth or {};Lancelloth.movementCoordinator=M
return M
