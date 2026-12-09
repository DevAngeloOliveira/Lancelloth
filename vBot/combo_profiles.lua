-- Ten named Combo slots using the existing bot storage and active list.
local M = {}
local function slotIndex(n)
  return type(n) == "number" and n >= 1 and n <= 10 and n % 1 == 0
end
local function cleanName(name)
  if type(name) ~= "string" or name:find("%c") then return nil end
  name = name:match("^%s*(.-)%s*$")
  if name == "" or #name > 32 then return nil end
  return name
end
function M.new(cfg)
  if type(cfg) ~= "table" or type(cfg.spellzTablez) ~= "table" then return nil, "invalid combo configuration" end
  local root = cfg.comboProfiles
  if root == nil then
    root = {version=1, current=1, slots={}}
    for i=1,10 do root.slots[i] = {name="Perfil "..i, spells={}} end
    root.slots[1].spells = cfg.spellzTablez
    cfg.comboProfiles = root
  elseif type(root) ~= "table" or root.version ~= 1 or not slotIndex(root.current) or type(root.slots) ~= "table" then
    return nil, "invalid combo profiles"
  end
  for i=1,10 do
    local slot = root.slots[i]
    if type(slot) ~= "table" or not cleanName(slot.name) or type(slot.spells) ~= "table" then
      return nil, "invalid combo profile "..i
    end
  end
  -- Native JSON reload breaks table aliases. The legacy active list remains authoritative.
  root.slots[root.current].spells = cfg.spellzTablez
  local api = {}
  function api.current()
    local slot = root.slots[root.current]
    return root.current, slot.name
  end
  function api.select(index)
    if not slotIndex(index) or type(cfg.spellzTablez) ~= "table" then return false, "invalid profile" end
    if index == root.current then return true end
    local nextSlot = root.slots[index]
    if type(nextSlot.spells) ~= "table" then return false, "invalid profile list" end
    root.slots[root.current].spells = cfg.spellzTablez
    cfg.spellzTablez = nextSlot.spells
    root.current = index
    return true
  end
  function api.rename(index, name)
    name = cleanName(name)
    if not slotIndex(index) or not name then return false, "invalid name (1-32 bytes, single line)" end
    root.slots[index].name = name
    return true
  end
  return api
end
Lancelloth = Lancelloth or {}
Lancelloth.comboProfiles = M
return M
