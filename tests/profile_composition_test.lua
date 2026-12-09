-- Test the real snapshot engine with a controlled validation boundary.
local M = dofile('vBot/recovery_profiles.lua')
local n = 0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local function rule(spell,value)
  return {spell=spell,value=value,origin='HP%',sign='<',enabled=true}
end
local function valid(r)
  return type(r)=='table' and type(r.spell)=='string' and type(r.value)=='number' and r.value>=0 and r.value<=100
end
local storage={healbot={enabled=true,potenabled=true,spellTable={rule('heal-farm',70),rule('heal-extra',50)},itemTable={}},
  healbot2={enabled=true,spellTable={rule('flee-farm',20)},itemTable={}},other={keep=true}}
local P=M.new(storage,valid)
eq(P.compose('World','Char','Hybrid','Farm','Boss'),false)
eq(P.save('World','Char','Farm'),true)
storage.healbot.spellTable={rule('heal-boss',80)}
storage.healbot2.spellTable={rule('flee-boss',30)}
eq(P.save('World','Char','Boss'),true)
eq(P.compose('World','Char','Hybrid','Farm','Boss'),true)
eq(storage.healbot.spellTable[1].spell,'heal-boss');eq(storage.healbot.enabled,true)
eq(storage.healbot2.spellTable[1].spell,'flee-boss');eq(storage.healbot2.enabled,true)
local _,_,active=P.list('World','Char');eq(active,nil)
local catalog=storage.lancellothRecoveryProfiles.scopes['5:WorldChar'].profiles
local hybrid=catalog.Hybrid
eq(hybrid.healbot.enabled,false);eq(hybrid.healbot.potenabled,false);eq(hybrid.healbot2.enabled,false)
eq(hybrid.healbot.spellTable[1].spell,'heal-farm');eq(hybrid.healbot.spellTable[2].spell,'heal-extra');eq(hybrid.healbot.spellTable[2].index,2)
eq(hybrid.healbot2.spellTable[1].spell,'flee-boss');eq(catalog.Farm.healbot.enabled,true);eq(catalog.Boss.healbot2.enabled,true)
eq(P.compose('World','Char','Hybrid','Boss','Farm'),false);eq(catalog.Hybrid,hybrid)
eq(P.compose('Other','Char','Hybrid','Farm','Boss'),false);eq(P.compose('World','Other','Hybrid','Farm','Boss'),false)
eq(P.compose('World','Char','Bad','Missing','Boss'),false);eq(P.compose('World','Char','Bad','Farm','  '),false)
catalog.Boss.healbot2.spellTable[1].value=101;eq(P.compose('World','Char','Bad','Farm','Boss'),false);eq(catalog.Bad,nil)
catalog.Boss.healbot2.spellTable[1].value=30
eq(P.activate('World','Char','Hybrid',true),false)
storage.healbot.enabled=false;storage.healbot.potenabled=false;storage.healbot2.enabled=false
eq(P.activate('World','Char','Hybrid',false),false);eq(P.activate('World','Char','Hybrid',true),true)
eq(storage.healbot.spellTable[1].spell,'heal-farm');eq(storage.healbot2.spellTable[1].spell,'flee-boss')
storage.healbot.spellTable[1].value=10;eq(hybrid.healbot.spellTable[1].value,70);eq(catalog.Farm.healbot.spellTable[1].value,70)
eq(P.restorePrevious('World','Char',true),true);eq(storage.healbot.spellTable[1].spell,'heal-boss');eq(storage.other.keep,true)
eq(P.compose('World','Char','Hybrid','Boss','Farm',true),true);eq(catalog.Hybrid.healbot.spellTable[1].spell,'heal-boss');eq(catalog.Hybrid.healbot2.spellTable[1].spell,'flee-farm')
print('PASS: '..n..' profile composition assertions')
