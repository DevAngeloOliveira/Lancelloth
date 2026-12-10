local M=dofile('vBot/movement_coordinator.lua')
local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local gate=M.new();local id={}
local ctx={id=id,time=100,routeBusy=false,nativeFollow=false,legacyFollow=false}
local calls=0
local function action(x) calls=calls+1;return x end
local function dispatch(owner,fn,...) return gate.dispatch(ctx,owner,fn or action,...) end
local function deny(owner,reason,fn)
  local ok,why=dispatch(owner,fn);eq(ok,false);eq(why,reason)
end
deny('unknown','invalid_owner');deny('ndbo_follow','invalid_callback',true)
local ok,result=dispatch('ndbo_follow',action,'walk');eq(ok,true);eq(result,'walk');eq(calls,1)
deny('legacy_follow','same_cycle');deny('ndbo_dodge','same_cycle')
ctx.time=101;ctx.routeBusy=true;deny('ndbo_stairs','route_busy');eq(dispatch('legacy_follow'),true)
ctx.time=102;ctx.routeBusy=nil;deny('ndbo_follow','route_busy');ctx.routeBusy=false
ctx.nativeFollow=true;deny('ndbo_dodge','native_follow');deny('legacy_follow_attack','native_follow')
ctx.nativeFollow=nil;deny('ndbo_stairs','native_follow');ctx.nativeFollow=false
ctx.legacyFollow=true;deny('ndbo_follow','legacy_follow');eq(dispatch('ndbo_stairs'),true)
ctx.time=103;ctx.legacyFollow=nil;deny('ndbo_follow','legacy_follow');ctx.legacyFollow=false
ok,result=dispatch('legacy_follow_attack',action,false);eq(ok,true);eq(result,false);deny('ndbo_follow','same_cycle')
ctx.id={};eq(dispatch('ndbo_follow'),true);ctx.time=0;eq(dispatch('ndbo_follow'),true)
ctx.time=1;deny('ndbo_dodge','dispatch_failed',function() error('native') end);deny('ndbo_stairs','same_cycle');eq(gate.status().errors,1)
ctx.time=2;eq(dispatch('ndbo_stairs',function() deny('legacy_follow','reentrant');return true end),true)
ctx.id=nil;deny('ndbo_follow','offline');eq(gate.status().lastOwner,nil)
ctx.id=id;ctx.time=3;eq(dispatch('ndbo_follow'),true);eq(gate.status().lastOwner,'ndbo_follow')
local bound=M.bind(function() return ctx end)
eq(bound.isEnabled(),true);eq(bound.dispatch('ndbo_follow',action),true);bound.setEnabled(false);eq(bound.isEnabled(),false)
ok,result=bound.dispatch('ndbo_follow',action);eq(ok,false);eq(result,'disabled');bound.setEnabled(true);eq(bound.dispatch('ndbo_follow',action),true)
local fail=M.bind(function() error('context') end);ok,result=fail.dispatch('ndbo_follow',action);eq(ok,false);eq(result,'offline')
-- Native adapter boundaries, including route APIs absent and legacy follow switch.
now=50;local p={};g_game={isOnline=function() return true end,getLocalPlayer=function() return p end,isFollowing=function() return false end}
CaveBot={isOn=function() return false end};TargetBot={isOn=function() return false end}
local ns={LegacyFollowActive=function() return false end};local a=M.install(ns);eq(a,M.install(ns));eq(a.dispatch('ndbo_follow',action),true)
now=51;TargetBot.isOn=function() return true end;ok,result=a.dispatch('ndbo_dodge',action);eq(ok,false);eq(result,'route_busy')
now=52;TargetBot=nil;ok,result=a.dispatch('ndbo_follow',action);eq(ok,false);eq(result,'route_busy');eq(a.dispatch('legacy_follow_attack',action),true)
now=53;g_game.isOnline=function() return false end;ok,result=a.dispatch('legacy_follow',action);eq(ok,false);eq(result,'offline')
ctx.id=id;ctx.time=200;ctx.routeBusy=false;ctx.nativeFollow=false;ctx.legacyFollow=false;ctx.attackFollow=true
deny('ndbo_follow','attack_follow');eq(dispatch('attack_follow_total'),true);deny('attack_follow_total','same_cycle')
ctx.time=201;ctx.routeBusy=true;deny('attack_follow_total','route_busy');ctx.routeBusy=false
ctx.nativeFollow=true;deny('attack_follow_total','native_follow');ctx.nativeFollow=false
ctx.legacyFollow=true;deny('attack_follow_total','legacy_follow');ctx.legacyFollow=false
ctx.attackFollow=false;deny('attack_follow_total','attack_follow_disabled');eq(dispatch('ndbo_follow'),true)
print('PASS: '..n..' movement coordinator assertions')
