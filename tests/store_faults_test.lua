local M=dofile('vBot/lancelloth_store.lua')
local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local disk, failures, calls, existsFailure
local function fresh()
  disk={cfg='old',['cfg.bak']='older'};failures={};calls=0;existsFailure=false
  return M.new({exists=function(p) if existsFailure then return nil end;return disk[p]~=nil end,
    read=function(p) return disk[p] end,
    write=function(p,s)
      calls=calls+1
      if (failures[p] or 0)>0 then failures[p]=failures[p]-1;disk[p]='partial';return nil,'write failure' end
      disk[p]=s;return true
    end},{encode=function(v) if v=='bad' then error('encode failure') end;return v end,
    decode=function(v) if v=='bad' or v=='partial' then error('decode failure') end;return v end})
end
local store=fresh()
local ok,err,info=store:save('cfg','new',{backupPath='cfg'});eq(ok,nil);eq(calls,0);eq(disk.cfg,'old')
existsFailure=true;ok,err,info=store:save('cfg','new');eq(ok,nil);eq(info.altered,false);eq(calls,0)
store=fresh();failures['cfg.bak']=1;ok,err,info=store:save('cfg','new');eq(ok,nil);eq(info.altered,false);eq(info.backupRestored,true);eq(disk.cfg,'old');eq(disk['cfg.bak'],'older')
store=fresh();failures['cfg.bak']=2;ok,err,info=store:save('cfg','new');eq(ok,nil);eq(info.backupAltered,true);eq(info.backupRestored,false);eq(disk.cfg,'old');eq(disk['cfg.bak'],'partial')
store=fresh();failures.cfg=1;ok,err,info=store:save('cfg','new');eq(ok,nil);eq(info.restored,true);eq(disk.cfg,'old');eq(disk['cfg.bak'],'old')
store=fresh();failures.cfg=2;ok,err,info=store:save('cfg','new');eq(ok,nil);eq(info.altered,true);eq(info.backupPath,'cfg.bak');eq(disk['cfg.bak'],'old')
store=fresh();disk.cfg='bad';local value,why,code,detail=store:readJson('cfg');eq(value,nil);eq(code,'corrompido_com_bak');eq(detail.backupPath,'cfg.bak');eq(calls,0)
ok,err,info=store:restoreBackup('cfg',{confirmed=false});eq(ok,nil);eq(calls,0);eq(disk.cfg,'bad')
ok=store:restoreBackup('cfg',{confirmed=true});eq(ok,true);eq(disk.cfg,'older');eq(disk['cfg.invalido'],'bad');eq(disk['cfg.bak'],'older')
store=fresh();ok,err,info=store:saveJson('cfg','bad');eq(ok,nil);eq(info.altered,false);eq(calls,0)
store=fresh();disk.cfg='bad';disk['cfg.bak']='bad';value,why,code=store:readJson('cfg');eq(value,nil);eq(code,'json');eq(calls,0)
store=fresh();ok=store:saveJson('cfg','new');eq(ok,true);eq(disk.cfg,'new');eq(disk['cfg.bak'],'old')
local backend=dofile('vBot/store_gresources.lua')
local existsValue=nil
local writes=0
local adapter=backend.backend({fileExists=function() return existsValue end,
  readFileContents=function() return 'old' end,writeFileContents=function() writes=writes+1 end})
local adapted=M.new(adapter)
eq(adapted:exists('cfg'),nil);eq(adapted:save('cfg','new'),nil);eq(writes,0)
existsValue=false;eq(adapted:exists('cfg'),false)
existsValue=true;eq(adapted:exists('cfg'),true)
existsValue='unknown';eq(adapted:exists('cfg'),nil)
print('PASS: '..n..' store fault assertions')
