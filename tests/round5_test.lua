local A=dofile('vBot/ally_recovery.lua')
local I=dofile('vBot/inventory_gate.lua')
local H=dofile('vBot/hunt_metrics.lua')
local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local cfg={enabled=true,spellHeal=true,itemHeal=true,spellName='exura sio',id=3160,minMana=60,minFriendHp=40,distance=8}
local state={position={x=10,y=10,z=7},mpPercent=60}
local function ally(id,name,hp,x,z)
  return {id=id,name=name,hp=hp,position={x=x,y=10,z=z or 7},friend=true,isPlayer=true,visible=true}
end
local a,b,c,d=ally(1,'Alpha',35,11),ally(2,'Beta',20,14),ally(3,'Far',5,19),ally(4,'Floor',2,11,8)
local e=ally(5,'Enemy',1,11);e.enemy=true
local f=ally(6,'Hidden',1,11);f.visible=false
local g=ally(7,'Dead',0,11)
local h=ally(8,'Self',1,10);h.isLocalPlayer=true
local candidates={a,b,c,d,e,f,g,h}
local runtime={canSpell=function() return true end,canItem=function() return true end}
local function pick() return A.select(cfg,state,candidates,runtime) end
eq(pick().targetId,2);eq(pick().kind,'spell')
cfg.priorities={alpha=10};eq(pick().targetId,1)
cfg.priorities=nil;state.mpPercent=59;eq(pick().kind,'item');eq(pick().targetId,2)
state.isUsing=true;eq(pick(),nil);state.isUsing=false;state.mpPercent=60
runtime.canSpell=function() return false end;eq(pick().kind,'item')
cfg.itemHeal=false;eq(pick(),nil);cfg.itemHeal=true
runtime.canItem=function(_,target) return target.id==1 end;eq(pick().targetId,1)
cfg.enabled=false;eq(pick(),nil);cfg.enabled=true
cfg.distance=-1;eq(pick(),nil);cfg.distance=8
cfg.minFriendHp=101;eq(pick(),nil);cfg.minFriendHp=40
runtime.canSpell=function() return true end;cfg.spellName='';eq(pick().kind,'item');cfg.spellName='exura sio'
eq(A.select(cfg,state,{},runtime),nil)
eq(A.select(cfg,{position={x=1,y=1}},candidates,runtime),nil)
eq(a.hp,35);eq(#candidates,8)
local gate=I.new()
eq(gate.acquire('loot','open',100),nil);eq(gate.sync('char',0),true)
eq(gate.acquire('loot','open',100,true),nil)
local token=gate.acquire('loot','open',100);eq(type(token),'number')
eq(gate.acquire('equip','move',100),nil);eq(gate.release(token,'equip'),false)
eq(gate.status().owner,'loot');local copied=gate.status();copied.owner='fake';eq(gate.status().owner,'loot')
gate.sync('char',99);eq(gate.status().token,token);gate.sync('char',100);eq(gate.status(),nil)
local t2=gate.acquire('equip','move',100);eq(gate.release(token,'loot'),false);eq(gate.release(t2,'equip'),true)
gate.acquire('loot','open',100);gate.sync('other',110);eq(gate.status(),nil)
gate.acquire('loot','open',100);gate.sync('other',10);eq(gate.status(),nil)
eq(gate.sync(nil,11),false);eq(gate.acquire('loot','open',100),nil)
eq(gate.sync('char',0),true);eq(gate.acquire('loot','open',0),nil);eq(gate.acquire('loot','open',math.huge),nil)
local m=H.new()
eq(m.observeKill('x'),false);eq(m.sync('char',0,true),true);eq(m.snapshot().xp,nil)
eq(m.observeExperience(1000),true);eq(m.observeExperience(1100),true);eq(m.snapshot().xp,100)
eq(m.observeKill('kill1'),true);eq(m.observeKill('kill1'),false)
eq(m.observeValue('loot',2,20),true);eq(m.observeValue('expense',1,5),true)
eq(m.observeValue('loot',3,nil),true);eq(m.snapshot().unpricedLootCount,3);eq(m.snapshot().knownBalance,35)
eq(m.observeValue('loot',-1,10),false);eq(m.observeValue('loot',1,-10),false)
m.sync('char',1800000,false);eq(m.snapshot().xpPerHour,200);eq(m.snapshot().killsPerHour,2)
eq(m.observeKill('kill2'),false);m.observeExperience(2000);m.sync('char',3600000,true);m.observeExperience(3000);m.observeExperience(3100);eq(m.snapshot().xp,200)
m.sync('char',5400000,true);eq(m.snapshot().activeMs,3600000);eq(m.snapshot().xpPerHour,200)
m.sync('other',5400001,true);eq(m.snapshot().kills,0);eq(m.snapshot().xp,nil);eq(m.snapshot().activeMs,0)
m.observeKill('kill1');m.sync('other',1,true);eq(m.snapshot().kills,0)
print('PASS: '..n..' assertions')
