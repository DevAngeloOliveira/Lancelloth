-- Run from repository root: lua tests/navigation_test.lua
-- Real modules, isolated OTClient boundaries. No in-game execution.
local checks = 0
local function eq(actual, expected)
  assert(actual == expected, tostring(actual) .. ' ~= ' .. tostring(expected))
  checks = checks + 1
end
local function read(path)
  local f = assert(io.open(path, 'rb'))
  local s = f:read('*a'); f:close(); return s
end
local function block(path, first, last)
  local s = read(path)
  local a = assert(s:find(first, 1, true))
  local b = assert(s:find(last, a + #first, true))
  return s:sub(a, b - 1)
end
local function loadEnv(code, env)
  setmetatable(env, {__index = _G})
  if setfenv then
    local f = assert(loadstring(code)); setfenv(f, env); return f
  end
  return assert(load(code, 'navigation_test', 't', env))
end

-- CaveBot: exercise real macro body, with a controlled waypoint list.
local a, b = {action='wait'}, {action='next'}
local rows, focused = {a,b}, a
local list = {
  getChildCount=function() return #rows end,
  getFocusedChild=function() return focused end,
  getFirstChild=function() return rows[1] end,
  getChildIndex=function(_,r) for i,v in ipairs(rows) do if v==r then return i end end end,
  getChildByIndex=function(_,i) return rows[i] end,
  focusChild=function(_,r) focused=r end,
}
local attempts, paused, warnings, tick = {}, 0, 0, nil
local result = 'retry'
local cave = {Actions={},resetWalking=function() end,doWalking=function() return false end,
  setOff=function() paused=paused+1 end}
cave.Actions.wait = {callback=function(_,r,prev) attempts[#attempts+1]={r,prev}; return result end}
cave.Actions.next = {callback=function(_,r,prev) attempts[#attempts+1]={r,prev}; return true end}
local env={CaveBot=cave,ui={list=list},macro=function(_,cb) tick=cb;return {} end,
  warn=function() warnings=warnings+1 end}
loadEnv(block('cavebot/cavebot.lua','local actionRetries = 0','-- Lancelloth F9'),env)()
tick();tick();eq(attempts[1][1],0);eq(attempts[2][1],1)
focused=b;tick();eq(attempts[3][1],0);eq(focused,a)
eq(cave.setRetryLimit('wait',1),true);tick();tick();eq(paused,1);eq(warnings,1)
eq(cave.setRetryLimit('wait',0),true);eq(cave.setRetryLimit('missing',1),false)
eq(cave.setRetryLimit('wait',-1),false);eq(cave.setRetryLimit('wait',1.5),false)
result='bad';tick();eq(focused,b);tick();eq(attempts[#attempts][2],false)
cave.Actions.wait.callback=function() error('failure') end
tick();tick();eq(attempts[#attempts][2],false)
rows={};focused=nil;tick();eq(paused,1)

-- Target names: wildcard compatibility, literal regex metacharacters, cache.
local target={}
loadEnv(read('targetbot/creature.lua'),{TargetBot=target})()
local build=target.Creature.buildRegex
eq(build('*'),'^.*$');eq(build(' Rat, Dragon* , '),'^rat$|^dragon.*$')
eq(build('a.b (x)+[y]'),[[^a\.b \(x\)\+\[y\]$]])
eq(build('a?b'),'^a.?b$');eq(build(' , '),nil);eq(build(1),nil)
eq(build([[a\b]]),[[^a\\b$]])

-- Looting: load the actual complete module and fake only client/UI events.
local scheduled, opened, disappeared, message = nil,nil,nil,nil
local online, on, nowPos = true,true,{x=1,y=1,z=7}
local cap, closed, openCalls = 200,0,0
local currentItems, currentContainers = {},{}
local function selector()
  return {data={},setItems=function(self,v) self.data=v end,getItems=function(self) return self.data end}
end
local function field()
  return {value='',getText=function(self) return tostring(self.value) end,setText=function(self,v) self.value=v end}
end
local ui={items=selector(),containers=selector(),everyItem={on=false,setOn=function(self,v) self.on=v end,isOn=function(self) return self.on end},
  maxDangerPanel={value=field()},minCapacityPanel={value=field()}}
local corpse={getId=function() return 77 end,isContainer=function() return true end,setMarked=function() end}
local bag={lootContainer=false,getContainerItem=function() return {getId=function() return 88 end} end,
  getItemsCount=function() return 0 end,getCapacity=function() return 10 end}
local corpseWindow={lootContainer=false,getContainerItem=function() return corpse end}
local t={isOn=function() return on end,isOff=function() return not on end,save=function() end,walkTo=function() end,
  Creature={calculateParams=function() return {config={dontLoot=false}} end}}
local runtime={TargetBot=t,storage={extras={}},vBot={},now=0,
  UI={createWidget=function() return ui end,Container=function() end},
  player={getFreeCapacity=function() return cap end,getPosition=function() return nowPos end},
  g_game={isOnline=function() return online end,getContainers=function() return {bag} end,getPing=function() return 50 end,
    open=function() openCalls=openCalls+1;opened(corpseWindow) end,close=function() closed=closed+1 end},
  g_map={getTile=function() return {getTopUseThing=function() return corpse end} end},
  onTextMessage=function(cb) message=cb end,onContainerOpen=function(cb) opened=cb end,
  onCreatureDisappear=function(cb) disappeared=cb end,schedule=function(_,cb) scheduled=cb end,
  isInPz=function() return false end,findPath=function() return {} end,distanceFromPlayer=function() return 1 end}
loadEnv(read('targetbot/looting.lua'),runtime)()
local loot=t.Looting
loot.setup();local cfg={items={{id=123}},containers={{id=88}},maxDanger=10,minCapacity=100,everyItem=false};loot.update(cfg)
ui.maxDangerPanel.value.value='bad';eq(loot.process(0,0),false);eq(loot.getStatus(),'Invalid loot limits')
ui.maxDangerPanel.value.value=10;eq(loot.process(0,11),false);eq(loot.getStatus(),'High danger')
cap=10;loot.list={{pos=nowPos}};eq(loot.process(0,0),false);eq(#loot.list,0);cap=200
loot.list={123};eq(loot.process(0,0),false);eq(#loot.list,0)
loot.list={{pos={x=1,y=1,z=8},tries=0}};eq(loot.process(0,0),true);eq(#loot.list,0)
loot.list={{pos=nowPos,tries=0}};eq(loot.process(0,0),true);eq(openCalls,1);eq(corpseWindow.lootContainer,true)
local mob={isMonster=function() return true end,getPosition=function() return nowPos end,getName=function() return 'rat' end}
disappeared(mob);eq(type(scheduled),'function');loot.update(cfg);scheduled();eq(#loot.list,0)
disappeared(mob);on=false;scheduled();eq(#loot.list,0);on=true
online=false;loot.list={{pos=nowPos}};eq(loot.process(0,0),false);eq(#loot.list,0);eq(closed,0)
message(0,nil)
print('PASS: '..checks..' navigation and loot assertions')
