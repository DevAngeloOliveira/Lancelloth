local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local function block(path,a,b)
  local f=assert(io.open(path,'rb'));local s=f:read('*a');f:close()
  local i=assert(s:find(a,1,true));return b and s:sub(i,assert(s:find(b,i+#a,true))-1) or s:sub(i)
end
local tick,dropTick,focus,resetCount= nil,nil,nil,0
local a,b={action='depositor',value='yes'},{action='other'}
local rows={a,b};focus=a
local list={getChildCount=function() return #rows end,getFocusedChild=function() return focus end,
  getFirstChild=function() return rows[1] end,getChildIndex=function(_,x) for i,v in ipairs(rows) do if v==x then return i end end end,
  getChildByIndex=function(_,i) return rows[i] end,focusChild=function(_,x) focus=x end}
ui={list=list};local calls,prevs={},{}
local response='retry'
CaveBot={Actions={depositor={callback=function(_,r,p) calls[#calls+1]=r;prevs[#prevs+1]=p;return response end},other={callback=function(_,r,p) calls[#calls+1]=r;prevs[#prevs+1]=p;return true end}},
  resetWalking=function() resetCount=resetCount+1 end,doWalking=function() return false end}
function macro(ms,fn) if ms==20 then tick=fn elseif ms==200 then dropTick=fn end;return {} end
function warn() end
now=0;local online=true;player={getName=function() return 'Char' end};g_game={isOnline=function() return online end}
vBot={isUsing=false};Lancelloth={}
dofile('vBot/auxiliary_runtime.lua').install(Lancelloth,dofile('vBot/inventory_gate.lua'),dofile('vBot/hunt_metrics.lua'))
local G=Lancelloth.InventoryGate
assert((loadstring or load)(block('cavebot/cavebot.lua','local actionRetries = 0','-- Lancelloth F9')))()
eq(G.isEnabled(),false);tick();eq(calls[1],0);eq(resetCount,1)
eq(G.setEnabled(true),true);local t=G.acquire('loot','open',100);eq(type(t),'number');tick();eq(#calls,1);eq(resetCount,1);eq(focus,a)
now=100;vBot.isUsing=true;tick();eq(#calls,1);vBot.isUsing=false;tick();eq(calls[2],1);eq(G.status().owner,'cavebot_inventory')
now=200;tick();eq(#calls,2);eq(focus,a)
now=600;response=false;tick();eq(calls[3],2);eq(focus,b);tick();eq(prevs[4],false);eq(focus,a)
G.setEnabled(false);tick();eq(calls[5],0)
local cap=200;local actions={};local items={}
local function item(id) return {getId=function() return id end} end
function freecap() return cap end
function getContainers() return {{getItems=function() return items end}} end
function dropItem(i) actions[#actions+1]='drop:'..i:getId() end
function use(i) actions[#actions+1]='use:'..i:getId() end
config={enabled=true,capItems={101},useItems={{id=102}},trashItems={103}}
assert((loadstring or load)(block('vBot/Dropper.lua','local function properTable(t)')))()
items={item(101),item(102),item(103)};dropTick();eq(actions[1],'use:102')
items={item(101)};dropTick();eq(#actions,1);cap=149;dropTick();eq(actions[2],'drop:101')
now=1200;G.setEnabled(true);t=G.acquire('loot','open',100);dropTick();eq(#actions,2)
now=1300;dropTick();eq(actions[3],'drop:101');eq(G.status().owner,'dropper')
now=1600;items={item(103)};dropTick();eq(actions[4],'drop:103')
now=1900;config.enabled=false;dropTick();eq(#actions,4);config.enabled=true;online=false;dropTick();eq(#actions,4)
print('PASS: '..n..' waypoint and dropper assertions')
