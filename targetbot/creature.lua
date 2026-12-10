
TargetBot.Creature = {}
TargetBot.Creature.configsCache = {}
TargetBot.Creature.cached = 0

TargetBot.Creature.resetConfigs = function()
  TargetBot.targetList:destroyChildren()
  TargetBot.Creature.resetConfigsCache()
end

TargetBot.Creature.resetConfigsCache = function()
  TargetBot.Creature.configsCache = {}
  TargetBot.Creature.cached = 0
end

-- NDBO Creature List: exact names, one per line. Consult before regex cache.
-- Keep existing storage key; never import or replace existing player data.
local ignoreSource, ignored = nil, {}
local function normalizedName(name)
  return type(name) == "string" and name:match("^%s*(.-)%s*$"):lower() or ""
end

function TargetBot.Creature.isIgnored(name)
  local raw = storage and storage.creatureList
  if type(raw) ~= "string" then raw = "" end
  if raw ~= ignoreSource then
    ignored = {}
    for line in raw:gmatch("[^\r\n]+") do
      local value = normalizedName(line)
      if value ~= "" then ignored[value] = true end
    end
    ignoreSource = raw
  end
  return ignored[normalizedName(name)] == true
end

if UI and type(UI.Button) == "function" and type(UI.MultilineEditorWindow) == "function" then
UI.Button("Creature List", function()
  local raw = storage.creatureList
  if raw ~= nil and type(raw) ~= "string" then
    warn("Creature List: existing value is invalid; preserved")
    return
  end
  UI.MultilineEditorWindow(raw or "", {
    title = "Creature List",
    description = "Monstros ignorados: um nome exato por linha. Afeta novos alvos e loot.",
    width = 250, height = 150
  }, function(text)
    if type(text) ~= "string" or #text > 65536 then
      warn("Creature List: invalid text or exceeds 64 KiB")
      return
    end
    storage.creatureList = text
    TargetBot.Creature.resetConfigsCache()
  end)
end)
end

-- Treat names as comma-separated glob patterns, not raw regex. Existing
-- explicit regex fields remain compatible; edits regenerate from the name.
TargetBot.Creature.buildRegex = function(name)
  if type(name) ~= "string" then return nil end
  local alternatives = {}
  local special = { ["."]=true, ["^"]=true, ["$"]=true, ["("]=true, [")"]=true,
    ["["]=true, ["]"]=true, ["{"]=true, ["}"]=true, ["+"]=true, ["|"]=true, ["\\"]=true }
  for part in name:gmatch("[^,]+") do
    part = part:match("^%s*(.-)%s*$"):lower()
    if part ~= "" then
      local pattern = {}
      for i = 1, #part do
        local c = part:sub(i, i)
        if c == "*" then pattern[#pattern+1] = ".*"
        elseif c == "?" then pattern[#pattern+1] = ".?"
        elseif special[c] then pattern[#pattern+1] = "\\" .. c
        else pattern[#pattern+1] = c end
      end
      alternatives[#alternatives+1] = "^" .. table.concat(pattern) .. "$"
    end
  end
  if #alternatives == 0 then return nil end
  return table.concat(alternatives, "|")
end

TargetBot.Creature.addConfig = function(config, focus)
  if type(config) ~= 'table' or type(config.name) ~= 'string' then
    return error("Invalid targetbot creature config (missing name)")
  end
  TargetBot.Creature.resetConfigsCache()

  if type(config.regex) ~= "string" or config.regex == "" then
    config.regex = TargetBot.Creature.buildRegex(config.name)
  end
  if not config.regex then
    return error("Invalid targetbot creature config (empty name)")
  end

  local widget = UI.createWidget("TargetBotEntry", TargetBot.targetList)
  widget:setText(config.name)
  widget.value = config

  widget.onDoubleClick = function(entry) -- edit on double click
    schedule(20, function() -- schedule to have correct focus
      TargetBot.Creature.edit(entry.value, function(newConfig)
        entry:setText(newConfig.name)
        entry.value = newConfig
        TargetBot.Creature.resetConfigsCache()
        TargetBot.save()
      end)
    end)
  end

  if focus then
    widget:focus()
    TargetBot.targetList:ensureChildVisible(widget)
  end
  return widget
end

TargetBot.Creature.getConfigs = function(creature)
  if not creature then return {} end
  local name = creature:getName():trim():lower()
  if TargetBot.Creature.isIgnored(name) then return {} end
  -- this function may be slow, so it will be using cache
  if TargetBot.Creature.configsCache[name] then
    return TargetBot.Creature.configsCache[name]
  end
  local configs = {}
  for _, config in ipairs(TargetBot.targetList:getChildren()) do
    if type(config.value) == "table" and type(config.value.regex) == "string" then
      local ok, matches = pcall(regexMatch, name, config.value.regex)
      if ok and type(matches) == "table" and matches[1] then
        table.insert(configs, config.value)
      end
    end
  end
  if TargetBot.Creature.cached > 1000 then 
    TargetBot.Creature.resetConfigsCache() -- too big cache size, reset
  end
  TargetBot.Creature.configsCache[name] = configs -- add to cache
  TargetBot.Creature.cached = TargetBot.Creature.cached + 1
  return configs
end

TargetBot.Creature.calculateParams = function(creature, path)
  local configs = TargetBot.Creature.getConfigs(creature)
  local priority = 0
  local danger = 0
  local selectedConfig = nil
  local safetyVeto = false
  for _, config in ipairs(configs) do
    local config_priority, blocked = TargetBot.Creature.calculatePriority(creature, config, path)
    safetyVeto = safetyVeto or blocked == true
    if config_priority > priority then
      priority = config_priority
      danger = TargetBot.Creature.calculateDanger(creature, config, path)
      selectedConfig = config
    end
  end
  return {
    config = selectedConfig,
    creature = creature,
    danger = danger,
    priority = safetyVeto and 0 or priority,
    safetyVeto = safetyVeto,
    pathLength = #path,
  }
end

TargetBot.Creature.calculateDanger = function(creature, config, path)
  -- config is based on creature_editor
  local danger = tonumber(config.danger)
  return danger and danger == danger and danger >= 0 and danger < math.huge and danger or 0
end

-- Stable tie-breaking without additional path calculations. Equal scores
-- retain the current target first, then prefer shorter path and lower HP.
TargetBot.Creature.prefer = function(a, b, currentTarget)
  if not b then return true end
  if a.priority ~= b.priority then return a.priority > b.priority end
  local ac, bc = a.creature == currentTarget, b.creature == currentTarget
  if ac ~= bc then return ac end
  if a.pathLength ~= b.pathLength then return a.pathLength < b.pathLength end
  local ah, bh = a.creature:getHealthPercent(), b.creature:getHealthPercent()
  if ah ~= bh then return ah < bh end
  return a.creature:getId() < b.creature:getId()
end
