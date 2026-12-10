-- Native vBot adapters for selected NDBO capabilities. Disabled by default.
-- No external code loading, assets, profile replacement, or direct spell bypass.
local M = {}
function M.defaults()
  return {
    enabled=false,
    regen={enabled=false, big="", resurrection="", hp=99, bigMs=1000, resurrectionMs=2000},
    special={enabled=false, spell="", hp=30, range=5, cooldownMs=3000},
    speed={enabled=false, spell="", cooldownMs=1200},
    trainer={enabled=false, spell="", mana=90, cooldownMs=1200},
    pet={enabled=false, name="", item=0, absentMs=2000, cooldownMs=5000},
    summon1={enabled=false, name="", spell="", count=1, absentMs=1500, cooldownMs=3000},
    summon2={enabled=false, name="", spell="", count=1, absentMs=1500, cooldownMs=3000},
    summon3={enabled=false, name="", spell="", count=1, absentMs=1500, cooldownMs=3000},
    exp={enabled=false, item=0, minutes=60},
    follow={enabled=false, name="", attackTarget=false, distance=1, cooldownMs=500},
    travel={npc="", destination="", delayMs=1000, learn=false},
    stairs={enabled=false, ids="1666,6207,1948,435,7771,5542,8657,6264,1646,1648,1678,5291,1680,6905,6262,1664,13296,1067,13861,11931,1949,6896,6205,13926,1947,12097,615,8367", hotkey="Space", range=5, useItem=false, followFloors=false},
    dodge={enabled=false, effect=2132, cooldownMs=1000},
    party={enabled=false, leader="", members="", share=false, cooldownMs=2000},
    sense={enabled=false, name="", spell="sense", cooldownMs=1500, hud=false, auto=false},
    crossing={enabled=false, ids="1948,595,1067,1080,386", doorIds="", item=1111, spell="skip", up="jump up", down="jump down"}, schedulerMs=150
  }
end
local function clean(s) return s:match("^%s*(.-)%s*$") end
local function integer(n, min, max)
  return type(n)=="number" and n>=min and n<=max and n%1==0
end
local bounds={hp={1,100},mana={1,100},range={1,12},distance={1,5},
  cooldownMs={150,3600000},bigMs={150,3600000},resurrectionMs={150,3600000},
  absentMs={500,60000},delayMs={500,10000},count={1,10},item={0,65535},minutes={1,1440},effect={1,65535},schedulerMs={150,1000}}
local function check(input, shape)
  if type(input)~="table" then return nil,"objeto esperado" end
  local out={}
  for k in pairs(input) do if shape[k]==nil then return nil,"campo desconhecido: "..tostring(k) end end
  for k, default in pairs(shape) do
    local v=input[k]
    if v==nil then v=default end
    if type(default)=="table" then
      local err
      out[k],err=check(v,default)
      if not out[k] then return nil,k..": "..err end
    elseif type(v)~=type(default) then return nil,"tipo invalido: "..k
    elseif type(v)=="number" then
      local b=bounds[k]
      if not b or not integer(v,b[1],b[2]) then return nil,"numero invalido: "..k end
      out[k]=v
    elseif type(v)=="string" then
      if #v>((k=="ids" or k=="members" or k=="doorIds") and 1000 or 160) or v:find("%c") then return nil,"texto invalido: "..k end
      out[k]=clean(v)
    else out[k]=v end
  end
  return out
end
function M.validate(input)
  local c,err=check(input,M.defaults())
  if not c then return nil,err end
  for _,key in ipairs({"special","speed","trainer","summon1","summon2","summon3"}) do
    local r=c[key]
    if r.enabled and r.spell=="" then return nil,key..": informe a magia" end
    if r.enabled and r.name~=nil and r.name=="" then return nil,key..": informe o nome" end
  end
  if c.regen.enabled and c.regen.big=="" and c.regen.resurrection=="" then return nil,"regen: informe uma magia" end
  if c.regen.enabled and c.regen.big~="" and c.regen.big:lower()==c.regen.resurrection:lower() then return nil,"regen: magias devem ser distintas" end
  if c.pet.enabled and (c.pet.name=="" or c.pet.item<100) then return nil,"pet: nome e ID obrigatorios" end
  if c.exp.enabled and c.exp.item<100 then return nil,"exp: ID obrigatorio" end
  if c.follow.enabled and not c.follow.attackTarget and c.follow.name=="" then return nil,"follow: informe o nome ou attackTarget" end
  if c.party.enabled and c.party.leader=="" then return nil,"party: informe lider" end
  if c.sense.enabled and c.sense.spell=="" then return nil,"sense: informe magia" end
  if c.crossing.enabled and c.crossing.ids=="" then return nil,"travessia: informe IDs" end
  return c
end
function M.regenSpell(r,step)
  if r.big=="" then return r.resurrection,r.resurrectionMs end
  if r.resurrection=="" or step<3 then return r.big,r.bigMs end
  return r.resurrection,r.resurrectionMs
end
function M.advanceRegen(r,step)
  if r.big=="" or r.resurrection=="" then return 1 end
  return step%3+1
end
function M.install()
  if type(storage)~="table" then return false end
  local key="lancellothNdboExtensionsV1"
  local raw=storage[key]
  if raw==nil then raw={} end
  local cfg,err=M.validate(raw)
  dofile("/vBot/ndbo_navigation.lua")
  local nav=Lancelloth.ndboNavigation
  if not nav then return false end
  local uiModule
  local okUI,errUI=pcall(dofile,"/vBot/ndbo_ui.lua")
  if okUI then uiModule=Lancelloth.ndboUI else warn("NDBO UI: "..tostring(errUI)) end
  local hud
  if uiModule then local ok,v=pcall(uiModule.createHud);if ok then hud=v end end
  if not cfg then warn("Lancelloth NDBO: configuracao invalida; original preservado: "..err);cfg=M.defaults() end
  local scope,clock,readyAt=nil,nil,0
  local due,missing={},{}
  local pending,travel=nil,nil
  local transition,trackedId,sensePending,senseResult=nil,nil,nil,nil
  local lastTick=0
  local stairsSet,partySet=nav.ids(cfg.stairs.ids),nav.names(cfg.party.members)
  local crossingSet=nav.ids(cfg.crossing.ids)
  local doorSet=nav.ids(cfg.crossing.doorIds)
  local faulted=false
  local step=1
  local function reset()
    if hud then pcall(hud,nil) end
    due,missing={},{}
    pending,travel=nil,nil
    transition,trackedId,sensePending,senseResult=nil,nil,nil,nil
    lastTick=0
    step=1
  end
  local function sync()
    local s
    if player and g_game.isOnline() then
      local world=""
      if type(g_game.getWorldName)=="function" then
        local ok,value=pcall(g_game.getWorldName)
        if ok and type(value)=="string" then world=value end
      end
      s=world..":"..player:getName()
    end
    if s~=scope or (clock and now<clock) then
      reset();faulted=false;scope=s;readyAt=now+5000
    end
    clock=now
    return s~=nil and now>=readyAt
  end
  local function available(k) return now >= (due[k] or 0) end
  local function wait(k,ms) due[k]=now+ms end
  local function recoveryPending()
    local r=Lancelloth.Recovery
    return not r or not r.hasEligibleSpell or r.hasEligibleSpell()==true
  end
  local function cast(spell,source)
    local registry=Lancelloth.Spells
    return registry and registry.tryCast and registry.tryCast(spell,source)==true
  end
  local function item(id,onSelf)
    if not findItem(id) then return false end
    local gate=Lancelloth.InventoryGate
    if not gate or not gate.dispatch then return false end
    if onSelf then return gate.dispatch("ndbo","exp",1000,useWith,id,player)==true end
    return gate.dispatch("ndbo","pet",1000,use,id)==true
  end
  local function movementFree()
    return CaveBot and CaveBot.isOn and not CaveBot.isOn()
      and TargetBot and TargetBot.isOn and not TargetBot.isOn()
  end
  local function movementDispatch(owner,fn,...)
    local movement=Lancelloth.Movement
    if movement and movement.isEnabled() then
      local ok,result=movement.dispatch(owner,fn,...)
      if not ok then return false end
      return result
    end
    return fn(...)
  end
  local function nearNpc()
    local npc=getCreatureByName(cfg.travel.npc)
    if not npc or not npc:isNpc() then return nil end
    local p,n=player:getPosition(),npc:getPosition()
    if p.z~=n.z or getDistanceBetween(p,n)>2 then return nil end
    return npc
  end
  local function allowedStair(p)
    local tile=p and g_map.getTile(p)
    if not tile then return nil end
    for _,it in ipairs(tile:getItems()) do if stairsSet[it:getId()] then return it end end
  end
  local function crossingItem(p)
    if not cfg.crossing.enabled then return nil end
    local tile=p and g_map.getTile(p)
    if not tile then return nil end
    for _,it in ipairs(tile:getItems()) do if crossingSet[it:getId()] then return it end end
  end
  local function legacyStairStep(p)
    local it=allowedStair(p) or crossingItem(p)
    local d=nav.distance(player:getPosition(),p)
    if not d then return false end
    local r=cfg.crossing
    if transition and r.enabled then
      local special=crossingItem(p)
      if special and d<=1 then
        local id=special:getId()
        if id==1948 then return movementDispatch("ndbo_stairs",use,special)~=false end
        if id==386 and d==0 and r.spell~="" then return movementDispatch("ndbo_stairs",cast,r.spell,"ndbo_crossing") end
        if id~=386 and r.item>=100 and findItem(r.item) then
          local gate=Lancelloth.InventoryGate
          if gate and gate.dispatch then return movementDispatch("ndbo_stairs",gate.dispatch,"ndbo","crossing",1000,useWith,r.item,special)==true end
        end
      elseif not it and d==0 and transition.toZ then
        local spell=transition.toZ<p.z and r.up or r.down
        if spell~="" then return movementDispatch("ndbo_stairs",cast,spell,"ndbo_crossing") end
      end
    end
    if not it then
      if transition and r.enabled and d>0 then return movementDispatch("ndbo_stairs",autoWalk,p,12,{precision=0,ignoreNonPathable=false})==true end
      return false
    end
    if d<=1 and cfg.stairs.useItem then return movementDispatch("ndbo_stairs",use,it)~=false end
    if d==0 then return false end
    return movementDispatch("ndbo_stairs",autoWalk,p,12,{precision=0,ignoreNonPathable=true})==true
  end
  local crossingPolicy
  local policyOk,policyError=pcall(function()
    dofile("/vBot/crossing_policy.lua")
    crossingPolicy=assert(Lancelloth.crossingPolicy)
  end)
  if not policyOk then warn("Crossing policy fallback: "..tostring(policyError)) end
  local obstacles
  local obstacleOk,obstacleError=pcall(function()
    dofile("/vBot/navigation_obstacles.lua")
    obstacles=assert(Lancelloth.navigationObstacles)
  end)
  if not obstacleOk then warn("Navigation obstacles: "..tostring(obstacleError)) end
  local function resolveCrossing(p,toZ)
    if not obstacles or not toZ or toZ==p.z or not cfg.crossing.enabled then return p end
    local q,reason=obstacles.adjacent(p,function(candidate)
      return allowedStair(candidate)~=nil or crossingItem(candidate)~=nil
    end)
    if reason=="ambiguous" then return nil,reason end
    return q or p
  end
  local function planCrossing(p,toZ)
    local tile=p and g_map.getTile(p)
    if not tile then return nil end
    local stair,special
    for _,it in ipairs(tile:getItems() or {}) do
      local id=it:getId()
      if not stair and stairsSet[id] then stair=it end
      if not special and cfg.crossing.enabled and crossingSet[id] then special=it end
    end
    local r=cfg.crossing
    local action,arg=crossingPolicy.plan({
      player=player:getPosition(),dest=p,loaded=true,stair=stair and stair:getId(),
      special=special and special:getId(),toZ=toZ,crossing=r,useItem=cfg.stairs.useItem,
      hasItem=toZ~=nil and special~=nil and r.item>=100 and findItem(r.item)~=nil
    })
    return action,arg,stair,special
  end
  local function executeCrossing(owner,p,action,arg,stair,special)
    if action=="use_special" then return movementDispatch(owner,use,special)~=false end
    if action=="use_stair" then return movementDispatch(owner,use,stair)~=false end
    if action=="skip" or action=="jump" then return movementDispatch(owner,cast,arg,"ndbo_crossing") end
    if action=="use_with" then
      local gate=Lancelloth.InventoryGate
      if gate and gate.dispatch then return movementDispatch(owner,gate.dispatch,"ndbo","crossing",1000,useWith,arg,special)==true end
      return false
    end
    if action=="walk_strict" or action=="walk_stair" then
      return movementDispatch(owner,autoWalk,p,12,{precision=0,ignoreNonPathable=action=="walk_stair"})==true
    end
    return false
  end
  local function stairStep(p)
    if not crossingPolicy then return legacyStairStep(p) end
    local toZ=transition and transition.toZ
    local dest=resolveCrossing(p,toZ)
    if not dest then return false end
    local action,arg,stair,special=planCrossing(dest,toZ)
    return executeCrossing("ndbo_stairs",dest,action,arg,stair,special)
  end
  local crossingService={}
  function crossingService.tryAttack(p,target,dest,toZ)
    if not crossingPolicy or faulted or not cfg.enabled or not cfg.stairs.enabled or not cfg.stairs.followFloors or not cfg.crossing.enabled then return false end
    local service=Lancelloth.AttackFollow
    local movement=Lancelloth.Movement
    if not service or not service.active() or not movement or not movement.isEnabled() or not sync() or not movementFree() then return false end
    if player~=p or g_game.getAttackingCreature()~=target or isInPz() then return false end
    local pp,tp=p:getPosition(),target:getPosition()
    local d=nav.distance(pp,dest)
    if not tp or tp.z~=toZ or not d or d>cfg.stairs.range then return false end
    local resolved=resolveCrossing(dest,toZ)
    if not resolved then return true end -- ambiguous; do not fall through to a guessed path
    local range=nav.distance(pp,resolved)
    if not range or range>cfg.stairs.range then return false end
    dest=resolved
    local action,arg,stair,special=planCrossing(dest,toZ)
    if not action then return false end
    if available("attack_crossing") then
      wait("attack_crossing",500)
      executeCrossing("attack_follow_total",dest,action,arg,stair,special)
    end
    return true -- handled, not a confirmed transition
  end
  function crossingService.tryDoor(p,target,dest)
    if not obstacles or faulted or not cfg.enabled or not cfg.crossing.enabled or cfg.crossing.doorIds=="" then return false end
    local service,movement=Lancelloth.AttackFollow,Lancelloth.Movement
    if not service or not service.active() or not movement or not movement.isEnabled() or not sync() or not movementFree() then return false end
    if player~=p or g_game.getAttackingCreature()~=target or isInPz() then return false end
    local pp,tp=p:getPosition(),target:getPosition()
    local d=nav.distance(pp,dest)
    if not d or d>cfg.stairs.range or not tp or tp.z~=pp.z then return false end
    local tile=g_map.getTile(dest)
    if not tile then return false end
    local door
    for _,it in ipairs(tile:getItems() or {}) do
      if doorSet[it:getId()] then
        if door then return false end
        door=it
      end
    end
    local action=obstacles.doorAction(pp,dest,tile:isPathable(),tile:isWalkable(true),door~=nil)
    if not action then return false end
    if not available("attack_door") then return true end
    wait("attack_door",500)
    -- Prefer a valid ordinary path; never open a door just because it was observed.
    local path=findPath(pp,tp,20,{precision=1,ignoreNonPathable=false,ignoreCreatures=false})
    if path and #path>0 then
      movementDispatch("attack_follow_total",autoWalk,path)
    elseif action=="use" then
      movementDispatch("attack_follow_total",use,door)
    else
      movementDispatch("attack_follow_total",autoWalk,dest,12,{precision=1,ignoreNonPathable=false})
    end
    return true
  end
  local function dodgeStep()
    local r=cfg.dodge
    if not r.enabled or not movementFree() or not available("dodge") then return false end
    local p=player:getPosition()
    if not nav.hasEffect(g_map.getTile(p),r.effect) then return false end
    wait("dodge",r.cooldownMs)
    for _,delta in ipairs({{0,-1},{1,0},{0,1},{-1,0},{1,-1},{1,1},{-1,1},{-1,-1}}) do
      local q={x=p.x+delta[1],y=p.y+delta[2],z=p.z}
      local tile=g_map.getTile(q)
      if tile and tile:isWalkable(false) and tile:isPathable() and not nav.hasEffect(tile,r.effect) and not allowedStair(q) then
        local path=findPath(p,q,1,{precision=0})
        if path and #path==1 and movementDispatch("ndbo_dodge",autoWalk,path) then return true end
      end
    end
    return true
  end
  local function stairsTick()
    local r=cfg.stairs
    if not r.enabled or not movementFree() then transition=nil;return false end
    if transition then
      if not r.followFloors or now>transition.expires or player:getPosition().z~=transition.pos.z then transition=nil
      elseif available("stairs") then wait("stairs",500);stairStep(transition.pos);return true
      else return true end
    end
    local kb=modules and modules.corelib and modules.corelib.g_keyboard
    if r.hotkey=="" or not kb or not kb.isKeyPressed(r.hotkey) then return false end
    if not available("stairs") then return true end
    wait("stairs",500)
    local p=player:getPosition()
    local best,dist
    for _,tile in ipairs(g_map.getTiles(p.z)) do
      local q=tile:getPosition();local d=nav.distance(p,q)
      if d and d>0 and d<=r.range and (not dist or d<dist) and allowedStair(q) then
        if d<=1 or findPath(p,q,12,{precision=0,ignoreNonPathable=true}) then best,dist=q,d end
      end
    end
    if best then stairStep(best) end
    return true
  end
  local function sharedSpectators()
    local cache=Lancelloth.Creatures
    return (cache and cache.get()) or getSpectators()
  end
  local function partyTick()
    local r=cfg.party
    if not r.enabled or not available("party") then return end
    wait("party",r.cooldownMs)
    local lider = player:getName():lower() == r.leader:lower()
    for _,spec in pairs(sharedSpectators()) do
      if spec:isPlayer() and spec ~= player then
        if lider then
          if spec:getShield()==0 and partySet[spec:getName():lower()] then g_game.partyInvite(spec:getId());return end
        else
          if spec:getShield()==1 and spec:getName():lower()==r.leader:lower() then g_game.partyJoin(spec:getId());return end
        end
      end
    end
    if lider and r.share and type(player.isPartySharedExperienceActive)=="function" and not player:isPartySharedExperienceActive() then g_game.partyShareExperience(true) end
  end
  local function travelTick()
    if Lancelloth.TravelSystemV2 then travel=nil;return false end
    if not travel then return false end
    if not movementFree() or not nearNpc() then travel=nil;return true end
    if now<travel.at then return true end
    local texts={"hi",travel.destination,"yes"}
    local ok,result=pcall(NPC.say,texts[travel.step])
    if not ok or result==false then travel=nil;warn("Lancelloth NDBO: falha no dialogo");return true end
    travel.step=travel.step+1
    travel.at=now+cfg.travel.delayMs
    if travel.step>3 then travel=nil end
    return true
  end
  local function countNamed(name)
    local count=0
    local wanted=name:lower()
    local pos=player:getPosition()
    for _,c in ipairs(sharedSpectators()) do
      if c~=player and c:getName():lower()==wanted and c:getPosition().z==pos.z then count=count+1 end
    end
    return count
  end
  local function absent(k,r,amount)
    if countNamed(r.name)>=amount then missing[k]=nil;return false end
    missing[k]=missing[k] or now
    return now-missing[k]>=r.absentMs
  end
  local function senseCast(target)
    local r=cfg.sense
    if not r.enabled or not available("sense") or recoveryPending() then return false end
    local name=r.name~="" and r.name or (target and target:isPlayer() and target:getName())
    if not name or name:find('[%c"]') then return false end
    wait("sense",r.cooldownMs)
    local spells=Lancelloth.Spells
    if spells and spells.tryCast(r.spell,"ndbo_sense",name) then sensePending={name=name,expires=now+2000};return true end
    return false
  end
  local function tick()
    if not sync() or not cfg.enabled or faulted then return end
    if senseResult and now>senseResult.expires then senseResult=nil;if hud then hud(nil) end end
    if now<lastTick+cfg.schedulerMs then return end
    lastTick=now
    if travelTick() then return end
    local recovery=Lancelloth.Recovery
    local r=cfg.regen
    if pending and now>pending.expires then pending=nil end
    if r.enabled and recovery and not (recovery.regenOwned and recovery.regenOwned())
        and recovery.isEnabled and not recovery.isEnabled("healbot")
        and not recoveryPending() and not pending and hppercent()<=r.hp and available("regen") then
      local spell,ms=M.regenSpell(r,step)
      wait("regen",300)
      if cast(spell,"ndbo_regen") then pending={spell=spell:lower(),ms=ms,expires=now+2000} end
      return
    end
    if recoveryPending() then return end
    partyTick()
    if isInPz() then return end
    local t=g_game.getAttackingCreature()
    if sensePending and now>sensePending.expires then sensePending=nil end
    local tracked
    local attackFollow=Lancelloth.AttackFollow
    local attackOwns=attackFollow and attackFollow.active()
    if attackOwns then transition=nil;trackedId=nil end
    if cfg.follow.enabled and not attackOwns then
      if cfg.follow.attackTarget then tracked=t elseif cfg.follow.name~="" then tracked=getCreatureByName(cfg.follow.name) end
    end
    if tracked then trackedId=tracked:getId() elseif not transition then trackedId=nil end
    if dodgeStep() or stairsTick() then return end
    r=cfg.special
    local special=Lancelloth.ComboSpecial
    if r.enabled and not (special and special.owns and special.owns()) and t and available("special") then
      local p,q=player:getPosition(),t:getPosition()
      if p.z==q.z and getDistanceBetween(p,q)<=r.range and t:getHealthPercent()<=r.hp then
        wait("special",r.cooldownMs);cast(r.spell,"ndbo_special");return
      end
    end
    r=cfg.speed
    if r.enabled and available("speed") and (isParalyzed() or not hasHaste()) then
      wait("speed",r.cooldownMs);cast(r.spell,"ndbo_speed");return
    end
    if not Lancelloth.PetManager then
    for _,k in ipairs({"summon1","summon2","summon3"}) do
      r=cfg[k]
      if r.enabled and available(k) and absent(k,r,r.count) then
        wait(k,r.cooldownMs);cast(r.spell,"ndbo_"..k);return
      end
    end
    r=cfg.pet
    if r.enabled and available("pet") and absent("pet",r,1) then
      wait("pet",r.cooldownMs);item(r.item,false);return
    end
    end -- owned by Pet Manager when installed
    r=cfg.exp
    if r.enabled and available("exp") then
      wait("exp",5000)
      if item(r.item,true) then wait("exp",r.minutes*60000) end
      return
    end
    r=cfg.trainer
    if r.enabled and not t and available("trainer") and manapercent()>=r.mana then
      wait("trainer",r.cooldownMs);cast(r.spell,"ndbo_trainer");return
    end
    if cfg.sense.auto and cfg.sense.enabled and not sensePending and senseCast(t) then return end
    r=cfg.follow
    if r.enabled and not attackOwns and movementFree() and available("follow") then
      local target=r.attackTarget and t or (r.name~="" and getCreatureByName(r.name) or nil)
      if target and target~=player then
        local p,q=player:getPosition(),target:getPosition()
        if p.z==q.z and getDistanceBetween(p,q)>r.distance then
          wait("follow",r.cooldownMs)
          movementDispatch("ndbo_follow",autoWalk,q,15,{precision=r.distance,ignoreNonPathable=false})
        end
      end
    end
  end
  onCreaturePositionChange(function(creature,newPos,oldPos)
    local attackFollow=Lancelloth.AttackFollow
    if attackFollow and attackFollow.active() then return end
    if not cfg.enabled or faulted or not cfg.follow.enabled or not cfg.stairs.enabled or not cfg.stairs.followFloors or not trackedId then return end
    if not sync() or not trackedId or creature:getId()~=trackedId or not newPos or not oldPos or newPos.z==oldPos.z then return end
    if oldPos.z==player:getPosition().z and (allowedStair(oldPos) or crossingItem(oldPos) or (cfg.crossing.enabled and math.abs(newPos.z-oldPos.z)==1)) then transition={pos={x=oldPos.x,y=oldPos.y,z=oldPos.z},toZ=newPos.z,expires=now+5000} end
  end)
  local learnedKey="lancellothNdboTravelCatalogV1"
  local function npcCatalog(create)
    local root=storage[learnedKey]
    if root==nil and create then root={};storage[learnedKey]=root end
    if type(root)~="table" then return nil end
    local world=g_game.getWorldName and g_game.getWorldName()
    if type(world)~="string" or world=="" then return nil end
    local k=#world..":"..world..":"..cfg.travel.npc:lower()
    if root[k]==nil and create then root[k]={} end
    if type(root[k])=="table" then return root[k] end
  end
  onTalk(function(name,level,mode,text)
    if not Lancelloth.TravelSystemV2 and cfg.enabled and not faulted and cfg.travel.learn and type(name)=="string" and name:lower()==cfg.travel.npc:lower() and sync() and nearNpc() then
      local cities=nav.destinations(text)
      if #cities>0 then
        local catalog=npcCatalog(true)
        if catalog then
          local seen={}
          for _,city in ipairs(catalog) do if type(city)=="string" then seen[city:lower()]=true end end
          for _,city in ipairs(cities) do if #catalog<80 and not seen[city:lower()] then catalog[#catalog+1]=city;seen[city:lower()]=true end end
        end
      end
    end
    if not cfg.enabled or faulted or not pending or not sync() or not pending or name~=player:getName() or type(text)~="string" then return end
    if now<=pending.expires and clean(text):lower()==pending.spell then
      wait("regen",pending.ms);step=M.advanceRegen(cfg.regen,step);pending=nil
    end
  end)
  onTextMessage(function(mode,text)
    if not cfg.enabled or faulted or not sensePending or not sync() or not sensePending or mode~=20 or now>sensePending.expires or type(text)~="string" then return end
    if text:lower():sub(1,#sensePending.name+1)~=sensePending.name:lower().." " then return end
    local direction=text:lower():match("to the ([a-z%-]+)")
    local distance=nav.senseDistance(text,"")
    local sqm=tonumber(text:match("(%d+)%s*[sS][qQ][mM]")) or tonumber(text:match("(%d+)%s+[fF]ields?"))
    if distance=="FORA DA TELA" and not sqm then return end
    senseResult={name=sensePending.name,direction=direction,distance=distance,sqm=sqm,expires=now+5000};sensePending=nil
    if hud and cfg.sense.hud then hud(senseResult) end
  end)
  macro(150,function()
    local ok,failure=pcall(tick)
    if not ok and not faulted then faulted=true;reset();warn("Lancelloth NDBO: desativado nesta sessao: "..tostring(failure)) end
  end)
  local function commitConfig(nextCfg)
    cfg=nextCfg;storage[key]=nextCfg;reset();faulted=false;readyAt=now+5000
    stairsSet,partySet=nav.ids(cfg.stairs.ids),nav.names(cfg.party.members)
    crossingSet=nav.ids(cfg.crossing.ids)
    doorSet=nav.ids(cfg.crossing.doorIds)
  end
  setDefaultTab("Tools")
  if uiModule then
    local ok,open=pcall(uiModule.create,function() return M.validate(cfg) end,M.validate,commitConfig,{exclude=function(i)
      local R=Lancelloth.Recovery
      local special=Lancelloth.ComboSpecial
      return (i==2 and R and R.regenOwned and R.regenOwned()) or (i==3 and special and special.owns and special.owns()) or (i==16 and Lancelloth.TravelSystemV2==true) or (i>=6 and i<=9 and Lancelloth.PetManager~=nil)
    end})
    if ok and type(open)=="function" then UI.Button("NDBO | Painel",open) else warn("NDBO: painel indisponivel; use JSON") end
  end
  UI.Button("NDBO | Configurar JSON",function()
    UI.MultilineEditorWindow(json.encode(cfg,2),{title="Lancelloth | NDBO",description="enabled global + por recurso. Regen Duplo: HP > Curas; Especiais: Combo, quando integrados."},function(text)
      local ok,value=pcall(json.decode,text)
      if not ok then warn("Lancelloth NDBO: JSON invalido; original preservado");return end
      local nextCfg,why=M.validate(value)
      if not nextCfg then warn("Lancelloth NDBO: "..why);return end
      commitConfig(nextCfg)
    end)
  end)
  if not Lancelloth.TravelSystemV2 then
  UI.Button("NDBO | Viajar",function()
    if not sync() or not cfg.enabled or faulted or cfg.travel.npc=="" or cfg.travel.destination=="" or not movementFree() or not nearNpc() then
      warn("Lancelloth NDBO: configure NPC/destino, aproxime-se e desligue Cave/Target");return
    end
    travel={destination=cfg.travel.destination,step=1,at=now}
  end)
  UI.Button("NDBO | Destinos",function()
    if not sync() then return end
    local names={}
    for _,city in ipairs(npcCatalog(false) or {}) do if type(city)=="string" then names[#names+1]=city end end
    UI.MultilineEditorWindow(cfg.travel.destination,{title="Lancelloth | Destino",description="Aprendidos: "..table.concat(names,", ")},function(text)
      local proposal=M.validate({travel={destination=text}})
      if not proposal or proposal.travel.destination=="" then return end
      local copy=M.validate(cfg);copy.travel.destination=proposal.travel.destination
      cfg=copy;storage[key]=copy;travel=nil
    end)
  end)
  end -- legacy travel controls only when Travel V2 is unavailable
  UI.Button("NDBO | Sense",function()
    if not sync() or not cfg.enabled or faulted then return end
    senseCast(g_game.getAttackingCreature())
  end)
  UI.Button("NDBO | Resultado Sense",function()
    if not sync() or not senseResult or now>senseResult.expires then warn("Sense: sem resposta recente");return end
    local r=senseResult;warn(r.name.." | "..(r.distance or "?").." | "..(r.direction or "?").." | SQM: "..tostring(r.sqm or "?"))
  end)
  UI.Button("NDBO | Filtro Battle",function()
    local battle=modules and modules.game_battle
    local buttons=battle and battle.filterPanel and battle.filterPanel.buttons
    if not buttons then warn("Battle: filtros nativos indisponiveis");return end
    local keys={"hidePlayers","hideNPCs","hideMonsters","hideSkulls","hideParty"}
    local flags={}
    for _,k in ipairs(keys) do if not buttons[k] then return end;flags[k]=buttons[k]:isChecked() end
    UI.MultilineEditorWindow(json.encode(flags,2),{title="Lancelloth | Battle",description="Filtros nativos. true = ocultar."},function(text)
      local ok,v=pcall(json.decode,text)
      if not ok or type(v)~="table" then return end
      for _,k in ipairs(keys) do if type(v[k])~="boolean" then return end end
      for _,k in ipairs(keys) do buttons[k]:setChecked(v[k]) end
    end)
  end)
  if crossingPolicy then Lancelloth.Crossing=crossingService end
  return true
end
Lancelloth=Lancelloth or {}
Lancelloth.ndboExtensions=M
return M
