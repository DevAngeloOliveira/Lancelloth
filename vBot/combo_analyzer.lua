-- Passive, bounded learning. No client actions. Observations are advisory.
local M={}
local WINDOW, LIMIT, MIN=400,8,3
local function finite(n) return type(n)=="number" and n==n and math.abs(n)<math.huge end
local function key(s)
  if type(s)~="string" or #s>160 or s:find("%c") then return nil end
  s=s:match("^%s*(.-)%s*$"):lower()
  if s~="" then return s end
end
local function stable(values)
  if type(values)~="table" or #values<MIN or #values>LIMIT then return nil,0 end
  local first=values[1]
  if not finite(first) or first<0 then return nil,0 end
  for i=2,#values do if values[i]~=first then return nil,#values end end
  return first,#values
end
local function append(t,v)
  t[#t+1]=v
  if #t>LIMIT then table.remove(t,1) end
end
function M.new(storage)
  local A, scope, clock, running, pending, quiet={},nil,nil,false,nil,0
  local bucket, persisted, discarded={},false,0
  local function finish()
    if not pending then return end
    local p=pending;pending=nil
    if p.bad or not p.echo then discarded=discarded+1;return end
    local b=bucket[p.spell]
    if not b then
      local count=0;for _ in pairs(bucket) do count=count+1 end
      if count>=128 then discarded=discarded+1;return end
      b={mana={},cd={},group={},groupCd={}};bucket[p.spell]=b
    end
    if type(b)~="table" or type(b.mana)~="table" or type(b.cd)~="table"
        or type(b.group)~="table" or type(b.groupCd)~="table" then discarded=discarded+1;return end
    -- Require an individual cooldown event as additional evidence for mana.
    if p.cd and not p.cdBad then
      if b.icon~=p.icon then
        b.icon=p.icon;b.mana={};b.cd={};b.group={};b.groupCd={}
      end
      append(b.cd,p.cd)
      if p.groupBad then
        append(b.group,false);append(b.groupCd,false)
      elseif p.group then
        append(b.group,p.group);append(b.groupCd,p.groupCd)
      else
        -- Absence of an event is not evidence of zero shared cooldown.
        append(b.group,false);append(b.groupCd,false)
      end
      if p.manaDrop and not p.manaBad then append(b.mana,p.manaDrop) end
    else discarded=discarded+1 end
  end
  function A.sync(identity,t)
    if not identity or not finite(t) or scope~=identity or (clock and t<clock) then
      running,pending,quiet=false,nil,0
      bucket,persisted,discarded={},false,0
      scope=identity
    end
    clock=finite(t) and t or nil
    if running and pending and t>pending.time+WINDOW then finish() end
    return running
  end
  function A.start(identity,t,world,character)
    if not identity or not finite(t) then return false,"offline" end
    if A.sync(identity,t) then return true end
    bucket,persisted,discarded={},false,0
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
    if pending then pending=nil;discarded=discarded+1;quiet=t+WINDOW;return end
    if t<quiet then quiet=t+WINDOW;return end
    if source~="combo" and source~="combo_up" then quiet=t+WINDOW;return end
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
    local p=current(t)
    if p and key(spell)==p.spell and not p.echo then p.echo=true
    else A.invalidate(t) end
  end
  function A.mana(value,old,t)
    local p=current(t)
    if not p then return end
    if p.manaDrop or not finite(value) or not finite(old) or old~=p.baseline or value<0 or old<=value then
      p.manaBad=true;return
    end
    p.manaDrop=old-value
  end
  function A.cooldown(id,duration,isGroup,t)
    local p=current(t)
    if not p or not finite(id) or id<0 or id%1~=0 or not finite(duration) or duration<=0 or duration>3600000 then return end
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
    if type(b.group)=="table" and #b.group>=MIN and #b.group<=LIMIT and type(b.group[1])=="string" then
      local g=b.group[1];local same=true
      for i=2,#b.group do if b.group[i]~=g then same=false end end
      local d,c=stable(b.groupCd)
      if same and g:match("^icon:%d+$") and d and c==#b.group then meta.group,meta.groupCooldownMs=g,d end
    end
    -- Without a stable group observation, keep individual duration visible
    -- in diagnostics but do not fill the planner's cooldown metadata.
    n.individualCooldown=meta.cooldownMs
    if not meta.group then meta.cooldownMs=nil end
    return meta,n
  end
  function A.status()
    return {running=running,persisted=persisted,discarded=discarded}
  end
  return A
end
Lancelloth=Lancelloth or {}
Lancelloth.comboAnalyzer=M
return M
