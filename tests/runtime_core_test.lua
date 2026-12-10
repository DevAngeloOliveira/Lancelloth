local M=dofile("vBot/runtime_core.lua")
local n=0
local function eq(a,b) assert(a==b,tostring(a).." ~= "..tostring(b));n=n+1 end
local errors,trace=0,{}
local bus=M.newEventBus({maxDepth=2,onError=function() errors=errors+1 end})
local token=bus.on("hp","low",function() trace[#trace+1]="low" end,0)
bus.on("hp","high",function(v) trace[#trace+1]=v;bus.off(token);bus.on("hp","late",function() trace[#trace+1]="late" end);error("fault") end,10)
local a,b=bus.emit("hp","high")
eq(a,0);eq(b,1);eq(errors,1);eq(table.concat(trace,","),"high")
eq(bus.offOwner("high"),1)
eq(bus.emit("hp"),1);eq(table.concat(trace,","),"high,late")
eq(bus.offOwner("late"),1);eq(bus.emit("hp"),0)
bus.on("recursive","r",function(v) if v==2 then eq(bus.emit("recursive",3),nil) else eq(bus.emit("recursive",2),1) end end)
eq(bus.emit("recursive",1),1)
bus.close();bus.close();eq(bus.emit("hp"),nil);eq(bus.on("hp","x",function() end),nil)
local time=0
local s=M.newScheduler({clock=function() return time end,budgetMs=5,maxHandlers=2,agingMs=100,onError=function() errors=errors+1 end})
local order={}
eq(s.register("slow",{interval=50,priority=0,handler=function() order[#order+1]="slow" end}),true)
eq(s.register("high",{interval=50,priority=10,handler=function() order[#order+1]="high";time=time+6 end}),true)
eq(s.register("high",{interval=1,handler=function() end}),false)
eq(s.tick(),0);time=50;eq(s.tick(),1);eq(table.concat(order,","),"high")
time=57;eq(s.tick(),1);eq(table.concat(order,","),"high,slow")
time=1000;eq(s.tick(),1);eq(s.snapshot().high.count,2)
time=1007;eq(s.tick(),1);eq(s.snapshot().slow.count,2)
eq(s.tick(),0);eq(s.snapshot().high.maxMs,6)
time=0;local c,why=s.tick();eq(c,0);eq(why,"clock reset")
time=49;eq(s.tick(),0)
eq(s.unregister("high"),true)
eq(s.register("bad",{interval=1,priority=100,handler=function() error("bad") end}),true)
time=50;eq(s.tick(),2);eq(s.snapshot().bad.enabled,false);eq(errors,2)
local snapshot=s.snapshot();snapshot.bad.enabled=true;eq(s.snapshot().bad.enabled,false)
eq(s.register("new",{interval=1,priority=10,handler=function() eq(s.tick(),nil);eq(s.reset(),false);s.unregister("slow") end}),true)
time=51;eq(s.tick(),1);eq(s.snapshot().slow,nil)
s.close();s.close();eq(s.tick(),nil);eq(s.register("x",{interval=1,handler=function() end}),false)
local t=0
local aging=M.newScheduler({clock=function() return t end,maxHandlers=1,agingMs=10})
local seen=0
aging.register("low",{interval=10,priority=0,handler=function() seen=seen+1 end})
aging.register("high",{interval=10,priority=2,handler=function() end})
for i=1,5 do t=i*10;aging.tick() end
eq(seen>0,true)
print("PASS: "..n.." runtime core assertions")
