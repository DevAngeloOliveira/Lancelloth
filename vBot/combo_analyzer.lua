-- Passive, bounded learning. All observations are advisory; no client actions.
local M={}
local WINDOW,LIMIT,MIN=750,8,3
local function finite(n) return type(n)=="number" and n==n and math.abs(n)<math.huge end
local function key(s)
  if type(s)~="string" or #s>160 or s:find("%c") then return nil end
  s=s:match("^%s*(.-)%s*$"):lower()
  if s~="" then return s end
end
local function stable(values)
  if type(values)~="table" or #values>LIMIT then return nil,0 end
  local count=#values
  if count<MIN then return nil,count end
  local first=values[1]
  if not finite(first) or first<0 then return nil,count end
  for i=2,count do if values[i]~=first then return nil,count end end
  return first,count
end
local function append(t,v)
  t[#t+1]=v
  if #t>LIMIT then table.remove(t,1) end
end
function M.new(storage)
  local A,scope,clock,running,pending,quiet={},nil,nil,false,nil,0
  local bucket,persisted,discarded={},false,0
  local counters={}
  local function count(k) counters[k]=(counters[k] or 0)+1 end
  local function reject(k) discarded=discarded+1;count(k) end
  local function finish()
    if not pending then return end
    local p=pending;pending=nil
    if p.bad then reject("invalidated");return end
    local cd=p.cd and not p.cdBad
    local group=p.group and not p.groupBad
    local drop=p.manaDrop and not p.manaBad
    if not p.echo then count("missingEcho") end
    if not cd then count("missingCooldown") end
    if not group then count("missingGroup") end
    if not drop then count("missingMana") end
    local corroborated=p.echo or (drop and (cd or group))
    local b=bucket[p.spell]
    if not b then
      local size=0;for _ in pairs(bucket) do size=size+1 end
      if size>=128 then reject("catalogFull");return end
      b={mana={},cd={},group={},groupCd={},net={}};bucket[p.spell]=b
    end
    if type(b)~="table" or type(b.mana)~="table" or type(b.cd)~="table"
        or type(b.group)~="table" or type(b.groupCd)~="table" then reject("invalidBucket");return end
    if b.net==nil then b.net={} end
    if type(b.net)~="table" then reject("invalidBucket");return end
    if cd and corroborated and b.icon~=p.icon then
      local hadIcon=b.icon~=nil
      b.icon=p.icon;b.cd={};b.group={};b.groupCd={}
      -- Preserve pre-existing mana observations if no icon had been learned.
      if hadIcon then b.mana={};b.net={} end
    end
    local accepted=false
    if cd and corroborated then append(b.cd,p.cd);count("cooldownSamples");accepted=true end
    if corroborated and (cd or group) then
      append(b.group,group and p.group or false)
      append(b.groupCd,group and p.groupCd or false)
      if group then count("groupSamples");accepted=true end
    end
    if drop then
      if corroborated then append(b.mana,p.manaDrop);count("manaSamples");accepted=true
      else append(b.net,p.manaDrop);count("tentativeMana");accepted=true end
    end
    if accepted then count("accepted") else reject("noEvidence") end
  end
  function A.sync(identity,t)
    if not identity or not finite(t) or scope~=identity or (clock and t<clock) then
      running,pending,quiet=false,nil,0
      bucket,persisted,discarded,counters={},false,0,{}
      scope=identity
    end
    clock=finite(t) and t or nil
    if running and pending and t>pending.time+WINDOW then finish() end
    return running
  end
  function A.start(identity,t,world,character)
    if not identity or not finite(t) then return false,"offline" end
    if A.sync(identity,t) then return true end
    bucket,persisted,discarded,counters={},false,0,{}
    if key(world) and key(character) then
      local root=storage.lancellothLearnedSpells
      if root==nil then root={version=1,scopes={}};storage.lancellothLearnedSpells=root end
      if type(root)~="table" or root.version~=1 or type(root.scopes)~="table" then
        return false,"invalid learned catalog; preserved"
      end
      local k=#world..":"..world..character
      if root.scopes[k]==nil then root.scopes[k]={} end
      if type(root.scopes[k])~="table" then return false,"invalid learned scope" end
      bucket,persisted=root.scopes[k],true
    end
    running=true;quiet=t;return true
  end
  function A.stop() running,pending=false,nil;return true end
  function A.attempt(spell,source,t,mp)
    if not running or not finite(t) then return end
    if pending and t>pending.time+WINDOW then finish() end
    local isCombo=source=="combo" or source=="combo_up"
    if isCombo then count("attempts") end
    if pending then
      pending=nil;reject("overlap");quiet=t+WINDOW;return
    end
    if t<quiet then if isCombo then count("quietSkipped") end;return end
    if not isCombo then quiet=t+WINDOW;return end
    local k=key(spell)
    if not k then return end
    pending={spell=k,time=t,baseline=finite(mp) and mp or nil}
  end
  function A.invalidate(t)
    if not running or not finite(t) then return end
    if pending then pending.bad=true end
    quiet=math.max(quiet,t+WINDOW)
  end
  local function current(t)
    if not running or not pending or not finite(t) or t<pending.time or t>pending.time+WINDOW then return nil end
    return pending
  end
  function A.echo(spell,t)
    if not running then return end
    local p=current(t)
    if not p then return end
    if key(spell)==p.spell then
      if not p.echo then count("matchedEcho") end
      p.echo=true
    else p.bad=true;count("otherEcho") end
  end
  function A.item(t)
    if not running then return end
    count("itemEvents")
    local p=current(t)
    if p then p.manaBad=true end
  end
  function A.mana(value,old,t)
    if not running then return end
    count("manaEvents")
    local p=current(t)
    if not p then return end
    if value==old then return end
    if not finite(value) or not finite(old) or value<0 or old<=value
        or old~=p.baseline or (p.manaDrop and not p.polled) then
      p.manaBad=true;count("manaConflict");return
    end
    p.manaDrop=old-value;p.polled=false
  end
  function A.pollMana(value,t)
    local p=current(t)
    if not p or not finite(value) or not finite(p.baseline) or value<0 or p.manaBad then return end
    if value>p.baseline then p.manaBad=true;return end
    if p.manaDrop then
      if value~=p.baseline-p.manaDrop then p.manaBad=true end
    elseif value<p.baseline then p.manaDrop=p.baseline-value;p.polled=true;count("polledDrops") end
  end
  function A.cooldown(id,duration,isGroup,t)
    if not running then return end
    count(isGroup and "groupEvents" or "cooldownEvents")
    local p=current(t)
    if not p then return end
    if not finite(id) or id<0 or id%1~=0 or not finite(duration) or duration<=0 or duration>3600000 then
      count("invalidCooldown");return
    end
    if isGroup then
      local g="icon:"..id
      if p.group and (p.group~=g or p.groupCd~=duration) then p.groupBad=true end
      p.group,p.groupCd=g,duration
    else
      if p.cd and (p.cd~=duration or p.icon~=id) then p.cdBad=true end
      p.cd,p.icon=duration,id
    end
  end
  function A.get(spell)
    local b=bucket[key(spell) or ""]
    if type(b)~="table" then return {},{} end
    local meta,n={},{}
    meta.manaCost,n.mana=stable(b.mana)
    meta.cooldownMs,n.cooldown=stable(b.cd)
    n.tentativeMana,n.tentativeCount=stable(b.net)
    if type(b.group)=="table" and #b.group>=MIN and #b.group<=LIMIT and type(b.group[1])=="string" then
      local g=b.group[1];local same=true
      for i=2,#b.group do if b.group[i]~=g then same=false end end
      local d,c=stable(b.groupCd)
      if same and g:match("^icon:%d+$") and d and c==#b.group then meta.group,meta.groupCooldownMs=g,d end
    end
    n.individualCooldown=meta.cooldownMs
    if not meta.group then meta.cooldownMs=nil end
    return meta,n
  end
  function A.status()
    local copy={};for k,v in pairs(counters) do copy[k]=v end
    return {running=running,persisted=persisted,discarded=discarded,counters=copy,windowMs=WINDOW}
  end
  return A
end
Lancelloth=Lancelloth or {}
Lancelloth.comboAnalyzer=M
return M
