local M=dofile('vBot/attack_follow_client.lua')
local nativeDofile=dofile;dofile=function(path) return nativeDofile(path:gsub('^/','')) end
local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local pp={x=1,y=1,z=7};local cp={x=5,y=2,z=7};local walking,pz,online,follow,route=false,false,true,false,false
local p={getName=function() return 'Me' end,getPosition=function() return pp end,isWalking=function() return walking end}
local c={getId=function() return 3 end,getPosition=function() return cp end,getHealthPercent=function() return 100 end}
local target=c;local calls={};local tick,change,move,localMove
now=0;g_game={isOnline=function() return online end,getLocalPlayer=function() return p end,getAttackingCreature=function() return target end,isFollowing=function() return follow end,attack=function() error('unexpected attack') end}
CaveBot={isOn=function() return route end};TargetBot={isOn=function() return false end};isInPz=function() return pz end;autoWalk=function() end
macro=function(ms,fn) eq(ms,100);tick=fn;return {} end
onAttackingCreatureChange=function(fn) change=fn end;onCreaturePositionChange=function(fn) move=fn end;onPlayerPositionChange=function(fn) localMove=fn end
warn=function(s) error(s) end
Lancelloth.Movement={isEnabled=function() return true end,dispatch=function(owner,fn,q,range,opts) calls[#calls+1]={owner,q,opts.precision};return true end}
local settings={attackFollowTotal=false};local service=M.install(settings);eq(service,M.install(settings));eq(service.active(),false)
local function step(t) now=t;tick() end
step(0);eq(#calls,0);settings.attackFollowTotal=true;step(100);eq(#calls,1);eq(calls[1][1],'attack_follow_total');eq(calls[1][3],1)
step(150);eq(#calls,1);now=200;local old=cp;cp={x=5,y=2,z=6};move(c,cp,old);step(200);eq(#calls,2);eq(calls[2][3],0)
now=250;local oldp=pp;pp={x=5,y=2,z=6};localMove(pp,oldp);step(300);eq(#calls,2)
cp={x=10,y=2,z=6};step(400);eq(#calls,3);target=nil;change(nil,c);step(500);eq(#calls,3)
target=c;change(c,nil);settings.followr=true;step(600);eq(#calls,3);settings.followr=false;route=true;step(700);eq(#calls,3);route=false
follow=true;step(800);eq(#calls,3);follow=false;pz=true;step(900);eq(#calls,3);pz=false;walking=true;step(1000);eq(#calls,3);walking=false
step(1100);eq(#calls,4);online=false;step(1200);eq(#calls,4);online=true;step(1300);eq(#calls,5)
settings.attackFollowTotal=false;step(1400);eq(#calls,5);eq(service.active(),false)
settings.attackFollowTotal=true;step(1500);eq(#calls,6);step(1600);eq(#calls,7)
cp={x=11,y=2,z=6};step(1700);eq(#calls,7);step(1800);eq(#calls,7)
step(1900);eq(#calls,8);eq(service.walkStatus().streak,3)
pp={x=6,y=2,z=6};step(2000);eq(#calls,9);eq(service.walkStatus().streak,1)
print('PASS: '..n..' attack follow adapter assertions')
