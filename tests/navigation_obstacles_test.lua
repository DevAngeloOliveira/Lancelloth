local M=dofile('vBot/navigation_obstacles.lua')
local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local p={x=10,y=10,z=7}
local function at(x,y,z) return {x=x,y=y,z=z or 7} end
local function known(...) local entries={...};return function(q) for _,e in ipairs(entries) do if q.x==e.x and q.y==e.y and q.z==e.z then return true end end end end
local q,why=M.adjacent(p,known(p,at(11,10)));eq(q.x,10);eq(why,nil);q.x=99;eq(p.x,10)
q,why=M.adjacent(p,known(at(11,10)));eq(q.x,11);eq(q.y,10);eq(why,nil)
q,why=M.adjacent(p,known(at(11,10),at(9,9)));eq(q,nil);eq(why,'ambiguous')
q,why=M.adjacent(p,known(at(11,10,6)));eq(q,nil);eq(why,'not_found')
eq(M.adjacent(nil,known()),nil);eq(M.adjacent(at(0/0,1),known()),nil)
eq(M.doorBetween(p,at(12,10)).x,11);eq(M.doorBetween(p,at(8,10)).x,9)
eq(M.doorBetween(p,at(10,12)).y,11);eq(M.doorBetween(p,at(10,8)).y,9)
eq(M.doorBetween(p,at(12,11)),nil);eq(M.doorBetween(p,at(12,12)),nil);eq(M.doorBetween(p,at(13,10)),nil);eq(M.doorBetween(p,at(12,10,6)),nil)
local door=at(11,10);local after=at(12,10)
eq(M.beforeDoor(p,door,after),true);eq(M.beforeDoor(after,door,after),false);eq(M.beforeDoor(door,door,after),false);eq(M.beforeDoor(at(10,10,6),door,after),false)
eq(M.doorAction(p,door,true,false,true),'use');eq(M.doorAction(at(8,10),door,true,false,true),'approach')
eq(M.doorAction(door,door,true,false,true),nil);eq(M.doorAction(p,door,true,true,true),nil);eq(M.doorAction(p,door,false,false,true),nil);eq(M.doorAction(p,door,true,false,false),nil);eq(M.doorAction(p,door,nil,false,true),nil)
local tracker=dofile('vBot/attack_follow.lua').new();local id={}
tracker.sync('world:char',id,3,0);tracker.observe(3,p);eq(tracker.door(p),nil)
eq(tracker.move(3,p,after),true);eq(tracker.door(p).x,11);eq(tracker.door(after),nil)
tracker.reserve();eq(tracker.door(p),nil);tracker.sync('world:char',id,3,100);eq(tracker.door(p).x,11)
tracker.sync('world:char',id,3,2000);eq(tracker.door(p),nil)
tracker.move(3,p,after);tracker.sync('world:char',id,4,2100);eq(tracker.door(p),nil)
tracker.move(4,p,after);tracker.move(4,after,at(12,10,6));eq(tracker.door(p),nil)
tracker.move(4,p,after);tracker.localMove(p,at(100,10));eq(tracker.door(p),nil)
tracker.move(4,p,after);tracker.sync('world:char',id,nil,2200);eq(tracker.door(p),nil)
print('PASS: '..n..' navigation obstacle assertions')
