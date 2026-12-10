-- load all otui files, order doesn't matter
local configName = modules.game_bot.contentsPanel.config:getCurrentOption().text

local configFiles = g_resources.listDirectoryFiles("/bot/" .. configName .. "/vBot", true, false)
for i, file in ipairs(configFiles) do
  local ext = file:split(".")
  if ext[#ext]:lower() == "ui" or ext[#ext]:lower() == "otui" then
    g_ui.importStyle(file)
  end
end

local function loadScript(name)
  return dofile("/vBot/" .. name .. ".lua")
end

-- here you can set manually order of scripts
-- libraries should be loaded first
local luaFiles = {
  "main",
  "items",
  "vlib",
  "new_cavebot_lib",
  "configs", -- do not change this and above
  "cavebot",
  "ingame_editor",
  "tools",
  "spy_level",
  "supplies",
  "cavebot_control_panel",
  "panel_shortcuts"
}

for i, file in ipairs(luaFiles) do
  loadScript(file)
end

setDefaultTab("Main")
UI.Separator()
UI.Label("by: @Lancelloth")
UI.Separator()

-- Optional Silver Keep visual preview. Original UI remains the default.
local silverOk,silverError=pcall(function()
  dofile("/vBot/silver_keep.lua")
  local service,why=Lancelloth.silverKeep.install(configName)
  if not service then warn("Silver Keep: "..tostring(why)) end
end)
if not silverOk then warn("Silver Keep: "..tostring(silverError)) end

-- Travel V2 supplied by the user, installed in Tools before the legacy adapter.
local travelOk,travelError=pcall(function()
  dofile("/vBot/travel_system.lua")
  assert(Lancelloth and Lancelloth.TravelSystemV2,"Travel V2 installation incomplete")
end)
if not travelOk then warn("Lancelloth Travel: "..tostring(travelError)) end
setDefaultTab("Main")

-- Shared same-cycle spectator query; optional, no new polling task.
local cacheOk,cacheError=pcall(function()
  dofile("/vBot/creature_cache.lua")
  assert(Lancelloth.creatureCache.install(Lancelloth),"CreatureCache unavailable")
end)
if not cacheOk then warn("Lancelloth CreatureCache: "..tostring(cacheError)) end

-- Auxiliary movement coordination: no new macro, no native function override.
local movementOk,movementError=pcall(function()
  Lancelloth=Lancelloth or {}
  dofile("/vBot/movement_coordinator.lua")
  assert(Lancelloth.movementCoordinator.install(Lancelloth),"MovementCoordinator unavailable")
end)
if not movementOk then warn("Lancelloth Movement: "..tostring(movementError)) end

-- Optional NDBO adapters: failures never prevent the original loader from finishing.
local ndboOk, ndboError = pcall(function()
  dofile("/vBot/ndbo_extensions.lua")
  if not Lancelloth or not Lancelloth.ndboExtensions then error("NDBO module unavailable") end
  Lancelloth.ndboExtensions.install()
end)
if not ndboOk then warn("Lancelloth NDBO: " .. tostring(ndboError)) end
setDefaultTab("Main")

-- Runtime v2 bridge: passive installation; start() is an explicit session-only opt-in.
local runtimeOk, runtimeError = pcall(function()
  Lancelloth = Lancelloth or {}
  if not Lancelloth.Runtime then
    dofile("/vBot/runtime_core.lua")
    dofile("/vBot/runtime_bridge.lua")
    assert(Lancelloth.runtimeBridge.install(Lancelloth), "runtime bridge unavailable")
  end
end)
if not runtimeOk then warn("Lancelloth Runtime v2: " .. tostring(runtimeError)) end
