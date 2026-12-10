-- Lancelloth Combo Engine (Etapa 3)
-- Modulo Lua 5.1/LuaJIT puro, sem dependencia de UI do OTClient.
-- Publica Lancelloth.comboEngine e retorna M.

local M = {}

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
  if type(spectators) ~= "table" or not playerPos or type(maxDistance) ~= "number" then
    return 0
  end

  local measure = type(distFn) == "function" and distFn or defaultDistance
  local count = 0

  for _, mob in ipairs(spectators) do
    if mob and mob.isMonster and mob:isMonster() then
      local mobPos = mob.getPosition and mob:getPosition()
      if mobPos then
        local dist = measure(playerPos, mobPos)
        if type(dist) == "number" and dist <= maxDistance then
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

  if type(runtime.canCast) == "function" and not runtime.canCast(spell) then
    reasons[#reasons + 1] = { index = idx, spell = spell, origin = origin, reason = "cannot_cast" }
    return false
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

  local specAmount = tonumber(state.specAmount) or 0
  local minAreaMonsters = tonumber(state.minAreaMonsters) or 0
  local visiblePlayers = tonumber(state.visiblePlayers) or 0
  local minAreaPlayers = tonumber(state.minAreaPlayers)
  local playerThreshold = minAreaPlayers and minAreaPlayers > 0 and visiblePlayers >= minAreaPlayers
  local allowArea = state.allowArea and true or false
  local allowCombo = state.allowCombo and true or false

  for idx, entry in ipairs(entries) do
    if type(entry) == "table" and entry.enabled then
      local origin = entry.originz
      if allowArea and origin == "AREA" then
        if specAmount >= minAreaMonsters or playerThreshold then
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

Lancelloth = Lancelloth or {}
Lancelloth.comboEngine = M

return M
