local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local calls={};local function widget()
  local w={}
  for _,method in ipairs({'setText','setPercent','setBackgroundColor','setIcon','setOutfit','hide','show'}) do
    w[method]=function(self,value) calls[method]=(calls[method] or 0)+1; self[method..'Value']=value end
  end
  return w
end
local ui=widget();ui.bossPanel_Name={bossName=widget(),skullUI=widget()};ui.bossPanel={bossOutfit=widget()};ui.progressPanel={percent=widget()}
modules={game_interface={gameMapPanel={}}}
function setupUI() return ui end
local hp,skin,skull,target,online=100,1,0,nil,true
local a={getName=function() return 'A' end,getOutfit=function() return {type=skin} end,getHealthPercent=function() return hp end,getSkull=function() return skull end}
local b={getName=function() return 'B' end,getOutfit=a.getOutfit,getHealthPercent=a.getHealthPercent,getSkull=a.getSkull}
g_game={isOnline=function() return online end,getAttackingCreature=function() return target end}
local tick,attack,health,disappear
function macro(ms,f) eq(ms,250);tick=f end
function onAttackingCreatureChange(f) attack=f end
function onCreatureHealthPercentChange(f) health=f end
function onCreatureDisappear(f) disappear=f end
dofile('smktargethud.lua')
eq(calls.hide,1);tick();eq(calls.hide,1)
target=a;attack();eq(calls.show,1);eq(calls.setOutfit,1);eq(calls.setText,2);eq(calls.setPercent,1);eq(calls.setBackgroundColor,1);eq(calls.setIcon,1)
for i=1,10 do tick() end
eq(calls.setText,2);eq(calls.setOutfit,1);eq(calls.show,1);eq(calls.setPercent,1)
health(b,20);eq(calls.setPercent,1);hp=60;health(a,hp);eq(calls.setPercent,2);eq(ui.progressPanel.percent.setBackgroundColorValue,'yellow');tick();eq(calls.setPercent,2)
hp=0;health(a,0);eq(ui.progressPanel.percent.setBackgroundColorValue,'red');eq(ui.progressPanel.percent.setPercentValue,0)
skin=2;skull=3;tick();eq(calls.setOutfit,2);eq(calls.setIcon,2)
target=b;attack();eq(ui.bossPanel_Name.bossName.setTextValue,'~ B');eq(calls.show,1)
target=nil;disappear(b);eq(calls.hide,2);health(b,10);eq(calls.hide,2)
target=a;tick();eq(calls.show,2);online=false;tick();eq(calls.hide,3)
print('PASS: '..n..' HUD assertions')
