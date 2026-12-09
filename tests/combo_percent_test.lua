local M=dofile('vBot/combo_percent.lua')
local T=dofile('vBot/combo_telemetry.lua')
local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local s={lancellothLearnedSpellsPercent={version=1,scopes={legacy={keep=true}}}}
local A=M.new(s);local id='5:WorldChar'
local function sample(t,spell,old,value,shield,context,regen)
  A.sync(id,t);A.attempt(spell,'combo',t,old,shield)
  A.echo(spell,t+20);A.mana(value,old,t+40)
  if context then A.context(context,t+50) end
  if regen then A.mana(value+1,value,t+80) end
  A.sync(id,t+401)
end
eq(A.start(id,0,'World','Char'),true)
for i=1,5 do sample(i*1000,'Fire',90,85,true,'health',true) end
local m,e=A.get('Fire')
eq(e.manaPercent,nil);eq(e.netMana,4);eq(e.netCount,5);eq(e.context.health,5);eq(e.context.shield,5)
eq(e.context.regeneration,5);eq(e.individualCooldown,nil);eq(m.group,nil)
eq(s.lancellothLearnedSpellsPercent.scopes.legacy.keep,true)
eq(A.start(id,6000,'World','Char','calibration'),true)
for i=7,10 do sample(i*1000,'Fire',90,85,false) end
m,e=A.get('Fire');eq(e.manaPercent,nil);eq(e.mana,4)
sample(11000,'FIRE',90,86,false)
m,e=A.get('Fire');eq(e.manaPercent,5);eq(e.mana,5);eq(e.source,'calibration')
sample(12000,'Fire',90,80,true)
sample(13000,'Fire',90,80,false,'health')
sample(14000,'Fire',90,80,false,nil,true)
sample(15000,'Fire',90,80,nil)
m,e=A.get('Fire');eq(e.manaPercent,5);eq(e.mana,5)
eq(e.rejected.shield,1);eq(e.rejected.health,1);eq(e.rejected.regeneration,1);eq(e.rejected.shieldUnknown,1)
A.sync(id,16000);A.attempt('Fire','combo',16000,90,false);A.echo('Fire',16010)
A.mana(85,90,16020);A.item(16030);A.sync(id,16401)
eq(select(2,A.get('Fire')).rejected.item,1)
A.sync(id,17000);A.attempt('Fire','combo',17000,90,false);A.echo('Fire',17010)
A.mana(85,90,17020);A.mana(83,85,17030);A.sync(id,17401)
eq(select(2,A.get('Fire')).rejected.manaConflict,1)
A.sync(id,18000);A.attempt('Fire','combo',18000,90,false);A.echo('Fire',18010)
A.mana(85,90,18020);A.attempt('Ice','combo',18100,85,false);A.sync(id,18501)
eq(select(2,A.get('Fire')).rejected.overlap,1)
A.sync(id,19000);A.attempt('Fire','combo',19000,90,false);A.echo('Fire',19010)
A.pollMana(85,19100);A.sync(id,19401)
eq(select(2,A.get('Fire')).rejected.noIsolatedDrop,1)
A.sync(id,20000);A.mana(80,90,20000);eq(A.status().counters.unassociatedDrops,1)
A.sync(id,20100);A.attempt('Fire','combo',20100,80,false);eq(A.status().counters.quietSkipped,1)
for i=21,23 do local t=i*1000;A.sync(id,t);A.attempt('CD','combo',t,90,false);A.echo('CD',t+10);A.cooldown(7,2000,false,t+20);A.cooldown(2,1000,true,t+30);A.sync(id,t+401) end
m,e=A.get('CD');eq(e.individualCooldown,2000);eq(m.groupCooldownMs,1000);eq(m.cooldownMs,2000);eq(e.manaPercent,nil)
A.stop();eq(select(2,A.get('Fire')).manaPercent,5);A.sync('Other',24000);eq(select(2,A.get('Fire')).manaPercent,nil)
eq(A.start(id,25000,'World','Char'),true);eq(select(2,A.get('Fire')).manaPercent,5)
-- Adapter fixtures exercise real engine and adapter; only client callbacks are substituted.
storage={};now=0;local cb={};local current=100;local name='A';local shield=false
player={getName=function() return name end};g_game={isOnline=function() return true end,getWorldName=function() return 'World' end}
function manapercent() return current end
function mana() error('absolute mana must not be used in percent mode') end
function hasManaShield() return shield end
function onTalk(f) cb.echo=f end
function onManaChange(f) cb.mana=f end
function onPlayerHealthChange(f) cb.health=f end
function onStatesChange(f) cb.states=f end
function onTextMessage(f) cb.text=f end
function onModalDialog(f) cb.modal=f end
function macro(_,f) cb.tick=f end
local ns={};eq(T.install(ns,M),true);local P=ns.ComboAnalyzer
shield=true;eq(P.start('calibration'),false);shield=false
eq(P.start('calibration'),true)
for i=1,5 do
  now=i*1000;current=90;P.attempt('Fire','combo');now=now+20;cb.echo(name,0,0,'Fire')
  current=85;cb.mana(player,8500,10000,9000,10000)
  now=i*1000+401;cb.tick()
end
m,e=P.get('Fire');eq(e.manaPercent,5);eq(e.mana,5);eq(e.individualCooldown,nil)
eq(P.status().unit,'percent');eq(P.status().capabilities.cooldown,false);eq(P.status().received.mana,5)
now=6000;current=90;P.attempt('Fire','combo');now=6010;cb.echo(name,0,0,'Fire');cb.health()
now=6020;current=80;cb.mana(player,8000,10000,9000,10000);now=6401;cb.tick()
eq(select(2,P.get('Fire')).rejected.health,1)
P.stop();eq(P.captureStart(),true);cb.echo('Other',0,0,'private chat');cb.echo(name,0,0,'!jutsu');cb.text(1,'server response')
cb.modal(1,'Techniques','list')
local result=P.captureRead();eq(#result.lines,3);eq(result.active,true)
now=now+10001;cb.text(1,'late');result=P.captureRead();eq(#result.lines,3);eq(result.active,false)
local old=cb.mana;eq(T.install(ns,M),true);old(player,80,100,90,100)
eq(ns.ComboAnalyzer.status().received.mana,nil)
print('PASS: '..n..' percentage evidence assertions')
