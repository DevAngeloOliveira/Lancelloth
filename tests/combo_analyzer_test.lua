local M=dofile('vBot/combo_analyzer.lua')
local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local storage={}
local A=M.new(storage)
local id='5:WorldChar'
local function sample(t,spell,amount,group,icon)
  A.sync(id,t)
  A.attempt(spell,'combo',t,1000)
  A.cooldown(icon or 7,3000,false,t+10)
  if group then A.cooldown(2,1000,true,t+15) end
  A.mana(1000-amount,1000,t+20)
  A.echo(spell,t+30)
  A.sync(id,t+751)
end
eq(A.status().running,false);eq(A.start(id,0,'World','Char'),true)
eq(A.status().persisted,true)
sample(1000,'Fire',50,true);sample(2000,'Fire',50,true)
eq(A.get('Fire').manaCost,nil)
sample(3000,'FIRE',50,true)
local m,d=A.get('fire');eq(m.manaCost,50);eq(m.cooldownMs,3000);eq(m.group,'icon:2');eq(m.groupCooldownMs,1000);eq(d.mana,3)
A.sync(id,4000);A.attempt('Fire','combo',4000,1000);A.attempt('Heal','cura',4100,950);A.sync(id,4500)
eq(A.get('Fire').manaCost,50);eq(A.status().discarded,1)
A.sync(id,5000);A.attempt('Fire','combo',5000,1000);A.echo('Fire',5020);A.cooldown(7,3000,false,5030);A.invalidate(5040);A.sync(id,5800)
eq(A.status().discarded,2);eq(A.get('Fire').manaCost,50)
sample(6000,'Ice',70,false);sample(7000,'Ice',70,false);sample(8000,'Ice',70,false)
m,d=A.get('Ice');eq(m.manaCost,70);eq(m.cooldownMs,nil);eq(d.individualCooldown,3000);eq(m.group,nil)
A.sync(id,9000);A.attempt('Fire','combo',9000,1000);A.echo('Fire',9010);A.cooldown(7,3000,false,9020);A.cooldown(2,1000,true,9021);A.mana(950,1000,9030);A.mana(960,950,9040);A.sync(id,9800)
m,d=A.get('Fire');eq(m.manaCost,50);eq(d.mana,3)
sample(10000,'Fire',55,true);eq(A.get('Fire').manaCost,nil)
sample(11000,'Fire',55,true,8);eq(A.get('Fire').manaCost,nil)
sample(12000,'Fire',55,true,8);sample(13000,'Fire',55,true,8);eq(A.get('Fire').manaCost,55)
eq(A.stop(),true);eq(A.get('Fire').manaCost,55)
eq(A.sync('Other',14000),false);eq(A.get('Fire').manaCost,nil)
eq(A.start(id,15000,'World','Char'),true);eq(A.get('Fire').manaCost,55)
eq(A.sync(id,1),false);eq(A.get('Fire').manaCost,nil)
eq(A.start('unknown',2,nil,'Char'),true);eq(A.status().persisted,false);eq(A.get('Fire').manaCost,nil)
A.stop();storage.lancellothLearnedSpells.version=2
eq(A.start(id,3,'World','Char'),false);eq(storage.lancellothLearnedSpells.version,2)
-- Partial callbacks: an echo corroborates chakra even without cooldown.
local B=M.new({});eq(B.start(id,0,'World','Char'),true)
for i=1,3 do
  local t=i*1000;B.sync(id,t);B.attempt('EchoOnly','combo',t,1000)
  B.echo('EchoOnly',t+500);B.mana(900,1000,t+550);B.sync(id,t+751)
  eq(select(2,B.get('EchoOnly')).mana,i)
end
eq(B.get('EchoOnly').manaCost,100);eq(B.get('EchoOnly').cooldownMs,nil)
-- Cooldown plus mana corroborate a cast without its text echo.
for i=4,6 do
  local t=i*1000;B.sync(id,t);B.attempt('Silent','combo_up',t,1000)
  B.cooldown(10,4000,false,t+500);B.mana(920,1000,t+550)
  B.cooldown(3,1000,true,t+600);B.sync(id,t+751)
end
eq(B.get('Silent').manaCost,80);eq(B.get('Silent').cooldownMs,4000)
-- Net decrease alone remains preliminary and never fills metadata.
for i=7,9 do
  local t=i*1000;B.sync(id,t);B.attempt('Unknown','combo',t,1000)
  B.pollMana(970,t+500);B.sync(id,t+751)
end
eq(B.get('Unknown').manaCost,nil);eq(select(2,B.get('Unknown')).tentativeMana,30)
-- Item events do not erase independently corroborated cooldowns.
for i=10,12 do
  local t=i*1000;B.sync(id,t);B.attempt('Item','combo',t,1000)
  B.echo('Item',t+100);B.item(t+200);B.cooldown(12,2000,false,t+300);B.sync(id,t+751)
end
eq(B.get('Item').manaCost,nil);eq(select(2,B.get('Item')).individualCooldown,2000)
eq(B.status().counters.attempts,12);eq(B.status().counters.accepted,12)
eq(B.status().counters.matchedEcho,6);eq(B.status().counters.tentativeMana,3)
eq(B.status().counters.missingCooldown,6)
print('PASS: '..n..' passive analyzer assertions')
