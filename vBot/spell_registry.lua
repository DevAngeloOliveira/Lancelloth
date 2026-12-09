-- Session-local spell coordination and character-scoped manual metadata.
-- Lua 5.1 compatible. A dispatched say or chat echo is NOT server success.
local M = {}
local function finite(n)
  return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end
local function key(s)
  if type(s) ~= "string" or #s > 160 or s:find("%c") then return nil end
  s = s:match("^%s*(.-)%s*$"):lower()
  if s ~= "" then return s end
end
local function clone(t)
  local out = {}
  for k,v in pairs(t or {}) do out[k] = v end
  return out
end
local numeric = {manaCost=true,manaCostPercent=true,cooldownMs=true,groupCooldownMs=true,range=true,expectedDamage=true}
function M.validate(meta)
  if type(meta) ~= "table" then return false, "metadata must be a table" end
  for k,v in pairs(meta) do
    if numeric[k] then
      if not finite(v) or v < 0 or (k=="manaCostPercent" and v>100) then return false, "invalid "..k end
    elseif k == "group" or k == "kind" then
      if not key(v) then return false, "invalid "..k end
    else
      return false, "unknown field: "..tostring(k)
    end
  end
  if meta.groupCooldownMs ~= nil and not meta.group then return false, "group required" end
  return true
end
function M.new(storage)
  local api, scope, lastTime, characterKey = {}, nil, nil, nil
  local lastAny, attempts, groups, history, pending = nil, {}, {}, {}, {}
  local gap, counts = 0, {attempts=0,echoes=0,dispatchFailures=0}
  local function clear()
    lastAny, attempts, groups, history, pending = nil, {}, {}, {}, {}
    counts = {attempts=0,echoes=0,dispatchFailures=0}
    gap = 0
  end
  function api.sync(session, time, world, character)
    if not finite(time) or not key(session) then
      clear(); scope,lastTime,characterKey=nil,nil,nil
      return false
    end
    if session ~= scope or (lastTime and time < lastTime) then clear() end
    scope,lastTime = session,time
    characterKey = key(world) and key(character) and (#world..":"..world..character) or nil
    return true
  end
  local function catalog(create)
    if not characterKey then return nil,"world and character required" end
    local root = storage.lancellothSpellRegistry
    if root == nil and create then
      root={version=1,characters={}}; storage.lancellothSpellRegistry=root
    end
    if root == nil then return nil end
    if type(root)~="table" or root.version~=1 or type(root.characters)~="table" then
      return nil,"invalid catalog; preserved"
    end
    local c=root.characters[characterKey]
    if c==nil and create then c={};root.characters[characterKey]=c end
    if c~=nil and type(c)~="table" then return nil,"invalid character catalog" end
    return c
  end
  function api.configure(spell, meta)
    local k=key(spell)
    if not k then return false,"invalid spell" end
    local valid,why=M.validate(meta)
    if not valid then return false,why end
    local c,err=catalog(true)
    if not c then return false,err end
    c[k]=clone(meta)
    return true
  end
  function api.get(spell)
    local k=key(spell)
    if not k then return nil,"invalid spell" end
    local c,err=catalog(false)
    if err then return nil,err end
    local meta=c and c[k]
    if meta==nil then return {} end
    local valid,why=M.validate(meta)
    if not valid then return nil,why end
    return clone(meta)
  end
  function api.setSharedGap(ms)
    if not finite(ms) or ms<0 then return false,"invalid interval" end
    gap=ms;return true
  end
  function api.getSharedGap() return gap end
  function api.canAttempt(spell,time,mana)
    local k=key(spell)
    if not scope or not k or not finite(time) then return false,"invalid session or spell" end
    local meta,err=api.get(spell)
    -- No world API: unknown metadata, but session-only coordination remains usable.
    if not meta and err=="world and character required" then meta={} end
    if not meta then return false,err end
    if meta.manaCost and meta.manaCost>0 and (not finite(mana) or mana<meta.manaCost) then return false,"mana" end
    if lastAny and time-lastAny<gap then return false,"shared_gap" end
    local last=attempts[k]
    if last and time-last< (meta.cooldownMs or 0) then return false,"spell_cooldown" end
    local g=meta.group and key(meta.group)
    if g and groups[g] and time<groups[g] then return false,"group_cooldown" end
    return true
  end
  function api.record(spell,time,source,dispatch)
    local k=key(spell)
    if not k or not finite(time) or not scope then return false end
    local meta=api.get(spell) or {}
    local event={spell=k,time=time,source=source,status=dispatch and "attempted" or "dispatch_failed"}
    history[#history+1]=event
    if #history>100 then table.remove(history,1) end
    counts.attempts=counts.attempts+1
    lastAny,attempts[k]=time,time
    local g=meta.group and key(meta.group)
    if g and meta.groupCooldownMs then groups[g]=time+meta.groupCooldownMs end
    for p,e in pairs(pending) do
      if time<e.time or time-e.time>2000 then pending[p]=nil end
    end
    pending[k]=nil
    if dispatch then pending[k]=event else counts.dispatchFailures=counts.dispatchFailures+1 end
    return true
  end
  function api.observeEcho(spell,time)
    local k=key(spell)
    local event=k and pending[k]
    if not event or not finite(time) or time<event.time or time-event.time>2000 then return false end
    if event.status~="attempted" then return false end
    event.status="echo_observed";event.echoTime=time
    pending[k]=nil;counts.echoes=counts.echoes+1
    return true
  end
  function api.stats()
    local events={}
    for i,e in ipairs(history) do events[i]=clone(e) end
    return clone(counts),events
  end
  return api
end

-- Dry-run rotation; no client, say, damage assumptions, or persisted state.
function M.plan(entries, opts, metadata)
  if type(entries)~="table" or type(opts)~="table" then return nil,"invalid input" end
  local steps,interval=opts.steps,opts.intervalMs
  if not finite(steps) or steps%1~=0 or steps<1 or steps>64
      or not finite(interval) or interval<=0 then return nil,"invalid steps or interval" end
  if #entries>256 then return nil,"too many entries" end
  if metadata~=nil and type(metadata)~="table" then return nil,"invalid metadata" end
  if opts.mana~=nil and (not finite(opts.mana) or opts.mana<0) then return nil,"invalid mana" end
  if opts.monsters~=nil and (not finite(opts.monsters) or opts.monsters<0) then return nil,"invalid monster count" end
  if opts.minAreaMonsters~=nil and (not finite(opts.minAreaMonsters) or opts.minAreaMonsters<0) then return nil,"invalid area threshold" end
  if not finite((steps-1)*interval) then return nil,"invalid horizon" end
  local simulated=M.new({})
  simulated.sync("simulation",0,"simulation","simulation")
  local mana=opts.mana
  for _,entry in ipairs(entries) do
    if type(entry)=="table" and key(entry.spellz) then
      local meta=metadata and metadata[key(entry.spellz)]
      if meta then local ok,err=simulated.configure(entry.spellz,meta);if not ok then return nil,err end end
    end
  end
  local result,cursor={},0
  for step=1,steps do
    local time=(step-1)*interval
    local selected
    for offset=1,#entries do
      local i=((cursor+offset-1)%#entries)+1
      local e=entries[i]
      if type(e)=="table" and e.enabled==true and
          (e.originz=="COMBO" or (e.originz=="AREA" and opts.allowArea
            and (opts.monsters or 0)>=(opts.minAreaMonsters or 3))) then
        if simulated.canAttempt(e.spellz,time,mana) then
          selected=e;cursor=i;break
        end
      end
    end
    if selected then
      local meta=simulated.get(selected.spellz) or {}
      if finite(mana) and meta.manaCost then mana=mana-meta.manaCost end
      simulated.record(selected.spellz,time,"simulation",true)
    end
    result[#result+1]={time=time,spell=selected and selected.spellz or nil,mana=mana}
  end
  return result
end
-- OTCv8's script loader may discard the chunk return value.
Lancelloth = Lancelloth or {}
Lancelloth.spellRegistry = M
return M
