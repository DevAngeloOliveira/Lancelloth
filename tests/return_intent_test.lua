local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local online,name,world,profile=true,'A','World','Farm'
local buttons,tick,warnings={},nil,0
storage={caveBot={forceRefill=true,backStop=true,preference='keep'}}
player={getName=function() return name end}
g_game={isOnline=function() return online end,getWorldName=function() return world end}
CaveBot={getCurrentProfile=function() return profile end}
g_ui={loadUIFromString=function() end}
UI={createWidget=function() return {buttons={}} end,Button=function(label,fn) buttons[label]=fn;return {} end}
function setDefaultTab() end
function macro(ms,fn) eq(ms,500);tick=fn end
function warn() warnings=warnings+1 end
local originalPrint=print
print=function() end
dofile('vBot/cavebot_control_panel.lua')
eq(storage.caveBot.preference,'keep');eq(storage.caveBot.forceRefill,false);eq(storage.caveBot.backStop,false)
buttons['Force Refill']();eq(storage.caveBot.forceRefill,true)
buttons['Back & Stop']();eq(storage.caveBot.forceRefill,false);eq(storage.caveBot.backStop,true)
buttons['To Trainers']();eq(storage.caveBot.backStop,false);eq(storage.caveBot.backTrainers,true)
buttons['Offline']();eq(storage.caveBot.backTrainers,false);eq(storage.caveBot.backOffline,true)
tick();eq(storage.caveBot.backOffline,true)
profile='Boss';eq(CaveBot.syncReturnIntent(),true);eq(storage.caveBot.backOffline,false)
buttons['Back & Stop']();name='B';tick();eq(storage.caveBot.backStop,false)
buttons['To Trainers']();world='Other';tick();eq(storage.caveBot.backTrainers,false)
buttons['Offline']();online=false;tick();eq(storage.caveBot.backOffline,false)
buttons['Force Refill']();eq(storage.caveBot.forceRefill,false);eq(warnings,1)
online=true;buttons['Force Refill']();eq(storage.caveBot.forceRefill,true)
eq(CaveBot.clearReturnIntent(),true);eq(storage.caveBot.forceRefill,false);eq(storage.caveBot.preference,'keep')
storage.caveBot='invalid';buttons['Offline']();eq(storage.caveBot,'invalid');eq(warnings,2);eq(CaveBot.clearReturnIntent(),false)
print=originalPrint
print('PASS: '..n..' return intent assertions')
