-- Run from repository root: lua tests/recovery_profiles_test.lua
local engine = dofile('vBot/recovery_engine.lua')
local profiles = dofile('vBot/recovery_profiles.lua')
local checks = 0
local function eq(a,b)
  assert(a==b,tostring(a)..' ~= '..tostring(b));checks=checks+1
end
local function rule(name,limit)
  return {spell=name,origin='HP%',sign='<',value=limit,enabled=true,index=1}
end
local storage = {healbot={enabled=true,potenabled=false,spellTable={rule('first',70)},itemTable={}},
  healbot2={enabled=false,spellTable={},itemTable={}},unrelated={keep=true}}
local manager = profiles.new(storage,engine.validateRule)
eq(#manager.list('World','Char'),0);eq(storage.lancellothRecoveryProfiles,nil)
eq(manager.save('World','Char','Farm'),true)
eq(manager.save('World','Char','Farm'),false)
eq(#manager.list('Other','Char'),0);eq(#manager.list('World','Other'),0)
eq(manager.activate('World','Char','Farm',true),false)
eq(storage.healbot.enabled,true)
storage.healbot.enabled=false;storage.healbot.spellTable[1].spell='second'
eq(manager.save('World','Char','Boss'),true)
eq(table.concat(manager.list('World','Char'),','),'Boss,Farm')
eq(manager.activate('World','Char','Farm',false),false)
eq(storage.healbot.spellTable[1].spell,'second')
eq(manager.activate('World','Char','Farm',true),true)
eq(storage.healbot.spellTable[1].spell,'first');eq(storage.healbot.enabled,false)
eq(storage.healbot.potenabled,false);eq(storage.healbot2.enabled,false)
local _,err,active=manager.list('World','Char');eq(err,nil);eq(active,'Farm')
storage.healbot.spellTable[1].value=42
eq(manager.restorePrevious('World','Char',false),false)
eq(manager.restorePrevious('World','Char',true),true)
eq(storage.healbot.spellTable[1].spell,'second')
eq(manager.activate('World','Char','Farm',true),true)
eq(storage.healbot.spellTable[1].value,70)
eq(storage.unrelated.keep,true)
eq(manager.activate('Other','Char','Farm',true),false)
eq(manager.save('','Char','Bad'),false);eq(manager.save('World','Char','  '),false)
storage.healbot.spellTable[1].value=101
eq(manager.save('World','Char','Bad'),false)
eq(manager.activate('World','Char','Boss',true),false)
eq(storage.healbot.spellTable[1].value,101)
storage.healbot.spellTable[1].value=70
storage.healbot.loop=storage.healbot;eq(manager.save('World','Char','Bad'),false);storage.healbot.loop=nil
storage.healbot.spellTable[3]=rule('hole',50);eq(manager.save('World','Char','Bad'),false);storage.healbot.spellTable[3]=nil
eq(manager.save('World','Char','Farm',true),true)
local catalog=storage.lancellothRecoveryProfiles
storage.lancellothRecoveryProfiles={version=9};eq(manager.save('World','Char','New'),false)
eq(storage.lancellothRecoveryProfiles.version,9)
storage.lancellothRecoveryProfiles=catalog
eq(#manager.list('World','Char'),2)
print('PASS: '..checks..' named Recovery profile assertions')
