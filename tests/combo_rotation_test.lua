-- Run from repository root: lua tests/combo_rotation_test.lua
-- Isolated integration test; fake OTClient boundary, real combo engine.
local file = assert(io.open('vBot/ingame_editor.lua', 'rb'))
local source = file:read('*a'); file:close()
local first = assert(source:find('local comboIndex = 0', 1, true))
local marker = 'upicone = addIcon("UP", {item=2137, text="UP"},upzs)'
local _, last = assert(source:find(marker, first, true))
local callbacks, casts, cooldown = {}, {}, {}
local attacking, monsters, scans = true, 3, 0
local players, otherFloor = 0, 0
now = 0
combozPanelName = 'combo'
storage = {combo={spellzTablez={
  {spellz='one',originz='COMBO',enabled=true},
  {spellz='two',originz='COMBO',enabled=true},
  {spellz='area',originz='AREA',enabled=true},
  {spellz='disabled',originz='COMBO',enabled=false}
}}}
g_game={isAttacking=function() return attacking end}
player={getPosition=function() return {x=0,y=0,z=0} end}
function getSpectators()
  scans=scans+1
  local result={}
  for i=1,monsters do
    result[i]={isMonster=function() return true end,getPosition=function() return {x=1,y=1,z=0} end}
  end
  result[#result+1]=player
  for i=1,players do
    result[#result+1]={isPlayer=function() return true end,getPosition=function() return {x=6,y=4,z=0} end}
  end
  for i=1,otherFloor do
    result[#result+1]={isPlayer=function() return true end,getPosition=function() return {x=1,y=1,z=1} end}
  end
  result[#result+1]={isPlayer=function() return true end,isLocalPlayer=function() return true end,getPosition=function() return {x=0,y=0,z=0} end}
  return result
end
function say(s) casts[#casts+1]=s end
function macro(ms,name,fn)
  local m={on=false,fn=fn}
  function m:isOn() return self.on end
  callbacks[name]=m
  return m
end
function addIcon() end
comboEngine=dofile('vBot/combo_engine.lua')
comboRuntime={isOnCooldown=function(s) return cooldown[s] end,canCast=function() return true end}
assert((loadstring or load)(source:sub(first,last), 'combo_rotation'))()
local c,u=callbacks.Combo,callbacks['Combo UP']
local function tick(t) now=t;if c.on then c.fn() end;if u.on then u.fn() end end
local function expect(s) assert(table.concat(casts,',')==s,table.concat(casts,',')) end
c.on=true;tick(0);tick(50);tick(1000);tick(2000);expect('one,two,one')
assert(scans==0)
u.on=true;tick(3000);tick(3150);tick(4000);expect('one,two,one,two,area');assert(scans==2)
monsters=2;cooldown.one=true;tick(5000);expect('one,two,one,two,area,two')
attacking=false;tick(6000);expect('one,two,one,two,area,two')
attacking=true;cooldown.one=false;u.on=false;tick(6001);expect('one,two,one,two,area,two,one')
monsters=0;players=2;otherFloor=1;u.on=true
tick(7001);expect('one,two,one,two,area,two,one,two')
tick(8001);expect('one,two,one,two,area,two,one,two,one')
players=3;tick(9001);expect('one,two,one,two,area,two,one,two,one,two')
tick(10001);expect('one,two,one,two,area,two,one,two,one,two,area')
players=2;tick(11001);expect('one,two,one,two,area,two,one,two,one,two,area,one')
storage.combo=nil;tick(12001);expect('one,two,one,two,area,two,one,two,one,two,area,one')
print('PASS: rotation, shared gate, UP precedence, monster and visible-player area thresholds, cooldown fallback, no target, missing config')
