-- Client boundaries only are stubbed. Load actual targeting implementation.
local checks = 0
local function eq(a,b) assert(a==b, tostring(a).." ~= "..tostring(b)); checks=checks+1 end
local button, saveText, textOpened, warnings
warnings = 0
function warn() warnings=warnings+1 end
storage = {}
UI = {
  Button = function(name, cb) eq(name,"Creature List"); button=cb end,
  MultilineEditorWindow = function(text, opts, cb) textOpened=text; saveText=cb end
}
function string.trim(s) return s:match("^%s*(.-)%s*$") end
local rule = {name="*", regex="^.*$", priority=5, danger=2}
TargetBot = { targetList = {getChildren=function() return {{value=rule}} end} }
local regexCalls=0
function regexMatch(name,pattern) regexCalls=regexCalls+1; return {{name}} end
local function creature(name) return {getName=function() return name end} end
local wolf, bear = creature("Wolf"), creature("Bear")
dofile("targetbot/creature.lua")
local C=TargetBot.Creature
C.calculatePriority=function(_,cfg) return cfg.priority,false end
eq(storage.creatureList,nil)
eq(C.getConfigs(wolf)[1],rule)
eq(regexCalls,1)
button(); eq(textOpened,"")
saveText(" WOLF \r\n Dragon\n\n wolf\n")
eq(storage.creatureList," WOLF \r\n Dragon\n\n wolf\n")
eq(C.isIgnored("wolf"),true)
eq(C.isIgnored("DRAGON"),true)
eq(C.isIgnored("Wolf Cub"),false)
eq(C.isIgnored(""),false)
eq(#C.getConfigs(wolf),0)
eq(C.calculateParams(wolf,{}).priority,0)
eq(C.calculateParams(wolf,{}).config,nil)
eq(C.getConfigs(bear)[1],rule)
eq(regexCalls,2)
eq(C.getConfigs(bear)[1],rule); eq(regexCalls,2)
storage.creatureList="bear"
eq(#C.getConfigs(bear),0); eq(regexCalls,2)
eq(C.getConfigs(wolf)[1],rule); eq(regexCalls,3)
storage.creatureList="*\n  "
eq(C.isIgnored("Wolf"),false); eq(C.isIgnored("*"),true)
button(); eq(textOpened,"*\n  ")
saveText(string.rep("x",65537)); eq(storage.creatureList,"*\n  "); eq(warnings,1)
saveText(false); eq(warnings,2)
saveText(""); eq(storage.creatureList,""); eq(C.isIgnored("*"),false)
local invalid={invalid=true}; storage.creatureList=invalid
button(); eq(warnings,3); eq(storage.creatureList,invalid); eq(C.getConfigs(wolf)[1],rule)
eq(rule.priority,5); eq(rule.danger,2)
UI=nil
dofile("targetbot/creature.lua")
eq(TargetBot.Creature.buildRegex("Rat*"),"^rat.*$")
print("PASS ndbo_target_ignore: "..checks.." assertions")
