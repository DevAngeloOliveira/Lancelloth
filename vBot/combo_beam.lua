-- Bounded offline beam search, one action per scenario interval. No client calls.
local M={}
local function finite(v) return type(v)=='number' and v==v and math.abs(v)<math.huge end
local function key(s) return s:match('^%s*(.-)%s*$'):lower() end
local function copy(t)
  local out={};for k,v in pairs(t) do out[k]=v end;return out
end
function M.search(entries,opts,metadata,objective)
  if type(entries)~='table' or type(opts)~='table' or type(metadata)~='table'
      or not finite(opts.mana) or opts.mana<0 or not finite(opts.steps) or opts.steps%1~=0
      or opts.steps<1 or opts.steps>16 or not finite(opts.intervalMs) or opts.intervalMs<=0
      or opts.intervalMs>60000 then return nil,'scenario outside beam limits' end
  local reserve=opts.reserveMana
  if reserve==nil then reserve=0 end
  if not finite(reserve) or reserve<0 or (opts.manaUnit=='percent' and (reserve>100 or opts.mana>100)) then
    return nil,'invalid chakra reserve'
  end
  if objective~='damage' and objective~='casts' then return nil,'invalid objective' end
  local spells,seen={},{}
  for _,e in ipairs(entries) do
    if type(e.spellz)~='string' then return nil,'invalid spell' end
    local k=key(e.spellz)
    if not seen[k] then
      local m=metadata[k]
      if type(m)~='table' or not finite(m.manaCost) or m.manaCost<0 or not finite(m.cooldownMs) or m.cooldownMs<0
          or (objective=='damage' and (not finite(m.expectedDamage) or m.expectedDamage<0))
          or (m.group and (type(m.group)~='string' or not finite(m.groupCooldownMs) or m.groupCooldownMs<0)) then
        return nil,'incomplete beam metadata'
      end
      spells[#spells+1]={name=e.spellz,cost=m.manaCost,cd=m.cooldownMs,group=m.group and key(m.group),
        groupCd=m.groupCooldownMs or 0,damage=objective=='damage' and m.expectedDamage or 0}
      seen[k]=true
    end
  end
  if #spells<1 or #spells>16 then return nil,'beam supports 1-16 distinct spells' end
  local beam={{mana=opts.mana,casts=0,damage=0,ready={},groups={},rows={},id=0}}
  local serial,expanded=0,0
  local function preferred(a,b)
    local x,y=objective=='damage' and a.damage or a.casts,objective=='damage' and b.damage or b.casts
    if x~=y then return x>y end
    if a.mana~=b.mana then return a.mana>b.mana end
    return a.id<b.id
  end
  for step=1,opts.steps do
    local time=(step-1)*opts.intervalMs
    local nextBeam={}
    for _,node in ipairs(beam) do
      for i=0,#spells do
        local s=spells[i]
        if not s or (node.mana>=reserve and node.mana-s.cost>=reserve and time>=(node.ready[i] or 0)
            and (not s.group or time>=(node.groups[s.group] or 0))) then
          serial=serial+1;expanded=expanded+1
          local child={mana=node.mana,casts=node.casts,damage=node.damage,ready=copy(node.ready),groups=copy(node.groups),rows=copy(node.rows),id=serial}
          if s then
            child.mana=child.mana-s.cost;child.casts=child.casts+1;child.damage=child.damage+s.damage
            child.ready[i]=time+s.cd
            if s.group then child.groups[s.group]=time+s.groupCd end
          end
          if not finite(child.damage) then return nil,'damage overflow' end
          child.rows[step]={time=time,spell=s and s.name or nil,mana=child.mana,knownMana=child.mana}
          nextBeam[#nextBeam+1]=child
        end
      end
    end
    table.sort(nextBeam,preferred)
    beam={};local signatures={}
    for _,node in ipairs(nextBeam) do
      -- Equivalent resources at the same step: retain the better path.
      local parts={tostring(node.mana)}
      for i,s in ipairs(spells) do
        parts[#parts+1]=tostring(math.max(0,(node.ready[i] or 0)-time))
        if s.group then parts[#parts+1]=tostring(math.max(0,(node.groups[s.group] or 0)-time)) end
      end
      local signature=table.concat(parts,'|')
      if not signatures[signature] then
        signatures[signature]=true;beam[#beam+1]=node
        if #beam>=16 then break end
      end
    end
  end
  local best=beam[1]
  local order={};for i,row in ipairs(best.rows) do order[i]=row.spell or 'aguardar' end
  return {label='Busca temporal',dynamic=true,rows=best.rows,order=order,casts=best.casts,
    knownCost=opts.mana-best.mana,remainingMana=best.mana,knownDamage=best.damage,
    estimatedDamage=objective=='damage' and best.damage or nil,unknownCost=false,
    unknownDamage=objective~='damage',expanded=expanded}
end
Lancelloth=Lancelloth or {}
Lancelloth.comboBeam=M
return M
