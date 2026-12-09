-- DBO percentage telemetry, independent from the absolute-mana catalog.
local M={manaUnit='percent'}
local WINDOW,LIMIT,MIN=400,8,3
local CAL_MIN=5
local function finite(v) return type(v)=='number' and v==v and math.abs(v)<math.huge end
local function percent(v) return finite(v) and v>=0 and v<=100 end
local function key(s)
  if type(s)~='string' or #s>160 or s:find('%c') then return nil end
  s=s:match('^%s*(.-)%s*$'):lower();if s~='' then return s end
end
local function append(t,v) t[#t+1]=v;if #t>LIMIT then table.remove(t,1) end end
local function estimate(t,tolerance,min,signed)
  if type(t)~='table' or #t>LIMIT then return nil,0 end
  local n=#t;if n<(min or MIN) then return nil,n end
  local a={};for i=1,n do if not finite(t[i]) or (not signed and t[i]<0) then return nil,n end;a[i]=t[i] end
  table.sort(a);if tolerance and a[n]-a[1]>tolerance then return nil,n end
  local mid=(a[math.floor((n+1)/2)]+a[math.ceil((n+1)/2)])/2
  return math.floor(mid*100+0.5)/100,n,a[n]-a[1]
end
function M.new(storage)
  local A,scope,clock,running,pending,quiet={},nil,nil,false,nil,0
  local bucket,persisted,counters,last={},false,{},{}
  local mode='passive'
  local function mark(p,reason) if p then p.reasons[reason]=true end end
  local function count(k) counters[k]=(counters[k] or 0)+1 end
  local function reject(k) count(k);count('discarded') end
  local function finish()
    local p=pending;pending=nil;if not p then return end
    if p.bad then mark(p,'invalidated') end
    local drop=p.drop and not p.manaBad
    local cd=p.cd and not p.cdBad
    local group=p.group and not p.groupBad
    if not p.echo then count('missingEcho') end
    if not drop then count('missingMana') end
    if not cd then count('missingCooldown') end
    local correlated=p.echo or (drop and (cd or group))
    if mode~='calibration' and not p.netSeen and not drop and not (correlated and (cd or group)) then reject('noEvidence');return end
    local b=bucket[p.spell]
    if not b then
      local size=0;for _ in pairs(bucket) do size=size+1 end
      if size>=128 then reject('catalogFull');return end
      b={mp={},net={},cd={},group={},groupCd={},intervals={},rejected={}};bucket[p.spell]=b
    end
    if type(b)~='table' then reject('invalidBucket');return end
    for _,k in ipairs({'mp','net','cd','group','groupCd','intervals'}) do
      if type(b[k])~='table' then reject('invalidBucket');return end
    end
    if type(b.rejected)~='table' then reject('invalidBucket');return end
    if cd and correlated and not p.bad then
      if b.icon~=p.icon then b.icon=p.icon;b.cd={};b.group={};b.groupCd={} end
      append(b.cd,p.cd);count('cooldownSamples')
    end
    if correlated and not p.bad and (cd or group) then
      append(b.group,group and p.group or false);append(b.groupCd,group and p.groupCd or false)
    end
    if type(b.context)~='table' then b.context={} end
    if p.netSeen and not p.reasons.overlap and not p.reasons.invalidMana and not p.reasons.discontinuousMana then
      append(b.net,p.netDelta);count('netSamples')
    elseif not p.netSeen and p.polled and p.drop and not p.reasons.overlap then
      append(b.net,p.drop);count('polledNetSamples')
    end
    if mode=='calibration' then
      if not p.echo then mark(p,'noEcho') end
      if not drop or p.polled then mark(p,'noIsolatedDrop') end
      if p.manaBad then mark(p,'manaConflict') end
      if next(p.reasons)==nil then
        append(b.mp,p.drop);count('manaSamples')
      else
        count('calibrationRejected')
        for reason in pairs(p.reasons) do
          b.rejected[reason]=(b.rejected[reason] or 0)+1
          count('reject_'..reason)
        end
      end
    end
    for reason in pairs(p.reasons) do b.context[reason]=(b.context[reason] or 0)+1 end
    if p.echo and drop and not p.polled and not p.bad then
      local prior=last[p.spell]
      if prior and p.time>prior and p.time-prior<=60000 then append(b.intervals,p.time-prior) end
      last[p.spell]=p.time
    end
    if p.netSeen or drop or (correlated and not p.bad and (cd or group)) then count('accepted') else reject('noEvidence') end
  end
  function A.sync(identity,t,world,character)
    if not identity or not finite(t) or identity~=scope or (clock and t<clock) then
      running,pending,quiet=false,nil,0;bucket,persisted,counters,last={},false,{},{};scope=identity
      local root=storage.lancellothLearnedSpellsPercentV2
      if identity and key(world) and key(character) and type(root)=='table' and root.version==1 and type(root.scopes)=='table' then
        local saved=root.scopes[#world..':'..world..character]
        if type(saved)=='table' then bucket,persisted=saved,true end
      end
    end
    clock=finite(t) and t or nil
    if running and pending and t>pending.time+WINDOW then finish() end
    return running
  end
  function A.start(identity,t,world,character,requestedMode)
    if not identity or not finite(t) then return false,'offline' end
    requestedMode=requestedMode or 'passive'
    if requestedMode~='passive' and requestedMode~='calibration' then return false,'invalid mode' end
    if A.sync(identity,t) then
      if mode==requestedMode then return true end
      A.stop()
    end
    mode=requestedMode
    bucket,persisted,counters,last={},false,{},{}
    if key(world) and key(character) then
      local root=storage.lancellothLearnedSpellsPercentV2
      if root==nil then root={version=1,scopes={}};storage.lancellothLearnedSpellsPercentV2=root end
      if type(root)~='table' or root.version~=1 or type(root.scopes)~='table' then return false,'invalid percent catalog; preserved' end
      local k=#world..':'..world..character
      if root.scopes[k]==nil then root.scopes[k]={} end
      if type(root.scopes[k])~='table' then return false,'invalid percent scope' end
      bucket,persisted=root.scopes[k],true
    end
    running=true;quiet=t;return true
  end
  function A.stop() running,pending=false,nil;return true end
  local function current(t)
    if running and pending and finite(t) and t>=pending.time and t<=pending.time+WINDOW then return pending end
  end
  function A.attempt(spell,source,t,mp,shield)
    if not running or not finite(t) then return end
    local combo=source=='combo' or source=='combo_up'
    if combo then count('attempts') end
    if pending then
      if t>pending.time+WINDOW then finish()
      else mark(pending,'overlap');pending.bad=true;finish();reject('overlap');quiet=t+WINDOW;return end
    end
    if t<quiet then if combo then count('quietSkipped') end;return end
    if not combo then quiet=t+WINDOW;return end
    local k=key(spell);if not k then return end
    pending={spell=k,time=t,baseline=percent(mp) and mp or nil,reasons={},netDelta=0}
    if shield~=false then mark(pending,shield==true and 'shield' or 'shieldUnknown') end
  end
  function A.invalidate(t)
    if not running or not finite(t) then return end
    if pending then pending.bad=true;mark(pending,'invalidated') end
    quiet=math.max(quiet,t+WINDOW)
  end
  function A.echo(spell,t)
    local p=current(t);if not p then return end
    if key(spell)==p.spell then if not p.echo then count('matchedEcho') end;p.echo=true
    else p.bad=true;mark(p,'otherEcho');count('otherEcho') end
  end
  function A.item(t)
    if not running then return end;count('itemEvents')
    local p=current(t);if p then p.manaBad=true;mark(p,'item') end
    if mode=='calibration' then quiet=math.max(quiet,t+WINDOW) end
  end
  function A.context(reason,t)
    if not running then return end
    count(reason..'Events');mark(current(t),reason)
    if mode=='calibration' then quiet=math.max(quiet,t+WINDOW) end
  end
  function A.isRunning() return running end
  function A.isCalibrating() return running and mode=='calibration' end
  function A.needsPoll() return running and pending~=nil and not pending.netSeen and not pending.drop end
  function A.mana(value,old,t)
    if not running then return end;count('manaEvents')
    local p=current(t)
    if not percent(value) or not percent(old) then
      if p then p.manaBad=true;mark(p,'invalidMana') end
      count('manaConflict');return
    end
    if not p then
      if value<old then count('unassociatedDrops');if mode=='calibration' then quiet=math.max(quiet,t+WINDOW) end end
      return
    end
    if p.lastOld==old and p.lastValue==value then return end
    if p.lastValue and math.abs(p.lastValue-old)>0.01 then mark(p,'discontinuousMana');p.manaBad=true end
    if not p.lastValue and p.baseline and math.abs(p.baseline-old)>1 then mark(p,'baselineMismatch') end
    p.lastOld,p.lastValue=old,value
    p.netSeen=true;p.netDelta=p.netDelta+old-value
    if value>old then mark(p,'regeneration');return end
    if value==old then return end
    local delta=math.floor((old-value)*100+0.5)/100
    if delta<=0 then return end
    if p.drop and not p.polled then
      if p.eventOld==old and p.eventValue==value then return end
      p.manaBad=true;mark(p,'manaConflict');count('manaConflict');return
    end
    p.drop,p.polled,p.eventOld,p.eventValue=delta,false,old,value
  end
  function A.pollMana(value,t)
    local p=current(t)
    if not p or not percent(value) or not percent(p.baseline) or p.drop or p.manaBad then return end
    if value<p.baseline then p.drop=math.floor((p.baseline-value)*100+0.5)/100;p.polled=true;count('polledDrops') end
  end
  function A.cooldown(id,duration,isGroup,t)
    if not running then return end;count(isGroup and 'groupEvents' or 'cooldownEvents')
    local p=current(t);if not p then return end
    if not finite(id) or id<0 or id%1~=0 or not finite(duration) or duration<=0 or duration>3600000 then return end
    if isGroup then
      local g='icon:'..id
      if p.group and (p.group~=g or p.groupCd~=duration) then p.groupBad=true end
      p.group,p.groupCd=g,duration
    else
      if p.cd and (p.cd~=duration or p.icon~=id) then p.cdBad=true end
      p.cd,p.icon=duration,id
    end
  end
  function A.get(spell)
    local b=bucket[key(spell) or ''];local m,e={}, {unit='percent'}
    if type(b)~='table' then return m,e end
    e.manaPercent,e.mana,e.manaDispersion=estimate(b.mp,1,CAL_MIN)
    e.source=e.manaPercent and 'calibration' or 'unknown'
    e.netMana,e.netCount=estimate(b.net,nil,1,true)
    e.rejected={};for reason,n in pairs(b.rejected or {}) do e.rejected[reason]=n end
    e.context={};for reason,n in pairs(b.context or {}) do e.context[reason]=n end
    e.individualCooldown,e.cooldown=estimate(b.cd,0)
    if type(b.group)=='table' and #b.group>=MIN and #b.group<=LIMIT and type(b.group[1])=='string' then
      local same=true;local g=b.group[1]
      for i=2,#b.group do if b.group[i]~=g then same=false end end
      local d,n=estimate(b.groupCd,0)
      if same and g:match('^icon:%d+$') and d and n==#b.group then m.group,m.groupCooldownMs=g,d;m.cooldownMs=e.individualCooldown end
    end
    if type(b.intervals)=='table' and #b.intervals<=LIMIT then
      for _,v in ipairs(b.intervals) do if finite(v) and v>0 then e.observedIntervalMs=math.min(e.observedIntervalMs or v,v) end end
    end
    return m,e
  end
  function A.status()
    local copy={};for k,v in pairs(counters) do copy[k]=v end
    return {running=running,persisted=persisted,discarded=counters.discarded or 0,counters=copy,windowMs=WINDOW,unit='percent',mode=mode,calibrationMinimum=CAL_MIN}
  end
  return A
end
Lancelloth=Lancelloth or {}
Lancelloth.comboPercent=M
return M
