-- Run the actual movement function, with client boundaries simulated.
local f=assert(io.open('targetbot/creature_attack.lua','rb'))
local source=f:read('*a');f:close()
local a=assert(source:find('TargetBot.Creature.walk = function',1,true))
local b=assert(source:find('\nonPlayerPositionChange',a,true))
local n=0
local function eq(actual,expected) assert(actual==expected,tostring(actual)..' ~= '..tostring(expected));n=n+1 end
local hp, path, movement, allowance=80,{1,2,3},nil,0
storage={extras={killUnder=30}}
player={getPosition=function() return {x=10,y=10,z=7} end}
local floor=7
local mob={getPosition=function() return {x=13,y=10,z=floor} end,getHealthPercent=function() return hp end}
g_map={getTile=function() return {isWalkable=function() return true end} end}
function findPath() return path end
function getDistanceBetween() return 3 end
function distanceFromPlayer() return 0 end
function getMonsters() return 0 end
TargetBot={Creature={},canLure=function() return true end,allowCaveBot=function() allowance=allowance+1 end,
  walkTo=function(_,_,opts) movement=opts end}
local prefix='local targetBotLure,targetCount,delayValue,lureMax,anchorPosition,dynamicLureDelay,delayFrom=false,0,0,0,nil,false,nil\n'
assert((loadstring or load)(prefix..source:sub(a,b-1)))()
local walk=TargetBot.Creature.walk
local cfg={chase=true,keepDistance=true,keepDistanceRange=1,anchorRange=3,lureCount=3}
walk(mob,cfg,1);eq(movement.marginMin,1);eq(movement.precision,nil)
hp=29;movement=nil;walk(mob,cfg,1);eq(movement.precision,1);eq(movement.marginMin,nil)
hp=30;movement=nil;walk(mob,cfg,1);eq(movement.marginMin,1)
hp=29;cfg.chase=false;movement=nil;walk(mob,cfg,1);eq(movement.marginMin,1)
cfg.keepDistance=false;movement=nil;walk(mob,cfg,1);eq(movement.precision,1)
cfg.chase=true;path=nil;movement=nil;walk(mob,cfg,1);eq(movement,nil)
path={1,2,3};floor=8;walk(mob,cfg,1);eq(movement,nil);floor=7
cfg.lureCavebot=true;hp=80;walk(mob,cfg,1);eq(allowance,1)
hp=29;movement=nil;walk(mob,cfg,1);eq(allowance,1);eq(movement.precision,1)
print('PASS ndbo_target_finish: '..n..' assertions')
