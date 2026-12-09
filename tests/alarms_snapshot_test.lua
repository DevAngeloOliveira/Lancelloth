local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b)); n=n+1 end
local f=assert(io.open('1_alarms.lua','rb'));local s=f:read('*a');f:close()
local a=assert(s:find('  macro(100, function()',1,true));local b=assert(s:find('  onTalk(function',a,true));local tick
local cfg={enabled=false,playerDetected=true,creatureDetected=true,healthBelow=true,healthValue=40,manaBelow=true,manaValue=50}
local scans,logout,hp,mp,online=0,0,100,100,true
local heard={};local creatures={}
storage={alarms=cfg};alarmsPanelName='alarms';player={};g_game={isOnline=function()return online end}
modules={game_interface={tryLogout=function(flag)eq(flag,false);logout=logout+1 end}}
function posx()return 10 end;function posy()return 10 end;function name()return 'Self' end
function hppercent()return hp end;function manapercent()return mp end
function getSpectators()scans=scans+1;return creatures end
function playSound(v)heard[#heard+1]=v end;function delay(v)eq(v,1500)end
function macro(ms,cb)eq(ms,100);tick=cb end
local function creature(p,n,x)return{isPlayer=function()return p end,getName=function()return n end,getPosition=function()if x then return{x=x,y=10}end end}end
assert((loadstring or load)(s:sub(a,b-1)))()
tick();eq(scans,0);eq(#heard,0)
cfg.enabled=true;creatures={creature(false,'Mob',12),creature(true,'Self',10),creature(true,'Missing'),creature(true,'Far',30),creature(true,'Other',15)};cfg.playerDetectedLogout=true;tick();eq(scans,1);eq(heard[#heard],'/sounds/Player_Detected.ogg');eq(logout,1)
cfg.playerDetected=false;tick();eq(scans,2);eq(heard[#heard],'/sounds/Creature_Detected.ogg');eq(logout,1)
cfg.creatureDetected=false;hp=30;mp=30;tick();eq(scans,2);eq(heard[#heard],'/sounds/Low_Health.ogg')
hp=100;tick();eq(heard[#heard],'/sounds/Low_Mana.ogg')
local count=#heard;online=false;tick();eq(#heard,count);eq(scans,2);online=true;mp=100;tick();eq(#heard,count)
cfg.playerDetected=true;cfg.creatureDetected=true;creatures={creature(true,'Self',10),creature(false,'Missing'),creature(false,'Far',30)};tick();eq(scans,3);eq(#heard,count)
print('PASS: '..n..' alarm assertions')
