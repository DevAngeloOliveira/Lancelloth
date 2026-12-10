-- Regression: OTCv8's script environment exposes now, not necessarily g_clock.
local core=dofile("vBot/runtime_core.lua")
local M=dofile("vBot/runtime_bridge.lua")
local n=0
local function eq(a,b) assert(a==b,tostring(a).." ~= "..tostring(b));n=n+1 end
local p={getName=function() return "Ninja" end}
local pulse,hp,mp,online,ran,macros=nil,nil,nil,true,0,0
now=1000;g_clock=nil
g_game={isOnline=function() return online end,getLocalPlayer=function() return p end,getWorldName=function() return "World" end}
macro=function(interval,fn)
  eq(interval,50);macros=macros+1;pulse=fn
  return {setOn=function() end,setOff=function() end}
end
onPlayerHealthChange=function(fn) hp=fn end
onManaChange=function(fn) mp=fn end
local function install() return M.install({runtimeCore=core}) end
local rt=install()
eq(rt.capabilities().clockSource,"now");eq(rt.start(),true);eq(rt.start(),true);eq(macros,1)
eq(rt.status().session.character,"Ninja");eq(rt.status().hooks.health,true);eq(rt.status().hooks.mana,true)
local event
rt.on("player:health","test",function(v) event=v end)
hp(35);eq(event.percent,35)
rt.on("player:mana","test",function(v) event=v end)
mp(p,80,100,90,100);eq(event.mana,80);eq(event.maxMana,100)
eq(rt.register("recovery.events",{interval=50,handler=function() ran=ran+1 end}),true)
now=1049;pulse();eq(ran,0);now=1050;pulse();eq(ran,1)
now=0;pulse();eq(rt.status().tasks["recovery.events"],nil);eq(rt.stop(),true)
hp(20);eq(event.mana,80)
eq(rt.start(),true);eq(macros,1);eq(rt.stop(),true)
-- A valid native clock takes precedence; now is not mixed into its epoch.
local native=2000;g_clock={realMillis=function() return native end}
local direct=install();eq(direct.capabilities().clockSource,"g_clock.realMillis");eq(direct.start(),true)
eq(direct.register("task",{interval=50,handler=function() ran=ran+1 end}),true)
now=99999;pulse();eq(ran,1);native=2050;pulse();eq(ran,2);direct.stop()
-- An exposed but unusable native clock falls back to executor time.
g_clock={realMillis=function() error("not supported") end};now=10
local fallback=install();eq(fallback.capabilities().clockSource,"now");eq(fallback.start(),true);fallback.stop()
g_clock=nil;now=nil
local missing=install();local ok,why=missing.start();eq(ok,false);eq(why,"clock unavailable (g_clock.realMillis / now)")
now=10;local saved=g_game;g_game=nil
local noSession=install();ok,why=noSession.start();eq(ok,false);eq(why,"session API unavailable (g_game)")
g_game=saved;macro=nil
local noMacro=install();ok,why=noMacro.start();eq(ok,false);eq(why,"macro API unavailable")
print("PASS: "..n.." native clock assertions")
