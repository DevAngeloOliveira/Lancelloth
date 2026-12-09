-- Native movable HUD shortcuts. Reuse the current windows and CaveBot API.
-- addIcon owns movement bounds, anchors and persistence; left drag starts without Ctrl.
local function openWindow(window)
  if not window then return false end
  window:show()
  window:raise()
  window:focus()
  return true
end

local function caveState()
  local cave = CaveBot
  if not cave or type(cave.isOn) ~= "function" then return nil end
  local enabled = cave.isOn()
  if type(enabled) == "boolean" then return enabled end
end

local function toggleCave()
  local enabled = caveState()
  if enabled == nil then return false end
  local action = enabled and CaveBot.setOff or nil
  if not enabled then action = CaveBot.setOn end
  if type(action) ~= "function" then return false end
  return action() ~= false
end

local shortcuts = {
  {id="lb_hud_combo", text="Combo", color="yellow", action=function() return openWindow(CombosWindow) end},
  {id="lb_hud_healing", text="Healing", color="green", action=function() return openWindow(PainelsWindow) end},
  {id="lb_hud_timespell", text="Time Spell", color="orange", action=function() return openWindow(TimeSpellWindow) end},
  {id="lb_hud_scripts", text="Scripts", color="pink", action=function() return openWindow(extrasWindow) end},
  {id="lb_hud_cave_on", text="Cave OFF", color="red", toggle=true, action=toggleCave}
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
  local x = math.max(0, math.min(1, 0.5 + (index - (#shortcuts + 1) / 2) * spacing))
  local widget, lastState, dragged
  local function refresh()
    if not widget or not widget.text then return end
    local state = caveState()
    local status = state == nil and "unknown" or (state and "on" or "off")
    if lastState == status then return end
    local label = state == nil and "Cave ?" or (state and "Cave ON" or "Cave OFF")
    local color = state == nil and "yellow" or (state and "green" or "red")
    widget.text:setText(label)
    widget.text:setColor(color)
    lastState = status
  end
  widget = addIcon(entry.id, {item=2137, text=entry.text, x=x, y=0.085,
    switchable=false, movable=true}, function()
    -- Suppress release clicks after a drag, even on forks with different dispatch.
    if dragged or (widget and widget:isDragging()) then return end
    if not entry.action() then warn("Lancelloth: atalho indisponivel: " .. entry.text) end
    if entry.toggle then refresh() end
  end)
  if widget then
    -- Keep native onDragMove/onDragLeave; they clamp and persist _icons[id].
    if type(widget.onDragMove) == "function" and type(widget.onDragLeave) == "function" then
      local previousPress = widget.onMousePress
      widget.onMousePress = function(w, pos, button)
        if button == MouseLeftButton then dragged = false end
        if type(previousPress) == "function" then return previousPress(w, pos, button) end
        return false
      end
      widget.onDragEnter = function(w, pos)
        w:breakAnchors()
        w.movingReference = {x=pos.x-w:getX(), y=pos.y-w:getY()}
        dragged = true
        return true
      end
    else
      warn("Lancelloth: drag nativo indisponivel: " .. entry.text)
    end
  end
  if widget and widget.text and type(widget.text.setColor) == "function" then
    widget.text:setColor(entry.color)
  end
  if entry.toggle and widget then
    refresh()
    -- Also reflect changes from the Cave tab, hotkeys and route stop actions.
    macro(500, refresh)
  end
end
for index, entry in ipairs(shortcuts) do
  local ok, err = pcall(register, index, entry)
  if not ok then warn("Lancelloth: falha no atalho " .. entry.text .. ": " .. tostring(err)) end
end
