-- Runtime v2 opt-in bridge. No action dispatch, UI or persistent configuration.
local M={}
local function finite(v) return type(v)=="number" and v==v and v~=math.huge and v~=-math.huge end
local function call(fn,...)
  if type(fn)~="function" then return nil end
  local ok,v=pcall(fn,...);if ok then return v end
end
local eventNames={health="player:health",mana="player:mana",position="player:position"}
function M.new(core,env)
  assert(type(core)=="table" and type(env)=="table")
  local api,active,attempted,driver={},false,false,nil
  local session,generation,lastClock,scheduler=nil,0,nil,nil
  local hooks,counts={},{}
  local function report(id,err) call(env.warn,"Runtime v2 "..id..": "..tostring(err)) end
  local bus=core.newEventBus({onError=report})
  local function emit(event,payload)
    counts[event]=(counts[event] or 0)+1
    return bus.emit(event,payload)
  end
  local function snapshotSession()
    if not session then return nil end
    return {generation=generation,world=session.world,character=session.character}
  end
  local function change(nextSession,reason)
    if scheduler then scheduler.close();scheduler=nil end
    session=nextSession;generation=generation+1
    if session then scheduler=core.newScheduler({clock=env.clock,onError=report}) end
    emit("session:changed",{generation=generation,session=snapshotSession(),reason=reason})
  end
  local function sync()
    if not active then return false end
    local t=call(env.clock)
    local nextSession=call(env.session)
    if type(nextSession)~="table" or type(nextSession.character)~="string" or nextSession.character=="" or nextSession.identity==nil or not finite(t) then nextSession=nil end
    local reset=finite(t) and lastClock and t<lastClock
    lastClock=finite(t) and t or nil
    local changed=(session==nil)~=(nextSession==nil)
    if session and nextSession then
      changed=session.identity~=nextSession.identity or session.character~=nextSession.character or session.world~=nextSession.world
    end
    if changed or reset then change(nextSession,reset and "clock reset" or "session changed") end
    return active and session~=nil
  end
  local function receive(kind,payload)
    if sync() then
      payload.generation=generation
      emit(eventNames[kind],payload)
    end
  end
  local function pulse()
    if sync() and scheduler then scheduler.tick() end
  end
  function api.capabilities()
    local out={clock=type(env.clock)=="function",clockSource=env.clockSource,session=type(env.session)=="function",macro=type(env.macro)=="function"}
    for kind in pairs(eventNames) do out[kind]=type(env[kind])=="function" end
    return out
  end
  function api.start()
    if active then return true end
    if not finite(call(env.clock)) then return false,"clock unavailable (g_clock.realMillis / now)" end
    if type(env.session)~="function" then return false,"session API unavailable (g_game)" end
    if type(env.macro)~="function" then return false,"macro API unavailable" end
    if not attempted then
      attempted=true
      local ok,value=pcall(env.macro,50,pulse)
      if ok and type(value)=="table" and type(value.setOn)=="function" and type(value.setOff)=="function" then driver=value else report("macro",value) end
      if not driver then return false,"macro unavailable" end
      for kind in pairs(eventNames) do
        local key=kind
        if type(env[key])=="function" then
          local success,err=pcall(env[key],function(payload) if active then receive(key,payload) end end)
          hooks[key]=success
          if not success then report(key,err) end
        end
      end
    end
    if not driver then return false,"macro unavailable; reload required" end
    active=true
    local ok,err=pcall(driver.setOn)
    if not ok then active=false;report("start",err);return false,"macro start failed" end
    sync();return true
  end
  function api.stop()
    if not active then return true end
    active=false;lastClock=nil
    if session then change(nil,"stopped") end
    local ok,err=pcall(driver.setOff)
    if not ok then report("stop",err);return false,"macro stop failed; callbacks inert" end
    return true
  end
  function api.on(event,owner,handler,priority) return bus.on(event,owner,handler,priority) end
  function api.off(token) return bus.off(token) end
  function api.offOwner(owner) return bus.offOwner(owner) end
  function api.register(id,config)
    if not sync() or not scheduler then return false,"no active session" end
    return scheduler.register(id,config)
  end
  function api.unregister(id) return scheduler and scheduler.unregister(id) or false end
  function api.status()
    local events,registered={},{}
    for k,v in pairs(counts) do events[k]=v end
    for k,v in pairs(hooks) do registered[k]=v end
    return {active=active,generation=generation,session=snapshotSession(),events=events,hooks=registered,tasks=scheduler and scheduler.snapshot() or {}}
  end
  return api
end
function M.install(namespace)
  if namespace.Runtime then return namespace.Runtime end
  local core=assert(namespace.runtimeCore,"runtime core missing")
  local env={warn=warn,macro=macro}
  -- OTCv8 bot executor exposes now (ms), but may omit g_clock from its sandbox.
  -- Choose one source per installation: never mix different clock epochs.
  if g_clock and finite(call(g_clock.realMillis)) then
    env.clock=g_clock.realMillis;env.clockSource="g_clock.realMillis"
  else
    env.clock=function() return now end;env.clockSource="now"
  end
  if g_game and type(g_game.isOnline)=="function" and type(g_game.getLocalPlayer)=="function" then
    env.session=function()
      if not g_game.isOnline() then return nil end
      local p=g_game.getLocalPlayer();if not p then return nil end
      local world=call(g_game.getWorldName)
      return {identity=p,character=p:getName(),world=type(world)=="string" and world or nil}
    end
  end
  if type(onPlayerHealthChange)=="function" then env.health=function(fn) onPlayerHealthChange(function(percent) fn({percent=percent}) end) end end
  if type(onManaChange)=="function" then env.mana=function(fn) onManaChange(function(p,m,max,old,oldMax)
    if p==g_game.getLocalPlayer() then fn({mana=m,maxMana=max,oldMana=old,oldMaxMana=oldMax}) end
  end) end end
  if type(onPlayerPositionChange)=="function" then env.position=function(fn) onPlayerPositionChange(function(p,old)
    local function copy(v) return v and {x=v.x,y=v.y,z=v.z} or nil end
    fn({position=copy(p),previous=copy(old)})
  end) end end
  namespace.Runtime=M.new(core,env)
  return namespace.Runtime
end
Lancelloth=Lancelloth or {}
Lancelloth.runtimeBridge=M
return M
