local M=dofile('vBot/combat_special_list.lua')
local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local a={enabled=true,spell='Fire',hp=50,range=5,cooldownMs=3000,target='both'}
local b={enabled=true,spell='Ice',hp=50,range=5,cooldownMs=1000,target='player'}
local root=assert(M.migrate(a,4));eq(#root.slots[1],0);eq(root.slots[4][1].spell,'Fire');eq(root.slots[4][1].target,'both')
local r=M.new(root);eq(r.replace(4,{a,b}),true);eq(r.replace(5,{a}),true);eq(r.replace(4,{a,a}),false);eq(#r.config().slots[4],2)
local id={};local state={pz=false,sameFloor=true,hp=40,distance=3,target='player'};local sent={}
local function tick(i,t,allow,cast)
  r.sync('World:Char',id,t)
  return r.tick(i,state,t,allow or function() return true end,cast or function(s) sent[#sent+1]=s;return true end)
end
eq(tick(4,0),false);eq(tick(4,4999),false);eq(tick(4,5000),true);eq(sent[1],'Fire')
eq(tick(4,5150),true);eq(sent[2],'Ice');eq(tick(5,5300),false);eq(tick(4,5300),false)
state.target='monster';eq(tick(4,6200),false);state.target='player'
local ok,why=tick(4,6200,function() return false,'recovery_priority' end);eq(ok,false);eq(why,'recovery_priority');eq(tick(4,6200),true);eq(sent[3],'Ice')
eq(tick(5,8000),true);eq(sent[4],'Fire');eq(r.replace(4,{b,a}),true);eq(tick(4,8150),true);eq(sent[5],'Ice');eq(tick(4,8300),false)
state.hp=51;eq(tick(4,12000),false);state.hp=0;eq(tick(4,12000),false);state.hp=40;state.distance=6;eq(tick(4,12000),false);state.distance=3
state.pz=true;eq(tick(4,12000),false);state.pz=false;state.sameFloor=false;eq(tick(4,12000),false);state.sameFloor=true
local s=r.config();s.slots[4][1].spell='other';eq(r.config().slots[4][1].spell,'Ice')
id={};eq(tick(4,12000),false);eq(tick(4,17000),true);eq(sent[6],'Ice');eq(tick(4,17150,nil,function() error('native') end),false);eq(tick(5,17300),false)
eq(tick(4,0),false);eq(tick(4,5000),true);eq(r.sync(nil,nil,5100),false);eq(r.tick(4,state,5200,function() return true end,function() return true end),false)
local bad=r.config();bad.slots[11]={};eq(M.validate(bad),nil);eq(M.rule({}),nil);eq(M.migrate({enabled=false,spell=''},1).slots[1][1],nil)
print('PASS: '..n..' special list assertions')
