-- Exercise the actual HUD block with isolated widget and chat boundaries.
local file=assert(io.open('vBot/ingame_editor.lua','rb'));local source=file:read('*a');file:close()
local a=assert(source:find('-- TimeSpell uses observed chat echoes',1,true))
local b=assert(source:find('\n\n\n\nend\nend',a,true))
local n=0
local function eq(x,y) assert(x==y,tostring(x)..' ~= '..tostring(y));n=n+1 end
local tick,chat,enabled,online,name=nil,nil,true,true,'A'
local textCalls,colorCalls,destroyed,created=0,0,0,0
now=1000
player={getName=function() return name end}
g_game={isOnline=function() return online end,getWorldName=function() return 'World' end}
ui={title={isOn=function() return enabled end}}
spellsWidgets={};spellWidget='test';modules={game_interface={getMapPanel=function() return {} end}}
local object={enabled=true,spell='spell',onScreen='Buff',x=10,y=20,activeTime=2000,totalTime=4000}
TimeSpellConfig={spells={spell=object}}
function formatRemainingTime(t) return string.format('%.0f',(t-now)/1000)..'s' end
function attachSpellWidgetCallbacks() end
function setupUI()
  created=created+1
  return {setPosition=function(self,p) self.pos=p end,setText=function(self,t) self.text=t;textCalls=textCalls+1 end,
    setColor=function(self,c) self.color=c;colorCalls=colorCalls+1 end,destroy=function() destroyed=destroyed+1 end}
end
function macro(ms,fn) eq(ms,100);tick=fn end
function onTalk(fn) chat=fn end
assert((loadstring or load)(source:sub(a,b-1)))()
tick();eq(created,1);eq(spellsWidgets.spell.text,'Buff ~');eq(spellsWidgets.spell.color,'green');eq(spellsWidgets.spell.pos.x,10)
tick();eq(textCalls,1);eq(colorCalls,1)
chat('Other',0,0,'spell');eq(object.totalCd,0)
chat('A',0,0,'SPELL');eq(object.activeCd,3000);eq(object.totalCd,5000)
tick();eq(spellsWidgets.spell.color,'yellow');eq(spellsWidgets.spell.text,'Buff: ~2s')
now=1100;tick();eq(textCalls,2);eq(colorCalls,2)
now=2100;tick();eq(spellsWidgets.spell.text,'Buff: ~1s');eq(colorCalls,2)
now=3000;tick();eq(spellsWidgets.spell.color,'red');eq(spellsWidgets.spell.text,'Buff: ~2s')
now=5000;tick();eq(spellsWidgets.spell.color,'green');eq(spellsWidgets.spell.text,'Buff ~')
enabled=false;tick();eq(spellsWidgets.spell,nil);eq(destroyed,1)
enabled=true;tick();eq(created,2)
chat('A',0,0,'spell');name='B';tick();eq(object.totalCd,0);eq(created,3);eq(destroyed,2)
chat('B',0,0,'spell');online=false;tick();eq(spellsWidgets.spell,nil);eq(object.activeCd,0);eq(object.totalCd,0)
online=true;tick();eq(created,4);chat('B',0,0,'spell');now=400;tick();eq(object.totalCd,0)
TimeSpellConfig.spells={};tick();eq(spellsWidgets.spell,nil)
TimeSpellConfig.spells={spell=object};object.totalTime=-1;chat('B',0,0,'spell');eq(object.totalCd,0)
print('PASS: '..n..' TimeSpell HUD assertions')
