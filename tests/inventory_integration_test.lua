-- Actual inventory adapter and Looting module, isolated OTClient boundaries.
local checks=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));checks=checks+1 end
local I=dofile('vBot/inventory_gate.lua')
local H=dofile('vBot/hunt_metrics.lua')
local A=dofile('vBot/auxiliary_runtime.lua')
local online,character,cap=true,'Char',200
now=0;storage={extras={}};vBot={isUsing=false}
local pos={x=1,y=1,z=7}
player={getName=function() return character end,getPosition=function() return pos end,getFreeCapacity=function() return cap end}
local opens,moves,closes=0,0,0
local openWindows={}
local rejectMove=false
local function item(id,container)
  return {getId=function() return id end,isContainer=function() return container==true end,isStackable=function() return false end}
end
local corpse=item(77,true)
local coin=item(123,false)
local function window(id,contents)
  return {getContainerItem=function() return item(id,true) end,getItems=function() return contents end,
    getItemsCount=function() return #contents end,getCapacity=function() return 10 end,
    getSlotPosition=function(_,slot) return {x=65535,y=1,z=slot} end}
end
local bag=window(88,{})
local contents={coin}
local cw=window(77,contents)
openWindows={bag}
g_game={isOnline=function() return online end,getWorldName=function() return 'World' end,getContainers=function() return openWindows end,
  getPing=function() return 50 end,open=function() opens=opens+1 end,
  move=function() moves=moves+1;if rejectMove then return false end end,
  close=function() closes=closes+1 end}
function macro() end
function exp() return 0 end
Lancelloth={};A.install(Lancelloth,I,H)
local gate=Lancelloth.InventoryGate
local called=0
local function action(a,b) called=called+1;return a+b end
eq(gate.isEnabled(),false);eq(gate.dispatch('legacy','move',300,action,2,3),true);eq(called,1);eq(gate.status(),nil)
eq(gate.setEnabled('true'),false);eq(gate.setEnabled(true),true);eq(gate.isEnabled(),true)
local ok,result=gate.dispatch('equipment','move',300,action,2,3);eq(ok,true);eq(result,5);eq(gate.status().owner,'equipment')
local sent,reason=gate.dispatch('loot','open',500,action,1,2);eq(sent,false);eq(reason,'busy');eq(called,2)
now=300;eq(gate.status(),nil);vBot.isUsing=true;sent,reason=gate.dispatch('loot','open',500,action,1,2);eq(sent,false);eq(reason,'manual_busy');eq(called,2)
vBot.isUsing=false;sent,reason=gate.dispatch('loot','open',500,function() return false end);eq(sent,false);eq(reason,'dispatch_rejected');eq(gate.status(),nil)
sent,reason=gate.dispatch('loot','open',500,function() error('client boundary') end);eq(sent,false);eq(reason,'dispatch_failed');eq(gate.status(),nil)
local function selector() return {data={},setItems=function(self,v) self.data=v end,getItems=function(self) return self.data end} end
local function field() return {value='',getText=function(self) return tostring(self.value) end,setText=function(self,v) self.value=v end} end
local ui={items=selector(),containers=selector(),everyItem={on=false,setOn=function(self,v) self.on=v end,isOn=function(self) return self.on end},maxDangerPanel={value=field()},minCapacityPanel={value=field()}}
UI={createWidget=function() return ui end,Container=function() end}
TargetBot={isOn=function() return true end,isOff=function() return false end,save=function() end,walkTo=function() end}
g_map={getTile=function() return {getTopUseThing=function() return corpse end} end}
local opened,message
function onContainerOpen(fn) opened=fn end
function onTextMessage(fn) message=fn end
function onCreatureDisappear() end
dofile('targetbot/looting.lua')
local loot=TargetBot.Looting;loot.setup();loot.update({items={{id=123}},containers={{id=88}},maxDanger=10,minCapacity=100})
local first={pos=pos,tries=0};local second={pos={x=2,y=1,z=7},tries=0}
loot.list={first}
assert(gate.dispatch('backpacks','open_main',500,function() end))
eq(loot.process(0,0),false);eq(loot.getStatus(),'Inventory busy');eq(opens,0);eq(first.tries,0)
now=800;eq(loot.process(0,0),true);eq(opens,1);eq(gate.status().owner,'target_loot')
now=1300;eq(loot.process(0,0),true);eq(opens,1) -- no duplicate before the 2s deadline
loot.list={second,first};opened(cw);openWindows={bag,cw};eq(cw.lootEntry,first)
assert(gate.dispatch('equipment','equip_ring',300,function() end))
eq(loot.process(0,0),false);eq(coin.lootTries,nil);eq(moves,0)
now=1600;rejectMove=true;eq(loot.process(0,0),true);eq(coin.lootTries,1);eq(moves,1);eq(gate.status(),nil)
now=1900;rejectMove=false;eq(loot.process(0,0),true);eq(coin.lootTries,2);eq(moves,2)
contents[1]=nil;now=2200;eq(loot.process(0,0),true);eq(closes,1);eq(#loot.list,1);eq(loot.list[1],second);eq(cw.lootContainer,false)
openWindows={bag};now=2500;eq(loot.process(0,0),true);eq(opens,2);cap=10;now=2600;eq(loot.process(0,0),false);eq(#loot.list,0)
opened(cw);eq(cw.lootContainer,false);cap=200
now=3100;loot.list={second};eq(loot.process(0,0),true);eq(opens,3);message(0,'You are not the owner');eq(#loot.list,0);opened(cw);eq(cw.lootContainer,false)
character='Other';now=3200;eq(gate.isEnabled(),false);eq(gate.status(),nil)
assert(gate.setEnabled(true));now=1;eq(gate.isEnabled(),false)
assert(gate.setEnabled(true));online=false;eq(gate.isEnabled(),false);eq(gate.dispatch('loot','open',500,function() end),false)
print('PASS: '..checks..' inventory integration assertions')
