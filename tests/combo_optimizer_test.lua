local O=dofile('vBot/combo_optimizer.lua')
local R=dofile('vBot/spell_registry.lua')
local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local entries={{spellz='A',originz='COMBO',enabled=true},{spellz='B',originz='COMBO',enabled=true},
  {spellz='Area',originz='AREA',enabled=true},{spellz='Disabled',originz='COMBO',enabled=false}}
local metadata={a={manaCost=5,cooldownMs=1000,expectedDamage=10},b={manaCost=10,cooldownMs=1000,expectedDamage=100},
  area={manaCost=2,cooldownMs=1000,expectedDamage=200}}
local function meta(s) return metadata[s:lower()] or {} end
local opts={steps=2,intervalMs=1000,mana=10,monsters=2,allowArea=true}
local function run(optimize) return assert(O.compare(entries,opts,meta,R.plan,optimize)) end
local r=run(false)
eq(#r.results,1);eq(r.results[1].rows[1].spell,'A');eq(r.results[1].rows[2].spell,'A')
eq(r.results[1].casts,2);eq(r.results[1].knownCost,10);eq(r.results[1].remainingMana,0);eq(r.results[1].estimatedDamage,20)
r=run(true);eq(r.reliable,true);eq(r.objective,'damage');eq(r.results[r.best].order[1],'B');eq(r.results[r.best].estimatedDamage,100)
eq(entries[1].spellz,'A');eq(entries[2].spellz,'B');eq(entries[4].enabled,false);eq(opts.mana,10)
opts.monsters=3;opts.mana=4;r=run(true);eq(r.results[r.best].rows[1].spell,'Area');eq(r.results[r.best].estimatedDamage,400)
opts.monsters=2;opts.mana=10;metadata.b.expectedDamage=nil;r=run(true);eq(r.objective,'casts');eq(r.results[r.best].casts,2);eq(r.results[r.best].estimatedDamage,nil)
metadata.a.manaCost=nil;r=run(false);eq(r.reliable,false);eq(r.best,nil);eq(r.results[1].rows[1].knownMana,nil);eq(r.results[1].remainingMana,nil);eq(r.results[1].unknownCost,true)
metadata.a.manaCost=5;metadata.a.cooldownMs=nil;r=run(true);eq(r.completeCd,false);eq(r.best,nil)
metadata.a.cooldownMs=1000;metadata.a.group='shared';metadata.a.groupCooldownMs=2000;metadata.b.group='shared';metadata.b.groupCooldownMs=2000
opts.mana=100;r=run(false);eq(r.results[1].casts,1);eq(r.results[1].rows[2].spell,nil);eq(r.results[1].rows[2].knownMana,95)
opts.mana=nil;r=run(true);eq(r.best,nil)
opts.monsters='invalid';eq(O.compare(entries,opts,meta,R.plan,true),nil);opts.monsters=2
opts.steps=33;eq(O.compare(entries,opts,meta,R.plan,true),nil);opts.steps=2
opts.mana=-1;eq(O.compare(entries,opts,meta,R.plan,true),nil);opts.mana=10
eq(O.compare({},opts,meta,R.plan,true),nil)
eq(R.validate({expectedDamage=-1}),false);eq(R.validate({expectedDamage=0}),true)
local store={};local registry=R.new(store);eq(registry.sync('w:c',0,'w','c'),true)
eq(registry.configure('A',{expectedDamage=123}),true);eq(registry.get('a').expectedDamage,123)
print('PASS: '..n..' optimizer assertions')
