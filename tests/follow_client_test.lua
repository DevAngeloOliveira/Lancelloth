local M=dofile('vBot/follow_client.lua')
local nativeDofile=dofile
dofile=function(path) return nativeDofile(path:gsub('^/','')) end
local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local pp={x=1,y=1,z=7};local q={x=5,y=2,z=7};local online=true;local walking=false;local following=false
local p={getName=function() return 'Me' end,getPosition=function() return pp end,isWalking=function() return walking end}
local c={getName=function() return 'Leader' end,getPosition=function() return q end,getId=function() return 3 end}
local list={c};local calls={};local ticks={};local move,localMove
now=0;g_game={isOnline=function() return online end,getLocalPlayer=function() return p end,isFollowing=function() return following end,follow=function() end}
getSpectators=function() return list end
getDistanceBetween=function(a,b) return math.max(math.abs(a.x-b.x),math.abs(a.y-b.y)) end
autoWalk=function() end
macro=function(ms,fn) eq(ms,100);ticks[#ticks+1]=fn;return {} end
onCreaturePositionChange=function(fn) move=fn end
onPlayerPositionChange=function(fn) localMove=fn end
warn=function(s) error(s) end
local settings={followz=false,followr=true};local name='Leader'
local function dispatch(owner,fn,...)
  calls[#calls+1]={owner,...};return true
end
local service=M.install(settings,function() return name end,dispatch)
eq(service,M.install(settings,function() return name end,dispatch));eq(#ticks,1)
local function tick(t) now=t;ticks[1]() end
tick(0);eq(#calls,1);eq(calls[1][1],'legacy_follow_attack');eq(calls[1][4].precision,1)
tick(50);eq(#calls,1)
list={};tick(100);eq(#calls,2)
now=150;local old=q;q={x=5,y=2,z=6};move(c,q,old);tick(200);eq(#calls,3);eq(calls[3][4].precision,0)
now=250;local oldp=pp;pp={x=5,y=2,z=6};localMove(pp,oldp);tick(300);eq(#calls,3)
q={x=10,y=2,z=6};list={c};settings.followz=true;tick(400);eq(calls[#calls][1],'legacy_follow')
following=true;tick(500);eq(#calls,4);following=false
settings.followz=false;name='Other';tick(600);eq(#calls,4)
name='Leader';walking=true;tick(700);eq(#calls,4);walking=false;tick(800);eq(#calls,5)
settings.followr=false;tick(900);eq(#calls,5);settings.followr=true;list={};tick(1000);eq(#calls,5)
list={c};tick(1100);eq(#calls,6);online=false;tick(1200);online=true;list={};tick(1300);eq(#calls,6)
list={c};tick(1400);eq(#calls,7);tick(1500);eq(#calls,8)
q={x=11,y=2,z=6};tick(1600);eq(#calls,8);tick(1700);eq(#calls,8)
tick(1800);eq(#calls,9);eq(service.walkStatus().streak,3)
pp={x=6,y=2,z=6};tick(1900);eq(#calls,10);eq(service.walkStatus().streak,1)
print('PASS: '..n..' follow client assertions')
