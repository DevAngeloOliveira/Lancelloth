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

-- Optional NDBO adapters: failures never prevent the original loader from finishing.
local ndboOk, ndboError = pcall(function()
  dofile("/vBot/ndbo_extensions.lua")
  if not Lancelloth or not Lancelloth.ndboExtensions then error("NDBO module unavailable") end
  Lancelloth.ndboExtensions.install()
end)
if not ndboOk then warn("Lancelloth NDBO: " .. tostring(ndboError)) end
setDefaultTab("Main")

-- Native control center: additive, lazy-loaded UI; legacy windows remain available.
local centerOk,centerErr=pcall(function()
  dofile("/vBot/control_center.lua")
  assert(Lancelloth and Lancelloth.controlCenter,"Control Center unavailable")
  Lancelloth.controlCenter.install()
end)
if not centerOk then warn("Lancelloth Control Center: "..tostring(centerErr)) end
setDefaultTab("Main")
