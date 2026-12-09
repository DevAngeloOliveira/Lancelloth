-- Reproduce a loader which executes a chunk but discards its return value.
local f=assert(io.open('vBot/vlib.lua','rb'));local source=f:read('*a');f:close()
local a=assert(source:find('-- Optional spell coordination. The client loader',1,true))
local b=assert(source:find('-- Optional spell coordination. Missing module',a+1,true))
local n=0
local function eq(x,y) assert(x==y,tostring(x)..' ~= '..tostring(y));n=n+1 end
local run=dofile
local mode='nil'
local fixture={new=function() end}
function dofile(path)
  if path=='fixture' then
    if mode=='error' then error('fixture failure') end
    if mode=='nil' then Lancelloth.fixture=fixture;return nil end
    if mode=='true' then Lancelloth.fixture=fixture;return true end
    if mode=='table' then return fixture end
    if mode=='missing' then Lancelloth.fixture=nil;return nil end
    if mode=='invalid' then return {} end
  end
  run(path:sub(2)) -- intentionally discard return value
end
Lancelloth=nil
local loadModule=assert((loadstring or load)(source:sub(a,b-1)..'\nreturn lbLoadModule'))()
eq(loadModule('fixture','fixture','new'),fixture)
mode='true';eq(loadModule('fixture','fixture','new'),fixture)
mode='table';eq(loadModule('fixture','fixture','new'),fixture)
mode='error';local mod,err=loadModule('fixture','fixture','new');eq(mod,nil);eq(err:find('fixture failure',1,true)~=nil,true)
mode='missing';mod,err=loadModule('fixture','fixture','new');eq(mod,nil);eq(err:find('module not published',1,true)~=nil,true)
mode='invalid';mod,err=loadModule('fixture','fixture','new');eq(mod,nil);eq(err:find('fixture.new',1,true)~=nil,true)
mod,err=loadModule('/vBot/recovery_profiles.lua','recoveryProfiles','new');eq(type(mod),'table');eq(mod,Lancelloth.recoveryProfiles);eq(type(mod.new),'function');eq(err,nil)
dofile=run
print('PASS: '..n..' loader contract assertions')
