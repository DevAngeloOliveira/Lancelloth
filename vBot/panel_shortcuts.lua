-- Native movable HUD shortcuts. Reuse the current windows and CaveBot API.
-- addIcon persists individual positions; Ctrl+drag moves a shortcut.
local function openWindow(window)
  if not window then return false end
  window:show()
  window:raise()
  window:focus()
  return true
end

local function setCave(enabled)
  local cave = CaveBot
  if not cave then return false end
  local action
  if enabled then action = cave.setOn else action = cave.setOff end
  if type(action) ~= "function" then return false end
  action()
  return true
end

local shortcuts = {
  {id="lb_hud_combo", text="Combo", color="yellow", action=function() return openWindow(CombosWindow) end},
  {id="lb_hud_healing", text="Healing", color="green", action=function() return openWindow(PainelsWindow) end},
  {id="lb_hud_timespell", text="Time Spell", color="orange", action=function() return openWindow(TimeSpellWindow) end},
  {id="lb_hud_scripts", text="Scripts", color="pink", action=function() return openWindow(extrasWindow) end},
  {id="lb_hud_cave_on", text="Cave ON", color="green", action=function() return setCave(true) end},
  {id="lb_hud_cave_off", text="Cave OFF", color="red", action=function() return setCave(false) end}
}

-- Coordinates are relative to the map, not the screen. Only first creation
-- uses these defaults; the native icon manager owns saved positions.
local spacing = 0.052
local interface = modules and modules.game_interface
if interface and type(interface.getMapPanel) == "function" then
  local ok, width = pcall(function() return interface.getMapPanel():getWidth() end)
  if ok and type(width) == "number" and width > 50 then
    spacing = math.min(0.19, 60 / (width - 50))
  end
end
local function register(index, entry)
  local x = math.max(0, math.min(1, 0.5 + (index - 3.5) * spacing))
  local widget = addIcon(entry.id, {item=2137, text=entry.text, x=x, y=0.085,
    switchable=false, movable=true}, function()
    -- Moving an icon must never also start or stop CaveBot.
    local keyboard = modules and modules.corelib and modules.corelib.g_keyboard or g_keyboard
    if keyboard and keyboard.isCtrlPressed and keyboard.isCtrlPressed() then return end
    if not entry.action() then warn("Lancelloth: atalho indisponivel: " .. entry.text) end
  end)
  if widget and widget.text and type(widget.text.setColor) == "function" then
    widget.text:setColor(entry.color)
  end
end
for index, entry in ipairs(shortcuts) do
  local ok, err = pcall(register, index, entry)
  if not ok then warn("Lancelloth: falha no atalho " .. entry.text .. ": " .. tostring(err)) end
end
