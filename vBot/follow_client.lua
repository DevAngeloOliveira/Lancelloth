-- One active named-Follow controller, preserving the two existing switches.
local M={}
function M.install(settings,getName,dispatch)
  if Lancelloth.NamedFollow then return Lancelloth.NamedFollow end
  dofile('/vBot/follow_tracker.lua')
  local tracker=assert(Lancelloth.followTracker).new()
  dofile('/vBot/walk_retry.lua')
  local retry=assert(Lancelloth.walkRetry).new()
  local service={walkStatus=retry.status}
  local lastCreatureId
  local nativeDue,walkDue,lastTime=0,0,nil
  local lastPlayer,lastName,lastMode
  local function context()
    local p=g_game.isOnline() and g_game.getLocalPlayer()
    local mode=settings.followr and 'walk' or (settings.followz and 'native' or nil)
    local name=getName()
    if not p or not mode or type(name)~='string' or name:match('^%s*$') then
      tracker.sync(nil,nil,nil,nil,now);retry.reset();lastCreatureId=nil;lastPlayer,lastName,lastMode=nil,nil,nil;return nil
    end
    name=name:match('^%s*(.-)%s*$'):lower()
    if p~=lastPlayer or name~=lastName or mode~=lastMode or (lastTime and now<lastTime) then nativeDue,walkDue=0,0;retry.reset();lastCreatureId=nil end
    lastPlayer,lastName,lastMode,lastTime=p,name,mode,now
    if not tracker.sync(p:getName(),p,name,mode,now) then return nil end
    return p,name,mode
  end
  local function tick()
    local p,wanted,mode=context();if not p then return end
    local pp=p:getPosition();if not pp then return end
    local cache=Lancelloth.Creatures
    local list=(cache and cache.get()) or getSpectators()
    if type(list)~='table' then return end
    local target
    for _,c in ipairs(list) do
      if c~=p and c:getName():lower()==wanted then
        local q=c:getPosition()
        if q and q.z==pp.z then
          local cid=c:getId()
          if lastCreatureId~=cid then retry.reset();lastCreatureId=cid end
          target=c;tracker.observe(cid,c:getName(),q,now);break
        end
      end
    end
    if g_game.isFollowing() then retry.reset();return end
    if settings.followz and target and now>=nativeDue and getDistanceBetween(pp,target:getPosition())<=8 then
      retry.reset();nativeDue=now+200
      dispatch('legacy_follow',g_game.follow,target)
      return
    end
    if mode~='walk' or now<walkDue or p:isWalking() then return end
    local q,precision=tracker.destination(pp)
    if q and retry.allow(p,lastCreatureId or wanted,precision,pp,now) then
      retry.reserve();walkDue=now+100
      dispatch('legacy_follow_attack',autoWalk,q,20,{ignoreNonPathable=true,precision=precision})
    end
  end
  local function guarded(fn)
    return function(...)
      if Lancelloth.NamedFollow~=service or service.faulted then return end
      local ok,err=pcall(fn,...)
      if not ok then service.faulted=true;warn('Follow: '..tostring(err)..'; recarregue a custom') end
    end
  end
  if type(onCreaturePositionChange)=='function' then
    pcall(onCreaturePositionChange,guarded(function(c,new,old)
      local p=context();if not p or c==p then return end
      tracker.move(c:getId(),c:getName(),old,new,now)
    end))
  end
  if type(onPlayerPositionChange)=='function' then
    pcall(onPlayerPositionChange,guarded(function(new,old)
      if context() then tracker.localMove(old,new) end
    end))
  end
  assert(macro(100,guarded(tick)),'Follow macro unavailable')
  Lancelloth.NamedFollow=service
  return service
end
Lancelloth=Lancelloth or {};Lancelloth.followClient=M
return M
