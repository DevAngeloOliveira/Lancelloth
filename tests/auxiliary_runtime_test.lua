local I=dofile('vBot/inventory_gate.lua')
local H=dofile('vBot/hunt_metrics.lua')
local M=dofile('vBot/auxiliary_runtime.lua')
local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local online,character,xp=true,'Char',1000
local tick,samples
samples=0
now=0
player={getName=function() return character end}
g_game={isOnline=function() return online end,getWorldName=function() return 'World' end}
vBot={isUsing=false}
function exp() samples=samples+1;return xp end
function macro(ms,fn) eq(ms,1000);tick=fn end
local ns={}
eq(M.install(ns,I,H),true)
local gate,hunt=ns.InventoryGate,ns.HuntMetrics
tick();eq(samples,0);eq(hunt.snapshot().running,false)
eq(hunt.observeKill('unknown'),false);eq(hunt.start(),true);eq(samples,1)
now=1000;xp=1100;tick();eq(hunt.snapshot().xp,100)
eq(hunt.observeKill('verified-event'),true);eq(hunt.observeKill('verified-event'),false)
eq(hunt.observeValue('loot',2,nil),true);eq(hunt.snapshot().unpricedLootCount,2)
now=2000;eq(hunt.stop(),true);eq(hunt.snapshot().running,false);local before=samples;tick();eq(samples,before)
now=3000;xp=1500;eq(hunt.start(),true);now=4000;xp=1600;tick();eq(hunt.snapshot().xp,200)
character='Other';now=5000;tick();eq(hunt.snapshot().running,false);eq(hunt.snapshot().xp,nil)
vBot.isUsing=true;eq(gate.acquire('loot','open',100),nil);vBot.isUsing=false
local token=gate.acquire('loot','open',100);eq(type(token),'number');eq(gate.acquire('equip','move',100),nil)
now=5100;eq(gate.status(),nil);eq(gate.release(token,'loot'),false)
local token2=gate.acquire('equip','move',100);eq(gate.release(token2,'equip'),true)
online=false;eq(hunt.start(),false);eq(gate.acquire('loot','open',100),nil);eq(hunt.snapshot().running,false)
print('PASS: '..n..' auxiliary adapter assertions')
