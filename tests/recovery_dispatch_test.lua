local M=dofile("vBot/recovery_dispatch.lua")
local n=0
local function eq(a,b) assert(a==b,tostring(a).." ~= "..tostring(b));n=n+1 end
local t,eligible,fail=0,false,false
local calls={spell=0,item=0}
local d
local errors=0
d=M.new(function(k)
  calls[k]=calls[k]+1
  eq(d.legacy(k),false) -- same resource cannot reenter
  if fail then error("dispatch failed") end
  return eligible
end,function() return t end,function() errors=errors+1 end)
eq(d.legacy("spell"),false);eq(calls.spell,1)
d.notify();eligible=true;d.pulse();eq(calls.spell,1);eq(calls.item,1)
t=50;d.pulse();eq(calls.spell,2);eq(d.legacy("spell"),false)
d.notify();t=100;d.pulse();eq(calls.spell,2);eq(calls.item,1)
t=150;d.pulse();eq(calls.spell,3);eq(d.legacy("spell"),false)
t=500;d.pulse();eq(calls.item,2);eq(d.legacy("item"),false)
eq(d.status().attempts,4);eq(d.status().events,2)
t=550;fail=true;eq(d.legacy("spell"),false);eq(errors,1)
t=600;d.notify();d.pulse();eq(calls.spell,4)
t=650;fail=false;d.pulse();eq(calls.spell,5)
t=0;eq(d.legacy("spell"),true);eq(calls.spell,6)
d.reset();eq(d.legacy("spell"),true);eq(calls.spell,7)
local s=d.status();s.attempts=999;eq(d.status().attempts,7)
eq(d.legacy("invalid"),false)
print("PASS: "..n.." recovery dispatch assertions")
