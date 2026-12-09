-- /images/ui/window
local ui = setupUI([[

Panel 
  image-source: 
  image-border: 3
  anchors.horizontalCenter: parent.horizontalCenter
  anchors.top: parent.top
  height: 50
  width: 250
  visible: true
  margin-top: -15
  margin-left: -20


  Panel
    id: bossPanel
    image-source: /images/ui/rarity_white
    image-border: 6
    anchors.top: parent.top
    anchors.left: parent.left
    image-color: #d9d9d9
    size: 70 70

    UICreature
      id: bossOutfit
      anchors.left: parent.left
      anchors.top: parent.top
      anchors.right: parent.right
      size: 65 65

  Panel
    id: bossPanel_Name
    image-source: /images/ui/rarity_white
    image-border: 8
    image-color: #d9d9d9
    padding: 20
    height: 22
    margin-top: 8
    margin-right: 0
    anchors.top: parent.top
    anchors.right: parent.right
    anchors.left: bossPanel.right

    Label
      id: bossName
      anchors.left: bossPanel.right
      text: Monster Name
      font: verdana-11px-rounded
      text-horizontal-auto-resize: true

    UIWidget
      id: skullUI
      size: 13 13
      anchors.left: bossPanel_Name.right
      anchors.right: parent.right
      image-source: /images/game/skull_socket
      image-border: 6

  Panel
    id: progressPanel
    image-source: /images/ui/rarity_white
    image-border: 6
    image-color: #d9d9d9
    padding: 3
    height: 25
    margin-top: 12
    margin-right: 2
    anchors.top: bossPanel_Name.bottom
    anchors.left: bossPanel.right
    anchors.right: parent.right
  
    ProgressBar
      id: percent
      background-color: green
      height: 18 
      anchors.left: parent.left
      text: 100%
      width: 160
      margin-right: 5

]], modules.game_interface.gameMapPanel)


local skull = {
  normal = "",
  white = "/images/game/skulls/skull_white",
  yellow = "/images/game/skulls/skull_yellow",
  green = "/images/game/skulls/skull_green",
  orange = "/images/game/skulls/skull_orange",
  red = "/images/game/skulls/skull_red",
  black = "/images/game/skulls/skull_black"
}


-- Event-first display. Slow reconciliation also covers forks without callbacks.
local current, visible, lastHp, lastColor, lastSkull, lastName, lastOutfit
local skullNames = {[0]='normal',[1]='yellow',[2]='green',[3]='white',[4]='red',[5]='black',[6]='orange'}
local bar = ui.progressPanel.percent
local function updateHP(hp)
  if type(hp) ~= 'number' or hp ~= hp then return end
  hp = math.max(0, math.min(100, hp))
  if hp ~= lastHp then
    bar:setText(hp..'%'); bar:setPercent(hp); lastHp = hp
  end
  local color = hp > 75 and 'green' or hp > 50 and 'yellow' or hp > 25 and 'orange' or 'red'
  if color ~= lastColor then bar:setBackgroundColor(color); lastColor = color end
end
local function outfitChanged(outfit)
  if type(outfit) ~= 'table' then return outfit ~= lastOutfit end
  if type(lastOutfit) ~= 'table' then return true end
  for k,v in pairs(outfit) do if lastOutfit[k] ~= v then return true end end
  for k in pairs(lastOutfit) do if outfit[k] == nil then return true end end
  return false
end
local function reconcile()
  local mob
  if not g_game.isOnline or g_game.isOnline() then mob = g_game.getAttackingCreature() end
  if not mob then
    if visible ~= false then ui:hide(); visible = false end
    current, lastHp, lastColor, lastSkull, lastName, lastOutfit = nil,nil,nil,nil,nil,nil
    return
  end
  if current ~= mob then
    current, lastHp, lastColor, lastSkull, lastName, lastOutfit = mob,nil,nil,nil,nil,nil
  end
  local name = mob:getName()
  if name ~= lastName then ui.bossPanel_Name.bossName:setText('~ '..name); lastName = name end
  local outfit = mob:getOutfit()
  if outfit and outfitChanged(outfit) then
    ui.bossPanel.bossOutfit:setOutfit(outfit)
    if type(outfit) == 'table' then
      lastOutfit = {}; for k,v in pairs(outfit) do lastOutfit[k] = v end
    else lastOutfit = outfit end
  end
  local icon = skull[skullNames[mob:getSkull()] or 'normal']
  if icon ~= lastSkull then ui.bossPanel_Name.skullUI:setIcon(icon); lastSkull = icon end
  updateHP(mob:getHealthPercent())
  if visible ~= true then ui:show(); visible = true end
end
local function bind(registrar, callback)
  if type(registrar) == 'function' then pcall(registrar, callback) end
end
bind(onAttackingCreatureChange, reconcile)
bind(onCreatureHealthPercentChange, function(creature, hp)
  if current and creature == current then updateHP(hp) end
end)
bind(onCreatureDisappear, function(creature)
  if current and creature == current then reconcile() end
end)
macro(250, reconcile)
reconcile()
