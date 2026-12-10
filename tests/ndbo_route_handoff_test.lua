-- Real CaveBot loop; client events and waypoint callbacks are controlled fixtures.
local f=assert(io.open('cavebot/cavebot.lua','rb'))
local src=f:read('*a'); f:close()
local a=assert(src:find('local actionRetries = 0',1,true))
local b=assert(src:find('-- Lancelloth F9',a,true))
local checks=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));checks=checks+1 end
local first,second={action='goto',value='A'},{action='buysupplies',value='B'}
local rows,focus={first,second},first
local active,allow,walking,busy=false,false,false,false
local calls,resets,attempts,paused={},0,0,0
local tick
now=0
ui={list={getChildCount=function() return #rows end,getFocusedChild=function() return focus end,
  getFirstChild=function() return rows[1] end,getChildByIndex=function(_,i) return rows[i] end,
  getChildIndex=function(_,r) for i,v in ipairs(rows) do if v==r then return i end end end,
  focusChild=function(_,r) focus=r end}}
CaveBot={Actions={},resetWalking=function() resets=resets+1 end,doWalking=function() return walking end,setOff=function() paused=paused+1 end}
CaveBot.Actions['goto']={callback=function(v,r,prev) calls[#calls+1]={v,r,prev};return r==0 and 'retry' or true end}
CaveBot.Actions.buysupplies={callback=function(v,r,prev) calls[#calls+1]={v,r,prev};return true end}
TargetBot={isActive=function() return active end,isCaveBotActionAllowed=function() return allow end}
Lancelloth={InventoryGate={isEnabled=function() return true end,dispatch=function(owner,name,ms,fn) attempts=attempts+1;if busy then return false,'busy' end;return true,fn() end}}
function warn() error('unexpected warning') end
function macro(ms,cb) eq(ms,20);tick=cb;return {} end
assert((loadstring or load)(src:sub(a,b-1)))()
tick();eq(#calls,1);eq(calls[1][2],0);eq(focus,first)
active=true;tick();tick();eq(#calls,1);eq(focus,first);eq(resets,3)
active=false;walking=true;tick();eq(#calls,1);eq(focus,first)
walking=false;tick();eq(#calls,2);eq(calls[2][2],1);eq(focus,second)
busy=true;tick();eq(#calls,2);eq(focus,second);eq(attempts,1)
busy=false;tick();eq(#calls,3);eq(calls[3][2],0);eq(focus,first)
active=true;allow=true;tick();eq(#calls,4);eq(focus,first)
allow=false;tick();eq(#calls,4);eq(focus,first)
eq(paused,0)
print('PASS ndbo_route_handoff: '..checks..' assertions')
