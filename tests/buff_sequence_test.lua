-- Execute only the actual buff block from hp.lua with controlled client boundaries.
local f=assert(io.open('hp.lua','rb'));local s=f:read('*a');f:close()
local a=assert(s:find('-- One cancellable sequence,',1,true))
local b=assert(s:find('bufficon = addIcon("Buff"',a,true))
local checks=0
local function eq(x,y) assert(x==y,tostring(x)..' ~= '..tostring(y));checks=checks+1 end
local on,online,pz,party,character=true,true,false,false,'A'
local worker,casts=nil,{}
local env={now=0,storage={buff='one',buff2='two',buff3='three'},player={getName=function() return character end},
  g_game={isOnline=function() return online end,getWorldName=function() return 'world' end},
  isInPz=function() return pz end,hasPartyBuff=function() return party end,
  say=function(spell) casts[#casts+1]=spell end,
  schedule=function() error('buff must not schedule callbacks') end,
  macro=function(_,name,fn)
    if type(name)=='function' then worker=name;return {} end
    return {isOn=function() return on end}
  end}
setmetatable(env,{__index=_G})
local chunk
if setfenv then chunk=assert(loadstring(s:sub(a,b-1)));setfenv(chunk,env)
else chunk=assert(load(s:sub(a,b-1),'buff_sequence','t',env)) end
chunk()
local function tick(t) env.now=t;worker() end
tick(0);eq(casts[1],'one');tick(1000);eq(#casts,1);tick(1200);eq(casts[2],'two');tick(1400);eq(casts[3],'three')
tick(2300);eq(#casts,3);tick(2400);eq(casts[4],'one')
on=false;tick(2500);tick(3600);eq(#casts,4)
on=true;tick(3700);eq(casts[5],'one');character='B';tick(4900);eq(casts[6],'one')
pz=true;tick(5000);tick(6100);eq(#casts,6)
pz=false;party=true;tick(6200);eq(#casts,6);party=false;tick(6300);eq(casts[7],'one')
env.storage.buff2='changed';tick(7500);eq(#casts,7);tick(7600);eq(casts[8],'one');tick(8800);eq(casts[9],'changed')
online=false;tick(8900);tick(9000);eq(#casts,9);online=true;tick(9100);eq(casts[10],'one')
env.Lancelloth={Spells={tryCast=function(spell,source) eq(source,'buff');casts[#casts+1]=spell;return true end}}
tick(10300);eq(casts[11],'changed');tick(10500);eq(casts[12],'three')
print('PASS: '..checks..' buff sequence assertions')
