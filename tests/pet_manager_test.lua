local M=dofile('vBot/pet_manager.lua')
local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local c=M.defaults();eq(c.enabled,false);eq(M.validate(c).pet.item,0)
c.enabled=true;c.pet={enabled=true,name='Pet',item=15966,absentMs=500,cooldownMs=1000,waitMs=2000}
c.summon1={enabled=true,name='Alpha',spell='Fire',count=2,absentMs=500,cooldownMs=1000}
c.summon2={enabled=true,name='Beta',spell='Ice',count=1,absentMs=500,cooldownMs=1000}
c.loginProtectionMs=1000;c.summonPriorityMs=500
local legacy={enabled=true,name='Legacy',spell='Old',count=1,absentMs=500,cooldownMs=10000}
local r=M.new(c);local id={};local counts={};local log={};local blocked=false
local function tick(t)
  r.sync('world:char',id,t)
  return r.tick(counts,legacy,function() return not blocked end,function(k,v) log[#log+1]=k;return true end)
end
eq(r.active(legacy),true);eq(tick(0),false);eq(tick(999),false);eq(tick(1000),false);eq(tick(1499),false)
eq(tick(1500),true);eq(log[1],'pet');eq(tick(1500),true);eq(log[2],'summon1');eq(tick(1500),false)
eq(tick(1999),false);eq(tick(2000),true);eq(log[3],'summon2')
eq(tick(2500),true);eq(log[4],'legacy');eq(tick(2999),false)
counts.alpha=2;counts.beta=1;eq(tick(3000),false);eq(tick(3499),false);eq(tick(3500),true);eq(log[5],'pet')
counts.pet=1;counts.alpha=1;eq(tick(3600),false);blocked=true;eq(tick(4100),false);blocked=false;eq(tick(4100),true);eq(log[6],'summon1')
counts=nil;eq(tick(4200),false);counts={pet=1,alpha=1,beta=1,legacy=1};eq(tick(5100),false);eq(tick(5599),false);eq(tick(5600),true)
local copy=r.config();copy.summon2.name='ALPHA';eq(r.configure(copy),false);eq(r.config().summon2.name,'Beta')
copy=r.config();copy.enabled=false;eq(r.configure(copy),true);eq(r.active(nil),false);eq(r.active(legacy),true)
copy.enabled=true;eq(r.configure(copy),true);legacy.name='Alpha';legacy.spell='Fire';counts={pet=1,alpha=2,beta=1};eq(tick(7000),false);eq(tick(7500),false)
id={};counts={};eq(tick(8000),false);eq(tick(8999),false);eq(tick(9000),false);eq(tick(9500),true);eq(log[#log],'pet')
eq(tick(0),false);eq(r.sync(nil,nil,1),false);eq(r.tick({},legacy,function() return true end,function() return true end),false)
local old=M.defaults();old.enabled=true;old.summon1=c.summon1;old.pet=c.pet
local migrated=assert(M.migrate(old));eq(migrated.enabled,true);eq(migrated.pet.item,15966);eq(migrated.summon1.count,2);eq(M.migrate({}),nil)
local f=M.new(c);f.sync('a',id,0);f.sync('a',id,1000);f.tick({},nil,function() return true end,function() return true end);f.sync('a',id,1500)
local attempted,why=f.tick({},nil,function() return true end,function() error('native') end);eq(attempted,true);eq(why,'unconfirmed')
print('PASS: '..n..' pet manager assertions')
