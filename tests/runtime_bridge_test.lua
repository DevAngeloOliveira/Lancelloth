local core=dofile("vBot/runtime_core.lua")
local M=dofile("vBot/runtime_bridge.lua")
local n=0
local function eq(a,b) assert(a==b,tostring(a).." ~= "..tostring(b));n=n+1 end
local now,p,online=0,{},true
local starts,stops,macros,registrations,ran=0,0,0,0,0
local pulse,health,events
local env={clock=function() return now end,session=function() if online then return {identity=p,character="Ninja",world="NDBO"} end end,
  macro=function(ms,fn) eq(ms,50);macros=macros+1;pulse=fn;return {setOn=function() starts=starts+1 end,setOff=function() stops=stops+1 end} end,
  health=function(fn) registrations=registrations+1;health=fn end,
  mana=function() error("unsupported callback") end}
local rt=M.new(core,env)
eq(rt.status().active,false);eq(macros,0);eq(registrations,0);eq(rt.capabilities().health,true);eq(rt.capabilities().position,false)
eq(rt.register("x",{}),false)
rt.on("player:health","test",function(e) events=e end)
eq(rt.start(),true);eq(rt.start(),true);eq(macros,1);eq(starts,1);eq(registrations,1)
eq(rt.status().hooks.health,true);eq(rt.status().hooks.mana,false)
local gen=rt.status().generation;eq(rt.status().session.character,"Ninja")
health({percent=42});eq(events.percent,42);eq(events.generation,gen)
eq(rt.register("job",{interval=50,handler=function() ran=ran+1 end}),true)
now=50;pulse();eq(ran,1)
online=false;now=100;pulse();eq(rt.status().session,nil);eq(rt.status().tasks.job,nil);eq(ran,1)
health({percent=10});eq(events.percent,42)
online=true;now=150;pulse();eq(rt.status().generation,gen+2)
eq(rt.register("job",{interval=50,handler=function() ran=ran+1 end}),true)
p={};now=200;pulse();eq(rt.status().tasks.job,nil);eq(ran,1)
eq(rt.register("job",{interval=50,handler=function() ran=ran+1 end}),true)
now=0;pulse();eq(rt.status().tasks.job,nil);eq(ran,1)
eq(rt.stop(),true);eq(rt.stop(),true);eq(stops,1);health({percent=1});eq(events.percent,42)
eq(rt.start(),true);eq(macros,1);eq(registrations,1);eq(starts,2)
health({percent=66});eq(events.percent,66);eq(rt.status().events["player:health"],2)
local snap=rt.status();snap.events["player:health"]=999;eq(rt.status().events["player:health"],2)
eq(rt.offOwner("test"),1);health({percent=77});eq(events.percent,66)
eq(M.new(core,{}).start(),false)
local ns={runtimeCore=core};eq(M.install(ns),M.install(ns));eq(ns.Runtime.status().active,false)
print("PASS: "..n.." runtime bridge assertions")
