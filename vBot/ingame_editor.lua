-- Silver Keep: decorate only this file's OTUI literals, preserving native behavior.
if not (Lancelloth and Lancelloth.silverTheme) then pcall(dofile, "/vBot/silver_theme.lua") end
local lbSilverLayout = Lancelloth and Lancelloth.silverTheme and Lancelloth.silverTheme.layout or function(source) return source end

setDefaultTab("Tools")

----------------------------------------------------------------------------- PAINEL SCRIPTS ---------------------------------------------------------------------------------



g_ui.loadUIFromString(lbSilverLayout([[
ExtrasScrollBar < Panel
  height: 28
  margin-top: 3


  UIWidget
    id: text
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    text-align: center
    
  HorizontalScrollBar
    id: scroll
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: prev.bottom
    margin-top: 3
    minimum: 0
    maximum: 10
    step: 1

ExtrasTextEdit < Panel
  height: 40
  margin-top: 7

  UIWidget
    id: text
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    text-align: center
    
  TextEdit
    id: textEdit
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: prev.bottom
    margin-top: 5
    minimum: 0
    maximum: 10
    step: 1
    text-align: center


ExtrasItem < Panel
  height: 34
  margin-top: 7
  margin-left: 25
  margin-right: 25


  UIWidget
    id: text
    anchors.left: parent.left
    anchors.verticalCenter: next.verticalCenter

  BotItem
    id: item
    anchors.top: parent.top
    anchors.right: parent.right



ExtrasCheckBox < BotSwitch
  height: 20
  margin-top: 7

ExtrasWindow < MainWindow
  !text: tr('Dbo Origins')
  image-source: /imagens/scripts2
  font: verdana-11px-rounded
  color: green
  size: 460 360
  padding: 25
  @onEscape: self:hide()



  Label
    anchors.left: parent.left
    anchors.right: parent.horizontalCenter
    anchors.top: parent.top
    text-align: center
    text: < PvP >
    font: verdana-11px-rounded
    color: pink

  Label
    anchors.left: parent.horizontalCenter
    anchors.right: parent.right
    anchors.top: parent.top
    text-align: center
    text: < Utilidades >
    font: verdana-11px-rounded
    color: pink



  VerticalScrollBar
    id: contentScroll
    anchors.top: prev.bottom
    margin-top: 3
    anchors.right: parent.right
    anchors.bottom: separator.top
    step: 28
    pixels-scroll: true
    margin-right: 190
    margin-top: 5
    margin-bottom: 5

  ScrollablePanel
    id: content
    anchors.top: prev.top
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: separator.top
    vertical-scrollbar: contentScroll
    margin-bottom: 10

      
    Panel
      id: left
      anchors.top: parent.top
      anchors.left: parent.left
      anchors.right: parent.horizontalCenter
      margin-top: 5
      margin-left: 10
      margin-right: 10
      layout:
        type: verticalBox
        fit-children: true
    focusable: false


    Panel
      id: right
      anchors.top: parent.top
      anchors.left: parent.horizontalCenter
      anchors.right: parent.right
      margin-top: 5
      margin-left: 30
      margin-right: 13
      layout:
        type: verticalBox
        fit-children: true
      focusable: false




  HorizontalSeparator
    id: separator
    image-source: /imagens/botxd2
    height: 16
    anchors.right: parent.right
    anchors.left: parent.left
    anchors.bottom: closeButton.top
    margin-bottom: 8

  ResizeBorder
    id: bottomResizeBorder
    anchors.fill: separator
    height: 3
    minimum: 260
    maximum: 600
    margin-left: 3
    margin-right: 3
    background: #ffffff88   

  Label
    id: stopp
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    text-align: center
    margin-top: 16
    margin-right: 175
    font: verdana-11px-rounded
    text: @Lancelloth
    color: #00FFFF
    !tooltip: tr('Use fones de ouvido para ter uma experiencia melhor.')  

  Button
    id: closeButton
    !text: tr('Fechar')
    color: yellow
    font: verdana-11px-rounded
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    size: 45 21
    margin-right: 5
]]))




local panelName = "extras"
local ui = setupUI(lbSilverLayout([[
Panel

  height: 50

  Button
    id: editScripts
    color: pink
    font: verdana-11px-rounded
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    height: 50
    text: - SCRIPTS -

  ]]), parent)
  ui:setId(panelName) -- Lancelloth F1 (N01): era PanelName (global nulo)


if not storage[panelName] then
  storage[panelName] = {
}
end

local settings = storage[panelName]


extrasWindow = UI.createWindow('ExtrasWindow', rootWidget)
extrasWindow:hide()

extrasWindow.closeButton.onClick = function(widget)
  extrasWindow:hide()
end


modules.game_interface.addMenuHook("category", "Musicas", function()
          extrasWindow:show()
  end,
  function(menuPosition, lookThing, useThing, creatureThing)
    if creatureThing and creatureThing == player then
      return true
    end
    return false
  end
)

extrasWindow.onGeometryChange = function(widget, old, new)
  if old.height == 0 then return end
  
  settings.height = new.height
end

extrasWindow:setHeight(settings.height or 360)


local rightPanel = extrasWindow.content.right
local leftPanel = extrasWindow.content.left



ui.editScripts.onClick = function(widget)
  extrasWindow:show()
  extrasWindow:raise()
  extrasWindow:focus()
end


modules.game_interface.addMenuHook("category", "Scripts",
  function()
          extrasWindow:show()
  end,
  function(menuPosition, lookThing, useThing, creatureThing)
    if creatureThing and creatureThing == player then
      return true
    end
    return false
  end
)


local addCheckBox = function(id, title, defaultValue, dest, tooltip)
  local widget = UI.createWidget('ExtrasCheckBox', dest)
  widget.onClick = function()
    widget:setOn(not widget:isOn())
    settings[id] = widget:isOn()
    if id == "checkPlayer" then
      local label = rootWidget.newHealer.targetSettings.vocations.title
      if not widget:isOn() then
        label:setColor("#d9321f")
        label:setTooltip("! WARNING ! \nTurn on check players in extras to use this feature!")
      else
          label:setColor("#dfdfdf")
          label:setTooltip("")
      end
    end
  end
  widget:setText(title)
  widget:setTooltip(tooltip)
  if settings[id] == nil then
    widget:setOn(defaultValue)
  else
    widget:setOn(settings[id])
  end
  settings[id] = widget:isOn()
end

local addItem = function(id, title, defaultItem, dest, tooltip)
  local widget = UI.createWidget('ExtrasItem', dest)
  widget.text:setText(title)
  widget.text:setColor("green")
  widget.text:setFont("verdana-11px-rounded")
  widget.text:setTooltip(tooltip)
  widget.item:setTooltip(tooltip)
  widget.item:setItemId(settings[id] or defaultItem)
  widget.item.onItemChange = function(widget)
    settings[id] = widget:getItemId()
  end
  settings[id] = settings[id] or defaultItem
end

local addTextEdit = function(id, title, defaultValue, dest, tooltip)
  local widget = UI.createWidget('ExtrasTextEdit', dest)
  widget.text:setText(title)
  widget.text:setColor("green")
  widget.text:setFont("verdana-11px-rounded")
  widget.textEdit:setText(settings[id] or defaultValue or "")
  widget.text:setTooltip(tooltip)
  widget.textEdit.onTextChange = function(widget,text)
    settings[id] = text
  end
  settings[id] = settings[id] or defaultValue or ""
end

local addScrollBar = function(id, title, min, max, defaultValue, dest, tooltip)
  local widget = UI.createWidget('ExtrasScrollBar', dest)
  widget.text:setTooltip(tooltip)
  widget.text:setColor("green")
  widget.text:setFont("verdana-11px-rounded")
  widget.scroll.onValueChange = function(scroll, value)
    widget.text:setText(title .. ": " .. value)
    if value == 0 then
      value = 1
    end
    settings[id] = value
  end
  widget.scroll:setRange(min, max)
  widget.scroll:setTooltip(tooltip)
  if max-min > 1000 then
    widget.scroll:setStep(100)
  elseif max-min > 100 then
    widget.scroll:setStep(10)
  end
  widget.scroll:setValue(settings[id] or defaultValue)
  widget.scroll.onValueChange(widget.scroll, widget.scroll:getValue())
end




UI.Separator()

addCheckBox("bless", "Auto Bless", false, rightPanel, "Compra !bless somente quando nao possui blessings. Sem repeticao automatica apos falha.")
do
  local ok,err=pcall(function()
    dofile("/vBot/auto_bless.lua")
    local controller=assert(Lancelloth.autoBless).new(function() return say("!bless") end,warn)
    local function session()
      if not g_game.isOnline() then return nil end
      local p=type(g_game.getLocalPlayer)=="function" and g_game.getLocalPlayer() or player
      if not p then return nil end
      local world=""
      if type(g_game.getWorldName)=="function" then
        local success,value=pcall(g_game.getWorldName)
        if success and type(value)=="string" then world=value end
      end
      return #world..":"..world..p:getName(),p
    end
    onTextMessage(function(mode,text)
      if not settings.bless then return end
      local key,p=session()
      if key then controller.observe(key,p,now,text) end
    end)
    macro(500,function()
      if not settings.bless then controller.tick(false);return end
      local key,p=session()
      if not key then controller.tick(false);return end
      local success,mask=pcall(function() return p:getBlessings() end)
      controller.tick(true,key,p,now,success and mask or nil)
    end)
    Lancelloth.AutoBless={status=controller.status}
  end)
  if not ok then warn("Auto Bless indisponivel: "..tostring(err)) end
end

addCheckBox("boll", "Auto Bol", false, rightPanel, "Fala !bol quando nao haver nada no slot do ring.")
if true then
macro(2000, function()
if settings.boll then
  if not getFinger() then
      say('!jam')
  end
  end
end)
end



addCheckBox("reUse", "Manter mira Item", false, rightPanel, "Mantenha a mira depois de usar o item.")
if true then
  local excluded = {268, 237, 238, 23373, 266, 236, 239, 7643, 23375, 7642, 23374, 5908, 5942} 

  onUseWith(function(pos, itemId, target, subType)
    if settings.reUse and not table.find(excluded, itemId) then
      schedule(50, function()
        item = findItem(itemId)
        if item then
          modules.game_interface.startUseWith(item)
        end
      end)
    end
  end)
end



local function lbMoveInventory(operation, item, destination, count)
  local gate = Lancelloth and Lancelloth.InventoryGate
  if gate and gate.isEnabled and gate.isEnabled() then
    local sent = gate.dispatch("inventory_tools", operation, 300, g_game.move, item, destination, count)
    return sent
  end
  return g_game.move(item, destination, count)
end

addCheckBox("juntaritens", "Juntar itens", false, rightPanel, "Junta os itens separados da bag.")
if true then
macro(1000, function()
if settings.juntaritens then
  local containers = g_game.getContainers()
  local toStack = {}
  for index, container in pairs(containers) do
    if not container.lootContainer then -- ignore monster containers
      for i, item in ipairs(container:getItems()) do
        if item:isStackable() and item:getCount() < 100 then
          local stackWith = toStack[item:getId()]
          if stackWith then
            lbMoveInventory("stack", item, stackWith[1], math.min(stackWith[2], item:getCount()))
            return
          end
          toStack[item:getId()] = {container:getSlotPosition(i - 1), 100 - item:getCount()}
        end
      end
    end
  end
end
end)
end


addCheckBox("lootlook", "Auto Loot Look", false, rightPanel, "Adiciona os itens que da look no !autoloot.")
if true then
local doAutoLootLook = macro(5000, function() end)
onTextMessage(function(mode, text)
if settings.lootlook then
    if mode == 20 and text:find("You see") and doAutoLootLook:isOn() then
        local regex = [[You see (?:an|a)([a-z A-Z]*).]]
        local data = regexMatch(text, regex)[1]
        if data and data[2] then
            say('!autoloot add ' ..data[2]:trim())
        end
    end
end
end)
end

addCheckBox("bagpe", "Puxar item do pe pra bag", false, leftPanel, "Pega o item de baixo do personagem para sua bag.")
if true then
macro(100, function()
if settings.bagpe then
  local tile = g_map.getTile(pos())
  if tile then
    for _, item in ipairs(tile:getItems()) do
      if item:isPickupable() then
        if lbMoveInventory("pickup", item, {x=65535, y=SlotBack, z=0}, item:getCount()) then
          delay(100)
        end
      end
    end
  end
end
end)
end

addCheckBox("summon", "Auto Summon", false, leftPanel, "Quando seu summon morrer, vai usar a magia novamente.")
if true then

function isSummonOnScreen()
    local summonName = storage.summonnome
    for _, spec in ipairs(getSpectators()) do
        if not spec:isPlayer() and spec:getName() == summonName then
     return true
    end
   end
end

Summon = macro(10000, function()
if Lancelloth and Lancelloth.PetManager then return end
if settings.summon then
      if not isSummonOnScreen() then
          say(storage.summonmagia)
   end
end
end)
end


  UI.Separator(leftPanel)

cor = UI.Label("Nome da magia", leftPanel)
cor:setColor("green")
cor:setFont("verdana-11px-rounded")

UI.TextEdit(storage.summonmagia or "Nome da magia", function(widget, text)   
  storage.summonmagia = text
end,leftPanel)

UI.Separator(leftPanel)
cor = UI.Label("Nome do Summon", leftPanel)
cor:setColor("green")
cor:setFont("verdana-11px-rounded")

UI.TextEdit(storage.summonnome or "Nome do Summon", function(widget, text)   
  storage.summonnome = text
end,leftPanel)

-- Consolidated Pet/Summon controller; native legacy fields stay intact.
local petOk,petError=pcall(function()
  dofile("/vBot/pet_manager_client.lua")
  assert(Lancelloth.petManagerClient.install(settings,leftPanel),"Pet Manager unavailable")
end)
if not petOk then warn("Pet Manager fallback: "..tostring(petError)) end





UI.Separator(rightPanel)
cor = UI.Label("Parar Cave/Target\nBotao de Atalho:", rightPanel)
cor:setColor("green")
cor:setFont("verdana-11px-rounded")


onKeyPress(function(keys)
if keys == (storage.stopcave) then
if CaveBot.isOn() or TargetBot.isOn() then
CaveBot.setOff()
TargetBot.setOff()
elseif CaveBot.isOff() or TargetBot.isOff() then
CaveBot.setOn()
TargetBot.setOn()
end
end
end)

UI.TextEdit(storage.stopcave or "Shift+Space", function(widget, text)   
  storage.stopcave = text
end,rightPanel)


addCheckBox("limpartexto", "Limpar Textos", false, leftPanel, "Sem mensagens Laranja na tela.")
if true then
onStaticText(function(thing, text)
    if settings.limpartexto and not text:find('says:') then
        g_map.cleanTexts()
    end
end)
end

addCheckBox("esconderspr", "Esconder Sprites", false, leftPanel, "Esconder todos os efeitos do jogo.")
if true then
end
spr = macro(100, function() end)
onAddThing(function(tile, thing)
    if spr.isOff() then return end
    if thing:isEffect() and settings.esconderspr then
        thing:hide()
    end
end)



UI.Separator(leftPanel)
cor = UI.Label("Nome do Jogador:", leftPanel)
cor:setColor("green")
cor:setFont("verdana-11px-rounded")




followName = "autofollow"
if not storage[followName] then storage[followName] = { player = 'name'} end
local toFollowPos = {}
followTE = UI.TextEdit(storage[followName].player or "name", function(widget, newText)
    storage[followName].player = newText
end, leftPanel)

addCheckBox("followz", "Follow", false, leftPanel, "Da follow no jogador definido.")
if true then

addCheckBox("followr", "Follow Ataque", false, leftPanel, "Vai seguir o jogador e podendo atacar os monstros, tambem sobe escadas.")
if true then
end

Lancelloth=Lancelloth or {}
Lancelloth.LegacyFollowActive=function() return settings.followz==true or settings.followr==true end
local function lbFollowDispatch(owner,fn,...)
  local movement=Lancelloth.Movement
  if movement and movement.isEnabled() then
    local ok,result=movement.dispatch(owner,fn,...)
    if not ok then return false end
    return result
  end
  return fn(...)
end
do
  local ok,err=pcall(function()
    dofile("/vBot/follow_client.lua")
    assert(Lancelloth.followClient.install(settings,function() return storage[followName].player end,lbFollowDispatch),"Follow unavailable")
  end)
  if not ok then warn("Follow fallback: "..tostring(err)) end
end
-- Optional selected-target pursuit, independent of the named Follow controls.
do
  local ok,err=pcall(function()
    dofile("/vBot/attack_follow_client.lua")
    assert(Lancelloth.attackFollowClient.install(settings),"Attack Follow unavailable")
    addCheckBox("attackFollowTotal","Attack Follow Total",false,leftPanel,"Segue o alvo atacado. Desligue Follow, Follow Ataque, CaveBot e TargetBot. Nao reinicia ataques cancelados.")
  end)
  if not ok then warn("Attack Follow: "..tostring(err)) end
end
local followChange = macro(200, function()
if Lancelloth.NamedFollow then return end
if settings.followz then
local followw= storage[followName].player 
    if g_game.isFollowing() then
        return
    end
    for _, followcreature in ipairs(g_map.getSpectators(pos(), false)) do
        if (followcreature:getName() == followw and getDistanceBetween(pos(), followcreature:getPosition()) <= 8) then
            lbFollowDispatch("legacy_follow",g_game.follow,followcreature)
        end
    end
  end
end)

local followMacro = macro(20, function()
if Lancelloth.NamedFollow then return end
if settings.followr then
    local target = getCreatureByName(storage[followName].player)
    if target then
        local tpos = target:getPosition()
        toFollowPos[tpos.z] = tpos
    end
    if player:isWalking() then
        return
    end
    local p = toFollowPos[posz()]
    if not p then
        return
    end
    if lbFollowDispatch("legacy_follow_attack",autoWalk,p,20,{ ignoreNonPathable = true, precision = 1 }) then
        delay(100)
    end
  end
end)

onPlayerPositionChange(function(newPos, oldPos)
  if followChange:isOff() or (Lancelloth.NamedFollow and not settings.followz) then return end
  if (g_game.isFollowing()) then
    tfollow = g_game.getFollowingCreature()

    if tfollow then
      if tfollow:getName() ~= storage[followName].player then
        followTE:setText(tfollow:getName())
        storage[followName].player = tfollow:getName()
      end
    end
  end
end)
end




addScrollBar("hpmagiaalvo", "HP Alvo", 0, 100, 1000, leftPanel, "% de vida do alvo pra usar magia")


UI.Separator(leftPanel)

UI.TextEdit(storage.magiaalvo or "Nome da magia", function(widget, text)   
  storage.magiaalvo = text
end,leftPanel)

addCheckBox("hpmagia", "Magia hp alvo", false, leftPanel, "Usar magia baseado na vida do alvo.")
if true then
macro(200, function()
   if settings.hpmagia and g_game.isAttacking() and g_game.getAttackingCreature():isPlayer() and g_game.getAttackingCreature():getHealthPercent() < settings.hpmagiaalvo then
        say(storage.magiaalvo)  
    end 
end)
end

--------------------------------------------------------------------------------- COMBO ----------------------------------------------------------------------------------




g_ui.loadUIFromString(lbSilverLayout([[

cPanel < Panel
  margin: 3
  margin-bottom: 17
  layout:
    type: verticalBox
  image-source: /imagens/x_x2

cmbComboWindow < MainWindow
  !text: tr('- LANCELLOTH -')
  font: verdana-11px-rounded
  size: 215 310
  color: pink
  @onEscape: self:hide()

  TabBar
    id: cmbTabBar
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    margin-left: 40



  Panel
    id: cmbImagem
    anchors.top: cmbTabBar.bottom
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    image-border: 9





  Button
    id: closeButton
    !text: tr('Fechar')
    color: yellow
    font: verdana-11px-rounded
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    size: 49 21
    margin-top: 13
    margin-right: 5
    margin-bottom: -5        


]]))

local comboPanelName = "listt"
  local ui = setupUI(lbSilverLayout([[
Panel

  height: 35

  Button
    id: editCombo
    color: green
    font: verdana-11px-rounded
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    height: 35
    text: - Combo -

  ]]), parent)
  ui:setId(comboPanelName)

  if not storage[comboPanelName] then -- F1 A18: era storage[ComboPanelName] (global nulo)
    storage[comboPanelName] = { 

    }
  end

rootWidget = g_ui.getRootWidget()
if rootWidget then
    CombosWindow = UI.createWidget('cmbComboWindow', rootWidget)
    CombosWindow:hide()
    TabBar2 = CombosWindow.cmbTabBar
    TabBar2:setContentWidget(CombosWindow.cmbImagem)
   for v = 1, 1 do




cmbPanel = g_ui.createWidget("cPanel") -- Creates Panel
cmbPanel:setId("panelButtons") -- sets ID

cmbPanel2 = g_ui.createWidget("cPanel") -- Creates Panel
cmbPanel2:setId("2") -- sets ID

cmbPanel3 = g_ui.createWidget("cPanel") -- Creates Panel
cmbPanel:setId("panelButtons") -- sets ID

cmbPanel4 = g_ui.createWidget("cPanel") -- Creates Panel
cmbPanel:setId("panelButtons") -- sets ID


TabBar2:addTab("Combo", cmbPanel)
TabBar2:setMarginLeft("70")
        color= UI.Label("by: Lancelloth",cmbPanel)
                color:setFont("verdana-11px-rounded")
color:setColor("green")

g_ui.loadUIFromString(lbSilverLayout([[

spellzszourceBoxPopupMenu < ComboBoxPopupMenu
spellzszourceBoxPopupMenuButton < ComboBoxPopupMenuButton
spellzszourceBox < ComboBox
  @onSetup: |
    self:addOption("Combo")
    self:addOption("Area")



spellzEntryz < Label
  background-color: alpha
  text-offset: 18 0
  focusable: true
  height: 16

  CheckBox
    id: enabled
    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    width: 15
    height: 15
    margin-top: 2
    margin-left: 3

  $focus:
    background-color: #00000055


  Button
    id: remove
    !text: tr('X')
    color: red
    anchors.right: parent.right
    margin-right: 15
    width: 15
    height: 15                       

spellzHealing < Panel
  image-source: /images/ui/panel_flat
  image-border: 6
  padding: 3
  size: 490 230

  Label
    id: whenspellz
    anchors.left: spellzListz.right
    anchors.top: parent.top
    text: Tipo
    width: 28
    color: green
    font: verdana-11px-rounded
    margin-top: 10
    margin-left: 5

  spellzszourceBox
    id: spellzszource
    anchors.top: parent.top
    anchors.left: whenspellz.right
    margin-top: 5
    margin-left: 35
    width: 128



  Label
    id: castspellz
    anchors.left: whenspellz.left
    anchors.top: whenspellz.bottom
    text: Magia
    color: green
    font: verdana-11px-rounded
    margin-top: 9

  TextEdit
    id: spellzFormula
    color: red
    size: 155 21
    margin-left: -20
    anchors.left: spellzszource.left
    anchors.top: spellzszource.bottom
    anchors.right: spellzvaluez.right



  TextList
    id: spellzListz
    anchors.left: parent.left
    anchors.bottom: parent.bottom
    padding: 1
    size: 270 216    
    margin-bottom: 3
    margin-left: 3
    vertical-scrollbar: spellzListzScrollBar

  VerticalScrollBar
    id: spellzListzScrollBar
    anchors.top: spellzListz.top
    anchors.bottom: spellzListz.bottom
    anchors.right: spellzListz.right
    step: 14
    pixels-scroll: true

  Button
    id: addspellz
    anchors.left: castspellz.left
    anchors.bottom: castspellz.bottom
    margin-bottom: -45
    margin-right: 10
    text: Adicionar
    size: 200 27
    color: yellow
    font: verdana-11px-rounded

  Button
    id: MoveUp
    anchors.right: addspellz.right
    anchors.bottom: addspellz.bottom
    margin-bottom: -35
    margin-right: -9
    text: Mover Para Cima
    color : orange
    size: 105 27
    font: verdana-11px-rounded

  Button
    id: MoveDown
    anchors.left: MoveUp.left
    anchors.bottom: MoveUp.bottom
    margin-bottom: 0
    margin-left: -107
    color : orange
    text: Mover Para Baixo
    size: 105 27
    font: verdana-11px-rounded 


combozWindow < MainWindow
  !text: tr('Combo')
  size: 520 350
  color: pink
  font: verdana-11px-rounded
  @onEscape: self:hide()

  spellzHealing
    id: spellzsz
    anchors.top: parent.top
    anchors.left: parent.left



  HorizontalSeparator
    id: separator
    anchors.right: parent.right
    anchors.left: parent.left
    anchors.bottom: closeButton.top
    margin-bottom: 8    

  Label
    id: fdp
    anchors.right: prev.left
    anchors.bottom: parent.bottom
    margin-right: -270
    margin-bottom: 5
    text: @Lancelloth
    width: 70
    font: terminus-14px-bold
    color: orange

  Button
    id: dicacombo
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    text-align: center
    margin-top: 16
    margin-right: 65
    font: verdana-11px-rounded
    text: Dica
    color: #00FFFF
    !tooltip: tr('Clica em mim por favor :D')  


  Button
    id: closeButton
    !text: tr('Fechar')
    color: yellow
    font: verdana-11px-rounded
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    size: 45 21
    margin-top: 15
    margin-right: 5 

]]))



combozPanelName = "Combo"
local ui = setupUI(lbSilverLayout([[
Panel
  height: 30

  Button
    id: combos
    color: pink
    font: verdana-11px-rounded
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    height: 30
    text: Configuracao

]]),cmbPanel)
ui:setId(combozPanelName)

if not storage[combozPanelName] or not storage[combozPanelName].spellzTablez then
  storage[combozPanelName] = {
    enabled = false,
    checkboxz = false,
    spellzTablez = {},
  }
end





ui.combos.onClick = function(widget)
  combozWindow:show()
  combozWindow:raise()
  combozWindow:focus()
end

modules.game_interface.addMenuHook("category", "Combo",
  function()
          combozWindow:show()
  end,
  function(menuPosition, lookThing, useThing, creatureThing)
    if creatureThing and creatureThing == player then
      return true
    end
    return false
  end
)


rootWidget = g_ui.getRootWidget()
if rootWidget then
  combozWindow = UI.createWidget('combozWindow', rootWidget)
  combozWindow:hide()




  -- Lancelloth F1 (A02): o duplo clique so carrega a magia no campo; a linha
  -- fica na lista ate "Adicionar" gravar nela (mesma posicao e enabled).
  -- Duplo clique na mesma linha, remover ou fechar a janela cancela.
  local cbEditando = nil
  local CB_OPCAO = { COMBO = "Combo", AREA = "Area" }
  local function cbCancelar()
    if cbEditando == nil then return end
    cbEditando = nil
    combozWindow.spellzsz.spellzFormula:setText('')
  end
  do
    local antes = combozWindow.onVisibilityChange
    combozWindow.onVisibilityChange = function(w, visible)
      if not visible then pcall(cbCancelar) end
      if antes then return antes(w, visible) end
    end
  end

  local refreshspellzszz = function()
    -- A02: limpa sempre (lista vazia nao deixa linha antiga)
    for i, child in pairs(combozWindow.spellzsz.spellzListz:getChildren()) do
      child:destroy()
    end
    if storage[combozPanelName].spellzTablez and #storage[combozPanelName].spellzTablez > 0 then
      for _, entry in ipairs(storage[combozPanelName].spellzTablez) do
        local label = g_ui.createWidget("spellzEntryz", combozWindow.spellzsz.spellzListz)
        label.onDoubleClick = function(widget)
          if cbEditando == entry then return cbCancelar() end
          if not CB_OPCAO[entry.originz] then
            return warn("Combo: esta magia tem um tipo que a tela nao conhece (" .. tostring(entry.originz)
              .. "); nada foi mudado.")
          end
          cbEditando = entry
          combozWindow.spellzsz.spellzFormula:setText(entry.spellz)
          combozWindow.spellzsz.spellzszource:setOption(CB_OPCAO[entry.originz])
        end
        label.enabled:setChecked(entry.enabled)
        label.enabled.onClick = function(widget)
          entry.enabled = not entry.enabled
          label.enabled:setChecked(entry.enabled)
        end
        label.remove.onClick = function(widget)
          if cbEditando == entry then cbCancelar() end
          table.removevalue(storage[combozPanelName].spellzTablez, entry)
                    label:destroy()
          for i, e in ipairs(storage[combozPanelName].spellzTablez) do e.index = i end
        end
        label:setText(entry.originz .. entry.valuez .. ":" .. " " .. entry.spellz)
        label:setColoredText({entry.originz, "red", " : ", "black", " ", "black", entry.spellz, "#00FFFF"})
        label:setFont("verdana-11px-rounded")
      end
    end
  end
  refreshspellzszz()

local comboEngine
do
  local ok, mod = pcall(dofile, "/vBot/combo_engine.lua")
  if ok and type(mod) == "table" then
    comboEngine = mod
  else
    local okReq, reqMod = pcall(require, "vBot.combo_engine")
    if okReq and type(reqMod) == "table" then
      comboEngine = reqMod
    end
  end
  if not comboEngine and Lancelloth and Lancelloth.comboEngine then
    comboEngine = Lancelloth.comboEngine
  end
  assert(comboEngine, "combo_engine.lua nao carregado")
end

local comboRuntime = {
  canCast = function(spell, source)
    if Lancelloth and Lancelloth.Spells then
      local allowed, reason = Lancelloth.Spells.canAttempt(spell, source)
      if not allowed then return false, reason end
    end
    if canCast and not canCast(spell) then return false, "legacy_cast_gate" end
    return true
  end,
  isOnCooldown = function(spell)
    if getSpellCoolDown then
      return getSpellCoolDown(spell) and true or false
    end
    return false
  end,
}

local comboIndex = 0
local comboDelay = 1000
local nextComboCast = 0
local comboUpMacro
local distance = comboEngine.areaRange -- 3 SQM inclusivo
local distancia = comboEngine.minAreaMonsters
local minAreaPlayers = comboEngine.minAreaPlayers -- somente Combo UP
local comboDecision = {}

-- Both modes share the interval and cursor; UP owns dispatch when both are on.
local function runCombo(isUp)
  local source = isUp and "combo_up" or "combo"
  if not g_game.isAttacking() then
    comboIndex = 0
    comboDecision = {source=source,time=now,status="not_attacking"}
    return
  end
  if now < nextComboCast then return end

  local cfg = storage[combozPanelName]
  local spells = type(cfg) == "table" and cfg.spellzTablez
  if type(spells) ~= "table" or #spells == 0 then
    comboDecision = {source=source,time=now,status="no_entries"}
    return
  end

  local state = {
    isAttacking = true,
    specAmount = 0,
    minAreaMonsters = distancia,
    minAreaPlayers = isUp and minAreaPlayers or nil,
    visiblePlayers = 0,
    allowArea = true,
    allowCombo = true,
  }
  local hasArea = false
  for _,entry in ipairs(spells) do
    if type(entry)=="table" and entry.enabled and entry.originz=="AREA" then hasArea=true;break end
  end
  if hasArea then
    local cache=Lancelloth and Lancelloth.Creatures
    local spectators = (cache and cache.get()) or getSpectators()
    local playerPos = player:getPosition()
    state.specAmount = comboEngine.countNearbyMonsters(spectators, playerPos, distance, getDistanceBetween)
    if isUp then state.visiblePlayers = comboEngine.countVisiblePlayers(spectators, player, playerPos) end
  end

  local runtime = {isOnCooldown=comboRuntime.isOnCooldown,canCast=function(spell) return comboRuntime.canCast(spell,source) end}
  local index,reasons,outcome = comboEngine.dispatchRotation(spells,comboIndex,state,runtime,function(spell)
    if Lancelloth and Lancelloth.Spells then return Lancelloth.Spells.tryCast(spell,source) end
    local ok,result=pcall(say,spell)
    if not ok or result==false then return false,"dispatch_failed" end
    return true
  end)
  comboDecision = {source=source,time=now,monsters=state.specAmount,players=state.visiblePlayers,
    range=distance,minAreaMonsters=distancia,index=index,spell=index and spells[index].spellz or nil,
    status=outcome or "no_dispatch",reasons=reasons}
  if index then
    comboIndex = index
    nextComboCast = now + comboDelay
  end
end

local Combuz = macro(50, "Combo", function()
  if comboUpMacro and comboUpMacro:isOn() then return end
  runCombo(false)
end, cmbPanel)

comboicone = addIcon("Combo", {item=2137, text="Combo"},Combuz)

upzs = macro(150, "Combo UP", function()
  runCombo(true)
end, cmbPanel)
comboUpMacro = upzs

upicone = addIcon("UP", {item=2137, text="UP"},upzs)

-- Multi-rule Especiais, sharing the existing Combo profile selector.
do
  local ok,err=pcall(function()
    dofile("/vBot/combat_special.lua")
    dofile("/vBot/combat_special_list.lua")
    dofile("/vBot/combat_special_ui.lua")
    local old=assert(Lancelloth.combatSpecial)
    local model=assert(Lancelloth.combatSpecialList)
    local ui=assert(Lancelloth.combatSpecialUI)
    local function profile()
      local cfg=storage[combozPanelName]
      local root=cfg and cfg.comboProfiles
      if root==nil then return 1 end
      local i=root.current
      if type(i)=="number" and i>=1 and i<=10 and i%1==0 then return i end
    end
    local key="lancellothCombatSpecialV2"
    local cfg,why
    if storage[key]~=nil then cfg,why=model.validate(storage[key])
    else
      local legacy
      if storage.lancellothCombatSpecialV1~=nil then legacy,why=old.validate(storage.lancellothCombatSpecialV1)
      else legacy,why=old.fromLegacy(storage.lancellothNdboExtensionsV1) end
      assert(legacy,why);cfg,why=model.migrate(legacy,profile())
    end
    assert(cfg,why)
    local controller=model.new(cfg)
    -- Optional passive catch: never send spells or modify the configured gates.
    local catch
    local catchOk,catchError=pcall(function()
      dofile("/vBot/special_catch.lua")
      local observer=assert(Lancelloth.specialCatch).new()
      local function context()
        if not g_game.isOnline() or not player then return nil end
        local p=type(g_game.getLocalPlayer)=="function" and g_game.getLocalPlayer() or player
        if not p then return nil end
        local world=""
        if type(g_game.getWorldName)=="function" then
          local success,value=pcall(g_game.getWorldName)
          if success and type(value)=="string" then world=value end
        end
        return #world..":"..world..p:getName(),p,profile()
      end
      local api={available=false,cancel=observer.cancel}
      function api.start(spell,echo)
        if not api.available then return false,"callback indisponivel" end
        local scope,id,slot=context()
        return observer.start(scope,id,slot,now,spell,echo)
      end
      function api.read(spell,echo)
        local scope,id,slot=context()
        return observer.read(scope,id,slot,now,spell,echo)
      end
      if type(onTalk)=="function" then
        local ok,result=pcall(onTalk,function(name,level,mode,text)
          if not Lancelloth.ComboSpecial or Lancelloth.ComboSpecial.catch~=api then return end
          local scope,id,slot=context()
          if not id then observer.cancel();return end
          if name==id:getName() then observer.observe(scope,id,slot,now,text) end
        end)
        api.available=ok and result~=false
      end
      catch=api
    end)
    if not catchOk then warn("Especiais CATCH: "..tostring(catchError)) end
    local open,close=ui.create(controller,profile,function(v) storage[key]=v end,catch)
    assert(type(open)=="function","special editor unavailable")
    local service={owns=function() return true end,config=controller.config,close=close,catch=catch}
    macro(150,function()
      if Lancelloth.ComboSpecial~=service then return end
      if not player or not g_game.isOnline() then if catch then catch.cancel() end;controller.sync(nil,nil,now);return end
      local index=profile();if not index then if catch then catch.cancel() end;return end
      local world=""
      if type(g_game.getWorldName)=="function" then
        local success,value=pcall(g_game.getWorldName)
        if success and type(value)=="string" then world=value end
      end
      if not controller.sync(#world..":"..world..player:getName(),player,now) then return end
      local S=Lancelloth.Spells
      if not S or not S.canAttempt or not S.tryCast then return end
      local target=g_game.getAttackingCreature()
      if not target or isInPz() then return end
      local p,q=player:getPosition(),target:getPosition()
      if not p or not q or p.z~=q.z then return end
      local kind=target:isPlayer() and "player" or (target:isMonster() and "monster" or nil)
      if not kind then return end
      local state={pz=false,sameFloor=true,hp=target:getHealthPercent(),distance=getDistanceBetween(p,q),target=kind}
      controller.tick(index,state,now,function(spell)
        local R=Lancelloth.Recovery
        if not R then return false,"recovery unavailable" end
        local preview=R.hasDispatchableSpell or R.hasEligibleSpell
        if type(preview)=="function" then
          local success,pending=pcall(preview)
          if not success or pending then return false,"recovery_priority" end
        end
        return S.canAttempt(spell,"ndbo_special")
      end,function(spell)
        if profile()~=index or g_game.getAttackingCreature()~=target then return false,"target_changed" end
        return S.tryCast(spell,"ndbo_special")
      end)
    end)
    assert(UI.Button("Especiais",open,cmbPanel),"special button unavailable")
    if storage[key]==nil then storage[key]=controller.config() end
    Lancelloth.ComboSpecial=service
  end)
  if not ok then warn("Especiais V2: "..tostring(err).."; usando editor anterior") end
end

if not Lancelloth.ComboSpecial then
-- Existing NDBO special, absorbed into the Combo panel without changing rotation.
do
  local ok,err=pcall(function()
    dofile("/vBot/combat_special.lua")
    if not Lancelloth.ndboUI then dofile("/vBot/ndbo_ui.lua") end
    local M=assert(Lancelloth.combatSpecial)
    local UIConfig=assert(Lancelloth.ndboUI)
    local key="lancellothCombatSpecialV1"
    local cfg,why
    if storage[key]~=nil then cfg,why=M.validate(storage[key])
    else cfg,why=M.fromLegacy(storage.lancellothNdboExtensionsV1) end
    assert(cfg,why)
    local controller=M.new(cfg)
    local open=UIConfig.create(function() return {special=controller.config()} end,
      function(v)
        local c,reason=M.validate(v.special)
        if not c then return nil,reason end
        return {special=c}
      end,
      function(v)
        assert(controller.configure(v.special));storage[key]=controller.config()
      end,{only=3,title="Especiais | Combo"})
    assert(type(open)=="function","special editor unavailable")
    local button=UI.Button("Especiais",open,cmbPanel)
    assert(button,"special button unavailable")
    button:setTooltip("Magia por HP do alvo, alcance e cooldown. Independente de Combo e Combo UP.")
    macro(150,function()
      if not player or not g_game.isOnline() then controller.sync(nil,nil,now);return end
      if not controller.config().enabled then return end
      local world=""
      if type(g_game.getWorldName)=="function" then
        local success,value=pcall(g_game.getWorldName)
        if success and type(value)=="string" then world=value end
      end
      if not controller.sync(#world..":"..world..player:getName(),player,now) then return end
      local S=Lancelloth.Spells
      if not S or not S.canAttempt or not S.tryCast then return end
      local target=g_game.getAttackingCreature()
      if not target or isInPz() then return end
      local p,q=player:getPosition(),target:getPosition()
      if not p or not q or p.z~=q.z then return end
      local state={pz=false,sameFloor=true,hp=target:getHealthPercent(),distance=getDistanceBetween(p,q)}
      controller.tick(state,now,function(spell)
        local R=Lancelloth.Recovery
        if not R then return false,"recovery unavailable" end
        local preview=R.hasDispatchableSpell or R.hasEligibleSpell
        if type(preview)=="function" then
          local success,pending=pcall(preview)
          if not success or pending then return false,"recovery_priority" end
        end
        return S.canAttempt(spell,"ndbo_special")
      end,function(spell)
        if g_game.getAttackingCreature()~=target then return false,"target_changed" end
        return S.tryCast(spell,"ndbo_special")
      end)
    end)
    if storage[key]==nil and storage.lancellothNdboExtensionsV1~=nil then storage[key]=controller.config() end
    Lancelloth.ComboSpecial={owns=function() return true end,config=controller.config}
  end)
  if not ok then warn("Especiais: "..tostring(err).."; adaptador anterior preservado") end
end

end -- previous single-rule editor fallback

-- Read-only diagnostic of the existing Combo list. No spells are cast.
Lancelloth = Lancelloth or {}
Lancelloth.Combo = Lancelloth.Combo or {}
-- Last local decision only; no cast is performed by this diagnostic.
function Lancelloth.Combo.lastDecision()
  local copy = {}
  for k,v in pairs(comboDecision) do
    if k ~= "reasons" then copy[k]=v end
  end
  copy.reasons={}
  for i,r in ipairs(comboDecision.reasons or {}) do
    copy.reasons[i]={index=r.index,spell=r.spell,origin=r.origin,reason=r.reason}
  end
  return copy
end
Lancelloth.Combo.plan = function(options)
  if not Lancelloth.Spells then return nil, "spell registry unavailable" end
  local cfg = storage[combozPanelName]
  if type(cfg) ~= "table" or type(cfg.spellzTablez) ~= "table" then
    return nil, "combo configuration unavailable"
  end
  return Lancelloth.Spells.plan(cfg.spellzTablez, options)
end

-- The existing Combo configuration is the only source of techniques.
function Lancelloth.Combo.entries()
  local cfg = storage[combozPanelName]
  if type(cfg) ~= "table" or type(cfg.spellzTablez) ~= "table" then
    return nil, "combo configuration unavailable"
  end
  local result = {}
  for _, entry in ipairs(cfg.spellzTablez) do
    if type(entry) == "table" then
      result[#result+1] = {spellz=entry.spellz, enabled=entry.enabled, originz=entry.originz}
    end
  end
  return result
end

-- Native profile selector: one existing editor, ten independently editable lists.
do
  local success, err = pcall(function()
    local returned = dofile("/vBot/combo_profiles.lua")
    local model = type(returned) == "table" and returned or Lancelloth.comboProfiles
    assert(type(model) == "table" and type(model.new) == "function", "combo profiles unavailable")
    local cfg = storage[combozPanelName]
    local profiles, reason = model.new(cfg)
    assert(profiles, reason)
    local panel = setupUI(lbSilverLayout([[
Panel
  height: 20
  margin-top: 2

  Button
    id: profilePrevious
    anchors.left: parent.left
    anchors.top: parent.top
    width: 24
    height: 19
    text: <
    color: yellow

  Button
    id: profileNext
    anchors.right: parent.right
    anchors.top: parent.top
    width: 24
    height: 19
    text: >
    color: yellow

  Button
    id: current
    anchors.left: profilePrevious.right
    anchors.right: profileNext.left
    anchors.top: parent.top
    margin-left: 2
    margin-right: 2
    height: 19
    color: pink
    font: verdana-11px-rounded
    text: Perfil 1
    tooltip: Clique para renomear o perfil ativo
]]), cmbPanel)
    local function refreshProfile()
      local index, name = profiles.current()
      panel.current:setText(name == ("Perfil " .. index) and name or (index .. " - " .. name))
    end
    local function ready()
      if storage[combozPanelName] ~= cfg then
        warn("Combo: configuracao alterada; recarregue a custom.")
        return false
      end
      return true
    end
    local function selectProfile(delta)
      if not ready() then return end
      local index = profiles.current()
      local target = ((index - 1 + delta) % 10) + 1
      local ok, why = profiles.select(target)
      if not ok then return warn("Combo: " .. tostring(why)) end
      if Lancelloth.ComboSpecial and Lancelloth.ComboSpecial.close then Lancelloth.ComboSpecial.close() end
      -- Cancel unsaved form edits; never carry them into another list.
      cbCancelar()
      combozWindow.spellzsz.spellzFormula:setText("")
      comboIndex = 0
      -- Keep nextComboCast and the shared spell gate intact.
      refreshProfile()
      refreshspellzszz()
    end
    panel.profilePrevious.onClick = function() selectProfile(-1) end
    panel.profileNext.onClick = function() selectProfile(1) end
    panel.current.onClick = function()
      if not ready() then return end
      local index, name = profiles.current()
      UI.MultilineEditorWindow(name, {title="Renomear perfil de Combo", description="Nome em uma linha (ate 32 bytes)."}, function(value)
        if not ready() then return end
        local ok, why = profiles.rename(index, value)
        if not ok then return warn("Combo: " .. tostring(why)) end
        refreshProfile()
      end)
    end
    refreshProfile()
  end)
  if not success then warn("Combo profiles unavailable: " .. tostring(err)) end
end

-- The old analysis UI is retained only for explicit legacy opt-in.
Lancelloth.ComboLabReady = false
if storage.lancellothLegacyComboLab == true then
  local success, reason = pcall(function()
    local function loadModule(path, key, method)
      local returned = dofile(path)
      local mod = type(returned) == "table" and returned or Lancelloth[key]
      assert(type(mod) == "table" and type(mod[method]) == "function", path .. " unavailable")
      return mod
    end
    local optimizer = loadModule("/vBot/combo_optimizer.lua", "comboOptimizer", "compare")
    local lab = loadModule("/vBot/combo_lab.lua", "comboLab", "install")
    local beamOk, beam = pcall(loadModule, "/vBot/combo_beam.lua", "comboBeam", "search")
    if not beamOk then warn("Combo temporal search unavailable: " .. tostring(beam)); beam = nil end
    local function getMeta(spell)
      if not Lancelloth.Spells then return nil, "spell registry unavailable" end
      return Lancelloth.Spells.get(spell)
    end
    function Lancelloth.Combo.compare(options, optimize)
      local entries, err = Lancelloth.Combo.entries()
      if not entries then return nil, err end
      local registry = Lancelloth.spellRegistry
      if not registry or not registry.plan then return nil, "spell planner unavailable" end
      local percentage = type(options) == "table" and options.manaUnit == "percent"
      if percentage and type(options.mana) == "number" and options.mana > 100 then
        return nil, "chakra percentual deve estar entre 0 e 100"
      end
      local function simulationMeta(spell)
        if not Lancelloth.Spells or type(Lancelloth.Spells.resolve) ~= "function" then
          return nil, "spell resolver unavailable"
        end
        return Lancelloth.Spells.resolve(spell, percentage and "percent" or "absolute")
      end
      return optimizer.compare(entries, options, simulationMeta, registry.plan, optimize == true, beam and beam.search)
    end
    assert(lab.install(cmbPanel, rootWidget, {
      entries = Lancelloth.Combo.entries,
      getMeta = getMeta,
      resolve = function(spell, unit)
        if not Lancelloth.Spells or type(Lancelloth.Spells.resolve) ~= "function" then return nil, "spell resolver unavailable" end
        return Lancelloth.Spells.resolve(spell, unit or "percent")
      end,
      configure = function(spell, meta)
        if not Lancelloth.Spells then return false, "spell registry unavailable" end
        return Lancelloth.Spells.configure(spell, meta)
      end,
      compare = Lancelloth.Combo.compare,
      scenario = function()
        local s = {intervalMs=comboDelay, monsters=0, visiblePlayers=0, manaUnit="percent"}
        if player and (not g_game.isOnline or g_game.isOnline()) then
          local ok, value = pcall(manapercent)
          if ok and type(value) == "number" then s.mana = value end
          ok, value = pcall(function()
            local spectators, p = getSpectators(), player:getPosition()
            return {monsters=comboEngine.countNearbyMonsters(spectators,p,distance,getDistanceBetween),
              visiblePlayers=comboEngine.countVisiblePlayers(spectators,player,p)}
          end)
          if ok and type(value) == "table" then s.monsters=value.monsters;s.visiblePlayers=value.visiblePlayers end
        end
        return s
      end
    }), "Combo Lab installation failed")
    Lancelloth.ComboLabReady = true
  end)
  if not success then
    warn("Combo Lab unavailable; Tools fallback retained: " .. tostring(reason))
  end
end






  combozWindow.spellzsz.MoveUp.onClick = function(widget)
    local list = combozWindow.spellzsz.spellzListz
    local input = list:getFocusedChild()
    if not input then return end
    local index = list:getChildIndex(input)
    local cfg = storage[combozPanelName]
    if not cfg or not comboEngine.moveEntry(cfg.spellzTablez, index, index - 1) then return end
    comboIndex = 0
    list:moveChildToIndex(input, index - 1)
    list:ensureChildVisible(input)
  end



  combozWindow.spellzsz.MoveDown.onClick = function(widget)
    local list = combozWindow.spellzsz.spellzListz
    local input = list:getFocusedChild()
    if not input then return end
    local index = list:getChildIndex(input)
    local cfg = storage[combozPanelName]
    if not cfg or not comboEngine.moveEntry(cfg.spellzTablez, index, index + 1) then return end
    comboIndex = 0
    list:moveChildToIndex(input, index + 1)
    list:ensureChildVisible(input)
  end



  combozWindow.spellzsz.addspellz.onClick = function(widget)


    local spellzFormula = combozWindow.spellzsz.spellzFormula:getText():trim()
    local spellzTrigger = combozWindow.spellzsz:getText()
    local spellzszource = combozWindow.spellzsz.spellzszource:getCurrentOption().text
    local source
    local equasion


    if not spellzTrigger then  
      warn("Error") 
      combozWindow.spellzsz.spellzFormula:setText('')
      return 
    end




    if spellzszource == "Combo" then
      source = "COMBO"
    elseif spellzszource == "Area" then
      source = "AREA"
    end

    local editada = false
    if spellzFormula:len() > 0 and cbEditando then
      for _, x in ipairs(storage[combozPanelName].spellzTablez) do
        if x == cbEditando then
          x.spellz, x.areas, x.originz, x.valuez = spellzFormula, spellzFormula, source, spellzTrigger
          editada = true
        end
      end
      cbEditando = nil
    end
    if editada then
      combozWindow.spellzsz.spellzFormula:setText('')
    elseif spellzFormula:len() > 0 then
      table.insert(storage[combozPanelName].spellzTablez,  {index = #storage[combozPanelName].spellzTablez+1, spellz = spellzFormula, areas = spellzFormula, signz = equasion, originz = source, valuez = spellzTrigger, enabled = true})
      combozWindow.spellzsz.spellzFormula:setText('')
    end
    refreshspellzszz()
  end


  combozWindow.closeButton.onClick = function(widget)
    combozWindow:hide()
  end

  combozWindow.dicacombo.onClick = function(widget)
    modules.corelib.displayInfoBox(tr("Dica!"), "#Edite uma magia dando double click na magia.\n#Area na primeira linha tem prioridade no Combo e no Combo UP com 2 monstros elegiveis em ate 3 SQM. UP tambem aceita 3 outros jogadores visiveis. Se indisponivel, segue a rotacao.\n@Lancelloth")
  end


end

  CombosWindow.closeButton.onClick = function(widget)
    CombosWindow:hide()
  end

end
end



ui.editCombo.onClick = function(widget)
    CombosWindow:show()
    CombosWindow:raise()
    CombosWindow:focus()
  end


UI.Separator()


------------------------------------------------------------------- TIME SPELL ------------------------------------------------------------------------------------------------


g_ui.loadUIFromString(lbSilverLayout([[


tsPanel < Panel
  margin: 5
  margin-bottom: 17
  layout:
    type: verticalBox
  image-source: /imagens/timespell

timeSpellWindow < MainWindow
  !text: tr('- LANCELLOTH -')
  font: verdana-11px-rounded
  color: pink
  size: 215 310
  @onEscape: self:hide()

  TabBar
    id: tmsTabBar
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right


  Panel
    id: timeSpellImagem
    anchors.top: tmsTabBar.bottom
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    image-border: 5





  Button
    id: closeButton
    !text: tr('Fechar')
    color: yellow
    font: verdana-11px-rounded
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    size: 49 21
    margin-top: 13
    margin-right: 5
    margin-bottom: -5


]]))

local timespellPanelName = "listt"
  local ui = setupUI(lbSilverLayout([[
Panel

  height: 30

  Button
    id: editTime
    color: red
    font: verdana-11px-rounded
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    height: 30
    text: - Time Spell -

  ]]), parent)
  ui:setId(timespellPanelName)

  if not storage[timespellPanelName] then
    storage[timespellPanelName] = { 

    }
  end

rootWidget = g_ui.getRootWidget()
if rootWidget then
    TimeSpellWindow = UI.createWidget('timeSpellWindow', rootWidget)
    TimeSpellWindow:hide()
    TabBar3 = TimeSpellWindow.tmsTabBar
    TabBar3:setContentWidget(TimeSpellWindow.timeSpellImagem)
   for v = 1, 1 do





tmsPanel = g_ui.createWidget("tsPanel") -- Creates Panel
tmsPanel:setId("panelButtons") -- sets ID

tmsPanel2 = g_ui.createWidget("tsPanel") -- Creates Panel
tmsPanel2:setId("2") -- sets ID

tmsPanel3 = g_ui.createWidget("tsPanel") -- Creates Panel
tmsPanel:setId("panelButtons") -- sets ID

tmsPanel4 = g_ui.createWidget("tsPanel") -- Creates Panel
tmsPanel:setId("panelButtons") -- sets ID

tmsPanel5 = g_ui.createWidget("tsPanel") -- Creates Panel
tmsPanel:setId("panelButtons") -- sets ID

tmsPanel6 = g_ui.createWidget("tsPanel") -- Creates Panel
tmsPanel:setId("panelButtons") -- sets ID

tmsPanel7 = g_ui.createWidget("tsPanel") -- Creates Panel
tmsPanel:setId("panelButtons") -- sets ID

TabBar3:addTab("              Time Spell               ", tmsPanel)
        color= UI.Label("by: @Lancelloth",tmsPanel)
        color:setFont("verdana-11px-rounded")
color:setColor("orange")
        UI.Separator(tmsPanel)




g_ui.loadUIFromString(lbSilverLayout([[


windowUI < MainWindow
  !text: tr('Time Spell')
  font: verdana-11px-rounded
  color: pink
  size: 700 312
  
  Panel
    id: MainPanel
    image-source: /images/ui/panel_flat
    anchors.top: parent.top
    anchors.left: parent.left
    image-border: 6
    padding: 3
    size: 672 225

    
    TextList
      id: spellList
      anchors.left: parent.left
      anchors.bottom: parent.bottom
      padding: 1
      size: 400 212    
      margin-bottom: 3
      margin-left: 3
      vertical-scrollbar: spellListScrollBar
      
    VerticalScrollBar
      id: spellListScrollBar
      anchors.top: spellList.top
      anchors.bottom: spellList.bottom
      anchors.right: spellList.right
      step: 14
      pixels-scroll: true

    Label
      id: spellNameLabel
      anchors.left: spellList.right
      anchors.top: spellList.top
      text: Nome da magia:
      font: verdana-11px-rounded
      color: green
      margin-top: 10
      margin-left: 7

    TextEdit
      id: spellName
      anchors.left: spellNameLabel.right
      anchors.top: parent.top
      margin-top: 5
      margin-left: 12
      width: 145

    Label
      id: onScreenLabel
      anchors.left: spellNameLabel.left
      anchors.top: spellName.bottom
      margin-top: 10
      font: verdana-11px-rounded
      color: green
      text: Texto:

    TextEdit
      id: onScreen
      anchors.left: onScreenLabel.right
      anchors.top: prev.top
      margin-top: -5
      margin-left: 65
      width: 145

    Label
      id: activeTimeLabel
      anchors.left: onScreenLabel.left
      anchors.top: onScreen.bottom
      text: Tempo Ativo:
      font: verdana-11px-rounded
      color: green
      margin-top: 10

    TextEdit
      id: activeTime
      anchors.left: activeTimeLabel.right
      anchors.top: prev.top
      margin-top: -5
      margin-left: 27
      width: 145

    Label
      id: totalTimeLabel
      anchors.left: activeTimeLabel.left
      anchors.top: activeTime.bottom
      text: Tempo:
      margin-top: 10
      font: verdana-11px-rounded
      color: green

    TextEdit
      id: totalTime
      anchors.left: totalTimeLabel.right
      anchors.top: prev.top
      margin-top: -5
      margin-left: 63
      width: 145

    Label
      id: posXLabel
      anchors.left: totalTimeLabel.left
      anchors.top: totalTime.bottom
      text: X:
      font: verdana-11px-rounded
      color: green
      margin-top: 10

    TextEdit
      id: posX
      anchors.left: posXLabel.right
      anchors.top: prev.top
      margin-top: -5
      margin-left: 95
      width: 45

    Label
      id: posYLabel
      anchors.left: posX.right
      anchors.top: posX.top
      text: Y:
      font: verdana-11px-rounded
      color: green
      margin-top: 5
      margin-left: 25

    TextEdit
      id: posY
      anchors.left: posYLabel.right
      anchors.top: prev.top
      margin-top: -5
      margin-left: 21
      width: 45

    Button
      id: addSpell
      anchors.left: spellList.right
      anchors.bottom: parent.bottom
      margin-bottom: 17
      margin-left: 35
      text: Adicionar
      color: yellow
      size: 200 30
      font: verdana-11px-rounded




  HorizontalSeparator
    anchors.left: prev.left
    anchors.top: prev.bottom  
    anchors.right: prev.right
    margin-top: 5
    margin-left: 10

  HorizontalSeparator
    id: separator
    anchors.right: parent.right
    anchors.left: parent.left
    anchors.bottom: closeButton.top
    margin-bottom: 8

  Label
    id: fdp
    anchors.right: prev.left
    anchors.bottom: parent.bottom
    margin-right: -390
    text: @Lancelloth
    width: 70
    font: terminus-14px-bold
    color: orange

  Button
    id: dicatime
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    text-align: center
    margin-top: 16
    margin-right: 85
    font: verdana-11px-rounded
    text: Dica
    color: #00FFFF
    !tooltip: tr('Clica em mim por favor :D')  

  Button
    id: closeButton
    !text: tr('Fechar')
    color: yellow
    font: verdana-11px-rounded
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    size: 45 21
    margin-top: 15
    margin-right: 5



]]))













timeSpellPanelName = "timespellbot"
local ui = setupUI(lbSilverLayout([[
Panel
  height: 100
  BotSwitch
    id: title
    anchors.top: parent.top
    anchors.left: parent.left
    text-align: center
    width: 175
    margin-top: 30
    !text: tr('Ativar')

  Button
    id: settings
    color: pink
    font: verdana-11px-rounded
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    height: 30
    text: Configuracao

]]), tmsPanel)
ui:setId(timeSpellPanelName);

local configName = modules.game_bot.contentsPanel.config:getCurrentOption().text;
TimeSpellConfig = {
    spells = {},
};

rootWidget = g_ui.getRootWidget()
if rootWidget then
  windowUI = UI.createWidget('windowUI', rootWidget)
  windowUI:hide()
  end

onKeyPress(function(keys)
if keys == 'Escape' then
  windowUI:hide()
end
end)

local spellsWidgets = {};

local timeSpellFile = "/bot/" .. configName .. "/TimeSpell/".. name() .. "_TimeSpell.json";
local MainPanel = windowUI.MainPanel;

local editActiveTime = nil;
local editTotalTime = nil;

-- Validate before exposing a file to the HUD. Invalid files remain untouched.
local timeSpellOpenError = false
local function tsFinite(n)
    return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end
local function tsValidConfig(cfg)
    if type(cfg) ~= "table" then return false end
    if cfg.enabled ~= nil and type(cfg.enabled) ~= "boolean" then return false end
    if cfg.spells == nil then return true end
    if type(cfg.spells) ~= "table" then return false end
    for key, entry in pairs(cfg.spells) do
        if type(key) ~= "string" or type(entry) ~= "table"
            or type(entry.spell) ~= "string" or entry.spell ~= key
            or entry.spell:match("%S") == nil
            or type(entry.onScreen) ~= "string"
            or type(entry.enabled) ~= "boolean"
            or not tsFinite(entry.activeTime) or entry.activeTime < 0
            or not tsFinite(entry.totalTime) or entry.totalTime < 0
            or not tsFinite(entry.x) or not tsFinite(entry.y) then
            return false
        end
    end
    return true
end

if g_resources.fileExists(timeSpellFile) then
    local status, result = pcall(function()
      return json.decode(g_resources.readFileContents(timeSpellFile))
    end)
    if not status or not tsValidConfig(result) then
        timeSpellOpenError = true
        warn("TimeSpell: configuracao invalida. Arquivo preservado; nenhuma gravacao nesta sessao.")
    else
        TimeSpellConfig = result
        TimeSpellConfig.spells = TimeSpellConfig.spells or {}
        -- Monotonic timestamps belong only to the current session.
        for _, object in pairs(TimeSpellConfig.spells) do
            object.totalCd = 0
            object.activeCd = 0
        end
    end
end

local function cloneTimeSpellConfigForSave(cfg)
    local copy = {}
    if type(cfg) ~= "table" then
        return copy
    end
    for k, v in pairs(cfg) do
        if k ~= "spells" then
            copy[k] = v
        end
    end
    copy.spells = {}
    if type(cfg.spells) == "table" then
        for spellKey, spellObj in pairs(cfg.spells) do
            if type(spellObj) == "table" then
                local spellCopy = {}
                for sk, sv in pairs(spellObj) do
                    spellCopy[sk] = sv
                end
                spellCopy.activeCd = 0
                spellCopy.totalCd = 0
                copy.spells[spellKey] = spellCopy
            end
        end
    end
    return copy
end

function timeSpellConfigSave()
    if timeSpellOpenError then
        warn("TimeSpell: arquivo original protegido; corrija ou restaure antes de recarregar.")
        return false, "arquivo nao abriu"
    end
    local configFile =  timeSpellFile;
    local payload = cloneTimeSpellConfigForSave(TimeSpellConfig);
    if not tsValidConfig(payload) then return false, "configuracao invalida" end

    local status, result = pcall(function() 
        return json.encode(payload, 2) 
    end);

    if not status then
        return onError("Erro salvando configura��o. Detalhes: " .. result);
    end
      
    if result:len() > 100 * 1024 * 1024 then
        return onError("Arquivo de configura��o acima de 100MB, n�o ser� salvo.");
    end

    if Lancelloth and not Lancelloth.unavailable and Lancelloth.store then
        local store = type(Lancelloth.store.save) == "function" and Lancelloth.store
            or (type(Lancelloth.store.new) == "function" and Lancelloth.gresourcesBackend and Lancelloth.store.new(Lancelloth.gresourcesBackend(g_resources)));
        if store then
            return store:save(timeSpellFile, result, {
                isValid = function(old)
                    local s, v = pcall(json.decode, old);
                    return s and tsValidConfig(v);
                end
            });
        end
    end

    warn("TimeSpell: persistencia protegida indisponivel; arquivo preservado.")
    return false, "persistencia protegida indisponivel";
end

ui.title:setOn(TimeSpellConfig.enabled);
ui.title.onClick = function(widget)
    TimeSpellConfig.enabled = not TimeSpellConfig.enabled;
    widget:setOn(TimeSpellConfig.enabled);

    timeSpellConfigSave();

    if (not TimeSpellConfig.enabled) then
        for i, widget in pairs(spellsWidgets) do
            if (widget ~= nil) then
                spellsWidgets[i]:destroy();
                spellsWidgets[i] = nil;
            end
        end
    end
end
ui.settings.onClick = function(widget)
    windowUI:show();
    windowUI:raise();
    windowUI:focus();
end

windowUI.closeButton.onClick = function(widget)
    windowUI:hide();
    timeSpellConfigSave();
end

windowUI.dicatime.onClick = function(widget)
modules.corelib.displayInfoBox(tr("Se liga nessa dica doido"), "#Voce pode mover o time spell segurando ctrl e arrastando com o mouse, igual mover um icone :D\n#Voce consegue editar um time dando double click no sobre ele\n@Lancelloth")
end

-- Lancelloth F1 (N06): regra desligada ou sem texto na tela nao tem widget
local destroySpellWidget = function(key)
    if spellsWidgets[key] == nil then return end
    spellsWidgets[key]:destroy();
    spellsWidgets[key] = nil;
end

-- Lancelloth F1 (A02/N03): o duplo clique so carrega a regra nos campos; ela
-- continua na lista e na tela ate "Adicionar" gravar. Duplo clique na mesma
-- linha ou fechar a janela cancela, e a regra fica como estava.
local tsEditando = nil
local function tsLimparCampos()
    MainPanel.spellName:setText('');
    MainPanel.onScreen:setText('');
    MainPanel.activeTime:setText('');
    MainPanel.totalTime:setText('');
    MainPanel.posX:setText('');
    MainPanel.posY:setText('');
end
local function tsCancelar()
    if tsEditando == nil then return end
    tsEditando = nil;
    tsLimparCampos();
end
do
    local antes = windowUI.onVisibilityChange;
    windowUI.onVisibilityChange = function(w, visible)
        if not visible then pcall(tsCancelar) end
        if antes then return antes(w, visible) end
    end
end

-- Lancelloth F1 (A11): estilo proprio da linha do TimeSpell, com o corpo da
-- linha das Curas (hp.lua, LbCurasEntry), que e o que a lista mostrava depois
-- da 1a edicao. Antes dependia de qual "SpellEntry" tinha carregado por ultimo.
g_ui.loadUIFromString(lbSilverLayout([[
LbTimeSpellEntry < Label
  background-color: alpha
  text-offset: 18 0
  focusable: true
  height: 16

  CheckBox
    id: enabled
    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    width: 15
    height: 15
    margin-top: 2
    margin-left: 3

  $focus:
    background-color: #00000055

  Button
    id: remove
    !text: tr('x')
    color: red
    anchors.right: parent.right
    margin-right: 15
    width: 15
    height: 15
]]))

local refreshSpells = function()
    if TimeSpellConfig.spells then
      for i, child in pairs(MainPanel.spellList:getChildren()) do
        child:destroy();
      end
      for _, entry in pairs(TimeSpellConfig.spells) do
        local label = UI.createWidget('LbTimeSpellEntry', MainPanel.spellList);
        label.onDoubleClick = function(widget)
            if tsEditando == entry.spell then return tsCancelar() end
            local spellTable = entry;
            tsEditando = entry.spell;
            MainPanel.spellName:setText(spellTable.spell);
            MainPanel.onScreen:setText(spellTable.onScreen);
            MainPanel.activeTime:setText(spellTable.activeTime);
            MainPanel.totalTime:setText(spellTable.totalTime);
            MainPanel.posX:setText(spellTable.x);
            MainPanel.posY:setText(spellTable.y);
        end
        label.enabled:setChecked(entry.enabled);
        label.enabled.onClick = function(widget)
          entry.enabled = not entry.enabled;
          label.enabled:setChecked(entry.enabled);
        end
        label.remove.onClick = function(widget)
          if tsEditando == entry.spell then tsCancelar() end
          TimeSpellConfig.spells[entry.spell] = nil;
                    label:destroy();
                              destroySpellWidget(entry.spell);
          reindexTable(TimeSpellConfig.spells)
        end
        label:setColoredText({'[', "white", entry.onScreen, "red", ']  ', "white", entry.spell, "#00FFFF", '   Cooldown:   ', "white", entry.totalTime / 1000, "red",'s', "white",'   Ativo:   ', "white", entry.activeTime / 1000, "yellow",'s', "white"});
        label:setFont("verdana-11px-rounded")
      end
    end
end

refreshSpells();

MainPanel.addSpell.onClick = function(widget)

    local spellName = MainPanel.spellName:getText():trim():lower();
    local onScreenName = MainPanel.onScreen:getText():trim();
    local activeTime = tonumber(MainPanel.activeTime:getText()) or 0;
    local totalTime = tonumber(MainPanel.totalTime:getText());
    local posX = tonumber(MainPanel.posX:getText()) or 0;
    local posY = tonumber(MainPanel.posY:getText()) or 39;

    if not tsFinite(totalTime) or totalTime < 0 or not tsFinite(activeTime) or activeTime < 0 then
        return warn('TimeSpell: Digite tempos finitos e nao negativos.');
    end

    if not tsFinite(posX) then
        return warn('TimeSpell: Digite uma posicao X valida.');
    end

    if not tsFinite(posY) then
        return warn('TimeSpell: Digite uma posicao Y valida.');
    end

    if (spellName:len() == 0) then
        return warn('TimeSpell: Digite uma spell valido.');
    end

    if (onScreenName:len() == 0) then
        return warn('TimeSpell: Coloque um nome em Texto.');
    end

    -- table.insert(TimeSpellConfig.spells, { 
    --   index = #TimeSpellConfig.spells+1, 
    --   spell = spellName, 
    --   onScreen = onScreenName, 
    --   activeTime = activeTime,
    --   activeCd = 0,
    --   totalTime = totalTime,
    --   totalCd = 0,
    --   x = posX,
    --   y = posY,
    --   enabled = true,
    -- });

    -- A02/N03: gravando uma edicao, a regra antiga sai so agora (e o texto
    -- dela na tela, que o macro recria); o enabled dela e mantido
    if TimeSpellConfig.spells[spellName] and tsEditando ~= spellName then
        return warn("TimeSpell: magia ja cadastrada; edite a regra existente.")
    end
    local enabledAntes = true;
    local antiga = tsEditando and TimeSpellConfig.spells[tsEditando];
    tsEditando = nil;
    if antiga then
        enabledAntes = antiga.enabled;
        TimeSpellConfig.spells[antiga.spell] = nil;
        if (spellsWidgets[antiga.spell] ~= nil) then
            spellsWidgets[antiga.spell]:destroy();
            spellsWidgets[antiga.spell] = nil;
        end
    end

    TimeSpellConfig.spells[spellName] = {
      index = #TimeSpellConfig.spells+1, 
      spell = spellName, 
      onScreen = onScreenName, 
      activeTime = activeTime,
      activeCd = 0,
      totalTime = totalTime,
      totalCd = 0,
      x = posX,
      y = posY,
      enabled = enabledAntes,
    };

    MainPanel.spellName:setText('');
    MainPanel.onScreen:setText('');
    MainPanel.activeTime:setText('');
    MainPanel.totalTime:setText('');
    MainPanel.posX:setText('');
    MainPanel.posY:setText('');
    refreshSpells();
end

local spellWidget = [[
UIWidget
  background-color: #1C1C1C
  opacity: 0.8
  padding: 0 13
  focusable: true
  phantom: false
  draggable: true
]],modules.game_interface.getMapPanel();

local function formatRemainingTime(time)
    local remainingTime = (time - now) / 1000;
    local timeText = '';
    timeText = string.format("%.0f", (time - now) / 1000).. "s";
    return timeText;
end


local function attachSpellWidgetCallbacks(key)
    spellsWidgets[key].onDragEnter = function(widget, mousePos)
        if not modules.corelib.g_keyboard.isCtrlPressed() then
          return false
        end
        widget:breakAnchors()
        widget.movingReference = { x = mousePos.x - widget:getX(), y = mousePos.y - widget:getY() }
        return true
    end
  
    spellsWidgets[key].onDragMove = function(widget, mousePos, moved)
        local parentRect = widget:getParent():getRect()
        local x = math.min(math.max(parentRect.x, mousePos.x - widget.movingReference.x), parentRect.x + parentRect.width - widget:getWidth())
        local y = math.min(math.max(parentRect.y - widget:getParent():getMarginTop(), mousePos.y - widget.movingReference.y), parentRect.y + parentRect.height - widget:getHeight())        
        widget:move(x, y)
        return true
    end
  
    spellsWidgets[key].onDragLeave = function(widget, pos)
      TimeSpellConfig.spells[key].x = widget:getX();
      TimeSpellConfig.spells[key].y = widget:getY();
      timeSpellConfigSave();
      return true
    end
end

-- TimeSpell uses observed chat echoes and manually configured durations.
-- Update widgets only when their rendered values change.
local tsRendered, tsScope, tsClock = {}, nil, nil
local function tsDestroy(key)
    local widget = spellsWidgets[key]
    if widget then widget:destroy(); spellsWidgets[key] = nil end
    tsRendered[key] = nil
end
local function tsReset()
    for key in pairs(spellsWidgets) do tsDestroy(key) end
    tsRendered = {}
    for _, object in pairs(TimeSpellConfig.spells or {}) do
        if type(object) == "table" then object.activeCd, object.totalCd = 0, 0 end
    end
end
local function tsSync()
    local scope
    if player and (not g_game.isOnline or g_game.isOnline()) then
        local name = player:getName()
        local world = ""
        if type(g_game.getWorldName) == "function" then
            local ok, value = pcall(g_game.getWorldName)
            if ok and type(value) == "string" then world = value end
        end
        if type(name) == "string" and name ~= "" then scope = #world .. ":" .. world .. name end
    end
    local validClock = type(now) == "number" and now == now and math.abs(now) < math.huge
    if not validClock then scope = nil end
    if scope ~= tsScope or (validClock and tsClock and now < tsClock) then tsReset() end
    tsScope, tsClock = scope, validClock and now or nil
    return scope ~= nil
end
local TimeSpellMacro = macro(100, function()
    if not tsSync() then return end
    if not ui.title:isOn() then
        for key in pairs(spellsWidgets) do tsDestroy(key) end
        return
    end
    local visible = {}
    for _, object in pairs(TimeSpellConfig.spells or {}) do
        if type(object) == "table" and object.enabled and type(object.spell) == "string"
            and type(object.onScreen) == "string" then
            local key = object.spell
            visible[key] = true
            local widget = spellsWidgets[key]
            if not widget then
                widget = setupUI(spellWidget, modules.game_interface.getMapPanel())
                spellsWidgets[key] = widget
                widget:setPosition({x = object.x, y = object.y})
                attachSpellWidgetCallbacks(key)
            end
            local total, active = tonumber(object.totalCd) or 0, tonumber(object.activeCd) or 0
            local text, color = object.onScreen .. " ~", "green"
            if total > now then
                if active > now then
                    text, color = object.onScreen .. ": ~" .. formatRemainingTime(active), "yellow"
                else
                    text, color = object.onScreen .. ": ~" .. formatRemainingTime(total), "red"
                end
            end
            local previous = tsRendered[key]
            if not previous or previous.widget ~= widget then
                widget:setText(text); widget:setColor(color)
                tsRendered[key] = {widget=widget, text=text, color=color}
            else
                if previous.text ~= text then widget:setText(text); previous.text = text end
                if previous.color ~= color then widget:setColor(color); previous.color = color end
            end
        end
    end
    for key in pairs(spellsWidgets) do if not visible[key] then tsDestroy(key) end end
    for key in pairs(tsRendered) do if not visible[key] then tsRendered[key] = nil end end
end)

onTalk(function(name, level, mode, text, channelId, pos)
    if not tsSync() or name ~= player:getName() or type(text) ~= "string" then return end
    local object = (TimeSpellConfig.spells or {})[text:lower()]
    if type(object) ~= "table" then return end
    local active, total = tonumber(object.activeTime), tonumber(object.totalTime)
    if not active or not total or active ~= active or total ~= total
        or active < 0 or total < 0 or total == math.huge or active == math.huge then return end
    object.activeCd = active > 0 and now + active or 0
    object.totalCd = now + total
end)




end
end


  TimeSpellWindow.closeButton.onClick = function(widget)
    TimeSpellWindow:hide()
  end


  
ui.editTime.onClick = function(widget)
    TimeSpellWindow:show()
    TimeSpellWindow:raise()
    TimeSpellWindow:focus()
  end
 UI.Separator()

lblInfo= UI.Label("-- [[Enemy PVP]] --")
lblInfo:setColor("green")

UI.Separator()

macro(100, "Enemy All", function()
 for _,pla in ipairs(getSpectators(posz())) do
 attacked = g_game.getAttackingCreature()
  if (not attacked or (attacked and (not attacked:isPlayer() or (pla:getHealthPercent() < attacked:getHealthPercent())))) and pla:isPlayer() and pla:getEmblem() ~= 1 then 
   g_game.attack(pla)
  end
 end
end)

UI.Separator()



lblInfo= UI.Label("-- [[PK Attack]] --")
lblInfo:setColor("green")

UI.Separator()

macro(200, "YELLOW %", function() -- ATACAR YELLOW COM MENOS HP

attcked = g_game.getAttackingCreature()

local analiseHP4 = 80

local analiseCID4 = nil

for _, pla in ipairs(getSpectators(posz())) do
if not attcked or attcked:isMonster() or attcked:isPlayer() and pla:getHealthPercent() <= attcked:getHealthPercent()*0.6 then
if pla:isPlayer() and pla:getEmblem() ~= 1 and pla:getShield() <= 2 and pla:getSkull() == 1 then

if pla:getHealthPercent() <= analiseHP4 then
analiseHP4 = pla:getHealthPercent()
analiseCID4 = getCreatureById(pla:getId())
end

end
end
end

if analiseCID4 ~= nil then
g_game.attack(analiseCID4)
return
end

end)
macro(200, "PK (HP%)", function() -- ATACAR O PK COM MENOS HP

for _,pla in ipairs(getSpectators(posz())) do

attacked = g_game.getAttackingCreature()

if not attacked or attacked:isMonster() or attacked:isPlayer() and pla:getHealthPercent() < attacked:getHealthPercent()*0.6 then
if pla:isPlayer() and pla:getHealthPercent() < 85 and pla:getEmblem() ~= 1 and pla:getSkull() == 3 then 
g_game.attack(pla)
end
end

end

delay(100)

end)

local enemy
local targetTime
onMissle(function(missle)
    if not table.equals(pos(), missle:getDestination()) then return end
    local src = missle:getSource()
    local shooterTile = g_map.getTile(src)
    if shooterTile then
        local creatures = shooterTile:getCreatures()
        for _, creature in ipairs(creatures) do
            if creature:isPlayer() and player ~= creature and creature:getEmblem() ~= 1 and creature:getShield() < 3 and creature:getSkull() > 0 then
                enemy = creature
                targetTime = now
                break
            end
        end
    end
end)

macro(100, "PK Attack", function()
    if not enemy then return end
    if enemy:getPosition() and enemy:getPosition().z == posz() then
        return g_game.attack(enemy)
    end
    if now - targetTime > 1000 or isInProtectionZone() then
        enemy = nil
    end
end)


UI.Separator()


lblInfo= UI.Label("-- [[Attack Target]] --")
lblInfo:setColor("yellow")

UI.Separator()

Target = {
 KeyCancel = 'Escape',
 cancel = function()
  Target.On = false
  Target.Check = false
  g_game.cancelAttack()
 end
 }


macro(1, 'Attack-target', function()
 if Target.On then
  Target.Check = getCreatureById(Target.On)
 end
 if modules.corelib.g_keyboard.isKeyPressed(Target.KeyCancel:lower()) then
  Target.cancel()
  return
 elseif g_game.isAttacking() then
  Target.On = g_game.getAttackingCreature():getId()
 elseif Target.Check and Target.Check:getPosition().z == posz() then
  g_game.attack(Target.Check)
 end
end)

macro(250, "Atacar Seguindo", "F5", function()
   if g_game.isOnline() and g_game.isAttacking() then
         g_game.setChaseMode(1)
           end
           end)


macro(1, 'Virar Target', function()
if not g_game.isAttacking() then return end
local tt = g_game.getAttackingCreature()
local tx = tt:getPosition().x
local ty = tt:getPosition().y
local dir = player:getDirection()
local tdx = math.abs(tx-pos().x)
local tdy = math.abs(ty-pos().y)
if (tdy >= 2 and tdx >= 2) or tdx > 7 or tdy > 7 then return end
if tdy >= tdx then
if ty > pos().y then
if dir ~= 2 then
turn(2)
end
else
if dir ~= 0 then
turn(0)
end
end
else
if tx > pos().x then
if dir ~= 1 then
turn(1)
end
else
if dir ~= 3 then
turn(3)
end
end
end
end)

UI.Separator()



lblInfo= UI.Label("-- [[Defense]] --")
lblInfo:setColor("yellow")



UI.Separator()

local lastCast = {}
local function lbDefenseCast(spell, source)
  if Lancelloth and Lancelloth.Spells then
    return Lancelloth.Spells.tryCast(spell, source)
  end
  say(spell)
  return true
end
macro(100, "Ant Lizy", function()
  local t = os.time()
  if not lastCast.BuffUm or lastCast.BuffUm <= t then
    if lbDefenseCast('concentrate chakra feet', "anti_paralyze") then lastCast.BuffUm = t + 15 end
  elseif not lastCast.BuffDois or lastCast.BuffDois <= t then
    if lbDefenseCast('concentrate chakra feet', "anti_paralyze") then lastCast.BuffDois = t + 15 end
  end
end)

local lbMysticPolicy
local mysticLoaded,mysticError=pcall(function()
  dofile("/vBot/mystic_policy.lua")
  lbMysticPolicy=assert(Lancelloth.mysticPolicy)
end)
if not mysticLoaded then warn("Mystic policy fallback: "..tostring(mysticError)) end
local lbMysticMacro=macro(10, "Manashield full", function()
  local R=Lancelloth and Lancelloth.Recovery
  if R and R.ownsMystic and R.ownsMystic() then return end
  if not player or (g_game.isOnline and not g_game.isOnline()) then return end
  local hpLimit, mpStart = tonumber(storage.vidaa), tonumber(storage.manaas)
  local mpLimit, hpStop = tonumber(storage.manaa), tonumber(storage.vidas)
  local hpValue, mpValue, shield = hppercent(), manapercent(), hasManaShield()
  -- Preserve existing conditions but allow only one attempted cast per tick.
  if hpLimit and mpStart and hpValue <= hpLimit and mpValue >= mpStart and not shield then
    lbDefenseCast('Mystic defense', "manashield")
    return
  end
  if mpLimit and mpValue <= mpLimit and shield then
    if lbDefenseCast('Mystic defense', "manashield") then return end
  end
  if hpStop and hpValue >= hpStop and shield then
    lbDefenseCast('Mystic kai', "manashield")
  end
end)

-- Publish a read-only policy provider; the existing macro switch remains authoritative.
if lbMysticPolicy and lbMysticMacro and type(lbMysticMacro.isOn)=="function" then
  Lancelloth.MysticDefense={select=function(allowed)
    if not lbMysticMacro.isOn() then return nil end
    return lbMysticPolicy.select(lbMysticPolicy.candidates(storage,{
      hp=hppercent(),mp=manapercent(),shield=hasManaShield()
    }),allowed)
  end}
end

storage.vidaa = storage.vidaa or "70"
storage.manaa = storage.manaa or "30"
storage.vidas = storage.vidas or "85"
storage.manaas = storage.manaas or "70"

lblInfo = UI.Label("-- Mystic HP Menor que: --")
lblInfo:setColor("orange")
UI.TextEdit(storage.vidaa, function(widget, text)
  storage.vidaa = text
end)

lblInfo = UI.Label("-- Tirar Mana Menor que: --")
lblInfo:setColor("orange")
UI.TextEdit(storage.manaa, function(widget, text)
  storage.manaa = text
end)

lblInfo = UI.Label("-- Tirar Vida Maior que: --")
lblInfo:setColor("orange")
UI.TextEdit(storage.vidas, function(widget, text)
  storage.vidas = text
end)

lblInfo = UI.Label("-- Mana Reativar: --")
lblInfo:setColor("orange")
UI.TextEdit(storage.manaas, function(widget, text)
  storage.manaas = text
end)

