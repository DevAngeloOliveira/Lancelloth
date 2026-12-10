local M=dofile('vBot/creature_cache.lua')
local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local id={};local p={x=1,y=2,z=7};local t=10
local a,b={},{};local list={a,b};local scans=0;local fault=false
local function scan() scans=scans+1;if fault then error('native') end;return list end
local c=M.new(scan)
local x=c.get(id,p,t);eq(#x,2);eq(x[1],a);x[1]=nil
x=c.get(id,p,t);eq(x[1],a);eq(scans,1);eq(c.status().hits,1)
p.x=2;c.get(id,p,t);eq(scans,2)
p.z=8;c.get(id,p,t);eq(scans,3)
c.get(id,p,t+1);eq(scans,4);c.get(id,p,t);eq(scans,5)
id={};c.get(id,p,t);eq(scans,6)
c.invalidate();list={b};eq(c.get(id,p,t)[1],b);eq(scans,7)
eq(c.get(nil,p,t),nil);eq(c.status().retained,0);eq(c.get(id,nil,t),nil);eq(c.get(id,p,0/0),nil)
fault=true;local v,why=c.get(id,p,t);eq(v,nil);eq(why,'scan_failed');eq(c.status().failures,1)
fault=false;eq(#c.get(id,p,t),1);eq(c.status().retained,1)
list={};for i=1,1025 do list[i]=a end;c.invalidate();eq(#c.get(id,p,t),1025);eq(c.status().retained,0);local before=scans;c.get(id,p,t);eq(scans,before+1)
local handlers={};local function register(fn) handlers[#handlers+1]=fn end
list={a,b};local online=true
local function context() if online then return id,p,t end end
local api=M.bind({scan=scan,context=context,appear=register,disappear=register,position=register})
eq(#handlers,3);before=scans;eq(#api.get(),2);eq(#api.get(),2);eq(scans,before+1)
for i=1,3 do handlers[i]();api.get() end;eq(scans,before+4)
api.setEnabled(false);eq(api.get(),nil);eq(api.status().retained,0);eq(api.setEnabled(true),true);eq(#api.get(),2)
online=false;eq(api.get(),nil);eq(api.status().retained,0);online=true
local missing=M.bind({scan=scan,context=context,appear=register,position=register});eq(missing.get(),nil);eq(missing.setEnabled(true),false)
local failed=M.bind({scan=scan,context=context,appear=register,disappear=function() error('bad callback') end,position=register});eq(failed.get(),nil)
local bad=M.bind({scan=scan,context=function() error('bad context') end,appear=register,disappear=register,position=register});v,why=bad.get();eq(v,nil);eq(why,'context_failed')
print('PASS: '..n..' creature cache assertions')
