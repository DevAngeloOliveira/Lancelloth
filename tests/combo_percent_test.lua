local M=dofile('vBot/combo_percent.lua')
local T=dofile('vBot/combo_telemetry.lua')
local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local s={lancellothLearnedSpells={version=1,scopes={legacy={keep=true}}}}
local A=M.new(s);local id='5:WorldChar'
local function sample(t,spell,old,value)
  A.sync(id,t);A.attempt(spell,'combo',t,old)
  A.mana(old+1,old,t+20) -- regeneration before expenditure
  A.mana(value,old,t+40);A.echo(spell,t+50)
  A.mana(value+1,value,t+80) -- regeneration after expenditure
  A.sync(id,t+401)
end
eq(A.start(id,0,'World','Char'),true)
sample(1000,'Fire',90,85);eq(select(2,A.get('Fire')).mana,1)
sample(2000,'Fire',89,85);sample(3000,'FIRE',95,90)
local m,e=A.get('Fire');eq(m.manaCost,nil);eq(e.unit,'percent');eq(e.manaPercent,5);eq(e.mana,3)
eq(e.individualCooldown,nil);eq(e.observedIntervalMs,1000);eq(m.group,nil)
eq(s.lancellothLearnedSpells.scopes.legacy.keep,true)
-- Complete an observed cast before the next dispatch, without a quiet cascade.
A.sync(id,4000);A.attempt('Fire','combo',4000,90);A.echo('Fire',4050);A.mana(85,90,4060)
A.sync(id,4200);A.attempt('Ice','combo',4200,85);A.echo('Ice',4250);A.mana(82,85,4260);A.sync(id,4601)
eq(select(2,A.get('Fire')).mana,4);eq(select(2,A.get('Ice')).mana,1)
A.sync(id,5000);A.attempt('Ice','combo',5000,80);A.sync(id,5100);A.attempt('Other','combo',5100,80)
A.sync(id,5200);A.attempt('Other','combo',5200,80);A.sync(id,5510);A.attempt('Ice','combo',5510,80)
A.echo('Ice',5520);A.mana(77,80,5530);A.sync(id,5911)
eq(A.status().counters.overlap,1);eq(A.status().counters.quietSkipped,1);eq(select(2,A.get('Ice')).mana,2)
-- Multiple distinct drops are ambiguous, but later positive ticks are not.
A.sync(id,6000);A.attempt('Fire','combo',6000,90);A.echo('Fire',6010);A.mana(85,90,6020);A.mana(83,85,6030);A.sync(id,6401)
eq(select(2,A.get('Fire')).mana,4);eq(A.status().counters.manaConflict,1)
for i=7,9 do local t=i*1000;A.sync(id,t);A.attempt('Tentative','combo',t,90);A.pollMana(87,t+200);A.echo('Tentative',t+210);A.sync(id,t+401) end
m,e=A.get('Tentative');eq(e.manaPercent,nil);eq(e.tentativeMana,3);eq(e.tentativeCount,3)
for i=10,12 do local t=i*1000;A.sync(id,t);A.attempt('CD','combo',t,90);A.echo('CD',t+10);A.cooldown(7,2000,false,t+20);A.cooldown(2,1000,true,t+30);A.sync(id,t+401) end
m,e=A.get('CD');eq(e.individualCooldown,2000);eq(m.groupCooldownMs,1000);eq(m.cooldownMs,2000)
A.stop();eq(select(2,A.get('Fire')).manaPercent,5);A.sync('Other',14000);eq(select(2,A.get('Fire')).manaPercent,nil)
eq(A.start(id,15000,'World','Char'),true);eq(select(2,A.get('Fire')).manaPercent,5)
-- Adapter: native callback uses absolute raw value/max, baseline helper uses %.
storage={};now=0;local cb={};local current=100;local name='A'
player={getName=function() return name end};g_game={isOnline=function() return true end,getWorldName=function() return 'World' end}
function manapercent() return current end
function mana() error('absolute mana must not be used in percent mode') end
function onTalk(f) cb.echo=f end
function onManaChange(f) cb.mana=f end
function macro(_,f) cb.tick=f end
local ns={};eq(T.install(ns,M),true);local P=ns.ComboAnalyzer;eq(P.start(),true)
for i=1,3 do
  now=i*1000;current=90;P.attempt('Fire','combo');now=now+20;cb.echo(name,0,0,'Fire')
  current=85;cb.mana(player,8500,10000,9000,10000);now=now+20;current=86;cb.mana(player,8600,10000,8500,10000)
  now=i*1000+401;cb.tick()
end
m,e=P.get('Fire');eq(e.manaPercent,5);eq(e.mana,3);eq(e.individualCooldown,nil);eq(P.status().unit,'percent');eq(P.status().capabilities.cooldown,false)
print('PASS: '..n..' percentage analyzer assertions')
