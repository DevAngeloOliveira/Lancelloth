-- Named Recovery snapshots; Lua 5.1 compatible. Storage is persisted by the
-- existing client framework. No filesystem writes, automatic activation or UI.
local M = {}
local KEY = "lancellothRecoveryProfiles"
local PANELS = {"healbot", "healbot2"}

local function nonblank(s)
  return type(s) == "string" and #s <= 160 and s:match("%S") ~= nil and not s:find("%c")
end

local function copy(v, seen, depth)
  local kind = type(v)
  if kind == "number" then
    assert(v == v and v ~= math.huge and v ~= -math.huge, "non-finite number")
    return v
  end
  if kind == "nil" or kind == "boolean" or kind == "string" then return v end
  assert(kind == "table", "unsupported value")
  assert(depth < 24 and not seen[v], "cyclic or deeply nested value")
  seen[v] = true
  local out = {}
  for k, x in pairs(v) do
    assert(type(k) == "string" or (type(k) == "number" and k >= 1 and k % 1 == 0), "invalid key")
    out[k] = copy(x, seen, depth + 1)
  end
  seen[v] = nil
  return out
end

local function snapshot(value, validateRule)
  if type(value) ~= "table" then return nil, "invalid snapshot" end
  local result = {}
  for _, key in ipairs(PANELS) do
    local cfg = value[key]
    if type(cfg) ~= "table" then return nil, "invalid panel: " .. key end
    if (cfg.enabled ~= nil and type(cfg.enabled) ~= "boolean") or
        (cfg.potenabled ~= nil and type(cfg.potenabled) ~= "boolean") then
      return nil, "invalid switch: " .. key
    end
    local ok, cloned = pcall(copy, cfg, {}, 0)
    if not ok then return nil, tostring(cloned) end
    for _, listKey in ipairs({"spellTable", "itemTable"}) do
      local list = cloned[listKey]
      if type(list) ~= "table" then return nil, "missing list: " .. listKey end
      local count = 0
      for index in pairs(list) do
        if type(index) ~= "number" or index < 1 or index % 1 ~= 0 then
          return nil, "invalid rule index"
        end
        count = count + 1
      end
      for i = 1, count do
        local rule = list[i]
        local valid, why = validateRule(rule)
        if not valid then return nil, "invalid rule " .. key .. "/" .. listKey .. "/" .. i .. ": " .. tostring(why) end
        if (listKey == "spellTable" and rule.spell == nil) or (listKey == "itemTable" and rule.item == nil) then
          return nil, "rule in wrong list"
        end
        -- Preserve order; repair derived indexes only in the detached copy.
        rule.index = i
      end
    end
    result[key] = cloned
  end
  return result
end

local function allOff(current)
  for _, key in ipairs(PANELS) do
    local cfg = current[key]
    if type(cfg) ~= "table" or cfg.enabled or cfg.potenabled then return false end
  end
  return true
end

function M.new(storage, validateRule)
  assert(type(storage) == "table" and type(validateRule) == "function", "invalid profile dependencies")
  local api = {}
  -- Length-prefixed world key avoids delimiter collisions between scopes.
  local function bucket(world, character, create)
    if not nonblank(world) or not nonblank(character) then return nil, "world and character required" end
    local scope = #world .. ":" .. world .. character
    local catalog = storage[KEY]
    if catalog == nil then
      if not create then return nil end
      catalog = {version = 1, scopes = {}}
      storage[KEY] = catalog
    end
    if type(catalog) ~= "table" or catalog.version ~= 1 or type(catalog.scopes) ~= "table" then
      return nil, "invalid profile catalog; preserved"
    end
    local b = catalog.scopes[scope]
    if b == nil then
      if not create then return nil end
      b = {profiles = {}}
      catalog.scopes[scope] = b
    end
    if type(b) ~= "table" or type(b.profiles) ~= "table" or
        (b.active ~= nil and not nonblank(b.active)) or
        (b.previous ~= nil and type(b.previous) ~= "table") then
      return nil, "invalid character profile catalog; preserved"
    end
    return b
  end
  function api.list(world, character)
    local b, err = bucket(world, character, false)
    if err then return nil, err end
    local names = {}
    if not b then return names end
    for name in pairs(b.profiles) do
      if not nonblank(name) then return nil, "invalid profile name in catalog" end
      names[#names + 1] = name
    end
    table.sort(names)
    return names, nil, b.active
  end
  function api.save(world, character, name, overwrite)
    if not nonblank(name) then return false, "invalid profile name" end
    local value, err = snapshot(storage, validateRule)
    if not value then return false, err end
    local b, why = bucket(world, character, true)
    if not b then return false, why end
    if b.profiles[name] ~= nil and overwrite ~= true then return false, "profile exists; confirmation required" end
    b.profiles[name] = value
    return true
  end
  -- Compose two saved panels into a detached, named snapshot. No activation,
  -- no modifications to the sources and no automatic enabling.
  function api.compose(world, character, name, curaName, fugaName, overwrite)
    if not nonblank(name) or not nonblank(curaName) or not nonblank(fugaName) then
      return false, "invalid profile name"
    end
    local b, err = bucket(world, character, false)
    if not b then return false, err or "profile not found" end
    if b.profiles[name] ~= nil and overwrite ~= true then
      return false, "profile exists; confirmation required"
    end
    local cura, fuga = b.profiles[curaName], b.profiles[fugaName]
    if type(cura) ~= "table" or type(fuga) ~= "table" then
      return false, "source profile not found or invalid"
    end
    local value, why = snapshot({healbot=cura.healbot, healbot2=fuga.healbot2}, validateRule)
    if not value then return false, why end
    for _, key in ipairs(PANELS) do value[key].enabled = false; value[key].potenabled = false end
    b.profiles[name] = value
    return true
  end
  local function apply(b, value, name)
    if not allOff(storage) then return false, "disable Cura, Potion and Fuga first" end
    local before, err = snapshot(storage, validateRule)
    if not before then return false, err end
    local after, why = snapshot(value, validateRule)
    if not after then return false, why end
    -- Do not enable a saved automation as a side effect of switching profiles.
    for _, key in ipairs(PANELS) do after[key].enabled = false; after[key].potenabled = false end
    b.previous = {value = before, active = b.active}
    for _, key in ipairs(PANELS) do storage[key] = after[key] end
    b.active = name
    return true
  end
  function api.activate(world, character, name, confirmed)
    if confirmed ~= true then return false, "confirmation required" end
    if not nonblank(name) then return false, "invalid profile name" end
    local b, err = bucket(world, character, false)
    if not b then return false, err or "profile not found" end
    if b.profiles[name] == nil then return false, "profile not found" end
    return apply(b, b.profiles[name], name)
  end
  function api.restorePrevious(world, character, confirmed)
    if confirmed ~= true then return false, "confirmation required" end
    local b, err = bucket(world, character, false)
    if not b or not b.previous then return false, err or "no previous snapshot" end
    if b.previous.active ~= nil and not nonblank(b.previous.active) then return false, "invalid previous profile" end
    return apply(b, b.previous.value, b.previous.active)
  end
  return api
end

-- OTCv8's script loader may discard the chunk return value.
Lancelloth = Lancelloth or {}
Lancelloth.recoveryProfiles = M
return M
