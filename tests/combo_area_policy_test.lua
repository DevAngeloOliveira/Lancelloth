local E=dofile('vBot/combo_engine.lua')
local R=dofile('vBot/spell_registry.lua')
local O=dofile('vBot/combo_optimizer.lua')
local B=dofile('vBot/combo_beam.lua')
local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local entries={{spellz='Area',originz='AREA',enabled=true},{spellz='One',originz='COMBO',enabled=true},{spellz='Two',originz='COMBO',enabled=true}}
local meta={area={manaCost=5,cooldownMs=2000,expectedDamage=20},one={manaCost=1,cooldownMs=1000,expectedDamage=10},two={manaCost=1,cooldownMs=1000,expectedDamage=9}}
local function get(s) return meta[s:lower()] end
eq(E.areaRange,3);eq(E.minAreaMonsters,2)
for _,mode in ipairs({'combo','combo_up'}) do
  local opts={steps=3,intervalMs=1000,mana=20,mode=mode,monsters=1}
  local p=assert(R.plan(entries,opts,meta));eq(p[1].spell,'One');eq(p[2].spell,'Two');eq(p[3].spell,'One')
  opts.monsters=2;p=assert(R.plan(entries,opts,meta));eq(p[1].spell,'Area');eq(p[2].spell,'One');eq(p[3].spell,'Area')
  local r=assert(O.compare(entries,opts,get,R.plan,true,B.search));eq(r.results[1].rows[1].spell,'Area');eq(r.results[1].rows[2].spell,'One');eq(r.results[1].rows[3].spell,'Area')
  for _,x in ipairs(r.results) do eq(x.order[1],'Area');eq(x.rows[1].spell,'Area');eq(x.dynamic,nil) end
  eq(type(r.beamNote),'string')
  opts.mana=2;p=assert(R.plan(entries,opts,meta));eq(p[1].spell,'One');eq(p[2].spell,'Two');eq(p[3].spell,nil)
  opts.mana=20;entries[1].spellz=' ';p=assert(R.plan(entries,opts,meta));eq(p[1].spell,'One');eq(p[2].spell,'Two')
  r=assert(O.compare(entries,opts,get,R.plan,false));eq(r.results[1].rows[1].spell,'One');entries[1].spellz='Area'
  opts.monsters=1;opts.visiblePlayers=3;p=assert(R.plan(entries,opts,meta));eq(p[1].spell,mode=='combo_up' and 'Area' or 'One')
end
local opts={steps=2,intervalMs=1000,mana=20,monsters=2}
local lower={{spellz='One',originz='COMBO',enabled=false},entries[1],entries[2]}
meta.area.cooldownMs=0
local p=assert(R.plan(lower,opts,meta));eq(p[1].spell,'Area');eq(p[2].spell,'One')
local r=assert(O.compare(lower,opts,get,R.plan,false));eq(r.results[1].rows[1].spell,'Area');eq(r.results[1].rows[2].spell,'One')
eq(R.plan(entries,{steps=1,intervalMs=1,visiblePlayers=-1}),nil)
eq(O.compare(entries,{steps=1,intervalMs=1,mode='invalid'},get,R.plan,false),nil)
print('PASS: '..n..' shared AREA policy / simulation / optimizer assertions')
