local M=dofile('vBot/attack_follow.lua')
local r=M.new();local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local id={};local p={x=1,y=1,z=7};local q={x=5,y=2,z=7};local up={x=5,y=2,z=6}
local function sync(t,c) return r.sync('world:char',id,c or 3,t) end
eq(r.destination(p),nil);eq(sync(0),true);eq(r.observe(4,q),false);eq(r.observe(3,q),true)
local d,precision=r.destination(p);eq(d.x,5);eq(precision,1);d.x=99;eq(r.destination(p).x,5)
eq(r.destination({x=4,y=2,z=7}),nil);r.reserve();eq(r.destination(p),nil);sync(99);eq(r.destination(p),nil);sync(100);eq(r.destination(p).x,5)
eq(r.move(4,q,up),false);eq(r.move(3,q,up),true);d,precision=r.destination(p);eq(d.z,7);eq(precision,0);eq(r.destination(q),nil)
sync(200);eq(r.move(3,up,{x=6,y=2,z=6}),true);eq(r.destination(p).z,7)
sync(5099);eq(r.destination(p).z,7);sync(5100);eq(r.destination(p),nil)
eq(r.observe(3,q),true);eq(r.destination(p).x,5);eq(r.observe(3,up),true);eq(r.destination(p).z,7)
r.localMove(q,up);eq(r.destination(p),nil);eq(r.destination(up),nil);eq(r.observe(3,{x=9,y=2,z=6}),true);eq(r.destination(up).x,9)
sync(5200,4);eq(r.destination(up),nil);eq(r.observe(3,q),false);eq(r.observe(4,q),true);eq(r.destination(p).x,5)
eq(r.sync('world:char',id,nil,5300),false);eq(r.destination(p),nil);eq(r.observe(4,q),false)
sync(5400,4);eq(r.destination(p),nil);eq(r.observe(4,q),true);id={};sync(5400,4);eq(r.destination(p),nil)
eq(r.observe(4,q),true);sync(0,4);eq(r.destination(p),nil);eq(r.observe(4,q),true);r.localMove(p,{x=100,y=1,z=7});eq(r.destination(p),nil)
eq(r.sync('world:char',id,4,0/0),false);eq(r.destination(p),nil)
print('PASS: '..n..' attack follow assertions')
