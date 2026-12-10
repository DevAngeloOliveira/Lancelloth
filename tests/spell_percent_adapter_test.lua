-- Run the actual client adapter function with simulated native boundaries.
local M=dofile('vBot/spell_registry.lua')
local R=M.new({})
local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local f=assert(io.open('vBot/vlib.lua','rb'));local src=f:read('*a');f:close()
local a=assert(src:find('        function API.canAttempt(spell, source)',1,true))
local b=assert(src:find('        function API.tryCast(spell, source, targetName)',a,true))
local create=assert((loadstring or load)('return function(registry,sync,arbitration,deferredSources,API)\n'..src:sub(a,b-1)..'\nreturn API end'))()
now=10;mana=function() return 1000 end
local online=true
local function sync() return online and R.sync('world:char',now,'world','char') end
assert(sync());assert(R.configure('fire',{manaCostPercent=20}));assert(R.configure('raw',{manaCost=500}))
Lancelloth={};local API=create(R,sync,nil,{}, {})
local function denied(spell,why)
  local ok,reason=API.canAttempt(spell,'combo');eq(ok,false);eq(reason,why)
end
manapercent=function() return 19 end;denied('fire','mana_percent')
manapercent=function() return 20 end;eq(API.canAttempt('fire','combo'),true)
manapercent=nil;denied('fire','mana_percent_unknown');eq(API.canAttempt('raw','combo'),true)
manapercent=function() error('unsupported') end;denied('fire','mana_percent_unknown');eq(API.canAttempt('raw','combo'),true)
manapercent=function() return 101 end;denied('fire','mana_percent_unknown')
manapercent=function() return 100 end
local calls=0
local arbitration={isEnabled=function() return true end,canAttempt=function(spell,source,preview)
  calls=calls+1;eq(spell,'fire');eq(source,'combo');eq(preview(),true);return false,'recovery_priority'
end}
Lancelloth.Recovery={hasDispatchableSpell=function() return true end}
API=create(R,sync,arbitration,{},{});denied('fire','recovery_priority');eq(calls,1)
manapercent=function() return 1 end;denied('fire','mana_percent');eq(calls,1)
online=false;denied('fire','offline')
print('PASS: '..n..' percentage adapter assertions')
