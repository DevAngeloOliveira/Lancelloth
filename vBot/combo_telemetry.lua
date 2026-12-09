-- Adapter for OTCv8 callbacks. Never casts, probes, changes gates or reorders Combo.
local M={}
function M.install(namespace,engine)
  local learner=engine.new(storage)
  local api,capabilities={},{}
  local percentage=engine.manaUnit=="percent"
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
  local function sync()
    return learner.sync(identity(),now)
  end
  local lastError
  local function observe(fn,...)
    local ok,err=pcall(fn,...)
    if not ok then learner.stop();lastError=tostring(err) end
  end
  local function register(name,callback,fn)
    if type(callback)~="function" then capabilities[name]=false;return end
    local ok=pcall(callback,function(...) observe(fn,...) end)
    capabilities[name]=ok
  end
  register("echo",onTalk,function(name,level,mode,text)
    if sync() and type(name)=="string" and name:lower()==player:getName():lower() then learner.echo(text,now) end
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
  function api.start()
    if not capabilities.echo and not capabilities.cooldown and not capabilities.group and not capabilities.mana then
      return false,"no observable spell callbacks"
    end
    local id,world,name=identity()
    lastError=nil
    return learner.start(id,now,world,name)
  end
  function api.stop() return learner.stop() end
  function api.attempt(spell,source)
    observe(function()
      if sync() then learner.attempt(spell,source,now,readMana()) end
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
    s.error=lastError;s.capabilities={}
    for k,v in pairs(capabilities) do s.capabilities[k]=v end
    return s
  end
  macro(250,function()
    if learner.status().running then
      observe(function()
        if sync() then learner.pollMana(readMana(),now) end
      end)
    end
  end)
  namespace.ComboAnalyzer=api
  return true
end
Lancelloth=Lancelloth or {}
Lancelloth.comboTelemetry=M
return M
