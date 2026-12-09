local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local online,shield,mp=true,false,80
local cura,fuga=true,true
local function rule(spell) return {spell=spell,origin='HP%',sign='<',value=70,enabled=true} end
local rules={healbot={rule('Heal'),rule('Mystic Defense'),rule('Unknown')},healbot2={rule('heal'),rule('Fuga')}}
rules.healbot[#rules.healbot+1]={spell='Disabled',enabled=false}
local costs={heal=5,['mystic defense']=10,fuga=0}
local calls=0
recoveryEngine={isFiniteNumber=function(x) return type(x)=='number' and x==x and math.abs(x)<math.huge end,validateRule=function(r) return r.origin=='HP%' end}
player={};g_game={isOnline=function() return online end}
function manapercent() return mp end
function hasManaShield() return shield end
Lancelloth={Recovery={isEnabled=function(k) if k=='healbot' then return cura end return fuga end,getRules=function(k) return rules[k] end},Spells={resolve=function(s,u) eq(u,'percent');calls=calls+1;return {manaCost=costs[s:lower()]} end}}
local f=assert(io.open('hp.lua','rb'));local src=f:read('*a');f:close()
local a=assert(src:find('-- Read-only context for Combo Lab.',1,true))
local b=assert(src:find('-- Optional named profiles:',a,true))
assert((loadstring or load)(src:sub(a,b-1)))()
local R=Lancelloth.Recovery
local s=R.resourceContext();eq(s.chakra,80);eq(s.manaShield,false);eq(s.cura,true);eq(s.fuga,true);eq(s.known,3);eq(s.unknown,1);eq(s.largestKnownCostPP,10);eq(calls,4)
shield=true;mp=0;cura=false;s=R.resourceContext();eq(s.manaShield,true);eq(s.chakra,0);eq(s.known,2);eq(s.unknown,0);eq(s.largestKnownCostPP,5)
Lancelloth.Spells=nil;s=R.resourceContext();eq(s.known,0);eq(s.unknown,2);eq(s.largestKnownCostPP,nil)
fuga=false;s=R.resourceContext();eq(s.known,0);eq(s.unknown,0);eq(s.largestKnownCostPP,nil)
mp=101;hasManaShield=nil;s=R.resourceContext();eq(s.chakra,nil);eq(s.manaShield,nil)
online=false;local v,e=R.resourceContext();eq(v,nil);eq(e,'offline')
print('PASS: '..n..' resource context assertions')
