local O=dofile('vBot/combo_optimizer.lua')
local B=dofile('vBot/combo_beam.lua')
local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local entries={{spellz='Fire',originz='COMBO',enabled=true}}
local opts={steps=4,intervalMs=1000,mana=20}
local metadata={manaCost=5,cooldownMs=2000,group='attack',groupCooldownMs=1000,expectedDamage=20}
local unknownGroup=false
local function meta() return metadata,nil,{groupUnknown=unknownGroup} end
-- Controlled baseline planner boundary; temporal search and comparison are real.
local function planner() return {{time=0,spell='Fire'},{time=1000},{time=2000},{time=3000}} end
local r=assert(O.compare(entries,opts,meta,planner,true,B.search))
eq(r.reliable,true);eq(#r.results,2);eq(r.results[r.best].dynamic,true);eq(r.results[r.best].casts,2);eq(r.results[r.best].estimatedDamage,40)
unknownGroup=true;r=assert(O.compare(entries,opts,meta,planner,true,B.search));eq(r.reliable,false);eq(r.best,nil);eq(#r.results,1)
unknownGroup=false;r=assert(O.compare(entries,opts,meta,planner,false,B.search));eq(#r.results,1);eq(r.best,1)
r=assert(O.compare(entries,opts,meta,planner,true,function() return nil,'limit' end));eq(r.best,1);eq(r.beamNote,'limit')
print('PASS: '..n..' search integration assertions')
