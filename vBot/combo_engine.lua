-- Lancelloth Combo Engine (Etapa 3)
-- Modulo Lua 5.1/LuaJIT puro, sem dependencia de UI do OTClient.
-- Publica Lancelloth.comboEngine e retorna M.

local M = {}
M.areaRange = 3
M.minAreaMonsters = 2
M.minAreaPlayers = 3

-- Shared policy for real execution and offline scenarios. The simulator's
-- monster/player inputs are already filtered counts, not raw spectators.
function M.areaAllowed(state)
  local players = tonumber(state.minAreaPlayers)
  return state.allowArea and ((tonumber(state.specAmount) or 0) >= (tonumber(state.minAreaMonsters) or M.minAreaMonsters)
    or (players and players > 0 and (tonumber(state.visiblePlayers) or 0) >= players)) and true or false
end
function M.simulationState(opts)
  return {isAttacking=true, allowArea=opts.allowArea~=false, allowCombo=true,
    specAmount=opts.monsters or 0, minAreaMonsters=opts.minAreaMonsters or M.minAreaMonsters,
    visiblePlayers=opts.visiblePlayers or 0, minAreaPlayers=opts.mode=="combo_up" and M.minAreaPlayers or nil}
end

local function defaultDistance(p1, p2)
  if type(p1) ~= "table" or type(p2) ~= "table" then
    return math.huge
  end
  if p1.z ~= nil and p2.z ~= nil and p1.z ~= p2.z then
    return math.huge
  end
  local dx = math.abs((p1.x or 0) - (p2.x or 0))
  local dy = math.abs((p1.y or 0) - (p2.y or 0))
  if dx > dy then
    return dx
  end
  return dy
end

function M.countNearbyMonsters(spectators, playerPos, maxDistance, distFn)
  if type(spectators) ~= "table" or type(playerPos) ~= "table" or playerPos.z == nil or type(maxDistance) ~= "number" then
    return 0
  end

  local measure = type(distFn) == "function" and distFn or defaultDistance
  local count, seen = 0, {}

  for _, mob in ipairs(spectators) do
    if mob and not seen[mob] and mob.isMonster and mob:isMonster() then
      seen[mob] = true
      local mobPos = mob.getPosition and mob:getPosition()
      local hp = mob.getHealthPercent and mob:getHealthPercent()
      if mobPos and mobPos.z == playerPos.z and (type(hp) ~= "number" or hp > 0) then
        local dist = measure(playerPos, mobPos)
        if type(dist) == "number" and dist >= 0 and dist <= maxDistance then
          count = count + 1
        end
      end
    end
  end

  return count
end

-- getSpectators() is same-floor in native OTCv8; do not count the local character.
function M.countVisiblePlayers(spectators, localPlayer, playerPos)
  if type(spectators) ~= "table" or not localPlayer or not playerPos then return 0 end
  local count = 0
  for _, creature in ipairs(spectators) do
    if creature and creature ~= localPlayer and creature.isPlayer and creature:isPlayer()
        and not (creature.isLocalPlayer and creature:isLocalPlayer()) then
      local p = creature.getPosition and creature:getPosition()
      if p and p.z == playerPos.z then count = count + 1 end
    end
  end
  return count
end

local function checkSpellReady(spell, runtime, reasons, idx, origin)
  if type(spell) ~= "string" or spell:match("%S") == nil then
    reasons[#reasons + 1] = { index = idx, spell = spell, origin = origin, reason = "empty_spell" }
    return false
  end

  if type(runtime.isOnCooldown) == "function" and runtime.isOnCooldown(spell) then
    reasons[#reasons + 1] = { index = idx, spell = spell, origin = origin, reason = "cooldown" }
    return false
  end

  if type(runtime.canCast) == "function" then
    local ready, why = runtime.canCast(spell)
    if not ready then
      reasons[#reasons + 1] = { index = idx, spell = spell, origin = origin, reason = why or "cannot_cast" }
      return false
    end
  end

  return true
end

function M.selectComboSpell(entries, state, runtime)
  local reasons = {}

  if type(entries) ~= "table" then
    reasons[#reasons + 1] = { reason = "invalid_entries" }
    return nil, reasons
  end

  state = state or {}
  runtime = runtime or {}

  if not state.isAttacking then
    reasons[#reasons + 1] = { reason = "not_attacking" }
    return nil, reasons
  end

  local areaEligible = M.areaAllowed(state)
  local allowArea = state.allowArea and true or false
  local allowCombo = state.allowCombo and true or false

  for idx, entry in ipairs(entries) do
    if type(entry) == "table" and entry.enabled then
      local origin = entry.originz
      if allowArea and origin == "AREA" then
        if areaEligible then
          if checkSpellReady(entry.spellz, runtime, reasons, idx, origin) then
            return entry, reasons
          end
        else
          reasons[#reasons + 1] = { index = idx, spell = entry.spellz, origin = origin, reason = "insufficient_monsters" }
        end
      elseif allowCombo and origin == "COMBO" then
        if checkSpellReady(entry.spellz, runtime, reasons, idx, origin) then
          return entry, reasons
        end
      end
    end
  end

  return nil, reasons
end

-- The dense active list is authoritative for both display and execution.
function M.moveEntry(entries, from, to)
  if type(entries) ~= "table" or type(from) ~= "number" or type(to) ~= "number"
      or from % 1 ~= 0 or to % 1 ~= 0 or from < 1 or to < 1
      or from > #entries or to > #entries or math.abs(from-to) ~= 1 then return false end
  for _,entry in ipairs(entries) do if type(entry) ~= "table" then return false end end
  entries[from],entries[to]=entries[to],entries[from]
  for i,entry in ipairs(entries) do entry.index=i end
  return true
end

-- Priority of the first AREA row is explicit; all other rows keep round-robin.
-- A denied preflight may fall through; no second packet after a dispatch attempt.
local globalDenial = {offline=true, shared_gap=true, recovery_priority=true,
  recovery_tick=true, recovery_preview_failed=true, ["invalid arbitration context"]=true}
function M.dispatchRotation(entries, cursor, state, runtime, dispatch)
  local reasons = {}
  if type(entries) ~= "table" or #entries == 0 or not state.isAttacking then return nil, reasons end
  local order, seen = {}, {}
  local function add(i) if not seen[i] then seen[i]=true;order[#order+1]=i end end
  if type(entries[1]) == "table" and entries[1].originz == "AREA" then add(1) end
  for offset=1,#entries do add(((cursor+offset-1)%#entries)+1) end
  for _,index in ipairs(order) do
    local entry, rejected=M.selectComboSpell({entries[index]},state,runtime)
    for _,reason in ipairs(rejected) do
      reason.index=index;reasons[#reasons+1]=reason
      if globalDenial[reason.reason] then return nil,reasons end
    end
    if entry then
      local sent, why=dispatch(entry.spellz)
      if sent then return index,reasons,"attempted" end
      reasons[#reasons+1]={index=index,spell=entry.spellz,origin=entry.originz,reason=why or "dispatch_denied"}
      if why=="dispatch_failed" then return index,reasons,why end
      if globalDenial[why] then return nil,reasons end
    end
  end
  return nil,reasons
end

Lancelloth = Lancelloth or {}
Lancelloth.comboEngine = M

return M
