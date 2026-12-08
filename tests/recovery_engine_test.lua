-- Run from repository root: lua tests/recovery_engine_test.lua
local engine = dofile('vBot/recovery_engine.lua')
local rules = engine.applyMysticPreset({})
local opts = {sortByPriority=true}
local function pick(h,m, runtime, mp)
  return engine.selectNextAction(rules,{hpPercent=h,mpPercent=m,mp=mp or m},runtime or {},opts)
end
local checks=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));checks=checks+1 end
for _,h in ipairs({0,69,70,71,100}) do
  for _,m in ipairs({0,29,30,31,100}) do
    local expected = m<=30 and rules[1] or (h<=70 and rules[2] or nil)
    eq(pick(h,m),expected)
  end
end
eq(pick(70,30,{isSpellOnCooldown=function(r) return r==rules[1] end}),rules[2])
eq(pick(70,30,{canCast=function(s) return s~=rules[1].spell end}),rules[2])
rules[1].manaCost=30
eq(pick(70,30,{},29),rules[2]);eq(pick(70,30,{},30),rules[1])
rules[1].enabled=false;eq(pick(70,30),rules[2]);rules[1].enabled=true
rules[1].value=101;eq(pick(70,30),rules[2]);rules[1].value=30
rules[1].enabled=nil;eq(pick(70,30),rules[2]);rules[1].enabled=true
rules[1].manaCost='invalid';eq(pick(70,30),rules[2]);rules[1].manaCost=nil
rules[1].item=123;eq(pick(70,30),rules[2]);rules[1].item=nil
local item={item=123,origin='HP%',sign='<',value=70,enabled=true}
local state={hpPercent=70}
eq(engine.selectNextAction({item},state,{hasItem=function() return false end}),nil)
eq(engine.selectNextAction({item},state,{hasItem=function() return true end}),item)
item.item=123.5;eq(engine.selectNextAction({item},state,{}),nil)
item.item=123;state.isUsing=true;eq(engine.selectNextAction({item},state,{}),nil)
eq(#engine.applyMysticPreset(rules),2)
print('PASS: '..checks..' recovery engine assertions')
