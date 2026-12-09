local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local made,destroyed,updates=0,0,0
local rows={}
monsterKill={content={},showList={setText=function()end,setColor=function()end},resetList={},setHeight=function(self,v) self.h=v end,getHeight=function(self)return self.h end}
local mkPanelname='monsterKill'
storage={[mkPanelname]={min=false}}
g_ui={loadUIFromString=function()
  made=made+1
  local row={name={setText=function(self,v)self.text=v end},count={setText=function(self,v)self.text=v;updates=updates+1 end},destroy=function()destroyed=destroyed+1 end}
  rows[#rows+1]=row;return row
end}
function onTalk()end;function onTextMessage()end
local f=assert(io.open('vBot/main.lua','rb'));local src=f:read('*a');f:close()
local a=assert(src:find('killList = {}',1,true));local b=assert(src:find('--- examples NOT NEEDED',a,true))
assert((loadstring or load)('local mkPanelname="monsterKill"\n'..src:sub(a,b-1)))()
eq(made,0);eq(destroyed,0)
checkKill(0,nil);checkKill(0,'unknown');eq(made,0)
checkKill(0,'Loot of a Wolf: coin');eq(made,1);eq(rows[1].name.text,'Wolf:');eq(rows[1].count.text,'x1');eq(updates,1)
checkKill(0,'Loot of an Orc: coin');eq(made,2);eq(updates,2)
checkKill(0,'Loot of a Wolf: coin');eq(made,2);eq(destroyed,0);eq(rows[1].count.text,'x2');eq(updates,3);eq(rows[2].count.text,'x1')
refreshMK();eq(updates,3);eq(made,2)
monsterKill.resetList.onClick();eq(destroyed,2);eq(next(killList),nil)
checkKill(0,'Loot of a Wolf: coin');eq(made,3);eq(rows[3].count.text,'x1');eq(killList.Wolf,1)
print('PASS: '..n..' kill list assertions')
