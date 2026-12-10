local M=dofile('vBot/follow_tracker.lua')
local r=M.new();local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local id={};local p={x=1,y=1,z=7};local q={x=5,y=2,z=7};local up={x=5,y=2,z=6}
local function sync(t,n,m) return r.sync('world:char',id,n or 'Leader',m or 'walk',t) end
eq(r.destination(p),nil);eq(sync(0),true);eq(r.observe(1,'Other',q,0),false)
eq(r.observe(1,' LEADER ',q,0),true);local d,precision=r.destination(p);eq(d.x,5);eq(precision,1)
d.x=999;eq(r.destination(p).x,5);eq(r.destination({x=4,y=2,z=7}),nil)
eq(sync(100),true);eq(r.move(2,'Leader',q,up,100),false);eq(r.move(1,'Leader',q,up,100),true)
d,precision=r.destination(p);eq(d.z,7);eq(precision,0);eq(r.destination(q),nil);eq(r.destination(up),nil)
eq(sync(110),true);eq(r.move(1,'Leader',up,{x=6,y=2,z=6},110),true);eq(r.destination(p).z,7)
r.localMove(q,up);eq(r.destination(p),nil);eq(r.observe(1,'Leader',up,110),true);eq(r.destination(p),nil)
eq(sync(200),true);eq(r.observe(1,'Leader',q,200),true);eq(r.destination(p).x,5)
eq(sync(5199),true);eq(r.destination(p).x,5);eq(sync(5200),true);eq(r.destination(p),nil)
eq(r.observe(1,'Leader',q,5200),true);eq(sync(5300,'Other'),true);eq(r.destination(p),nil)
eq(r.observe(1,'Leader',q,5300),false);eq(r.observe(3,'Other',q,5300),true);eq(sync(5400,'Other','native'),true);eq(r.destination(p),nil)
eq(r.observe(3,'Other',q,5400),true);eq(sync(5500,'Other','walk'),true);eq(r.destination(p),nil)
eq(r.observe(3,'Other',q,5500),true);id={};eq(sync(5500,'Other'),true);eq(r.destination(p),nil)
eq(r.observe(3,'Other',q,5500),true);eq(sync(0,'Other'),true);eq(r.destination(p),nil)
eq(r.observe(3,'Other',q,0),true);r.localMove(p,{x=100,y=100,z=7});eq(r.destination(p),nil)
eq(r.observe(3,'Other',q,0),true);r.localMove(p,{x=2,y=2,z=7});eq(r.destination(p).x,5)
eq(r.sync(nil,nil,'Other','walk',1),false);eq(r.destination(p),nil);eq(r.observe(3,'Other',q,1),false)
print('PASS: '..n..' follow tracker assertions')
