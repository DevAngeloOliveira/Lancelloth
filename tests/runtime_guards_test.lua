-- Run from repository root: lua tests/runtime_guards_test.lua
-- Isolated regression checks of source blocks, not OTClient execution.
local function read(path)
  local f=assert(io.open(path,"rb"))
  local s=f:read("*a"); f:close(); return s
end
local function block(path,first,last)
  local s=read(path)
  local a=assert(s:find(first,1,true))
  local b=assert(s:find(last,a+#first,true))
  return s:sub(a,b-1)
end
local loadChunk=loadstring or load
local checks=0
local function eq(a,b)
  assert(a==b,tostring(a).." ~= "..tostring(b))
  checks=checks+1
end

-- Recovery: real selection engine, fake client actions and snapshot.
local recoveryCode=block("hp.lua","local function lbRunRecovery(kind, preview)","\nLancelloth = Lancelloth or {}")
local recoveryEngine=dofile("vBot/recovery_engine.lua")
local calls,callbacks={},{}
local online,blocked=true,false
local function rule(spell,item)
  return {spell=spell,item=item,origin="HP%",sign="<",value=70,enabled=true}
end
local storage={
  healbot={enabled=true,potenabled=true,spellTable={rule("cura")},itemTable={rule(nil,101)}},
  healbot2={enabled=true,spellTable={rule("fuga")},itemTable={rule(nil,102)}},
}
local unavailable=false
local env={
  recoveryEngine=recoveryEngine,storage=storage,
  lbRecoveryControllers={
    healbot={blocked=function() return false end},
    healbot2={blocked=function() return blocked end},
  },
  getRecoveryState=function() return {hpPercent=70} end,
  recoverySpellRuntime={canCast=function(s) return not (unavailable and s=="fuga") end},
  recoveryItemRuntime={hasItem=function() return true end},
  g_game={isOnline=function() return online end},
  player={getName=function() return "Test character" end},
  now=0,
  lbRecoveryAttempts=recoveryEngine.newAttemptTracker(),
  say=function(s) calls[#calls+1]=s end,
  useWith=function(i) calls[#calls+1]=i end,
  macro=function(ms,fn) callbacks[ms]=fn end,
}
setmetatable(env,{__index=_G})
local function loadEnv(code,name,environment)
  if setfenv then local fn=assert(loadChunk(code,name));setfenv(fn,environment);return fn end
  return assert(load(code,name,"t",environment))
end
local preview=loadEnv(recoveryCode..'\nreturn function() return lbRunRecovery("spell", true) == true end',"recovery_dispatch",env)()
eq(preview(),true);eq(#calls,0)
callbacks[100](); eq(#calls,1);eq(calls[1],"fuga")
unavailable=true;callbacks[100]();eq(calls[2],"cura")
callbacks[500]();eq(calls[3],102)
blocked=true;callbacks[500]();eq(calls[4],101)
storage.healbot.potenabled=false;callbacks[500]();eq(#calls,4)
online=false;callbacks[100]();eq(#calls,4)
online=true;storage.healbot="invalid";callbacks[100]();eq(#calls,4)

-- Config shape: exercise exact validator with the actual Supplies module.
local supplyCode=block("vBot/configs.lua","local function lbValidSupplyConfig(v)","\nif lbStore then")
local supplies=dofile("vBot/supplies_config.lua")
local validate=loadEnv(supplyCode.."\nreturn lbValidSupplyConfig","supply_schema",setmetatable({lbSupplies=supplies},{__index=_G}))()
eq(validate(false),false);eq(validate("bad"),false);eq(validate({}),true)
eq(validate({supplies={currentProfile="Missing"}}),false)
eq(validate({supplies={currentProfile="Default",Default={items={}}}}),true)
eq(validate({supplies={item1=123}}),true)
eq(validate({supplies={item1="bad"}}),false)
eq(validate({supplies={currentProfile="Default",Default={items="bad"}}}),false)
print("PASS: "..checks.." runtime-boundary and config assertions")
