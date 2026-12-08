-- Lancelloth Recovery Engine (Etapa 2)
-- Modulo Lua 5.1/LuaJIT puro, sem dependencia de UI do OTClient.
-- Publica Lancelloth.recoveryEngine e retorna M.

local M = {}

local VALID_ORIGINS = {
  ["HP%"] = true,
  ["HP"] = true,
  ["MP%"] = true,
  ["MP"] = true,
}

local VALID_SIGNS = {
  ["<"] = true,
  [">"] = true,
  ["="] = true,
}

local ORIGIN_TO_STATE = {
  ["HP%"] = "hpPercent",
  ["HP"] = "hp",
  ["MP%"] = "mpPercent",
  ["MP"] = "mp",
}

function M.isFiniteNumber(v)
  return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

function M.validateRule(rule)
  if type(rule) ~= "table" then
    return false, "rule must be a table"
  end

  if not VALID_ORIGINS[rule.origin] then
    return false, "invalid origin"
  end

  if not VALID_SIGNS[rule.sign] then
    return false, "invalid sign"
  end

  if not M.isFiniteNumber(rule.value) then
    return false, "value must be a finite number"
  end

  if rule.origin == "HP%" or rule.origin == "MP%" then
    if rule.value < 0 or rule.value > 100 then
      return false, "percentage value must be between 0 and 100"
    end
  else
    if rule.value < 0 then
      return false, "absolute value must be >= 0"
    end
  end

  local hasSpell = rule.spell ~= nil
  local hasItem = rule.item ~= nil

  if hasSpell == hasItem then
    return false, "rule must define exactly one spell or item"
  end

  if type(rule.enabled) ~= "boolean" then
    return false, "enabled must be a boolean"
  end

  if hasSpell then
    if type(rule.spell) ~= "string" or rule.spell:match("%S") == nil then
      return false, "spell must be a non-empty string"
    end
  end

  if hasItem then
    if not M.isFiniteNumber(rule.item) or rule.item <= 0 or rule.item % 1 ~= 0 then
      return false, "item must be a positive integer"
    end
  end

  if rule.manaCost ~= nil and (not M.isFiniteNumber(rule.manaCost) or rule.manaCost < 0) then
    return false, "manaCost must be a finite number >= 0"
  end

  if rule.cooldownMs ~= nil and (not M.isFiniteNumber(rule.cooldownMs) or rule.cooldownMs < 0) then
    return false, "cooldownMs must be a finite number >= 0"
  end

  if rule.priority ~= nil and not M.isFiniteNumber(rule.priority) then
    return false, "priority must be a finite number"
  end

  if rule.recoversMp ~= nil and type(rule.recoversMp) ~= "boolean" then
    return false, "recoversMp must be a boolean"
  end

  if rule.requireNoManaShield ~= nil and type(rule.requireNoManaShield) ~= "boolean" then
    return false, "requireNoManaShield must be a boolean"
  end

  if rule.emergency ~= nil and type(rule.emergency) ~= "boolean" then
    return false, "emergency must be a boolean"
  end

  return true
end

-- Session-local attempt throttle. No guessed server durations; only the
-- configured cooldownMs is used. An attempt is not a confirmed cast.
function M.newAttemptTracker()
  local attempts, scope, previous = {}, nil, nil
  local tracker = {}
  local function key(rule)
    if type(rule) ~= "table" then return nil end
    if type(rule.spell) == "string" then
      return "spell:" .. rule.spell:match("^%s*(.-)%s*$"):lower()
    end
    if M.isFiniteNumber(rule.item) then
      return "item:" .. tostring(rule.item)
    end
  end
  local function duration(rule)
    local ms = rule.cooldownMs
    return M.isFiniteNumber(ms) and ms > 0 and ms or 0
  end
  function tracker:reset()
    attempts, scope, previous = {}, nil, nil
  end
  function tracker:sync(session, time)
    if not M.isFiniteNumber(time) then self:reset(); return false end
    if scope ~= session or (previous and time < previous) then
      attempts = {}
    end
    scope, previous = session, time
    return true
  end
  function tracker:isCoolingDown(rule, time)
    local k = key(rule)
    local last = k and attempts[k]
    if not last or not M.isFiniteNumber(time) or time < last.time then return false end
    return time - last.time < math.max(last.duration, duration(rule))
  end
  function tracker:record(rule, time)
    local k = key(rule)
    if k and M.isFiniteNumber(time) then
      attempts[k] = {time = time, duration = duration(rule)}
    end
  end
  return tracker
end

function M.matchesCondition(entry, state)
  if type(entry) ~= "table" or type(state) ~= "table" then
    return false
  end

  local stateKey = ORIGIN_TO_STATE[entry.origin]
  if not stateKey then
    return false
  end

  local current = state[stateKey]
  local target = entry.value
  if not M.isFiniteNumber(current) or not M.isFiniteNumber(target) then
    return false
  end

  if entry.sign == "<" then
    return current <= target
  elseif entry.sign == ">" then
    return current >= target
  elseif entry.sign == "=" then
    return current == target
  end

  return false
end

function M.canExecuteSpell(entry, state, runtime)
  if type(entry) ~= "table" or type(entry.spell) ~= "string" or entry.spell:match("%S") == nil then
    return false, "invalid_spell"
  end

  local valid, detail = M.validateRule(entry)
  if not valid then
    return false, "invalid_rule: " .. detail
  end

  if entry.enabled ~= true then
    return false, "disabled"
  end

  state = state or {}
  runtime = runtime or {}

  if not M.matchesCondition(entry, state) then
    return false, "condition_not_met"
  end

  if entry.requireNoManaShield and state.hasManaShield then
    return false, "mana_shield_active"
  end

  if M.isFiniteNumber(entry.manaCost) and entry.manaCost > 0 then
    if not M.isFiniteNumber(state.mp) or state.mp < entry.manaCost then
      return false, "insufficient_mana"
    end
  end

  if type(runtime.isSpellOnCooldown) == "function" and runtime.isSpellOnCooldown(entry) then
    return false, "cooldown"
  end

  if type(runtime.canCast) == "function" and not runtime.canCast(entry.spell, entry) then
    return false, "cannot_cast"
  end

  return true, nil
end

function M.canExecuteItem(entry, state, runtime)
  if type(entry) ~= "table" or not M.isFiniteNumber(entry.item) or entry.item <= 0 then
    return false, "invalid_item"
  end

  local valid, detail = M.validateRule(entry)
  if not valid then
    return false, "invalid_rule: " .. detail
  end

  if entry.enabled ~= true then
    return false, "disabled"
  end

  state = state or {}
  runtime = runtime or {}

  if not M.matchesCondition(entry, state) then
    return false, "condition_not_met"
  end

  if type(runtime.isItemOnCooldown) == "function" and runtime.isItemOnCooldown(entry) then
    return false, "cooldown"
  end

  if type(runtime.hasItem) == "function" and not runtime.hasItem(entry.item) then
    return false, "missing_item"
  end

  if state.isUsing and not entry.emergency then
    return false, "is_using"
  end

  return true, nil
end

function M.selectNextAction(rules, state, runtime, opts)
  local reasons = {}
  if type(rules) ~= "table" or #rules == 0 then
    return nil, reasons
  end

  local candidates = {}
  for i = 1, #rules do
    candidates[i] = { rule = rules[i], idx = i }
  end

  if opts and opts.sortByPriority then
    table.sort(candidates, function(a, b)
      local ra = type(a.rule) == "table" and a.rule or {}
      local rb = type(b.rule) == "table" and b.rule or {}
      local pa = M.isFiniteNumber(ra.priority) and ra.priority or 0
      local pb = M.isFiniteNumber(rb.priority) and rb.priority or 0
      if pa ~= pb then
        return pa > pb
      end
      local ma = ra.recoversMp and true or false
      local mb = rb.recoversMp and true or false
      if ma ~= mb then
        return ma
      end
      return a.idx < b.idx
    end)
  end

  for i = 1, #candidates do
    local cand = candidates[i]
    local rule = cand.rule
    local ok, reason

    if type(rule) ~= "table" then
      ok, reason = false, "invalid_rule"
    elseif rule.spell ~= nil then
      ok, reason = M.canExecuteSpell(rule, state, runtime)
    elseif rule.item ~= nil then
      ok, reason = M.canExecuteItem(rule, state, runtime)
    else
      ok, reason = false, "invalid_rule"
    end

    if ok then
      return rule, reasons
    end

    reasons[#reasons + 1] = {
      index = cand.idx,
      rule = rule,
      reason = reason,
    }
  end

  return nil, reasons
end

function M.applyMysticPreset(ruleTable)
  if type(ruleTable) ~= "table" then
    ruleTable = {}
  end

  local hasKai = false
  local hasDefense = false

  for i = 1, #ruleTable do
    local entry = ruleTable[i]
    if type(entry) == "table" and type(entry.spell) == "string" then
      local lower = entry.spell:lower()
      if lower == "mystic kai" then
        hasKai = true
      elseif lower == "mystic defense" then
        hasDefense = true
      end
    end
  end

  if not hasKai then
    ruleTable[#ruleTable + 1] = {
      index = #ruleTable + 1,
      spell = "Mystic kai",
      origin = "MP%",
      sign = "<",
      value = 30,
      enabled = true,
      recoversMp = true,
      priority = 100,
    }
  end

  if not hasDefense then
    ruleTable[#ruleTable + 1] = {
      index = #ruleTable + 1,
      spell = "Mystic defense",
      origin = "HP%",
      sign = "<",
      value = 70,
      enabled = true,
      priority = 50,
    }
  end

  return ruleTable
end

Lancelloth = Lancelloth or {}
Lancelloth.recoveryEngine = M

return M
