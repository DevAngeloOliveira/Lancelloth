-- Run from repository root: lua tests/legacy_guards_test.lua
local function read(path)
  local f=assert(io.open(path,"rb"))
  local s=f:read("*a");f:close();return s
end
local function block(path,a,b)
  local s=read(path)
  local x=assert(s:find(a,1,true))
  local y=assert(s:find(b,x+#a,true))
  return s:sub(x,y-1)
end
local function loadEnv(code,env)
  setmetatable(env,{__index=_G})
  if setfenv then
    local f=assert(loadstring(code));setfenv(f,env);return f
  end
  return assert(load(code,"legacy_guards","t",env))
end
local n=0
local function eq(a,b)
  assert(a==b,tostring(a).." ~= "..tostring(b));n=n+1
end
for _,p in ipairs({"vBot/HealBot.lua","vBot/AttackBot.lua"}) do
  local key=p:find("HealBot",1,true) and "HealBotConfig.currentHealBotProfile" or "AttackBotConfig.currentBotProfile"
  local normalize=loadEnv(block(p,"local function normalizeProfile(n)","\n"..key).."\nreturn normalizeProfile",{})()
  eq(normalize(1),1);eq(normalize("5"),5)
  for _,bad in ipairs({false,{},0,6,1.5,"abc",math.huge,-math.huge,0/0}) do eq(normalize(bad),nil) end
  eq(normalize(nil),nil)
end
local validTime=loadEnv(block("vBot/ingame_editor.lua","local function tsFinite(n)","\nif g_resources.fileExists(timeSpellFile)").."\nreturn tsValidConfig",{})()
eq(validTime("bad"),false);eq(validTime({spells="bad"}),false);eq(validTime({}),true)
local rule={spell="test",onScreen="TEST",enabled=true,activeTime=0,totalTime=1000,x=0,y=39}
local cfg={spells={test=rule}}
eq(validTime(cfg),true);rule.totalTime=-1;eq(validTime(cfg),false);rule.totalTime=1000
rule.activeTime=math.huge;eq(validTime(cfg),false);rule.activeTime=0
rule.spell="other";eq(validTime(cfg),false);rule.spell="test";rule.x=nil;eq(validTime(cfg),false)
local env={now=0}
env.onTextMessage=function(cb) env.message=cb end
loadEnv(block("vBot/vlib.lua","local dmgTable = {}","\n-- simplified function from modules"),env)()
eq(env.burstDamageValue(),0)
env.message(0,nil);env.message(0,"you lose health due to monster");eq(env.burstDamageValue(),0)
env.message(0,"You lose 20 hitpoints due to a monster.")
env.message(0,"You lose 30 hitpoints due to a monster.");eq(env.burstDamageValue(),0)
env.now=1000;eq(env.burstDamageValue(),50)
env.message(0,"You lose 50 hitpoints due to a monster.");eq(env.burstDamageValue(),100)
env.now=3100;eq(env.burstDamageValue(),0)
env.now=0;eq(env.burstDamageValue(),0)
print("PASS: "..n.." legacy API, TimeSpell and damage-window assertions")
