local M=dofile('vBot/combo_beam.lua')
local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local entries={{spellz='A'},{spellz='B'},{spellz='a'}}
local meta={a={manaCost=3,cooldownMs=1000,expectedDamage=10},b={manaCost=4,cooldownMs=3000,expectedDamage=100}}
local opts={steps=4,intervalMs=1000,mana=8}
local r=assert(M.search(entries,opts,meta,'damage'))
eq(r.dynamic,true);eq(r.estimatedDamage,200);eq(r.rows[1].spell,'B');eq(r.rows[2].spell,nil);eq(r.rows[3].spell,nil);eq(r.rows[4].spell,'B');eq(r.knownCost,8);eq(r.remainingMana,0);eq(r.casts,2)
eq(entries[1].spellz,'A');eq(opts.mana,8);eq(meta.b.cooldownMs,3000)
opts.steps=3;opts.mana=9;r=assert(M.search(entries,opts,meta,'casts'));eq(r.casts,3);eq(r.knownCost,9);eq(r.estimatedDamage,nil)
meta.a.group='Attack';meta.a.groupCooldownMs=2000;meta.b.group='attack';meta.b.groupCooldownMs=2000
opts.mana=100;r=assert(M.search(entries,opts,meta,'casts'));eq(r.casts,2);eq(r.rows[2].spell,nil)
meta.b.groupCooldownMs=nil;eq(M.search(entries,opts,meta,'casts'),nil);meta.b.groupCooldownMs=2000
opts.steps=17;eq(M.search(entries,opts,meta,'casts'),nil);opts.steps=3;opts.mana=nil;eq(M.search(entries,opts,meta,'casts'),nil)
print('PASS: '..n..' temporal beam assertions')
