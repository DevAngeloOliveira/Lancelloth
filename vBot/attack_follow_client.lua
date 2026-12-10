-- Native adapter; no attack(), cancelAttack(), or global walking override.
local M={}
function M.install(settings)
  if Lancelloth.AttackFollow then return Lancelloth.AttackFollow end
  dofile('/vBot/attack_follow.lua')
  local tracker=assert(Lancelloth.attackFollow).new()
  dofile('/vBot/walk_retry.lua')
  local retry=assert(Lancelloth.walkRetry).new()
  local service={faulted=false,walkStatus=retry.status}
  function service.active() return settings.attackFollowTotal==true and not service.faulted end
  local function context()
    local movement=Lancelloth.Movement
    if not service.active() or settings.followz or settings.followr or not movement or not movement.isEnabled()
      or not g_game.isOnline() or not CaveBot or not CaveBot.isOn or CaveBot.isOn()~=false
      or not TargetBot or not TargetBot.isOn or TargetBot.isOn()~=false or g_game.isFollowing()~=false then
      tracker.reset();retry.reset();return nil
    end
    local p=g_game.getLocalPlayer()
    local c=g_game.getAttackingCreature()
    if not p or not c or c==p or c:getHealthPercent()<=0 then tracker.reset();retry.reset();return nil end
    if not tracker.sync(p:getName(),p,c:getId(),now) then return nil end
    return p,c,movement
  end
  local function guarded(fn)
    return function(...)
      if Lancelloth.AttackFollow~=service or service.faulted then return end
      local ok,err=pcall(fn,...)
      if not ok then service.faulted=true;tracker.reset();warn('Attack Follow: '..tostring(err)) end
    end
  end
  local function tick()
    local p,c,movement=context();if not p then return end
    local pp,cp=p:getPosition(),c:getPosition()
    if not pp or not cp then return end
    tracker.observe(c:getId(),cp)
    if isInPz() then retry.reset();return end
    if p:isWalking() then return end
    local crossing=Lancelloth.Crossing
    if crossing and crossing.tryAttack then
      local q,toZ=tracker.crossing(pp)
      if q and g_game.getAttackingCreature()==c and crossing.tryAttack(p,c,q,toZ) then
        tracker.reserve();return
      end
    end
    if crossing and crossing.tryDoor then
      local door=tracker.door(pp)
      if door and g_game.getAttackingCreature()==c and crossing.tryDoor(p,c,door) then
        tracker.reserve();return
      end
    end
    local q,precision=tracker.destination(pp)
    if not q then return end
    if g_game.getAttackingCreature()~=c then tracker.reset();return end
    if not retry.allow(p,c:getId(),precision,pp,now) then return end
    retry.reserve();tracker.reserve()
    movement.dispatch('attack_follow_total',autoWalk,q,20,{precision=precision,ignoreNonPathable=true})
  end
  if type(onAttackingCreatureChange)=='function' then
    pcall(onAttackingCreatureChange,guarded(function() tracker.reset();retry.reset() end))
  end
  if type(onCreaturePositionChange)=='function' then
    pcall(onCreaturePositionChange,guarded(function(c,new,old)
      local p,target=context()
      if p and c==target then tracker.move(c:getId(),old,new) end
    end))
  end
  if type(onPlayerPositionChange)=='function' then
    pcall(onPlayerPositionChange,guarded(function(new,old) tracker.localMove(old,new) end))
  end
  assert(macro(100,guarded(tick)),'Attack Follow macro unavailable')
  Lancelloth.AttackFollow=service
  return service
end
Lancelloth=Lancelloth or {};Lancelloth.attackFollowClient=M
return M
