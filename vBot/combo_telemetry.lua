-- Adapter for OTCv8 callbacks. Never casts, probes, changes gates or reorders Combo.
local M={}
function M.install(namespace,engine)
  local learner=engine.new(storage)
  local api,capabilities={},{}
  local percentage=engine.manaUnit=="percent"
  local received={}
  local function shield()
    if type(hasManaShield)~="function" then return nil end
    local ok,v=pcall(hasManaShield)
    if ok and type(v)=="boolean" then return v end
  end
  local function readMana()
    if percentage then
      if type(manapercent)~="function" then return nil end
      local v=manapercent()
      if type(v)=="number" and v>=0 and v<=100 then return v end
      return nil
    end
    return mana()
  end
  local function normalize(value,max)
    if type(value)~="number" or type(max)~="number" or max<=0 or value<0 or value>max then return nil end
    return value/max*100
  end
  local function identity()
    if not player or (g_game.isOnline and not g_game.isOnline()) then return nil end
    local name=player:getName()
    if type(name)~="string" or name=="" then return nil end
    local world
    if type(g_game.getWorldName)=="function" then
      local ok,value=pcall(g_game.getWorldName)
      if ok and type(value)=="string" and value:match("%S") then world=value end
    end
    return #(world or "")..":"..(world or "")..name,world,name
  end
  local capture
  local function captureEvent(kind,...)
    if not capture then return end
    if identity()~=capture.identity then capture=nil;return end
    if now>capture.deadline or now<capture.started or #capture.lines>=12 then return end
    local parts={}
    for i=1,select('#',...) do
      local v=select(i,...)
      if type(v)=="string" and v~="" then parts[#parts+1]=v:sub(1,600) end
    end
    if #parts>0 then capture.lines[#capture.lines+1]=kind..": "..table.concat(parts," | "):sub(1,600) end
  end
  local function sync()
    local id,world,name=identity()
    return learner.sync(id,now,world,name)
  end
  local lastError
  local function observe(fn,...)
    local ok,err=pcall(fn,...)
    if not ok then learner.stop();lastError=tostring(err) end
  end
  local function register(name,callback,fn)
    if type(callback)~="function" then capabilities[name]=false;return end
    local ok=pcall(callback,function(...)
      if namespace.ComboAnalyzer~=api then return end
      received[name]=(received[name] or 0)+1
      observe(fn,...)
    end)
    capabilities[name]=ok
  end
  register("echo",onTalk,function(name,level,mode,text)
    local own=player and type(name)=="string" and name:lower()==player:getName():lower()
    if own then captureEvent("eco proprio",text) end
    if sync() and own then learner.echo(text,now) end
  end)
  register("mana",onManaChange,function(who,value,max,old,oldMax)
    if sync() and who==player then
      if max~=oldMax then learner.item(now)
      elseif percentage then learner.mana(normalize(value,max),normalize(old,oldMax),now)
      else learner.mana(value,old,now) end
    end
  end)
  register("cooldown",onSpellCooldown,function(id,duration)
    if sync() then learner.cooldown(id,duration,false,now) end
  end)
  register("group",onGroupSpellCooldown,function(id,duration)
    if sync() then learner.cooldown(id,duration,true,now) end
  end)
  register("use",onUse,function() if sync() then learner.item(now) end end)
  register("useWith",onUseWith,function() if sync() then learner.item(now) end end)
  if percentage and learner.context then
    register("health",onPlayerHealthChange,function() if sync() then learner.context('health',now) end end)
    register("states",onStatesChange,function() if sync() then learner.context('states',now) end end)
    register("target",onAttackingCreatureChange,function() if sync() then learner.context('target',now) end end)
    register("text",onTextMessage,function(_,message) captureEvent("mensagem",message) end)
    register("modal",onModalDialog,function(_,title,message) captureEvent("modal",title,message) end)
  end
  function api.start(mode)
    if not capabilities.echo and not capabilities.cooldown and not capabilities.group and not capabilities.mana then
      return false,"no observable spell callbacks"
    end
    if mode=='calibration' and (not percentage or not capabilities.echo or not capabilities.mana or not capabilities.health or shield()~=false) then
      return false,'Calibracao requer eco, mana, HP e mana shield detectado como inativo.'
    end
    local id,world,name=identity()
    lastError=nil
    return learner.start(id,now,world,name,mode)
  end
  function api.stop() return learner.stop() end
  function api.captureStart()
    local id=identity()
    if not id then return false,"offline" end
    if not capabilities.text and not capabilities.modal and not capabilities.echo then return false,"callbacks ausentes" end
    capture={identity=id,started=now,deadline=now+10000,lines={}}
    return true
  end
  function api.captureRead()
    if not capture or identity()~=capture.identity or now<capture.started then capture=nil;return nil,"Sem captura nesta sessao." end
    local lines={}
    for i,v in ipairs(capture.lines) do lines[i]=v end
    return {active=now<=capture.deadline and #lines<12,lines=lines}
  end
  function api.attempt(spell,source)
    observe(function()
      if sync() then learner.attempt(spell,source,now,readMana(),shield()) end
    end)
  end
  function api.invalidate()
    observe(function() if sync() then learner.invalidate(now) end end)
  end
  function api.get(spell)
    sync()
    return learner.get(spell)
  end
  function api.status()
    sync()
    local s=learner.status()
    s.error=lastError;s.capabilities={};s.received={}
    for k,v in pairs(received) do s.received[k]=v end
    for k,v in pairs(capabilities) do s.capabilities[k]=v end
    return s
  end
  macro(250,function()
    if namespace.ComboAnalyzer==api and (learner.isRunning and learner.isRunning() or not learner.isRunning and learner.status().running) then
      observe(function()
        if sync() then
          if learner.isCalibrating and learner.isCalibrating() and shield()~=false then learner.context('shield',now) end
          if not learner.needsPoll or learner.needsPoll() then learner.pollMana(readMana(),now) end
        end
      end)
    end
  end)
  namespace.ComboAnalyzer=api
  return true
end
Lancelloth=Lancelloth or {}
Lancelloth.comboTelemetry=M
return M
