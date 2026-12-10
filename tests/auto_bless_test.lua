local M=dofile("vBot/auto_bless.lua")
local n,sent,warnings=0,0,0
local fail=false
local function eq(a,b) assert(a==b,tostring(a).." ~= "..tostring(b));n=n+1 end
local b=M.new(function() sent=sent+1;return not fail end,function() warnings=warnings+1 end)
local id={}
local function tick(t,mask,on) b.tick(on~=false,"world:char",id,t,mask) end
tick(0,0,false);tick(3000,0,false);eq(sent,0);eq(b.status(),"idle")
tick(4000,0);tick(5999,0);eq(sent,0);tick(6000,0);tick(6499,0);eq(sent,0)
tick(6500,0);eq(sent,1);eq(b.status(),"pending")
tick(7000,0);eq(sent,1);eq(b.observe("world:char",{},7000,"you already have all blessings."),false)
eq(b.observe("world:char",id,7000,"unrelated"),false);eq(b.observe("world:char",id,7000," You already have all blessings. "),true)
eq(b.status(),"reported");tick(15000,0);eq(sent,1);eq(warnings,0)
tick(16000,1);eq(b.status(),"protected");tick(16500,0);tick(17000,0);eq(sent,2)
tick(20000,0);eq(b.status(),"unconfirmed");eq(warnings,1);tick(30000,0);eq(sent,2);eq(warnings,1)
tick(31000,0,false);tick(32000,0);tick(34000,nil);tick(34500,0);tick(35000,0);eq(sent,3)
tick(35500,2);eq(b.status(),"protected");eq(warnings,1)
id={};tick(36000,0);tick(38000,0);tick(38500,0);eq(sent,4)
tick(0,0);eq(b.status(),"waiting");tick(2000,-1);tick(2500,0);tick(3000,0);eq(sent,5)
b.tick(true,nil,nil,3100,0);eq(b.status(),"idle")
fail=true;tick(4000,0);tick(6000,0);tick(6500,0);eq(sent,6);eq(b.status(),"unconfirmed");eq(warnings,2)
tick(12000,0);eq(sent,6)
print("PASS: "..n.." auto bless assertions")
