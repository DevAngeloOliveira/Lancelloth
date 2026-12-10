-- Run from repo root: lua tests/combo_rotation_test.lua
-- Real engine + exact live executor block; native client boundaries simulated.
local file=assert(io.open('vBot/ingame_editor.lua','rb'))
local source=file:read('*a');file:close()
local first=assert(source:find('local comboRuntime = {',1,true))
local _,last=assert(source:find('upicone = addIcon("UP", {item=2137, text="UP"},upzs)',first,true))
local callbacks,casts,preflight,denied,cd,probed={},{},{},{},{},{}
local attacking,monsters,players,scans=true,1,0,0
local extra={}
local checks=0
local function eq(a,b) checks=checks+1;assert(a==b,tostring(a)..' ~= '..tostring(b)) end
local engine=dofile('vBot/combo_engine.lua');comboEngine=engine
now=0;combozPanelName='combo'
local area={spellz='area',originz='AREA',enabled=true}
local one={spellz='one',originz='COMBO',enabled=true}
local two={spellz='two',originz='COMBO',enabled=true}
local spells={area,one,two}
storage={combo={spellzTablez=spells}}
local function creature(x,y,z,hp,kind)
  return {isMonster=function() return kind=='monster' end,isPlayer=function() return kind=='player' end,
    getPosition=function() return {x=x,y=y,z=z} end,getHealthPercent=function() return hp end}
end
player=creature(0,0,7,100,'player');player.isLocalPlayer=function() return true end
g_game={isAttacking=function() return attacking end}
function getDistanceBetween(a,b) return math.max(math.abs(a.x-b.x),math.abs(a.y-b.y)) end
function getSpectators()
  scans=scans+1;local r={player}
  for i=1,monsters do r[#r+1]=creature(3,i-1,7,100,'monster') end
  for i=1,players do r[#r+1]=creature(6,4,7,100,'player') end
  for _,x in ipairs(extra) do r[#r+1]=x end
  return r
end
Lancelloth.Spells={canAttempt=function(s,mode) probed[#probed+1]=mode;local why=preflight[s];return not why,why end,
  tryCast=function(s,mode) local why=denied[s];if why then return false,why end;casts[#casts+1]=s..':'..mode;return true end}
function getSpellCoolDown(s) return cd[s] end
function canCast(s) return s~='legacy_denied' end
function say(s) casts[#casts+1]=s end
function macro(ms,name,fn) local m={on=false,fn=fn};function m:isOn() return self.on end;callbacks[name]=m;return m end
function addIcon() end
assert((loadstring or load)(source:sub(first,last),'combo_rotation'))()
local c,u=callbacks.Combo,callbacks['Combo UP']
local function tick(t,want)
  now=t;local n=#casts
  if c.on then c.fn() end;if u.on then u.fn() end
  eq(#casts,n+(want and 1 or 0));if want then eq(casts[#casts],want) end
end
c.on=true
local duplicate=creature(1,0,7,100,'monster')
eq(engine.countNearbyMonsters({duplicate,duplicate,creature(3,3,7,100,'monster'),creature(4,0,7,100,'monster'),creature(1,0,8,100,'monster'),creature(1,0,7,0,'monster'),player},player:getPosition(),3,getDistanceBetween),2)
extra={creature(4,0,7,100,'monster'),creature(1,0,8,100,'monster'),creature(1,0,7,0,'monster')}
tick(0,'one:combo');tick(50,nil);monsters=2;tick(1000,'area:combo');monsters=3;tick(2000,'area:combo')
cd.area=true;tick(3000,'one:combo');tick(4000,'two:combo');cd.area=nil
preflight.area='mana_percent';tick(5000,'one:combo');preflight.area='spell_cooldown';tick(6000,'two:combo');preflight.area=nil
denied.area='mana_percent';tick(7000,'one:combo');denied.area=nil
u.on=true;monsters=1;tick(8000,'two:combo_up');monsters=2;tick(9000,'area:combo_up');monsters=3;tick(10000,'area:combo_up');eq(probed[#probed],'combo_up')
preflight.area='recovery_priority';tick(11000,nil);preflight.area=nil;tick(11001,'area:combo_up')
monsters=0;players=2;tick(12001,'one:combo_up');players=3;tick(13001,'area:combo_up')
u.on=false;tick(14001,'one:combo');players=0;monsters=2
area.enabled=false;tick(15001,'two:combo');area.enabled=true;tick(16001,'area:combo')
-- Reordered list is read live. Non-AREA first preserves round-robin.
area.index=99;one.index=99;two.index=1
 eq(engine.moveEntry(spells,1,2),true);eq(spells[1],one);eq(spells[2],area);eq(area.index,2);eq(one.index,1)
 eq(engine.moveEntry(spells,1,3),false);eq(engine.moveEntry(spells,0,1),false)
 monsters=1;tick(17001,'two:combo')
attacking=false;tick(18001,nil);attacking=true;eq(engine.moveEntry(spells,2,1),true);monsters=2
-- A local attempted dispatch failure reserves the interval, no second spell.
denied.area='dispatch_failed';tick(18002,nil);denied.area=nil;tick(18003,nil);tick(19002,'area:combo')
-- No area entries: no spectator query.
storage.combo.spellzTablez={one,two};local before=scans;tick(20002,'two:combo');eq(scans,before)
storage.combo.spellzTablez={area,one,two};area.spellz='  ';monsters=2;tick(21002,'two:combo');area.spellz='area'
storage.combo=nil;tick(22002,nil)
print('PASS: '..checks..' combo rotation assertions (simulated client boundary)')
