local M=dofile('vBot/attack_follow.lua')
local r=M.new();local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local id={};local p={x=1,y=1,z=7};local q={x=2,y=1,z=7};local up={x=2,y=1,z=6}
local function sync(t,c) return r.sync('world:char',id,c,t) end
eq(sync(0,1),true);eq(r.observe(1,q),true);eq(r.crossing(p),nil)
eq(r.move(1,q,up),true);local d,z=r.crossing(p);eq(d.x,2);eq(z,6);d.x=999;eq(r.crossing(p).x,2)
eq(r.crossing(q).x,2);eq(r.destination(q),nil);eq(r.crossing(up),nil)
r.reserve();eq(r.crossing(q),nil);sync(100,1);eq(r.crossing(q).x,2)
eq(r.observe(1,{x=3,y=1,z=6}),true);eq(r.crossing(p).x,2)
sync(4999,1);eq(r.crossing(p).x,2);sync(5000,1);eq(r.crossing(p),nil)
eq(r.observe(1,q),true);eq(r.observe(1,up),true);eq(r.crossing(p).x,2)
r.localMove(q,up);eq(r.crossing(p),nil);eq(r.observe(1,q),true);eq(r.observe(1,up),true);sync(5001,2);eq(r.crossing(p),nil)
eq(r.observe(2,q),true);eq(r.move(2,q,up),true);eq(sync(5002,nil),false);eq(r.crossing(p),nil)
print('PASS: '..n..' attack crossing assertions')
