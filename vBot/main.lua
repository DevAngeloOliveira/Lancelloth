-- Silver Keep: decorate only this file's OTUI literals, preserving native behavior.
if not (Lancelloth and Lancelloth.silverTheme) then pcall(dofile, "/vBot/silver_theme.lua") end
local lbSilverLayout = Lancelloth and Lancelloth.silverTheme and Lancelloth.silverTheme.layout or function(source) return source end

local uu = modules.game_bot.botWindow
uu:setText("Lancelloth")
uu:setFont("verdana-11px-rounded")

local ll = modules.game_bot.contentsPanel.editConfig
ll:setText("Edite")
ll:setFont("verdana-11px-rounded")

local on = modules.game_bot.contentsPanel.enableButton
on:setFont("verdana-11px-rounded")
local edit = modules.game_bot.editWindow
edit:setText("@Lancelloth")
edit:setColor("green")
edit:setFont("verdana-11px-rounded")

local qw = modules.game_bot.contentsPanel.config
qw:setText("@Lancelloth")
qw:setFont("verdana-11px-rounded")

local titleColors = {"pink", "red", "yellow", "orange", "#00FFFF"}
local titleColorIdx = 0
macro(350, function()
  titleColorIdx = (titleColorIdx % #titleColors) + 1
  local color = titleColors[titleColorIdx]
  uu:setColor(color)
  ll:setColor(color)
  qw:setColor(color)
end)

local rr = modules.game_bot.contentsPanel.messages 
rr:setColor("red")



-- Compact separators only in Main; keep the native styles elsewhere.
local function compactMainSeparator()
  setupUI(lbSilverLayout([[
HorizontalSeparator
  margin-top: 2
  margin-bottom: 1
]]), parent)
end

  local loadPanelName = "Outfit"
  local ui = setupUI(lbSilverLayout([[
Panel

  height: 17

  Button
    id: editOutfit
    color: yellow
    font: verdana-11px-rounded
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    height: 17
    text: - Outfit  -
    tooltip: Mudar de roupa


  ]]), parent)


ui.editOutfit.onClick = function(widget)
    g_game.requestOutfit()
    schedule(100, function()
        if modules.game_outfit.outfitWindow then
            modules.game_outfit.outfitWindow:hide()
            modules.game_outfit.randomize()
            schedule(1000, function()
                modules.game_outfit.accept()
            end)
        end
    end)
end 
compactMainSeparator()












  local loadPanelName = "Zoom"
  local ui = setupUI(lbSilverLayout([[
Panel

  height: 17

  Button
    id: editZoom
    color: yellow
    font: verdana-11px-rounded
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    height: 17
    text: - Zoom Map  -
    tooltip: Aproximar a tela


  ]]), parent)


ui.editZoom.onClick = function(widget)
zoomIn()
end compactMainSeparator()

  local loadPanelName = "Zoom2"
  local ui = setupUI(lbSilverLayout([[
Panel

  height: 17

  Button
    id: editZoom2
    color: yellow
    font: verdana-11px-rounded
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    height: 17
    text: - Zoom Map  -
    tooltip: Afastar a tela


  ]]), parent)


ui.editZoom2.onClick = function(widget)
zoomOut()
end compactMainSeparator()







-- Auto Bless is owned exclusively by the existing Scripts > Utilidades checkbox.

lblInfo= UI.Label("-- [[ Target Hp%]] --")
lblInfo:setColor("yellow")

macro(500, "Target HP%", function()
  local target = g_game.getAttackingCreature()
  for i, spec in ipairs(getSpectators()) do
    if spec == target then
      spec:setText(spec:getHealthPercent().."%")
    else
      spec:clearText()
    end
  end
end)

lblInfo= UI.Label("-- [[Open Next BP]] --")
lblInfo:setColor("blue")


local function lbOpenBackpack(item, parent)
  local gate = Lancelloth and Lancelloth.InventoryGate
  if gate and gate.isEnabled and gate.isEnabled() then
    if parent then return gate.dispatch("backpacks", "open_next", 500, g_game.open, item, parent) end
    return gate.dispatch("backpacks", "open_main", 500, g_game.open, item)
  end
  if parent then return g_game.open(item, parent) end
  return g_game.open(item)
end

macro(250, 'Open Next Bp', function()
 for i, container in pairs(getContainers()) do 
  if container:getItemsCount() == container:getCapacity() then 
   for _, item in ipairs(container:getItems()) do 
    if item:isContainer() then
     lbOpenBackpack(item, container)
     return
    end
   end
  end
 end
end)

lblInfo= UI.Label("-- [[Abrir Bag Principal]] --")
lblInfo:setColor("red")

macro(1000, "Abrir Bag Principal", function()
    bpItem = getBack()
    bp = getContainer(0)

    if not bp and bpItem ~= nil then
        lbOpenBackpack(bpItem)
    end

end)

compactMainSeparator()

local mkPanelname = "monsterKill"
if not storage[mkPanelname] then storage[mkPanelname] = { min = false } end

local monsterKill = setupUI(lbSilverLayout([[
Panel
  margin-top: 1
  height: 90
  Button
    id: resetList
    anchors.left: parent.left
    anchors.top: parent.top
    width: 20
    height: 17
    margin-top: 2
    margin-left: 3
    text: !
    color: red
    tooltip: Reset Data
  Button
    id: showList
    anchors.right: parent.right
    anchors.top: parent.top
    width: 20
    height: 17
    margin-top: 2
    margin-right: 3
    text: -
    color: red

  Label
    id: title
    text: Monster Kills
    text-align: center
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    height: 20

  ScrollablePanel
    id: content
    image-source: /images/ui/menubox
    image-border: 4
    image-border-top: 17
    anchors.top: showList.bottom
    anchors.left: parent.left
    anchors.right: parent.right
    margin-top: 3
    height: 64
    padding: 3
    vertical-scrollbar: mkScroll
    layout:
      type: verticalBox

  BotSmallScrollBar
    id: mkScroll
    anchors.top: content.top
    anchors.bottom: content.bottom
    anchors.right: content.right
    margin-top: 2
    margin-bottom: 5
    margin-right: 5
  ]]), parent)
monsterKill:setId(mkPanelname)

killList = {}
local lbls = {}

local function toggleWin(load)
  if load then
    monsterKill:setHeight(20)
    monsterKill.showList:setText("+")
    monsterKill.showList:setColor("green")
  else
    monsterKill:setHeight(90)
    monsterKill.showList:setText("-")
    monsterKill.showList:setColor("red")
  end
end

local displayedCounts = {}
local function renderKillRow(k, v)
  local row = lbls[k]
  if not row then
    row = g_ui.loadUIFromString(lbSilverLayout([[
Panel
  height: 16
  margin-left: 2

  Label
    id: name
    text:
    anchors.top: parent.top
    anchors.left: parent.left
    margin-top: 2
    text-auto-resize: true
    font: verdana-11px-bold

  Label
    id: count
    text:
    anchors.top: name.top
    anchors.right: parent.right
    margin-right: 15
    text-auto-resize: true
    color: orange
    font: verdana-11px-bold

]]), monsterKill.content)
    if not row then return end
    lbls[k] = row
    row.name:setText(k .. ':')
  end
  if displayedCounts[k] ~= v then
    row.count:setText("x"..v)
    displayedCounts[k] = v
  end
end
function refreshMK()
  for k, row in pairs(lbls) do
    if killList[k] == nil then
      row:destroy()
      lbls[k], displayedCounts[k] = nil, nil
    end
  end
  for k, v in pairs(killList) do renderKillRow(k, v) end
end
refreshMK()
toggleWin(storage[mkPanelname].min)

monsterKill.showList.onClick = function(widget)
  storage[mkPanelname].min = not storage[mkPanelname].min
  toggleWin(storage[mkPanelname].min)
end

monsterKill.resetList.onClick = function(widget)
  killList = {}
  refreshMK()
end

function checkKill(mode, text)
  if type(text) ~= "string" then return end
  local reg = { "Loot of a (.*):", "Loot of an (.*):", "Loot of the (.*):","Loot of (.*):"}
  for x = 1, #reg do
    local mobName = text:match(reg[x])
    if mobName then
      if killList[mobName] then
        killList[mobName] = killList[mobName] + 1
      else
        killList[mobName] = 1
      end
      renderKillRow(mobName, killList[mobName])
      break
    end
  end
end

onTalk(function(name, level, mode, text, channelId, pos)
  if channelId == 11 then checkKill(mode, text) end
end)

onTextMessage(function(mode, text)
  checkKill(mode, text)
end)

--- examples NOT NEEDED
function getKills(mobName)
  -- example: warn(getKills("Troll"))
  if killList[mobName] then
    return killList[mobName]
  end
  return nil
end

function getDumpAllKills() -- test dump
  for k, v in pairs(killList) do
    warn(v .. "x " .. k)
  end
end

compactMainSeparator()

lblInfo= UI.Label("-- [[Combo Liderl]] --")
lblInfo:setColor("yellow")

Panels.AttackLeaderTarget(batTab)

local afkMsg = false
addSwitch("afkMsg", "Responder PM AFK", function(widget)
    afkMsg = not afkMsg
    widget:setOn(afkMsg)
end)

onTalk(function(name, level, mode, text, channelId, pos) --quando receber uma pm vai responder com a mensagem escolhida abaixo
    if mode == 4 and afkMsg == true then
        g_game.talkPrivate(5, name, storage.afkMsg)
        delay(5000)
    end
end)
UI.TextEdit(storage.afkMsg or "MENSAGEM", function(widget, newText)
storage.afkMsg = newText
end)

compactMainSeparator()






schedule(5000, function()

    if not available then return end
    if currentVersion ~= version then
        
        UI.Separator()
        UI.Label("New vBot is available for download! v"..currentVersion)
        UI.Button("Go to vBot GitHub Page", function() g_platform.openUrl("https://github.com/Vithrax/vBot") end)
        UI.Separator()
        
    end

end)





lblInfo= UI.Label("-- [[Others Macro]] --")
lblInfo:setColor("blue")


Others = macro(1, "Others",  '', function() 
  local battlelist = getSpectators();
  local closest = 10
  local lowesthpc = 101
  for key, val in pairs(battlelist) do
    if val:isMonster() then
      if getDistanceBetween(player:getPosition(), val:getPosition()) <= closest then
        closest = getDistanceBetween(player:getPosition(), val:getPosition())
        if val:getHealthPercent() < lowesthpc then
          lowesthpc = val:getHealthPercent()
        end
      end
    end
  end
  for key, val in pairs(battlelist) do
    if val:isMonster() then
      if getDistanceBetween(player:getPosition(), val:getPosition()) <= closest then
        if g_game.getAttackingCreature() ~= val and val:getHealthPercent() <= lowesthpc then 
          g_game.attack(val)
     delay(100)
          break
        end
      end
    end
  end
end)

test1 = addIcon("Follow Target", {item =2137, text = "Others", hotkey = "F12"}, Others )
test1:breakAnchors()
test1:move(200, 85)







local function checkPos(x, y)

xyz = g_game.getLocalPlayer():getPosition()
xyz.x = xyz.x + x
xyz.y = xyz.y + y
tile = g_map.getTile(xyz)

if tile then
return g_game.use(tile:getTopUseThing())  
else
return false
end

end


dash = macro(1, "Bug Map",  '', function()

if modules.corelib.g_keyboard.isKeyPressed('Up') and not modules.corelib.g_keyboard.isKeyPressed('Right') and  not modules.corelib.g_keyboard.isKeyPressed('Left') then
checkPos(0, -5)

elseif modules.corelib.g_keyboard.isKeyPressed('Up') and modules.corelib.g_keyboard.isKeyPressed('Right') then
checkPos(3, -3)

elseif modules.corelib.g_keyboard.isKeyPressed('Right') and not modules.corelib.g_keyboard.isKeyPressed('Up') and  not modules.corelib.g_keyboard.isKeyPressed('Down') then
checkPos(5, 0)

elseif modules.corelib.g_keyboard.isKeyPressed('Down') and modules.corelib.g_keyboard.isKeyPressed('Right') then
checkPos(3, 3)

elseif modules.corelib.g_keyboard.isKeyPressed('Down') and not modules.corelib.g_keyboard.isKeyPressed('Right') and  not modules.corelib.g_keyboard.isKeyPressed('Left') then
checkPos(0, 5)

elseif modules.corelib.g_keyboard.isKeyPressed('Down') and modules.corelib.g_keyboard.isKeyPressed('Left') then
checkPos(-3, 3)

elseif modules.corelib.g_keyboard.isKeyPressed('Left') and not modules.corelib.g_keyboard.isKeyPressed('Up') and  not modules.corelib.g_keyboard.isKeyPressed('Down') then
checkPos(-5, 0)

elseif modules.corelib.g_keyboard.isKeyPressed('Up') and modules.corelib.g_keyboard.isKeyPressed('Left') then
checkPos(-3, -3)

end

end)

test1 = addIcon("Follow Target", {item =2137, text = "Bug Map", hotkey = "F9"}, dash)
test1:breakAnchors()
test1:move(200, 135)


sensew = macro(2000, function(isOn)
  for _, spec in ipairs(getSpectators()) do
    if spec:isPlayer() and spec:getName() == sense then
      if sense then
          say('sense "' .. sense )
      end
    end
  end
end)


macro(200, function()
  local target = g_game.getAttackingCreature()
  if target and target:isPlayer() then
    sense = target:getName()
  end
end)

senseicon = addIcon("sensew", {item=2137, text="Sense"}, function(icon, isOn)
sensew.setOn(isOn)
end)






