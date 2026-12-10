local M=dofile('vBot/walk_retry.lua')
local r=M.new();local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local id={};local p={x=1,y=2,z=7};local target=3;local phase=1
local function allow(t) return r.allow(id,target,phase,p,t) end
local function request(t) eq(allow(t),true);eq(r.reserve(),true) end
request(0);eq(r.status().due,100);eq(allow(99),false)
request(100);eq(r.status().due,350);eq(allow(200),false)
request(350);eq(r.status().due,850);eq(allow(849),false)
request(850);eq(r.status().due,1850);eq(allow(1849),false)
request(1850);eq(r.status().due,3850);eq(allow(3849),false)
request(3850);eq(r.status().due,5850);eq(r.status().streak,5)
eq(r.status().requests,6);eq(r.status().deferred,5)
p.x=2;request(3900);eq(r.status().streak,1);eq(r.status().due,4000)
target=4;request(3901);eq(r.status().streak,1)
phase=0;request(3902);eq(r.status().streak,1)
id={};request(3903);eq(r.status().streak,1)
request(0);eq(r.status().streak,1)
r.reset();eq(r.reserve(),false);eq(r.status().streak,0)
eq(r.allow(nil,3,1,p,0),false);eq(r.allow(id,nil,1,p,0),false);eq(r.allow(id,3,1,nil,0),false)
eq(r.allow(id,3,1,p,0/0),false);eq(r.allow(id,3,1,{x=math.huge,y=1,z=7},0),false)
request(0);local snapshot=r.status();snapshot.streak=99;eq(r.status().streak,1)
p.z=6;request(1);eq(r.status().streak,1)
print('PASS: '..n..' walk retry assertions')
