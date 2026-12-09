local R=dofile('vBot/spell_registry.lua')
local B=dofile('vBot/combo_beam.lua')
local O=dofile('vBot/combo_optimizer.lua')
local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local learned={group='icon:2',groupCooldownMs=1000,manaCost=99}
local evidence={unit='percent',source='calibration',manaPercent=4,mana=5,manaDispersion=0.5,individualCooldown=2000,cooldown=3,observedIntervalMs=1500,netMana=7,netCount=4}
local m,err,report=R.resolve({manaCost=80,manaCostPercent=5},learned,evidence,'percent')
eq(err,nil);eq(m.manaCost,5);eq(m.manaCostPercent,nil);eq(report.fields.manaCost.source,'manual');eq(report.fields.manaCost.unit,'pp');eq(report.fields.manaCost.alternative.value,4);eq(report.fields.manaCost.alternative.samples,5);eq(report.fields.manaCost.alternative.dispersion,0.5)
eq(m.cooldownMs,2000);eq(m.group,'icon:2');eq(m.groupCooldownMs,1000);eq(report.fields.cooldownMs.source,'correlated_protocol');eq(report.groupUnknown,false);eq(report.fields.netConsumption.value,7);eq(report.fields.observedRecast.value,1500)
m,err,report=R.resolve({},learned,evidence,'percent');eq(m.manaCost,4);eq(report.fields.manaCost.source,'calibration')
m=R.resolve({manaCostPercent=0},learned,evidence,'percent');eq(m.manaCost,0)
m=R.resolve({manaCost=80},learned,evidence,'percent');eq(m.manaCost,4)
m=R.resolve({manaCost=80,manaCostPercent=5},learned,evidence,'absolute');eq(m.manaCost,80);eq(m.cooldownMs,nil)
m=R.resolve({},learned,{manaPercent=4,mana=9,source='calibration'},'percent');eq(m.manaCost,nil)
m=R.resolve({},learned,{unit='percent',source='calibration',manaPercent=4,mana=4},'percent');eq(m.manaCost,nil)
m=R.resolve({},learned,{unit='percent',source='observation',manaPercent=4,mana=9,netMana=4},'percent');eq(m.manaCost,nil)
m=R.resolve({},learned,{unit='percent',source='calibration',manaPercent=101,mana=9},'percent');eq(m.manaCost,nil)
m,err,report=R.resolve({group='manual',groupCooldownMs=4000,cooldownMs=3000},learned,evidence,'percent');eq(m.group,'manual');eq(m.groupCooldownMs,4000);eq(m.cooldownMs,3000);eq(report.groupConflict,true);eq(report.groupUnknown,true)
m,err,report=R.resolve({}, {}, evidence,'percent');eq(report.groupUnknown,true)
eq(R.resolve({}, {}, {}, 'invalid'),nil)
local entries={{spellz='Fire',originz='COMBO',enabled=true},{spellz='Ice',originz='COMBO',enabled=true}}
local metadata={fire={manaCost=4,cooldownMs=1000,expectedDamage=10},ice={manaCost=8,cooldownMs=1000,expectedDamage=30}}
local opts={mana=20,manaUnit='percent',reserveMana=10,steps=4,intervalMs=1000}
local p=assert(R.plan(entries,opts,metadata));eq(p[1].spell,'Fire');eq(p[2].spell,'Fire');eq(p[3].spell,nil);eq(p[4].mana,12)
local b=assert(B.search(entries,opts,metadata,'damage'));eq(b.estimatedDamage,30);eq(b.remainingMana,12);eq(b.casts,1)
local function get(s) return metadata[s:lower()] end
local r=assert(O.compare(entries,opts,get,R.plan,true,B.search));eq(r.reserveMana,10);eq(r.reserveShortfall,false);eq(r.results[r.best].estimatedDamage,30)
for _,x in ipairs(r.results) do assert(x.remainingMana>=10);n=n+1 end
eq(opts.mana,20);eq(entries[1].spellz,'Fire')
opts.mana=8;r=assert(O.compare(entries,opts,get,R.plan,true,B.search));eq(r.reserveShortfall,true);eq(r.best,nil);eq(r.results[1].casts,0)
opts.mana=20;metadata.fire.manaCost=nil;r=assert(O.compare(entries,opts,get,R.plan,true,B.search));eq(r.reliable,false);eq(r.best,nil);eq(r.results[1].casts,1);eq(r.results[1].rows[1].spell,'Ice');eq(r.results[1].remainingMana,12)
opts.reserveMana=101;eq(R.plan(entries,opts,metadata),nil);eq(B.search(entries,opts,metadata,'damage'),nil);eq(O.compare(entries,opts,get,R.plan,true,B.search),nil)
opts.reserveMana=10;opts.mana=nil;eq(R.plan(entries,opts,metadata),nil);eq(O.compare(entries,opts,get,R.plan,true,B.search),nil)
print('PASS: '..n..' evidence and reserve assertions')
