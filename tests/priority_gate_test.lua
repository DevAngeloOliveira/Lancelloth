-- Real registry and extracted integration blocks; isolate client and selection boundary.
local function read(path) local f=assert(io.open(path,'rb'));local s=f:read('*a');f:close();return s end
local function block(path,a,b,include)
  local s=read(path);local i=assert(s:find(a,1,true));local j,k=assert(s:find(b,i+#a,true));return s:sub(i,include and k or j-1)
end
local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local originalDofile=dofile
local module=originalDofile('vBot/spell_registry.lua')
function dofile(path) if path=='/vBot/spell_registry.lua' then return module end;return originalDofile(path) end
local name,online,ready='Char',true,true
local casts,callbacks,records={}, {}, 0
now=0;storage={healbot={enabled=true,spellTable={{spell='heal'}}},healbot2={enabled=false,spellTable={}},combo={spellzTablez={{spellz='first',enabled=true,originz='COMBO'},{spellz='second',enabled=true,originz='COMBO'}}}}
player={getName=function() return name end}
g_game={isOnline=function() return online end,getWorldName=function() return 'World' end,isAttacking=function() return true end}
function mana() return 100 end
function say(spell) casts[#casts+1]=spell end
function onTalk() end
function macro(ms, label, fn)
  if type(label)=='function' then callbacks[ms]=label;return {} end
  callbacks[label]=fn;return {isOn=function() return false end}
end
function addIcon() end
assert((loadstring or load)(block('vBot/vlib.lua','-- Optional spell coordination','\nfunction logInfo')))()
local S=Lancelloth.Spells
lbRecoveryAttempts={sync=function() return true end,reset=function() end,record=function() records=records+1 end}
lbRecoveryControllers={healbot={blocked=function() return false end},healbot2={blocked=function() return false end}}
function getRecoveryState() return {} end
recoverySpellRuntime={};recoveryItemRuntime={}
recoveryEngine={selectNextAction=function(rules) if ready and S.canAttempt(rules[1].spell) then return rules[1] end end}
local preview=assert((loadstring or load)(block('hp.lua','local function lbRunRecovery(kind, preview)','\nLancelloth = Lancelloth or {}')..'\nreturn function() return lbRunRecovery("spell", true) == true end'))()
Lancelloth.Recovery={hasEligibleSpell=preview}
eq(preview(),true);eq(records,0);eq(#casts,0)
eq(S.canAttempt('first','combo'),true) -- default gap zero
assert(S.setSharedGap(1000));local allowed,why=S.canAttempt('first','combo');eq(allowed,false);eq(why,'recovery_priority')
eq(S.canAttempt('heal','cura'),true);eq(#casts,0);eq(records,0)
comboEngine={selectComboSpell=function(entries) return entries[1] end};comboRuntime={};combozPanelName='combo'
assert((loadstring or load)(block('vBot/ingame_editor.lua','local comboIndex = 0','upicone = addIcon("UP", {item=2137, text="UP"},upzs)',true)))()
callbacks.Combo();eq(#casts,0)
callbacks[100]();eq(casts[1],'heal');eq(records,1)
now=999;callbacks.Combo();eq(#casts,1)
ready=false;now=1000;callbacks.Combo();eq(casts[2],'first')
ready=true;now=2000;callbacks.Combo();eq(#casts,2);callbacks[100]();eq(casts[3],'heal')
ready=false;now=3000;callbacks.Combo();eq(casts[4],'second')
now=4000;Lancelloth.Recovery.hasEligibleSpell=function() error('preview error') end
allowed,why=S.tryCast('first','combo');eq(allowed,false);eq(why,'recovery_preview_failed');eq(#casts,4)
S.setSharedGap(0);eq(S.tryCast('first','combo'),true);eq(casts[5],'first')
S.setSharedGap(1000);name='New';now=5000;eq(S.tryCast('first','combo'),true);eq(casts[6],'first')
online=false;eq(S.tryCast('first','combo'),false);eq(#casts,6)
dofile=originalDofile
print('PASS: '..n..' cooperative priority assertions')
