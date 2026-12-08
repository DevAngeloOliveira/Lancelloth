local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local function read(path) local f=assert(io.open(path,'rb'));local s=f:read('*a');f:close();return s end
local function block(path,a,b)
  local s=read(path);local first=assert(s:find(a,1,true));return s:sub(first,assert(s:find(b,first+#a,true))-1)
end
local buttons,save,warnings,reloads={},nil,0,0
storage={ingame_hotkeys='hotkeyRuns = (hotkeyRuns or 0) + 1'}
UI={Button=function(label,cb) buttons[label]=cb end,Separator=function() end,MultilineEditorWindow=function(_,_,cb) save=cb end}
function setDefaultTab() end
function warn() warnings=warnings+1 end
function reload() reloads=reloads+1 end
dofile('tools.lua');eq(hotkeyRuns,1);eq(warnings,0)
buttons['--{Hotkey}--']();save('local = bad');eq(reloads,0);eq(storage.ingame_hotkeys,'hotkeyRuns = (hotkeyRuns or 0) + 1');eq(warnings,1)
save(string.char(27)..'binary');eq(reloads,0);eq(warnings,2)
save('hotkeyRuns = 2');eq(storage.ingame_hotkeys,'hotkeyRuns = 2');eq(reloads,1);eq(hotkeyRuns,1)
storage.ingame_macros='error({})';dofile('tools.lua');eq(warnings,3);eq(hotkeyRuns,2)
storage.ingame_macros='local = bad';dofile('tools.lua');eq(warnings,4);eq(hotkeyRuns,2)
local action
CaveBot={Extensions={Sample={answer=5},['bad-name']={}},registerAction=function(_,_,fn) action=fn end}
local script=block("cavebot/actions.lua",'CaveBot.registerAction("function", "red",','\nCaveBot.registerAction("goto",')
assert((loadstring or load)(script))()
eq(action('return retries == 2 and prev and Sample.answer == 5',2,true),true)
eq(action('return retries == 0 and not prev',nil,nil),true)
eq(action('return "retry"',1,false),'retry')
eq(action('error({})',0,true),false);eq(action('local = bad',0,true),false);eq(action(string.char(27),0,true),false);eq(action(nil,0,true),false)
local current,cancelled= nil,0
local function mob(id,hp)
  return {getId=function() return id end,getHealthPercent=function() return hp end,getPosition=function() return {} end}
end
local a,b,c=mob(1,50),mob(2,20),mob(3,20)
TargetBot={};g_game={getAttackingCreature=function() return current end,cancelAttackAndFollow=function() cancelled=cancelled+1 end}
local counts={};diamondArrowArea={};largeRuneArea={}
function getCreaturesInArea(_,area) return counts[area] or 0 end
dofile('targetbot/creature.lua');dofile('targetbot/creature_priority.lua')
local C=TargetBot.Creature
local normal={maxDistance=5,priority=3,danger=2}
local strict={maxDistance=1,priority=3,danger=2,rpSafe=true}
current=a
local score,veto=C.calculatePriority(a,strict,{1,2});eq(score,0);eq(veto,true);eq(cancelled,0)
score,veto=C.calculatePriority(a,normal,{1});eq(score,14.5);eq(veto,false)
score,veto=C.calculatePriority(a,{maxDistance='bad',priority=1},{1});eq(score,0);eq(veto,false)
local area={maxDistance=5,priority=3,danger=1,diamondArrows=true,rpSafe=true}
counts[largeRuneArea]=1;score,veto=C.calculatePriority(a,area,{1});eq(score,0);eq(veto,true);eq(cancelled,0)
counts[largeRuneArea]=0;counts[diamondArrowArea]=2;score,veto=C.calculatePriority(a,area,{1});eq(score,22.5);eq(veto,false)
C.getConfigs=function() return {normal,strict} end
local params=C.calculateParams(a,{1,2});eq(params.priority,0);eq(params.safetyVeto,true);eq(cancelled,0)
C.getConfigs=function() return {normal} end
params=C.calculateParams(a,{1});eq(params.priority,14.5);eq(params.danger,2);eq(params.pathLength,1);eq(params.config,normal)
eq(C.calculateDanger(a,{danger='oops'},{}),0);eq(C.calculateDanger(a,{danger=-1},{}),0)
local function p(m,priority,path) return {creature=m,priority=priority,pathLength=path} end
eq(C.prefer(p(a,10,5),p(b,10,1),a),true)
eq(C.prefer(p(a,10,5),p(b,10,1),nil),false)
eq(C.prefer(p(b,10,1),p(a,10,1),nil),true)
eq(C.prefer(p(b,10,1),p(c,10,1),nil),true)
eq(C.prefer(p(a,11,5),p(b,10,1),nil),true)
eq(C.prefer(p(a,10,5),nil,nil),true)
print('PASS: '..n..' script and target assertions')
