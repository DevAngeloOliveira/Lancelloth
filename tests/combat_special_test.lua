local M=dofile('vBot/combat_special.lua')
local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local config={enabled=true,spell=' Special ',hp=30,range=5,cooldownMs=3000}
eq(M.fromLegacy(nil).enabled,false)
eq(M.fromLegacy({enabled=false,special=config}).enabled,false)
eq(M.fromLegacy({enabled=true,special=config}).enabled,true)
eq(M.fromLegacy({enabled=true,special={}}),nil)
eq(config.spell,' Special ')
local r=M.new(config);local id={};local t=0
local state={pz=false,sameFloor=true,hp=30,distance=5}
local sent=0
local function sync() return r.sync('world:char',id,t) end
local function allow() return true end
local function cast(s) eq(s,'Special');sent=sent+1;return true end
local function tick() return r.tick(state,t,allow,cast) end
eq(sync(),true);eq(tick(),false);t=4999;sync();eq(tick(),false)
t=5000;sync();state.hp=31;eq(tick(),false);state.hp=30
state.distance=6;eq(tick(),false);state.distance=5
state.sameFloor=false;eq(tick(),false);state.sameFloor=true
state.pz=true;eq(tick(),false);state.pz=false
local ok,why=r.tick(state,t,function() return false,'recovery_priority' end,cast);eq(ok,false);eq(why,'recovery_priority');eq(sent,0)
eq(tick(),true);eq(sent,1);eq(tick(),false);t=7999;sync();eq(tick(),false)
t=8000;sync();eq(r.tick(state,t,allow,function() error('native') end),false);eq(tick(),false)
t=11000;sync();eq(tick(),true);eq(sent,2)
id={};sync();eq(tick(),false);t=16000;sync();eq(tick(),true)
t=0;sync();eq(tick(),false);t=5000;sync();eq(tick(),true)
local snap=r.config();snap.enabled=false;eq(r.config().enabled,true);eq(r.configure(snap),true);sync();t=10000;sync();eq(tick(),false)
snap.enabled=true;snap.range=13;eq(r.configure(snap),false);eq(r.config().enabled,false)
eq(r.sync(nil,nil,t),false);eq(r.ready(state,t),false)
print('PASS: '..n..' combat special assertions')
