local M=dofile('vBot/special_catch.lua')
local C=M.new();local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local id={};local scope='World:Char'
local function read(t,spell,alias,slot,identity)
  return C.read(scope,identity or id,slot or 1,t,spell or 'Fire',alias or '')
end
local function reason(t,expected,spell,alias,slot,identity)
  local value,why=read(t,spell,alias,slot,identity);eq(value,nil);eq(why,expected)
end
local function observe(t,text) return C.observe(scope,id,1,t,text) end
reason(0,'idle');eq(C.start(scope,id,1,0,'',''),false)
eq(C.start(scope,id,1,0,'Fire','bad\ntext'),false)
eq(C.start(scope,id,1,0,'Fire',''),true);reason(0,'waiting_first')
eq(observe(100,'Ice'),false);eq(observe(200,' FIRE '),true);reason(200,'waiting_second')
eq(observe(200,'Fire'),false);eq(observe(349,'Fire'),false);eq(observe(2200,'fire'),true)
local value,why=read(2200);eq(value,2000);eq(why,'observed');eq(observe(3000,'fire'),false);eq(read(3000),2000)
reason(3000,'draft_changed','Other');reason(3000,'draft_changed','Fire','Alias')
eq(C.start(scope,id,1,4000,'Fire','Orange'),true);eq(observe(4050,'Fire'),false);eq(observe(4100,'orange'),true);eq(observe(4350,' ORANGE '),true);eq(read(4350,'Fire','Orange'),250)
reason(4350,'session_changed','Fire','Orange',2);reason(4400,'idle')
eq(C.start(scope,id,1,5000,'Fire',''),true);reason(5001,'session_changed',nil,nil,nil,{})
eq(C.start(scope,id,1,5000,'Fire',''),true);reason(4999,'session_changed')
eq(C.start(scope,id,1,5000,'Fire',''),true);reason(125001,'expired')
eq(C.start(scope,id,1,5000,'Fire',''),true);C.cancel();reason(5000,'idle')
eq(C.start(scope,id,11,5000,'Fire',''),false);eq(C.start(scope,id,1,0/0,'Fire',''),false)
print('PASS: '..n..' passive special catch assertions')
