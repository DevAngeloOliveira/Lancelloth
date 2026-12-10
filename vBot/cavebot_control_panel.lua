-- Silver Keep: decorate only this file's OTUI literals, preserving native behavior.
if not (Lancelloth and Lancelloth.silverTheme) then pcall(dofile, "/vBot/silver_theme.lua") end
local lbSilverLayout = Lancelloth and Lancelloth.silverTheme and Lancelloth.silverTheme.layout or function(source) return source end

setDefaultTab("Cave")

g_ui.loadUIFromString(lbSilverLayout([[
CaveBotControlPanel < Panel
  margin-top: 5
  layout:
    type: verticalBox
    fit-children: true

  HorizontalSeparator
  
  Label
    text-align: center
    text: CaveBot Control Panel
    font: verdana-11px-rounded
    margin-top: 3

  HorizontalSeparator
    
  Panel
    id: buttons
    margin-top: 2
    layout:
      type: grid
      cell-size: 86 20
      cell-spacing: 1
      flow: true
      fit-children: true

  HorizontalSeparator
    margin-top: 3
]]))

local panel = UI.createWidget("CaveBotControlPanel")

-- Return requests are session intents, not durable preferences.
local intentKeys = {"forceRefill", "backStop", "backTrainers", "backOffline"}
local intentScope
if storage.caveBot == nil then storage.caveBot = {} end
function CaveBot.clearReturnIntent()
  local cfg = storage.caveBot
  if type(cfg) ~= "table" then return false end
  for _, key in ipairs(intentKeys) do cfg[key] = false end
  return true
end
CaveBot.clearReturnIntent()

function CaveBot.syncReturnIntent()
  local identity
  if player and (not g_game.isOnline or g_game.isOnline()) then
    local name = player:getName()
    local world = ""
    if type(g_game.getWorldName) == "function" then
      local ok, value = pcall(g_game.getWorldName)
      if ok and type(value) == "string" then world = value end
    end
    local profile = ""
    if type(CaveBot.getCurrentProfile) == "function" then
      local ok, value = pcall(CaveBot.getCurrentProfile)
      if ok and type(value) == "string" then profile = value end
    end
    if type(name) == "string" and name ~= "" then
      identity = #world .. ":" .. world .. #name .. ":" .. name .. profile
    end
  end
  if not identity or identity ~= intentScope then
    CaveBot.clearReturnIntent()
    intentScope = identity
  end
  return identity ~= nil and type(storage.caveBot) == "table"
end

local function requestReturn(key)
  if not CaveBot.syncReturnIntent() then
    warn("CaveBot: return request unavailable (offline or invalid storage).")
    return false
  end
  CaveBot.clearReturnIntent()
  storage.caveBot[key] = true
  return true
end
-- Detect offline/character/profile changes even if a route is stopped.
macro(500, function() CaveBot.syncReturnIntent() end)

-- [[ B U T T O N S ]] --

local forceRefill = UI.Button("Force Refill", function(widget)
    if not requestReturn("forceRefill") then return end
    print("[CaveBot] Going back on refill on next supply check.")
end, panel.buttons)

local backStop = UI.Button("Back & Stop", function(widget)
    if not requestReturn("backStop") then return end
    print("[CaveBot] Going back to city on next supply check and turning off CaveBot on depositer action.")
end, panel.buttons)

local backTrainers = UI.Button("To Trainers", function(widget)
    if not requestReturn("backTrainers") then return end
    print("[CaveBot] Going back to city on next supply check and going to label 'toTrainers' on depositer action.")
end, panel.buttons)

local backOffline = UI.Button("Offline", function(widget)
    if not requestReturn("backOffline") then return end
    print("[CaveBot] Going back to city on next supply check and going to label 'toOfflineTraining' on depositer action.")
end, panel.buttons)