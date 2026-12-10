local M=dofile('vBot/recovery_regen.lua')
local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local c={enabled=true,big=' Big ',resurrection='Res',hp=99,bigMs=1000,resurrectionMs=2000}
eq(M.fromLegacy(nil).enabled,false)
eq(M.fromLegacy({enabled=false,regen=c}).enabled,false)
eq(M.fromLegacy({enabled=true,regen=c}).enabled,true)
eq(c.big,' Big ')
eq(M.fromLegacy({enabled=true,regen={}}),nil)
local r=M.new(c);local id={};local t=0
local function select() return r.select(80,t) end
local function attempt() return r.attempt(80,t,function() return true end) end
local function sync() return r.sync('world:char',id,t) end
eq(sync(),true);eq(select(),nil);t=5000;sync();eq(select(),'Big');eq(r.select(100,t),nil)
eq(attempt(),true);eq(attempt(),false);eq(r.echo('Res',t),false);eq(r.echo(' big ',t),true)
t=5999;sync();eq(select(),nil);t=6000;sync();eq(select(),'Big');eq(attempt(),true);eq(r.echo('Big',t),true)
t=7000;sync();eq(select(),'Res');eq(attempt(),true);eq(r.echo('Res',t),true)
t=8999;sync();eq(select(),nil);t=9000;sync();eq(select(),'Big');eq(attempt(),true)
t=11001;sync();eq(select(),'Big');eq(r.echo('Big',t),false)
eq(r.attempt(80,t,function() return false end),true);eq(select(),nil);t=11301;sync();eq(select(),'Big')
id={};sync();eq(select(),nil);t=16301;sync();eq(select(),'Big')
t=0;sync();eq(select(),nil);t=5000;sync();eq(select(),'Big')
local snap=r.config();snap.enabled=false;eq(r.config().enabled,true);eq(r.configure(snap),true);eq(select(),nil)
snap.enabled=true;snap.big='';eq(r.configure(snap),true);sync();t=10000;sync();eq(select(),'Res');eq(attempt(),true);eq(r.echo('Res',t),true);t=12000;sync();eq(select(),'Res')
snap.resurrection='';eq(r.configure(snap),false);eq(r.config().resurrection,'Res')
print('PASS: '..n..' dual regen assertions')
