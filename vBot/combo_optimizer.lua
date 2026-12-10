-- Bounded, read-only comparison of rotations using the existing dry-run planner.
-- Unknown data is never reported as measured damage or remaining chakra.
local M = {}
local function finite(n) return type(n) == "number" and n == n and math.abs(n) < math.huge end
local function key(s)
  if type(s) ~= "string" or #s > 160 or s:find("%c") then return nil end
  s = s:match("^%s*(.-)%s*$"):lower()
  if s ~= "" then return s end
end
local function comboPolicy()
  local model=Lancelloth and Lancelloth.comboEngine
  if model and type(model.simulationState)=="function" then return model end
  -- Native executor accepts /vBot; plain Lua test runners use the repo root.
  local ok,result=pcall(dofile,"/vBot/combo_engine.lua")
  model=(ok and type(result)=="table" and result) or (Lancelloth and Lancelloth.comboEngine)
  if not model then
    ok,result=pcall(dofile,"vBot/combo_engine.lua")
    model=(ok and type(result)=="table" and result) or (Lancelloth and Lancelloth.comboEngine)
  end
  if model and type(model.simulationState)=="function" then return model end
end

function M.compare(entries, opts, getMeta, planner, optimize, beamSearch)
  if type(entries) ~= "table" or type(opts) ~= "table" or type(getMeta) ~= "function"
      or type(planner) ~= "function" or #entries > 128 then return nil, "invalid comparison input" end
  if not finite(opts.steps) or opts.steps % 1 ~= 0 or opts.steps < 1 or opts.steps > 32
      or not finite(opts.intervalMs) or opts.intervalMs <= 0 or opts.intervalMs > 60000 then
    return nil, "invalid scenario"
  end
  for _, name in ipairs({"mana","monsters","minAreaMonsters"}) do
    local v=opts[name]
    if v~=nil and (not finite(v) or v<0) then return nil, "invalid "..name end
  end
  local reserve=opts.reserveMana
  if reserve==nil then reserve=0 end
  if not finite(reserve) or reserve<0 or (opts.manaUnit=="percent" and (reserve>100 or (opts.mana and opts.mana>100))) then
    return nil,"invalid chakra reserve"
  end
  if reserve>0 and not finite(opts.mana) then return nil,"initial chakra required for reserve" end
  if opts.visiblePlayers~=nil and (not finite(opts.visiblePlayers) or opts.visiblePlayers<0 or opts.visiblePlayers%1~=0) then return nil,"invalid player count" end
  if opts.mode~=nil and opts.mode~="combo" and opts.mode~="combo_up" then return nil,"invalid combo mode" end
  local engine=comboPolicy()
  if not engine then return nil,"combo policy unavailable" end
  local areaAllowed=engine.areaAllowed(engine.simulationState(opts))
  local eligible, metadata, unknown, evidenceBySpell = {}, {}, {}, {}
  local hasArea = false
  local completeMana, completeCd, completeDamage = true, true, true
  for i, e in ipairs(entries) do
    if type(e) == "table" and e.enabled and (e.originz == "COMBO"
        or (e.originz == "AREA" and areaAllowed and key(e.spellz))) then
      local k = key(e.spellz)
      if not k then return nil, "invalid spell formula" end
      if e.originz=="AREA" then hasArea=true end
      if not metadata[k] then
        local meta, err, evidence = getMeta(e.spellz)
        if not meta and err == "world and character required" then meta = {} end
        if type(meta) ~= "table" then return nil, err or "metadata unavailable" end
        metadata[k] = meta
        evidenceBySpell[k] = evidence
        local missing = {}
        if not finite(meta.manaCost) then completeMana=false;missing[#missing+1]="chakra" end
        if not finite(meta.cooldownMs) or (meta.group and not finite(meta.groupCooldownMs)) then
          completeCd=false;missing[#missing+1]="cooldown"
        end
        if evidence and evidence.groupUnknown then completeCd=false;missing[#missing+1]="shared cooldown unknown" end
        if not finite(meta.expectedDamage) then completeDamage=false;missing[#missing+1]="damage" end
        if #missing > 0 then unknown[#unknown+1] = e.spellz .. ": " .. table.concat(missing,", ") end
      end
      eligible[#eligible+1] = {spellz=e.spellz,originz=e.originz,enabled=true,index=i}
    end
  end
  if #eligible == 0 then return nil, "no eligible enabled spells" end
  local orders, seen = {}, {}
  local function add(label, order)
    local ids = {}
    for i,e in ipairs(order) do ids[i]=tostring(e.index or i) end
    local signature=table.concat(ids,",")
    if not seen[signature] and #orders < 20 then
      seen[signature]=true;orders[#orders+1]={label=label,entries=order}
    end
  end
  -- Preserve actual first row and cursor order in the baseline, including
  -- disabled/ineligible rows. Alternative orders are offline suggestions.
  local baseline={}
  for i,e in ipairs(entries) do
    if type(e)=="table" then baseline[i]={spellz=e.spellz,originz=e.originz,enabled=e.enabled,index=i}
    else baseline[i]={enabled=false,index=i} end
  end
  add("Atual", baseline)
  local pin=eligible[1] and eligible[1].index==1 and eligible[1].originz=="AREA" and eligible[1] or nil
  local function addAlternative(label,order)
    if pin then
      for i,e in ipairs(order) do if e==pin then table.remove(order,i);break end end
      table.insert(order,1,pin)
    end
    add(label,order)
  end
  if optimize then
    local function sorted(label, field, descending)
      local order={}
      for i,e in ipairs(eligible) do order[i]=e end
      table.sort(order,function(a,b)
        local x,y=metadata[key(a.spellz)][field],metadata[key(b.spellz)][field]
        if x==nil or y==nil then
          if x~=y then return x~=nil end
        elseif x~=y then
          if descending then return x>y else return x<y end
        end
        return a.index<b.index
      end)
      addAlternative(label,order)
    end
    if completeDamage then sorted("Maior dano", "expectedDamage", true) end
    if completeMana then sorted("Menor chakra", "manaCost", false) end
    if completeCd then sorted("Menor cooldown", "cooldownMs", false) end
    local reverse={}
    for i=#eligible,1,-1 do reverse[#reverse+1]=eligible[i] end
    addAlternative("Inversa",reverse)
    for offset=1,math.min(#eligible-1,15) do
      local order={}
      for i=1,#eligible do order[i]=eligible[(i+offset-1)%#eligible+1] end
      addAlternative("Inicio "..(offset+1),order)
    end
  end
  local results={}
  local reliable=completeMana and completeCd and finite(opts.mana)
  local reserveShortfall=finite(opts.mana) and opts.mana<reserve
  for _,candidate in ipairs(orders) do
    local rows,err=planner(candidate.entries,opts,metadata)
    if not rows then return nil,err end
    local r={label=candidate.label,rows=rows,casts=0,knownCost=0,knownDamage=0,unknownCost=false,unknownDamage=false,order={}}
    for _,e in ipairs(candidate.entries) do
      if e.enabled and key(e.spellz) then r.order[#r.order+1]=e.spellz end
    end
    local knownMana=opts.mana
    for _,row in ipairs(rows) do
      if row.spell then
        local meta=metadata[key(row.spell)] or {}
        r.casts=r.casts+1
        if finite(meta.manaCost) then
          r.knownCost=r.knownCost+meta.manaCost
          if knownMana~=nil then knownMana=knownMana-meta.manaCost end
        else r.unknownCost=true;knownMana=nil end
        if finite(meta.expectedDamage) then r.knownDamage=r.knownDamage+meta.expectedDamage else r.unknownDamage=true end
      end
      row.knownMana=knownMana
    end
    r.remainingMana=knownMana
    if not finite(r.knownCost) or not finite(r.knownDamage) then return nil,"simulation totals overflow" end
    if completeDamage then r.estimatedDamage=r.knownDamage end
    results[#results+1]=r
  end
  local objective=completeDamage and "damage" or "casts"
  local beamNote
  if reliable and not reserveShortfall and optimize and type(beamSearch)=="function" and hasArea then
    beamNote="AREA: comparacao de listas fixas para preservar prioridade e fallback"
  elseif reliable and not reserveShortfall and optimize and type(beamSearch)=="function" then
    local ok,candidate,why=pcall(beamSearch,eligible,opts,metadata,objective)
    if ok and type(candidate)=="table" then results[#results+1]=candidate
    else beamNote=tostring(ok and why or candidate) end
  end
  local best
  if reliable and not reserveShortfall then
    for i,a in ipairs(results) do
      local safe=reserve==0 or (finite(a.remainingMana) and a.remainingMana>=reserve)
      if safe then
        local b=best and results[best]
        local scoreA=objective=="damage" and a.estimatedDamage or a.casts
        local scoreB=b and (objective=="damage" and b.estimatedDamage or b.casts)
        if not b or scoreA>scoreB or (scoreA==scoreB and a.knownCost<b.knownCost) then best=i end
      end
    end
  end
  return {results=results,best=best,objective=objective,unknown=unknown,reliable=reliable,
    completeDamage=completeDamage,completeMana=completeMana,completeCd=completeCd,beamNote=beamNote,
    reserveMana=reserve,reserveShortfall=reserveShortfall,evidence=evidenceBySpell}
end
Lancelloth=Lancelloth or {}
Lancelloth.comboOptimizer=M
return M
