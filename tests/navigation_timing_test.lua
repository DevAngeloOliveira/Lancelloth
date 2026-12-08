local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local function block(path,a,b)
  local f=assert(io.open(path,'rb'));local s=f:read('*a');f:close()
  local i=assert(s:find(a,1,true));return s:sub(i,assert(s:find(b,i+#a,true))-1)
end
local row={action='goto'};local tick,pauses,calls,walking=nil,0,0,false
ui={list={getChildCount=function() return 1 end,getFocusedChild=function() return row end,
  getFirstChild=function() return row end,getChildIndex=function() return 1 end,getChildByIndex=function() return row end,focusChild=function() end}}
CaveBot={Actions={['goto']={callback=function() calls=calls+1;return 'retry' end}},
  resetWalking=function() end,doWalking=function() return walking end,setOff=function() pauses=pauses+1 end}
function macro(_,fn) tick=fn;return {} end
function warn() end
now=0;assert((loadstring or load)(block('cavebot/cavebot.lua','local actionRetries = 0','-- Lancelloth F9')))()
eq(CaveBot.setRetryTiming('unknown',100,10),false);eq(CaveBot.setRetryTiming('goto',-1,0),false)
eq(CaveBot.setRetryTiming('goto',1000,200),true);tick();eq(calls,1)
now=199;tick();eq(calls,1);now=200;tick();eq(calls,2)
now=999;tick();eq(calls,3);now=1000;tick();eq(pauses,1);eq(calls,3)
now=2000;tick();eq(calls,4);now=1900;tick();eq(calls,5)
eq(CaveBot.setRetryTiming('goto',0,0),true);now=1901;tick();eq(calls,6);eq(pauses,1)
-- Exercise actual depot helper bodies with controlled client API boundaries.
local p={x=10,y=10,z=7};local tiles,near={},{};local access=nil;local moves=0
player={getPosition=function() return p end};function getNearTiles() return near end
function posz() return p.z end;function pos() return p end
function distanceFromPlayer() return 20 end;function getDistanceBetween() return 2 end
function findPath() return {1} end
LOCKERS_LIST={111};LOCKER_ACCESSTILE_MODIFIERS={[111]={1,0}}
table.find=function(t,x) for _,v in pairs(t) do if v==x then return true end end end
g_map={getTiles=function() return tiles end,getTile=function() return access end}
CaveBot.MatchPosition=function() return false end;CaveBot.GoTo=function() moves=moves+1;return true end
assert((loadstring or load)(block('vBot/new_cavebot_lib.lua','local depositerLockerTarget = nil','--- Opens locker item.')))()
eq(CaveBot.ReachDepot(),false);eq(moves,0)
local locker={getId=function() return 111 end};local tile={getItems=function() return {locker} end,getPosition=function() return {x=12,y=10,z=7} end}
tiles={tile};eq(CaveBot.ReachDepot(),false);eq(moves,0)
access={hasCreature=function() return false end};eq(CaveBot.ReachDepot(),true);eq(moves,1)
p={x=10,y=10,z=8};tiles={};eq(CaveBot.ReachDepot(),false);eq(moves,1)
local amount,containers=0,{};local moved=0
function itemAmount() return amount end;function getContainers() return containers end
function getContainerByName() return nil end
CaveBot.OpenDepotBox=function() return false end;CaveBot.ReachAndOpenInbox=function() return false end
g_game={move=function() moved=moved+1;return true end}
assert((loadstring or load)(block('vBot/new_cavebot_lib.lua','function CaveBot.WithdrawItem(','-- ##################### --')))()
eq(CaveBot.WithdrawItem(nil,5,1),false);eq(CaveBot.WithdrawItem(1,0,1),false)
amount=5;eq(CaveBot.WithdrawItem(1,5,1),true);amount=0
local it={getId=function() return 1 end,getCount=function() return 8 end}
containers={{getName=function() return 'depot box' end,getItems=function() return {it} end,getCapacity=function() return 10 end}}
eq(CaveBot.WithdrawItem(1,5,1),false);eq(moved,0)
local dest={getCapacity=function() return 10 end,getItems=function() return {} end,getItemsCount=function() return 0 end,getSlotPosition=function() return {} end}
eq(CaveBot.WithdrawItem(1,5,1,dest),true);eq(moved,1)
print('PASS: '..n..' navigation timing and depot assertions')
