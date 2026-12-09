local M=dofile('vBot/combo_analyzer.lua')
local T=dofile('vBot/combo_telemetry.lua')
local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
storage={};now=0
local currentMana=1000;local callbacks={};local name='Char';local online=true
player={getName=function() return name end}
g_game={getWorldName=function() return 'World' end,isOnline=function() return online end}
function mana() return currentMana end
function say() error('passive collector must not cast') end
function onTalk(f) callbacks.echo=f end
function onManaChange(f) callbacks.mana=f end
function onSpellCooldown(f) callbacks.cd=f end
function onGroupSpellCooldown(f) callbacks.group=f end
function onUse(f) callbacks.use=f end
function onUseWith(f) callbacks.useWith=f end
function macro(ms,f) eq(ms,250);callbacks.tick=f end
local ns={};eq(T.install(ns,M),true)
local A=ns.ComboAnalyzer
eq(A.status().running,false);eq(A.status().capabilities.mana,true)
A.attempt('Fire','combo');eq(storage.lancellothLearnedSpells,nil)
eq(A.start(),true)
for i=1,3 do
  now=i*1000;currentMana=1000;A.attempt('Fire','combo')
  now=now+20;callbacks.echo(name,0,0,'Fire')
  currentMana=900;callbacks.mana(player,900,1000,1000,1000);callbacks.cd(7,3000);callbacks.group(2,1000)
  now=now+751;callbacks.tick()
end
eq(A.get('Fire').manaCost,100);eq(A.get('Fire').cooldownMs,3000)
now=4000;A.attempt('Fire','combo');callbacks.echo(name,0,0,'Fire');callbacks.cd(7,3000);callbacks.use();now=4800;callbacks.tick()
eq(A.status().discarded,0);eq(A.status().counters.itemEvents,1);eq(A.get('Fire').manaCost,100)
name='Other';callbacks.tick();eq(A.status().running,false);eq(A.get('Fire').manaCost,nil)
online=false;eq(A.start(),false)
online=true;onSpellCooldown=nil;local ns2={};eq(T.install(ns2,M),true);eq(ns2.ComboAnalyzer.start(),true)
print('PASS: '..n..' telemetry adapter assertions')
