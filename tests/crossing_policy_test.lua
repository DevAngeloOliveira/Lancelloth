local M=dofile('vBot/crossing_policy.lua')
local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local s={player={x=1,y=1,z=7},dest={x=2,y=1,z=7},loaded=true,crossing={enabled=true,item=1111,spell='skip',up='jump up',down='jump down'},toZ=6,hasItem=true}
local function check(action,arg) local a,b=M.plan(s);eq(a,action);if arg then eq(b,arg) end end
check('walk_strict');s.loaded=false;check(nil,'unknown_tile');s.loaded=true
s.special=1948;check('use_special');s.special=595;check('use_with',1111)
s.hasItem=false;check('walk_stair');s.hasItem=true;s.special=386;check('walk_stair')
s.player.x=2;check('skip','skip');s.crossing.spell='';check(nil,'at_destination')
s.special=nil;check('jump','jump up');s.toZ=8;check('jump','jump down');s.toZ=9;check(nil,'no_crossing')
s.toZ=7;check(nil,'no_crossing');s.toZ=nil;check(nil,'no_crossing')
s.stair=1666;s.useItem=true;check('use_stair');s.useItem=false;check(nil,'at_destination')
s.player.x=1;check('walk_stair');s.useItem=true;check('use_stair')
s.special=595;s.toZ=6;check('use_with',1111);s.crossing.enabled=false;check('use_stair')
s.stair=nil;check(nil,'no_crossing');s.crossing.enabled=true;s.useItem=false;s.toZ=nil;check('walk_stair')
s.player.z=8;check(nil,'unknown_tile');s.player.z=7;s.dest.x=0/0;check(nil,'unknown_tile')
eq(M.plan(nil),nil)
print('PASS: '..n..' crossing policy assertions')
