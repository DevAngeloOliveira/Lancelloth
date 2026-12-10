-- Silver Keep: decorate only this file's OTUI literals, preserving native behavior.
if not (Lancelloth and Lancelloth.silverTheme) then pcall(dofile, "/vBot/silver_theme.lua") end
local lbSilverLayout = Lancelloth and Lancelloth.silverTheme and Lancelloth.silverTheme.layout or function(source) return source end

setDefaultTab("HP")

-- Fit all native bot tabs in the narrow sidebar without renaming them.
-- Run after the loader has registered Main/Cave/Target/Tools/HP.
schedule(100, function()
  local contents = modules.game_bot and modules.game_bot.contentsPanel
  local bar = contents and contents.botTabs
  if not bar or type(bar.getTabs) ~= "function" then return end
  for _, tab in ipairs(bar:getTabs()) do
    if type(tab.mergeStyle) == "function" and type(tab.getTextSize) == "function" then
      local ok, err = pcall(function()
        tab:mergeStyle({
          ["padding-left"] = 2,
          ["padding-right"] = 2,
          ["text-horizontal-auto-resize"] = false
        })
        tab:setWidth(tab:getTextSize().width + tab:getPaddingLeft() + tab:getPaddingRight())
      end)
      if not ok then warn("Lancelloth: compact tabs: " .. tostring(err)) end
    end
  end
end)

---------------------------------------------------------------------------------- PAINEL ----------------------------------------------------------------------------------



g_ui.loadUIFromString(lbSilverLayout([[

hpPanel < Panel
  margin: 5
  margin-bottom: 17
  layout:
    type: verticalBox
  image-source: /imagens/painel

PainelWindow < MainWindow
  !text: tr('- LANCELLOTH -')
  font: verdana-11px-rounded
  color: pink
  size: 340 412
  @onEscape: self:hide()

  TabBar
    id: paTabBar
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    margin-top: 0


  Panel
    id: paImagem
    anchors.top: paTabBar.bottom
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

local PainelPanelName = "listt"
  local ui = setupUI(lbSilverLayout([[
Panel

  height: 30

  Button
    id: editPainel
    color: green
    font: verdana-11px-rounded
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    height: 30
    text: - PAINEL -

  ]]), parent)
  ui:setId(PainelPanelName) -- Lancelloth F1 (N01): era PaineltroPanelName (global nulo)

  if not storage[PainelPanelName] then
    storage[PainelPanelName] = { 

    }
  end

rootWidget = g_ui.getRootWidget()
if rootWidget then
    PainelsWindow = UI.createWidget('PainelWindow', rootWidget)
    PainelsWindow:hide()
    TabBar = PainelsWindow.paTabBar
    TabBar:setContentWidget(PainelsWindow.paImagem)
   for v = 1, 1 do


modules.game_interface.addMenuHook("category", "Painel",
  function()
          PainelsWindow:show()
  end,
  function(menuPosition, lookThing, useThing, creatureThing)
    if creatureThing and creatureThing == player then
      return true
    end
    return false
  end
)



hpPanel = g_ui.createWidget("hpPanel") -- Creates Panel
hpPanel:setId("panelButtons") -- sets ID

hpPanel2 = g_ui.createWidget("hpPanel") -- Creates Panel
hpPanel2:setId("2") -- sets ID

hpPanel3 = g_ui.createWidget("hpPanel") -- Creates Panel
hpPanel:setId("panelButtons") -- sets ID

hpPanel4 = g_ui.createWidget("hpPanel") -- Creates Panel
hpPanel:setId("panelButtons") -- sets ID

hpPanel5 = g_ui.createWidget("hpPanel") -- Creates Panel
hpPanel:setId("panelButtons") -- sets ID

hpPanel6 = g_ui.createWidget("hpPanel") -- Creates Panel
hpPanel:setId("panelButtons") -- sets ID

hpPanel7 = g_ui.createWidget("hpPanel") -- Creates Panel
hpPanel:setId("panelButtons") -- sets ID

TabBar:addTab("Curas", hpPanel)
        color= UI.Label(hpPanel)
        color:setFont("verdana-11px-rounded")
color:setColor("orange")
        UI.Separator(hpPanel)
color= UI.Label("Regeneracao:",hpPanel)
color:setColor("green")
color:setFont("verdana-11px-rounded")
UI.Separator(hpPanel)






g_ui.loadUIFromString(lbSilverLayout([[
LbCurasSourceBoxPopupMenu < ComboBoxPopupMenu
LbCurasSourceBoxPopupMenuButton < ComboBoxPopupMenuButton
LbCurasSourceBox < ComboBox
  @onSetup: |
    self:addOption("Vida")
    self:addOption("Mana")
    self:addOption("Vida %")
    self:addOption("Mana %")



LbCurasConditionBoxPopupMenu < ComboBoxPopupMenu
LbCurasConditionBoxPopupMenuButton < ComboBoxPopupMenuButton
LbCurasConditionBox < ComboBox
  @onSetup: |
    self:addOption("Menor")
    self:addOption("Acima")


LbCurasEntry < Label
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

LbCurasItemEntry < Label
  background-color: alpha
  text-offset: 2 0
  focusable: true
  height: 16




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

LbRegenSpellHealing < Panel
  image-source: /images/ui/panel_flat
  image-border: 6
  padding: 3
  size: 490 130

  Label
    id: whenSpell
    anchors.left: spellList.right
    anchors.top: parent.top
    text: Quando
    color: green
    margin-top: 10
    margin-left: 7

  LbCurasSourceBox
    id: spellSource
    anchors.top: parent.top
    anchors.left: whenSpell.right
    margin-top: 5
    margin-left: 35
    width: 128

  Label
    id: isSpell
    anchors.left: spellList.right
    anchors.top: whenSpell.bottom
    text: Estiver
    color: green
    margin-top: 9
    margin-left: 7 

  LbCurasConditionBox
    id: spellCondition
    anchors.left: spellSource.left
    anchors.top: spellSource.bottom   
    marin-top: 15
    width: 80

  TextEdit
    id: spellValue
    anchors.left: spellCondition.right
    anchors.top: spellCondition.top
    anchors.bottom: spellCondition.bottom
    width: 49

  Label
    id: castSpell
    anchors.left: isSpell.left
    anchors.top: isSpell.bottom
    text: Magia:
    color: green  
    margin-top: 9

  TextEdit
    id: spellFormula
    anchors.left: spellCondition.left
    anchors.top: spellCondition.bottom
    anchors.right: spellValue.right



  TextList
    id: spellList
    anchors.left: parent.left
    anchors.bottom: parent.bottom
    padding: 1
    size: 270 116    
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

  Button
    id: addSpell
    anchors.right: spellFormula.right
    anchors.bottom: parent.bottom
    margin-bottom: 25
    margin-right: 0
    text: Adicionar
    color: yellow
    size: 210 23
    font: verdana-11px-rounded

  Button
    id: MoveUp
    anchors.right: prev.left
    anchors.bottom: parent.bottom
    margin-bottom: 2
    margin-right: -170
    text: Mover cima
    color: yellow
    size: 70 17
    font: verdana-11px-rounded

  Button
    id: MoveDown
    anchors.right: prev.left
    anchors.bottom: parent.bottom
    margin-bottom: 2
    margin-right: 5
    text: Mover baixo
    color: yellow
    size: 79 17
    font: verdana-11px-rounded

LbRegenItemHealing < Panel
  image-source: /images/ui/panel_flat
  image-border: 6
  padding: 3
  size: 490 130

  Label
    id: whenItem
    anchors.left: itemList.right
    anchors.top: parent.top
    text: Quando
    color: green
    margin-top: 10
    margin-left: 7

  LbCurasSourceBox
    id: itemSource
    anchors.top: parent.top
    anchors.left: whenItem.right
    margin-top: 5
    margin-left: 35
    width: 128

  Label
    id: isItem
    anchors.left: itemList.right
    anchors.top: whenItem.bottom
    text: Estiver
    color: green
    margin-top: 9
    margin-left: 7 

  LbCurasConditionBox
    id: itemCondition
    anchors.left: itemSource.left
    anchors.top: itemSource.bottom   
    marin-top: 15
    width: 80

  TextEdit
    id: itemValue
    anchors.left: itemCondition.right
    anchors.top: itemCondition.top
    anchors.bottom: itemCondition.bottom
    width: 49

  Label
    id: useItem
    anchors.left: isItem.left
    anchors.top: isItem.bottom
    text: Use
    color: green  
    margin-top: 15

  BotItem
    id: itemId
    anchors.left: itemCondition.left
    anchors.top: itemCondition.bottom

  TextList
    id: itemList
    anchors.left: parent.left
    anchors.bottom: parent.bottom
    padding: 1
    size: 270 116  
    margin-top: 3
    margin-bottom: 3
    margin-left: 3
    vertical-scrollbar: itemListScrollBar

  VerticalScrollBar
    id: itemListScrollBar
    anchors.top: itemList.top
    anchors.bottom: itemList.bottom
    anchors.right: itemList.right
    step: 14
    pixels-scroll: true

  Button
    id: addItem
    anchors.right: itemValue.right
    anchors.bottom: parent.bottom
    margin-bottom: 23
    margin-right: 0
    text: Adicionar
    color: yellow
    size: 210 18
    font: verdana-11px-rounded

  Button
    id: MoveUp
    anchors.right: prev.left
    anchors.bottom: parent.bottom
    margin-bottom: 2
    margin-right: -170
    text: Mover cima
    color: yellow
    size: 75 17
    font: verdana-11px-rounded

  Button
    id: MoveDown
    anchors.right: prev.left
    anchors.bottom: parent.bottom
    margin-bottom: 2
    margin-right: 5
    text: Mover baixo
    color: yellow
    size: 75 17
    font: verdana-11px-rounded

LbRegenWindow < MainWindow
  !text: tr('Regeneracao')
  color: pink
  size: 520 350
  @onEscape: self:hide()
  font: verdana-11px-rounded

  LbRegenSpellHealing
    id: spells
    anchors.top: parent.top
    anchors.left: parent.left

  LbRegenItemHealing
    id: items
    anchors.top: prev.bottom
    anchors.left: parent.left
    margin-top: 10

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
    margin-right: -310
    text: @Lancelloth
    width: 70
    font: terminus-14px-bold
    color: orange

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



-- Lancelloth F1' (D-T1 b, T-L06): Curas do hp.lua (storage.healbot e
-- storage.healbot2). O original troca em silencio por lista vazia um valor
-- sem spellTable/itemTable; aqui ele fica como esta, a lista fica pausada e a
-- janela mostra o erro, com "Restaurar" se houver copia valida.
-- Copia de seguranca conferida (curas_config.lua) ao abrir, ao fechar a
-- janela e ao ligar/desligar. Nada aqui grava o storage (quem grava e o
-- framework) nem liga coisa alguma. Sem os modulos, tudo segue como no
-- original e o rodape diz "Indisponivel".
local lbCurasMod, lbCurasErr
do
  local ok, err = pcall(function()
    if not (Lancelloth and Lancelloth.store) then dofile("/vBot/lancelloth_store.lua") end
    if not (Lancelloth and Lancelloth.gresourcesBackend) then dofile("/vBot/store_gresources.lua") end
    dofile("/vBot/curas_config.lua")
    assert(Lancelloth and Lancelloth.store and Lancelloth.gresourcesBackend and Lancelloth.curasConfig,
      "modulos Lancelloth incompletos")
    lbCurasMod = Lancelloth.curasConfig
  end)
  if not ok then lbCurasMod, lbCurasErr = nil, tostring(err) end
end

local recoveryEngine
do
  local ok, mod = pcall(dofile, "/vBot/recovery_engine.lua")
  if ok and type(mod) == "table" then
    recoveryEngine = mod
  else
    local okReq, reqMod = pcall(require, "vBot.recovery_engine")
    if okReq and type(reqMod) == "table" then
      recoveryEngine = reqMod
    end
  end
  if not recoveryEngine and Lancelloth and Lancelloth.recoveryEngine then
    recoveryEngine = Lancelloth.recoveryEngine
  end
  assert(recoveryEngine, "recovery_engine.lua nao carregado")
end

local function getRecoveryState()
  return {
    hpPercent = hppercent(),
    hp = hp(),
    mpPercent = manapercent(),
    mp = mana(),
    hasManaShield = hasManaShield and hasManaShield() or false,
    isUsing = (vBot and vBot.isUsing) and true or false,
  }
end

local lbRecoveryAttempts = recoveryEngine.newAttemptTracker()
local recoverySpellRuntime = {
  isSpellOnCooldown = function(entry)
    if lbRecoveryAttempts:isCoolingDown(entry, now) then return true end
    local cd = modules and modules.game_cooldown
    return cd and cd.isGroupCooldownIconActive and cd.isGroupCooldownIconActive(2) or false
  end,
  canCast = function(spell, entry)
    if Lancelloth and Lancelloth.Spells and not Lancelloth.Spells.canAttempt(spell) then
      return false
    end
    if canCast then
      return canCast(spell)
    end
    return true
  end,
}

local recoveryItemRuntime = {
  isItemOnCooldown = function(entry)
    return lbRecoveryAttempts:isCoolingDown(entry, now)
  end,
  hasItem = function(itemId)
    return findItem(itemId) ~= nil
  end,
}

local lbRecoveryPanels = {}
local lbRecoveryControllers = {}

-- estado de uma lista; nil sem os modulos (a lista segue como no original)
local function lbCurasPanel(name)
  if not lbCurasMod then return nil end
  local ok, p = pcall(function()
    local cfg = modules.game_bot.contentsPanel.config:getCurrentOption().text
    local env = { Lancelloth = Lancelloth, g_resources = g_resources, json = json, storage = storage, os = os }
    return lbCurasMod.panel(name, lbCurasMod.paths(cfg, g_settings.getNumber('profile'), name),
      lbCurasMod.deps(env, name))
  end)
  if ok then return p end
  lbCurasErr = tostring(p)
end

-- chama o modulo sem nunca derrubar o script original (1 resultado)
local function lbCurasCall(p, metodo, ...)
  if not p then return nil end
  local ok, r = pcall(p[metodo], p, ...)
  if ok then return r end
  p.last = { ok = false, err = "erro interno (" .. tostring(r) .. ")" }
end

local function lbCurasRefuse(p)
  local t = lbCurasCall(p, "refusedText")
  if t then warn(t) end
end

-- lista pausada: os botoes mostram Desligado e "<nome> - Erro" (estado em
-- texto, IRIS K4) sem tocar no storage, e a dica diz a causa; aviso no
-- console ja ao carregar. O bloqueio so sai ao recarregar, e o texto volta.
local function lbCurasBlockSwitches(p, ...)
  local f = lbCurasCall(p, "footer")
  for _, w in ipairs({ ... }) do
    w:setOn(false)
    pcall(function()
      local t = tostring(w:getText())
      if t:sub(-7) ~= " - Erro" then w:setText(t .. " - Erro") end
    end)
    if f then w:setTooltip(f.text .. ". " .. tostring(f.tip)) end
  end
  local aviso = lbCurasCall(p, "openWarning")
  if aviso then warn(aviso) end
end

-- rodape (DESIGN 5) a esquerda do "@Lancelloth"; "Restaurar" (68 px, IRIS K1:
-- cabe na Fuga) com dois cliques (o segundo em ate 5 s). Esconder a janela
-- desarma e grava a copia.
-- Devolve a funcao que redesenha. Erro aqui nunca derruba as Curas.
local LB_CURAS_SECONDS = 5
local LB_CURAS_FOOT = "%s\n  id: lbCurasStatus\n  anchors.left: parent.left\n  anchors.right: %s\n"
  .. "  anchors.verticalCenter: closeButton.verticalCenter\n  margin-left: 3\n  margin-right: 3\n"
local LB_CURAS_ACT = "LbFooterAction\n  id: lbCurasRestore\n  anchors.right: fdp.left\n  width: 68\n"
  .. "  anchors.verticalCenter: closeButton.verticalCenter\n  margin-right: 3\n"
local function lbCurasFooter(win, p)
  local footer, action, armado, geracao = nil, nil, false, 0
  local refresh
  local function desarmar()
    armado = false
    if action then
      action:setText(lbCurasMod.text.ACTION)
      action:setTooltip(lbCurasMod.text.actionTip(p.copyPath))
    end
  end
  local function clicar()
    if not armado then
      armado, geracao = true, geracao + 1
      local minha = geracao
      action:setText(lbCurasMod.text.CONFIRM)
      action:setTooltip(lbCurasMod.text.confirmTip(LB_CURAS_SECONDS))
      schedule(LB_CURAS_SECONDS * 1000, function() if armado and geracao == minha then pcall(desarmar) end end)
      return
    end
    armado = false
    lbCurasCall(p, "restore", true)
    pcall(refresh)
  end
  refresh = function()
    local f
    if p then
      f = lbCurasCall(p, "footer")
    else
      f = { style = "LbStatusUnavailable", text = "Indisponivel: sem copia",
        tip = "Modulos Lancelloth ausentes (" .. tostring(lbCurasErr)
          .. "). As Curas funcionam como no original, sem copia de seguranca." }
    end
    local querAcao = f ~= nil and f.action == "restore"
    if querAcao and not action then
      action = g_ui.loadUIFromString(LB_CURAS_ACT, win)
      action.onClick = function() local ok = pcall(clicar) end
      desarmar()
    elseif not querAcao and action then
      action:destroy(); action = nil; armado = false
    end
    if footer then footer:destroy(); footer = nil end
    if not f then return end
    footer = g_ui.loadUIFromString(LB_CURAS_FOOT:format(f.style, action and "lbCurasRestore.left" or "fdp.left"), win)
    footer:setText(f.text)
    footer:setTooltip(f.tip or "")
  end
  win.onVisibilityChange = function(widget, visible)
    if not visible then
      pcall(desarmar)
      lbCurasCall(p, "changed")
    end
    pcall(refresh)
  end
  pcall(refresh)
  return function() pcall(refresh) end
end

-- Lancelloth F1 (A02): o duplo clique carrega a regra nos campos sem tirar a
-- linha da lista; o botao vira "Alterar" e grava na mesma regra (mesma
-- posicao, mesmo enabled). Cancela com duplo clique na mesma linha, ao
-- remover a regra ou ao fechar a janela (Fechar ou Esc): a regra fica como
-- estava. Tipo que a tela nao mostra e recusado sem mudar nada (IRIS 5.3).
local LB_ORIGEM_OPCAO = { HP = "Vida", MP = "Mana", ["HP%"] = "Vida %", ["MP%"] = "Mana %" }
local LB_SINAL_OPCAO = { ["<"] = "Menor", [">"] = "Acima" }
-- Lancelloth F1 (A01): opcao da tela -> origin/sign gravados. Sem "else":
-- texto fora da tabela e recusado (antes virava HP% ou "=" em silencio)
local LB_OPCAO_ORIGEM = { Vida = "HP", Mana = "MP", ["Vida %"] = "HP%", ["Mana %"] = "MP%" }
local LB_OPCAO_SINAL = { Menor = "<", Acima = ">" }
local LB_DICA_ORIGEM = "Vida e Mana: em pontos (0 ou mais). Vida % e Mana %: de 0 a 100."
local LB_DICA_SINAL = "Menor: vale com o valor ou menos (<=). Acima: com o valor ou mais (>=)."
-- devolve origin, sign, valor; ou nil depois do aviso (campos ficam como estao)
local function lbCurasRegra(fonte, condicao, valorTexto)
  local origin, sign = LB_OPCAO_ORIGEM[fonte], LB_OPCAO_SINAL[condicao]
  if not origin or not sign then
    warn("Heal: opcao que a tela nao conhece (" .. tostring(origin and condicao or fonte) .. "); nada foi adicionado.")
    return
  end
  local v = tonumber(valorTexto)
  if not recoveryEngine.isFiniteNumber(v) then
    return warn("Heal: valor invalido. Use um numero finito.")
  end
  if origin == "HP%" or origin == "MP%" then
    if v < 0 or v > 100 then
      return warn("Heal: valor invalido. Em Vida % e Mana % use um numero de 0 a 100.")
    end
  elseif v < 0 then
    return warn("Heal: valor invalido. Em Vida e Mana use um numero igual ou maior que 0.")
  end
  return origin, sign, v
end
local function lbCurasDicas(sec, fonte, condicao)
  sec[fonte]:setTooltip(LB_DICA_ORIGEM)
  sec[condicao]:setTooltip(LB_DICA_SINAL)
end
local function lbCurasEdicao(sec, win)
  local ed = { entry = nil, addText = sec.addSpell:getText() }
  function ed.cancel(limpar)
    if not ed.entry then return end
    ed.entry = nil
    sec.addSpell:setText(ed.addText)
    if limpar then sec.spellFormula:setText(''); sec.spellValue:setText('') end
  end
  function ed.toggle(entry)
    if ed.entry == entry then return ed.cancel(true) end
    local op, cond = LB_ORIGEM_OPCAO[entry.origin], LB_SINAL_OPCAO[entry.sign]
    if not op or not cond then
      warn("Heal: esta regra tem um tipo que a tela nao conhece (" .. tostring(op and entry.sign or entry.origin)
        .. "); nada foi mudado.")
      return
    end
    ed.entry = entry
    sec.spellFormula:setText(entry.spell)
    sec.spellValue:setText(entry.value)
    sec.spellSource:setOption(op)
    sec.spellCondition:setOption(cond)
    sec.addSpell:setText("Alterar")
  end
  -- grava na regra em edicao; false se ela saiu da lista (cancela)
  function ed.apply(lista, spell, sign, origin, value)
    local e = ed.entry
    for _, x in ipairs(lista) do
      if x == e then
        e.spell, e.sign, e.origin, e.value = spell, sign, origin, value
        ed.cancel(true)
        return true
      end
    end
    ed.cancel(true)
    return false
  end
  local antes = win.onVisibilityChange
  win.onVisibilityChange = function(w, visible)
    if not visible then pcall(ed.cancel, true) end
    if antes then return antes(w, visible) end
  end
  return ed
end

function curars(parent)
  if not parent then
    parent = panel
  end
storage.lootStatus = ""
local healPanelName = "healbot"
local ui = setupUI(lbSilverLayout([[
Panel
  height: 45
  margin-top: 2

  BotSwitch
    id: title
    anchors.top: parent.top
    anchors.left: parent.left
    text-align: center
    width: 170
    !text: tr('Cura')

  Button
    id: combos
    anchors.top: prev.top
    anchors.left: prev.right
    anchors.right: parent.right
    margin-left: 3
    height: 40
    Font: verdana-11px-rounded
    color: #00FFFF
    text: Edite

  BotSwitch
    id: title2
    anchors.top: parent.top
    anchors.left: parent.left
    text-align: center
    margin-top: 25
    width: 170
    !text: tr('Potion')

]]), parent)
ui:setId(healPanelName)

-- Lancelloth F1': valor fora do formato nao e trocado por lista vazia
local lbCuras = lbCurasPanel(healPanelName)
local function lbBlocked() return lbCurasCall(lbCuras, "blocked") == true end
local lbRefreshFooter = function() end
if not lbCuras or lbCurasCall(lbCuras, "allowDefaults") ~= false then
if not storage[healPanelName] or not storage[healPanelName].spellTable or not storage[healPanelName].itemTable then
  storage[healPanelName] = {
    enabled = false,
    spellTable = {},
    itemTable = {}
  }
end
end
lbCurasCall(lbCuras, "open")

if lbBlocked() then lbCurasBlockSwitches(lbCuras, ui.title, ui.title2) else
ui.title:setOn(storage[healPanelName].enabled)
end
ui.title.onClick = function(widget)
if lbBlocked() then return lbCurasRefuse(lbCuras) end
storage[healPanelName].enabled = not storage[healPanelName].enabled
widget:setOn(storage[healPanelName].enabled)
lbCurasCall(lbCuras, "changed"); lbRefreshFooter()
end

if not lbBlocked() then
ui.title2:setOn(storage[healPanelName].potenabled)
end
ui.title2.onClick = function(widget)
if lbBlocked() then return lbCurasRefuse(lbCuras) end
storage[healPanelName].potenabled = not storage[healPanelName].potenabled
widget:setOn(storage[healPanelName].potenabled)
lbCurasCall(lbCuras, "changed"); lbRefreshFooter()
end


local healWindow
ui.combos.onClick = function(widget)
  if healWindow then
    healWindow:show()
    healWindow:raise()
    healWindow:focus()
  end
end

rootWidget = g_ui.getRootWidget()
if rootWidget then
  healWindow = UI.createWidget('LbRegenWindow', rootWidget)
  healWindow:hide()
  -- Lancelloth F1': rodape; ao fechar (Fechar ou Esc), copia conferida
  lbRefreshFooter = lbCurasFooter(healWindow, lbCuras)
  local lbEd = lbCurasEdicao(healWindow.spells, healWindow)
  lbCurasDicas(healWindow.spells, "spellSource", "spellCondition")
  lbCurasDicas(healWindow.items, "itemSource", "itemCondition")

  local refreshSpells = function()
    -- A02: limpa sempre (lista vazia nao deixa linha antiga)
    for i, child in pairs(healWindow.spells.spellList:getChildren()) do
      child:destroy()
    end
    if storage[healPanelName].spellTable and #storage[healPanelName].spellTable > 0 then
      for _, entry in pairs(storage[healPanelName].spellTable) do
        local label = g_ui.createWidget("LbCurasEntry", healWindow.spells.spellList)
        label.onDoubleClick = function(widget)
          lbEd.toggle(entry)
        end
        label.enabled:setChecked(entry.enabled)
        label.enabled.onClick = function(widget)
          entry.enabled = not entry.enabled
          label.enabled:setChecked(entry.enabled)
        end
        label.remove.onClick = function(widget)
          if lbEd.entry == entry then lbEd.cancel(true) end
          table.removevalue(storage[healPanelName].spellTable, entry)
                    label:destroy()
          reindexTable(storage[healPanelName].spellTable)
        end
        label:setText(entry.origin .. entry.sign .. entry.value .. ":" .. entry.spell)
        label:setColor("#00FFFF")
        label:setFont("verdana-11px-rounded")
      end
    end
  end
  if not lbBlocked() then
  refreshSpells()
  end

  local refreshItems = function()
    for i, child in pairs(healWindow.items.itemList:getChildren()) do
      child:destroy()
    end
    if storage[healPanelName].itemTable and #storage[healPanelName].itemTable > 0 then
      for _, entry in pairs(storage[healPanelName].itemTable) do
        local label = g_ui.createWidget("LbCurasEntry", healWindow.items.itemList)
        label.enabled:setChecked(entry.enabled)
        label.enabled.onClick = function(widget)
          entry.enabled = not entry.enabled
          label.enabled:setChecked(entry.enabled)
        end
        label.remove.onClick = function(widget)
          table.removevalue(storage[healPanelName].itemTable, entry)
                    label:destroy()
          reindexTable(storage[healPanelName].itemTable)
        end
        label:setText(entry.origin .. entry.sign .. entry.value .. ":" .. entry.item)
        label:setColor("#00FFFF")
        label:setFont("verdana-11px-rounded")
      end
    end
  end
  if not lbBlocked() then
  refreshItems()
  end

  healWindow.spells.MoveUp.onClick = function(widget)
    local input = healWindow.spells.spellList:getFocusedChild()
    if not input then return end
    local index = healWindow.spells.spellList:getChildIndex(input)
    if index < 2 then return end

    local move
    if storage[healPanelName].spellTable and #storage[healPanelName].spellTable > 0 then
      for _, entry in pairs(storage[healPanelName].spellTable) do
        if entry.index == index -1 then
          move = entry
        end
        if entry.index == index then
          move.index = index
          entry.index = index -1
        end
      end
    end
    table.sort(storage[healPanelName].spellTable, function(a,b) return a.index < b.index end)

    healWindow.spells.spellList:moveChildToIndex(input, index - 1)
    healWindow.spells.spellList:ensureChildVisible(input)
  end

  healWindow.spells.MoveDown.onClick = function(widget)
    local input = healWindow.spells.spellList:getFocusedChild()
    if not input then return end
    local index = healWindow.spells.spellList:getChildIndex(input)
    if index >= healWindow.spells.spellList:getChildCount() then return end

    local move
    local move2
    if storage[healPanelName].spellTable and #storage[healPanelName].spellTable > 0 then
      for _, entry in pairs(storage[healPanelName].spellTable) do
        if entry.index == index +1 then
          move = entry
        end
        if entry.index == index then
          move2 = entry
        end
      end
      if move and move2 then
        move.index = index
        move2.index = index + 1
      end
    end
    table.sort(storage[healPanelName].spellTable, function(a,b) return a.index < b.index end)

    healWindow.spells.spellList:moveChildToIndex(input, index + 1)
    healWindow.spells.spellList:ensureChildVisible(input)
  end

  healWindow.items.MoveUp.onClick = function(widget)
    local input = healWindow.items.itemList:getFocusedChild()
    if not input then return end
    local index = healWindow.items.itemList:getChildIndex(input)
    if index < 2 then return end

    local move
    if storage[healPanelName].itemTable and #storage[healPanelName].itemTable > 0 then
      for _, entry in pairs(storage[healPanelName].itemTable) do
        if entry.index == index -1 then
          move = entry
        end
        if entry.index == index then
          move.index = index
          entry.index = index - 1
        end
      end
    end
    table.sort(storage[healPanelName].itemTable, function(a,b) return a.index < b.index end)

    healWindow.items.itemList:moveChildToIndex(input, index - 1)
    healWindow.items.itemList:ensureChildVisible(input)
  end

  healWindow.items.MoveDown.onClick = function(widget)
    local input = healWindow.items.itemList:getFocusedChild()
    if not input then return end
    local index = healWindow.items.itemList:getChildIndex(input)
    if index >= healWindow.items.itemList:getChildCount() then return end

    local move
    local move2
    if storage[healPanelName].itemTable and #storage[healPanelName].itemTable > 0 then
      for _, entry in pairs(storage[healPanelName].itemTable) do
        if entry.index == index +1 then
          move = entry
        end
        if entry.index == index then
          move2 = entry
        end
      end
      if move and move2 then
        move.index = index
        move2.index = index + 1
      end
    end
    table.sort(storage[healPanelName].itemTable, function(a,b) return a.index < b.index end)

    healWindow.items.itemList:moveChildToIndex(input, index + 1)
    healWindow.items.itemList:ensureChildVisible(input)
  end

  healWindow.spells.addSpell.onClick = function(widget)
    if lbBlocked() then return lbCurasRefuse(lbCuras) end
    local sec = healWindow.spells
    local spellFormula = sec.spellFormula:getText():trim()
    local source, equasion, spellTrigger = lbCurasRegra(sec.spellSource:getCurrentOption().text,
      sec.spellCondition:getCurrentOption().text, sec.spellValue:getText())
    if not source then return end
    if spellFormula:len() == 0 then return warn("Heal: escreva a magia antes de adicionar.") end

    if lbEd.entry then
      lbEd.apply(storage[healPanelName].spellTable, spellFormula, equasion, source, spellTrigger)
    else
      table.insert(storage[healPanelName].spellTable,  {index = #storage[healPanelName].spellTable+1, spell = spellFormula, sign = equasion, origin = source, value = spellTrigger, enabled = true})
      sec.spellFormula:setText('')
      sec.spellValue:setText('')
    end
    refreshSpells()
  end

  healWindow.items.addItem.onClick = function(widget)
    if lbBlocked() then return lbCurasRefuse(lbCuras) end
    local sec = healWindow.items
    local id = sec.itemId:getItemId()
    local source, equasion, trigger = lbCurasRegra(sec.itemSource:getCurrentOption().text,
      sec.itemCondition:getCurrentOption().text, sec.itemValue:getText())
    if not source then return end
    if id <= 100 then return warn("Heal: escolha um item antes de adicionar.") end

    table.insert(storage[healPanelName].itemTable, {index = #storage[healPanelName].itemTable+1,item = id, sign = equasion, origin = source, value = trigger, enabled = true})
    refreshItems()
    sec.itemId:setItemId(0)
    sec.itemValue:setText('')
  end

  healWindow.closeButton.onClick = function(widget)
    healWindow:hide()
  end

  lbRecoveryPanels[healPanelName] = {
    refreshSpells = refreshSpells,
    refreshItems = refreshItems,
    titleWidget = ui.title,
    window = healWindow,
  }
end

-- Keep each panel's own validation and switches; execution is shared below.
lbRecoveryControllers[healPanelName] = {
  blocked = lbBlocked,
  changed = function()
    lbCurasCall(lbCuras, "changed")
    lbRefreshFooter()
  end,
}

end
curars(hpPanel)


        UI.Separator(hpPanel)
color= UI.Label("Fuga:",hpPanel)
color:setColor("green")
color:setFont("verdana-11px-rounded")





TabBar:addTab("Haste", hpPanel3)
        color= UI.Label("by: @Lancelloth",hpPanel3)
        color:setFont("verdana-11px-rounded")
color:setColor("orange")
        UI.Separator(hpPanel3)
        color= UI.Label("Pressa:",hpPanel3)
color:setColor("green")
color:setFont("verdana-11px-rounded")
Panels.Haste(hpPanel3)
        UI.Separator(hpPanel3)
Panels.AntiParalyze(hpPanel3)
        UI.Separator(hpPanel3)






TabBar:addTab("Buff", hpPanel4)
        color= UI.Label("by: @Lancelloth",hpPanel4)
        color:setFont("verdana-11px-rounded")
color:setColor("orange")
        UI.Separator(hpPanel4)
        color= UI.Label("Buffs:",hpPanel4)
color:setColor("green")
color:setFont("verdana-11px-rounded")

-- One cancellable sequence, with no scheduled cast callbacks surviving a toggle.
do
  local step, started, nextCycle, scope, lastTime = 0, 0, 0, nil, nil
  local deferredStep=false
  local formulas = {}
  local offsets = {0, 1200, 1400}
  local function reset()
    step, started, nextCycle, scope, lastTime = 0, 0, 0, nil, nil
    deferredStep=false
    formulas = {}
  end
  local function attempt(spell)
    if type(spell) ~= "string" or not spell:match("%S") then return end
    if canCast and not canCast(spell) then return end
    if Lancelloth and Lancelloth.Spells then
      return Lancelloth.Spells.tryCast(spell, "buff")
    else
      say(spell)
    end
  end
  buffs = macro(1000, "Ativar", function() end, hpPanel4)
  macro(100, function()
    if not buffs.isOn() or not player or (g_game.isOnline and not g_game.isOnline()) or isInPz() then
      if scope then reset() end
      return
    end
    local identity = tostring(player:getName())
    if g_game.getWorldName then identity = tostring(g_game.getWorldName()) .. ":" .. identity end
    if scope ~= identity or (lastTime and now < lastTime) then reset(); scope = identity end
    lastTime = now
    if step == 0 then
      if now < nextCycle or hasPartyBuff() then return end
      formulas = {storage.buff or "", storage.buff2 or "", storage.buff3 or ""}
      started, step = now, 1
    end
    if formulas[1] ~= (storage.buff or "") or formulas[2] ~= (storage.buff2 or "")
        or formulas[3] ~= (storage.buff3 or "") then reset(); return end
    if now < started + offsets[step] then return end
    local sent,reason=attempt(formulas[step])
    local transient=reason=="recovery_priority" or reason=="recovery_tick" or reason=="shared_gap" or reason=="same_tick_spell"
    if not sent and transient and now<started+offsets[step]+2000 then deferredStep=true;return end
    if deferredStep then started=now-offsets[step];deferredStep=false end
    step = step + 1
    if step > #offsets then step = 0; nextCycle = now + 1000 end
  end)
end

bufficon = addIcon("Buff", {item=2137, text="Buff"},buffs)




UI.TextEdit(storage.buff or "", function(widget, text)   
  storage.buff = text
end,hpPanel4)
        color= UI.Label("Buff 2:",hpPanel4)
color:setColor("green")
color:setFont("verdana-11px-rounded")

UI.TextEdit(storage.buff2 or "", function(widget, text)   
  storage.buff2 = text
end,hpPanel4)

        color= UI.Label("Buff 3:",hpPanel4)
color:setColor("green")
color:setFont("verdana-11px-rounded")

UI.TextEdit(storage.buff3 or "", function(widget, text)   
  storage.buff3 = text
end,hpPanel4)






TabBar:addTab("Outros", hpPanel5)
        color= UI.Label("by: @Lancelloth",hpPanel5)
        color:setFont("verdana-11px-rounded")
color:setColor("orange")
        UI.Separator(hpPanel5)

g_ui.loadUIFromString(lbSilverLayout([[

LbCurasSourceBoxPopupMenu < ComboBoxPopupMenu
LbCurasSourceBoxPopupMenuButton < ComboBoxPopupMenuButton
LbCurasSourceBox < ComboBox
  @onSetup: |
    self:addOption("Vida")
    self:addOption("Mana")
    self:addOption("Vida %")
    self:addOption("Mana %")


LbCurasConditionBoxPopupMenu < ComboBoxPopupMenu
LbCurasConditionBoxPopupMenuButton < ComboBoxPopupMenuButton
LbCurasConditionBox < ComboBox
  @onSetup: |
    self:addOption("Menor")
    self:addOption("Acima")

LbCurasEntry < Label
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

LbCurasItemEntry < Label
  background-color: alpha
  text-offset: 2 0
  focusable: true
  height: 16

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

LbFugaSpellHealing < Panel
  image-source: /images/ui/panel_flat
  image-border: 6
  padding: 3
  size: 490 130

  Label
    id: whenSpell
    anchors.left: spellList.right
    anchors.top: parent.top
    text: Quando
    color: green
    margin-top: 10
    margin-left: 7

  LbCurasSourceBox
    id: spellSource
    anchors.top: parent.top
    anchors.left: whenSpell.right
    margin-top: 5
    margin-left: 35
    width: 128

  Label
    id: isSpell
    anchors.left: spellList.right
    anchors.top: whenSpell.bottom
    text: Estiver
    color: green
    margin-top: 9
    margin-left: 7 

  LbCurasConditionBox
    id: spellCondition
    anchors.left: spellSource.left
    anchors.top: spellSource.bottom   
    marin-top: 15
    width: 80

  TextEdit
    id: spellValue
    anchors.left: spellCondition.right
    anchors.top: spellCondition.top
    anchors.bottom: spellCondition.bottom
    width: 49

  Label
    id: castSpell
    anchors.left: isSpell.left
    anchors.top: isSpell.bottom
    text: Magia:
    color: green  
    margin-top: 9

  TextEdit
    id: spellFormula
    anchors.left: spellCondition.left
    anchors.top: spellCondition.bottom
    anchors.right: spellValue.right

  Label
    id: manaSpell




  TextList
    id: spellList
    anchors.left: parent.left
    anchors.bottom: parent.bottom
    padding: 1
    size: 270 116    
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

  Button
    id: addSpell
    anchors.right: spellFormula.right
    anchors.bottom: parent.bottom
    margin-bottom: 25
    margin-right: 0
    text: Adicionar
    color: yellow
    size: 210 23
    font: verdana-11px-rounded

  Button
    id: MoveUp
    anchors.right: prev.left
    anchors.bottom: parent.bottom
    margin-bottom: 2
    margin-right: -170
    text: Mover cima
    color: yellow
    size: 70 17
    font: verdana-11px-rounded

  Button
    id: MoveDown
    anchors.right: prev.left
    anchors.bottom: parent.bottom
    margin-bottom: 2
    margin-right: 5
    text: Mover baixo
    color: yellow
    size: 79 17
    font: verdana-11px-rounded

LbFugaItemHealing < Panel
  image-source: /images/ui/panel_flat
  image-border: 6
  padding: 3
  size: 490 130

  Label
    id: whenItem
    anchors.left: itemList.right
    anchors.top: parent.top
    text: Quando
    color: green
    margin-top: 10
    margin-left: 7

  LbCurasSourceBox
    id: itemSource
    anchors.top: parent.top
    anchors.left: whenItem.right
    margin-top: 5
    margin-left: 35
    width: 128

  Label
    id: isItem
    anchors.left: itemList.right
    anchors.top: whenItem.bottom
    text: Estiver
    color: green
    margin-top: 9
    margin-left: 7 

  LbCurasConditionBox
    id: itemCondition
    anchors.left: itemSource.left
    anchors.top: itemSource.bottom   
    marin-top: 15
    width: 80

  TextEdit
    id: itemValue
    anchors.left: itemCondition.right
    anchors.top: itemCondition.top
    anchors.bottom: itemCondition.bottom
    width: 49

  Label
    id: useItem
    anchors.left: isItem.left
    anchors.top: isItem.bottom
    text: Use
    color: green  
    margin-top: 15

  BotItem
    id: itemId
    anchors.left: itemCondition.left
    anchors.top: itemCondition.bottom

  TextList
    id: itemList
    anchors.left: parent.left
    anchors.bottom: parent.bottom
    padding: 1
    size: 270 116  
    margin-top: 3
    margin-bottom: 3
    margin-left: 3
    vertical-scrollbar: itemListScrollBar

  VerticalScrollBar
    id: itemListScrollBar
    anchors.top: itemList.top
    anchors.bottom: itemList.bottom
    anchors.right: itemList.right
    step: 14
    pixels-scroll: true

  Button
    id: addItem
    anchors.right: itemValue.right
    anchors.bottom: parent.bottom
    margin-bottom: 2
    margin-right: 10
    text: Add
    color: yellow
    size: 40 17
    font: cipsoftFont

  Button
    id: MoveUp
    anchors.right: prev.left
    anchors.bottom: parent.bottom
    margin-bottom: 2
    margin-right: 5
    text: Mover cima
    color: yellow
    size: 55 17
    font: cipsoftFont

  Button
    id: MoveDown
    anchors.right: prev.left
    anchors.bottom: parent.bottom
    margin-bottom: 2
    margin-right: 5
    text: Mover baixo
    color: yellow
    size: 55 17
    font: cipsoftFont 

HealWindow2 < MainWindow
  !text: tr('Fugas')
  color: pink
  size: 520 230
  @onEscape: self:hide()
  font: verdana-11px-rounded

  LbFugaSpellHealing
    id: spells2
    anchors.top: parent.top
    anchors.left: parent.left

  LbFugaItemHealing
    id: items
    anchors.top: prev.bottom
    anchors.left: parent.left
    margin-top: 11111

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
    text: @Lancelloth
    width: 70
    font: terminus-14px-bold
    color: orange

  Button
    id: dicafuga
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    text-align: center
    margin-top: 16
    margin-bottom: -5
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
    size: 49 21
    margin-top: 13
    margin-right: 5
    margin-bottom: -5

]]))






function curars2(parent)
  if not parent then
    parent = panel
  end
storage.lootStatus = ""
local healPanelName2 = "healbot2" 
local ui = setupUI(lbSilverLayout([[
Panel
  height: 19
  margin-top: 2

  BotSwitch
    id: title2
    anchors.top: parent.top
    anchors.left: parent.left
    text-align: center
    width: 170
    !text: tr('Fuga')

  Button
    id: editecura
    anchors.top: prev.top
    anchors.left: prev.right
    anchors.right: parent.right
    margin-left: 3
    height: 17
    text: Edite
    color: #00FFFF
    font: verdana-11px-rounded

]]), parent)
ui:setId(healPanelName2)

-- Lancelloth F1': valor fora do formato nao e trocado por lista vazia
local lbCuras = lbCurasPanel(healPanelName2)
local function lbBlocked() return lbCurasCall(lbCuras, "blocked") == true end
local lbRefreshFooter = function() end
if not lbCuras or lbCurasCall(lbCuras, "allowDefaults") ~= false then
if not storage[healPanelName2] or not storage[healPanelName2].spellTable or not storage[healPanelName2].itemTable then
  storage[healPanelName2] = {
    enabled = false,
    spellTable = {},
    itemTable = {}
  }
end
end
lbCurasCall(lbCuras, "open")

if lbBlocked() then lbCurasBlockSwitches(lbCuras, ui.title2) else
ui.title2:setOn(storage[healPanelName2].enabled)
end
ui.title2.onClick = function(widget)
if lbBlocked() then return lbCurasRefuse(lbCuras) end
storage[healPanelName2].enabled = not storage[healPanelName2].enabled
widget:setOn(storage[healPanelName2].enabled)
lbCurasCall(lbCuras, "changed"); lbRefreshFooter()
end

local healWindow2
ui.editecura.onClick = function(widget)
  if healWindow2 then
    healWindow2:show()
    healWindow2:raise()
    healWindow2:focus()
  end
end

rootWidget = g_ui.getRootWidget()
if rootWidget then
  healWindow2 = UI.createWidget('HealWindow2', rootWidget)
  healWindow2:hide()
  -- Lancelloth F1': rodape; ao fechar (Fechar ou Esc), copia conferida
  lbRefreshFooter = lbCurasFooter(healWindow2, lbCuras)
  local lbEd = lbCurasEdicao(healWindow2.spells2, healWindow2)
  lbCurasDicas(healWindow2.spells2, "spellSource", "spellCondition")
  lbCurasDicas(healWindow2.items, "itemSource", "itemCondition")

  local refreshSpells2 = function()
    -- A02: limpa sempre (lista vazia nao deixa linha antiga)
    for i, child in pairs(healWindow2.spells2.spellList:getChildren()) do
      child:destroy()
    end
    if storage[healPanelName2].spellTable and #storage[healPanelName2].spellTable > 0 then
      for _, entry in pairs(storage[healPanelName2].spellTable) do
        local label = g_ui.createWidget("LbCurasEntry", healWindow2.spells2.spellList)
        label.onDoubleClick = function(widget)
          lbEd.toggle(entry)
        end
        label.enabled:setChecked(entry.enabled)
        label.enabled.onClick = function(widget)
          entry.enabled = not entry.enabled
          label.enabled:setChecked(entry.enabled)
        end
        label.remove.onClick = function(widget)
          if lbEd.entry == entry then lbEd.cancel(true) end
          table.removevalue(storage[healPanelName2].spellTable, entry)
                    label:destroy()
          reindexTable(storage[healPanelName2].spellTable)
        end
        label:setText( entry.origin .. entry.sign .. entry.value .. ":" .. entry.spell)
        label:setColor("#00FFFF")
        label:setFont("verdana-11px-rounded")
      end
    end
  end
  if not lbBlocked() then
  refreshSpells2()
  end

  local refreshItems = function()
    for i, child in pairs(healWindow2.items.itemList:getChildren()) do
      child:destroy()
    end
    if storage[healPanelName2].itemTable and #storage[healPanelName2].itemTable > 0 then
      for _, entry in pairs(storage[healPanelName2].itemTable) do
        local label = g_ui.createWidget("LbCurasEntry", healWindow2.items.itemList)
        label.enabled:setChecked(entry.enabled)
        label.enabled.onClick = function(widget)
          entry.enabled = not entry.enabled
          label.enabled:setChecked(entry.enabled)
        end
        label.remove.onClick = function(widget)
          table.removevalue(storage[healPanelName2].itemTable, entry)
                    label:destroy()
          reindexTable(storage[healPanelName2].itemTable)
        end
        label:setText(entry.origin .. entry.sign .. entry.value .. ":" .. entry.item)
      end
    end
  end
  if not lbBlocked() then
  refreshItems()
  end

  healWindow2.spells2.MoveUp.onClick = function(widget)
    local input = healWindow2.spells2.spellList:getFocusedChild()
    if not input then return end
    local index = healWindow2.spells2.spellList:getChildIndex(input)
    if index < 2 then return end

    local move
    if storage[healPanelName2].spellTable and #storage[healPanelName2].spellTable > 0 then
      for _, entry in pairs(storage[healPanelName2].spellTable) do
        if entry.index == index -1 then
          move = entry
        end
        if entry.index == index then
          move.index = index
          entry.index = index -1
        end
      end
    end
    table.sort(storage[healPanelName2].spellTable, function(a,b) return a.index < b.index end)

    healWindow2.spells2.spellList:moveChildToIndex(input, index - 1)
    healWindow2.spells2.spellList:ensureChildVisible(input)
  end

  healWindow2.dicafuga.onClick = function(widget)
modules.corelib.displayInfoBox(tr("Dica!"), "Para funcionar normalmente, voce precisa deixar as fugas em ordem baseado na % de hp \ndo menor para o maior. Exemplo: primeira fuga 20% de hp, segunda fuga 30% de hp, etc....")
end

  healWindow2.spells2.MoveDown.onClick = function(widget)
    local input = healWindow2.spells2.spellList:getFocusedChild()
    if not input then return end
    local index = healWindow2.spells2.spellList:getChildIndex(input)
    if index >= healWindow2.spells2.spellList:getChildCount() then return end

    local move
    local move2
    if storage[healPanelName2].spellTable and #storage[healPanelName2].spellTable > 0 then
      for _, entry in pairs(storage[healPanelName2].spellTable) do
        if entry.index == index +1 then
          move = entry
        end
        if entry.index == index then
          move2 = entry
        end
      end
      if move and move2 then
        move.index = index
        move2.index = index + 1
      end
    end
    table.sort(storage[healPanelName2].spellTable, function(a,b) return a.index < b.index end)

    healWindow2.spells2.spellList:moveChildToIndex(input, index + 1)
    healWindow2.spells2.spellList:ensureChildVisible(input)
  end

  healWindow2.items.MoveUp.onClick = function(widget)
    local input = healWindow2.items.itemList:getFocusedChild()
    if not input then return end
    local index = healWindow2.items.itemList:getChildIndex(input)
    if index < 2 then return end

    local move
    if storage[healPanelName2].itemTable and #storage[healPanelName2].itemTable > 0 then
      for _, entry in pairs(storage[healPanelName2].itemTable) do
        if entry.index == index -1 then
          move = entry
        end
        if entry.index == index then
          move.index = index
          entry.index = index - 1
        end
      end
    end
    table.sort(storage[healPanelName2].itemTable, function(a,b) return a.index < b.index end)

    healWindow2.items.itemList:moveChildToIndex(input, index - 1)
    healWindow2.items.itemList:ensureChildVisible(input)
  end

  healWindow2.items.MoveDown.onClick = function(widget)
    local input = healWindow2.items.itemList:getFocusedChild()
    if not input then return end
    local index = healWindow2.items.itemList:getChildIndex(input)
    if index >= healWindow2.items.itemList:getChildCount() then return end

    local move
    local move2
    if storage[healPanelName2].itemTable and #storage[healPanelName2].itemTable > 0 then
      for _, entry in pairs(storage[healPanelName2].itemTable) do
        if entry.index == index +1 then
          move = entry
        end
        if entry.index == index then
          move2 = entry
        end
      end
      if move and move2 then
        move.index = index
        move2.index = index + 1
      end
    end
    table.sort(storage[healPanelName2].itemTable, function(a,b) return a.index < b.index end)

    healWindow2.items.itemList:moveChildToIndex(input, index + 1)
    healWindow2.items.itemList:ensureChildVisible(input)
  end

  healWindow2.spells2.addSpell.onClick = function(widget)
    if lbBlocked() then return lbCurasRefuse(lbCuras) end
    local sec = healWindow2.spells2
    local spellFormula = sec.spellFormula:getText():trim()
    local source, equasion, spellTrigger = lbCurasRegra(sec.spellSource:getCurrentOption().text,
      sec.spellCondition:getCurrentOption().text, sec.spellValue:getText())
    if not source then return end
    if spellFormula:len() == 0 then return warn("Heal: escreva a magia antes de adicionar.") end

    if lbEd.entry then
      lbEd.apply(storage[healPanelName2].spellTable, spellFormula, equasion, source, spellTrigger)
    else
      table.insert(storage[healPanelName2].spellTable,  {index = #storage[healPanelName2].spellTable+1, spell = spellFormula, sign = equasion, origin = source, value = spellTrigger, enabled = true})
      sec.spellFormula:setText('')
      sec.spellValue:setText('')
    end
    refreshSpells2()
  end
  healWindow2.items.addItem.onClick = function(widget)
    if lbBlocked() then return lbCurasRefuse(lbCuras) end
    local sec = healWindow2.items
    local id = sec.itemId:getItemId()
    local source, equasion, trigger = lbCurasRegra(sec.itemSource:getCurrentOption().text,
      sec.itemCondition:getCurrentOption().text, sec.itemValue:getText())
    if not source then return end
    if id <= 100 then return warn("Heal: escolha um item antes de adicionar.") end

    table.insert(storage[healPanelName2].itemTable, {index = #storage[healPanelName2].itemTable+1,item = id, sign = equasion, origin = source, value = trigger, enabled = true})
    refreshItems()
    sec.itemId:setItemId(0)
    sec.itemValue:setText('')
  end

  healWindow2.closeButton.onClick = function(widget)
    healWindow2:hide()
  end

  lbRecoveryPanels[healPanelName2] = {
    refreshSpells = refreshSpells2,
    refreshItems = refreshItems,
    titleWidget = ui.title2,
    window = healWindow2,
  }
end

-- Keep each panel's own validation and switches; execution is shared below.
lbRecoveryControllers[healPanelName2] = {
  blocked = lbBlocked,
  changed = function()
    lbCurasCall(lbCuras, "changed")
    lbRefreshFooter()
  end,
}

end
curars2(hpPanel)

-- Recovery and Fuga share one executor per resource. Preserve the original
-- 100/500ms evaluation cadence; one attempted action per resource per tick.
local lbRegen, lbRegenSession
local function lbRunRecovery(kind, preview)
  if not player or (g_game.isOnline and not g_game.isOnline()) then
    lbRecoveryAttempts:reset()
    if lbRegen then lbRegen.reset();lbRegenSession=nil end
    return
  end
  local session = tostring(player:getName())
  if type(g_game.getWorldName) == "function" then
    local ok, world = pcall(g_game.getWorldName)
    if ok and type(world) == "string" then session = #world .. ":" .. world .. session end
  end
  if not lbRecoveryAttempts:sync(session, now) then return end
  if lbRegen then lbRegenSession=session;lbRegen.sync(session,player,now) end
  local spell = kind == "spell"
  local state
  local listKey = spell and "spellTable" or "itemTable"
  local runtime = spell and recoverySpellRuntime or recoveryItemRuntime
  -- Fuga is explicitly enabled by the user and takes precedence over Cura.
  for _, key in ipairs({"healbot2", "healbot"}) do
    local controller = lbRecoveryControllers[key]
    local cfg = storage[key]
    if controller and not controller.blocked() and type(cfg) == "table" then
      local enabled = cfg.enabled
      if not spell and key == "healbot" then enabled = cfg.potenabled end
      if enabled == true and type(cfg[listKey]) == "table" and #cfg[listKey] > 0 then
        state = state or getRecoveryState()
        local selected = recoveryEngine.selectNextAction(cfg[listKey], state, runtime, {sortByPriority = true})
        if selected then
          if preview then return true end
          lbRecoveryAttempts:record(selected, now)
          if spell then
            if Lancelloth and Lancelloth.Spells then
              Lancelloth.Spells.tryCast(selected.spell, key == "healbot2" and "fuga" or "cura")
            else
              say(selected.spell)
            end
          else
            useWith(selected.item, player)
          end
          return true -- attempt, not server confirmation
        end
      end
    end
  end
  -- Preserve the previous adapter policy: Fuga wins; Regen Duplo is a fallback
  -- only while conventional Cura is off. Both use the same dispatch gate.
  local R=Lancelloth and Lancelloth.Recovery
  local S=Lancelloth and Lancelloth.Spells
  if spell and R and R.ownsMystic and R.ownsMystic() then
    local formula=Lancelloth.MysticDefense.select(function(value) return S.canAttempt(value) end)
    if formula then
      if preview then return true end
      S.tryCast(formula,"mystic_recovery")
      return true -- local attempt; never infer server confirmation
    end
  end
  if spell and lbRegen and R and not R.isEnabled('healbot') and S then
    local hpValue=hppercent()
    local formula=lbRegen.select(hpValue,now)
    if formula and S.canAttempt(formula) then
      if preview then return true end
      return lbRegen.attempt(hpValue,now,function(value) return S.tryCast(value,'ndbo_regen') end)
    end
  end
end

local lbRecoveryDispatch
do
  local ok,err=pcall(function()
    dofile("/vBot/recovery_dispatch.lua")
    lbRecoveryDispatch=assert(Lancelloth.recoveryDispatch).new(lbRunRecovery,function() return now end,
      function(kind,reason) warn("Recovery "..kind..": "..tostring(reason)) end)
  end)
  if not ok then warn("Recovery event gate unavailable: "..tostring(err)) end
end
local function lbRecoveryFallback(kind)
  if lbRecoveryDispatch then lbRecoveryDispatch.legacy(kind) else lbRunRecovery(kind) end
end
macro(100, function() lbRecoveryFallback("spell") end)
macro(500, function() lbRecoveryFallback("item") end)

Lancelloth = Lancelloth or {}
Lancelloth.Recovery = {
  engine = recoveryEngine,
  ownsMystic = function()
    local M=Lancelloth.MysticDefense
    local S=Lancelloth.Spells
    return lbRecoveryDispatch~=nil and M~=nil and type(M.select)=="function"
      and S~=nil and type(S.canAttempt)=="function" and type(S.tryCast)=="function"
  end,
  hasEligibleSpell = function() return lbRunRecovery("spell", true) == true end,
  hasDispatchableSpell = function()
    return (not lbRecoveryDispatch or (lbRecoveryDispatch.canEvaluate and lbRecoveryDispatch.canEvaluate("spell")))
      and lbRunRecovery("spell", true)==true
  end,
  applyMysticPreset = function(panelOrTable)
    if type(panelOrTable) == "table" then
      return recoveryEngine.applyMysticPreset(panelOrTable)
    end
    local key = panelOrTable or "healbot"
    local cfg = storage and storage[key]
    local controller = lbRecoveryControllers[key]
    if not controller or controller.blocked() or type(cfg) ~= "table" or type(cfg.spellTable) ~= "table" then
      return nil
    end
    local res = recoveryEngine.applyMysticPreset(cfg.spellTable)
    local p = lbRecoveryPanels[key]
    if p and p.refreshSpells then
      pcall(p.refreshSpells)
    end
    controller.changed()
    return res
  end,
  isEnabled = function(panelName)
    local key = panelName or "healbot"
    local cfg = storage and storage[key]
    local controller = lbRecoveryControllers[key]
    return controller ~= nil and not controller.blocked() and type(cfg) == "table" and cfg.enabled == true
  end,
  enable = function(panelName)
    local key = panelName or "healbot"
    local cfg = storage and storage[key]
    local controller = lbRecoveryControllers[key]
    if not controller or controller.blocked() or type(cfg) ~= "table" then return false end
    cfg.enabled = true
    local p = lbRecoveryPanels[key]
    if p and p.titleWidget then
      pcall(function() p.titleWidget:setOn(true) end)
    end
    controller.changed()
    return true
  end,
  disable = function(panelName)
    local key = panelName or "healbot"
    local cfg = storage and storage[key]
    local controller = lbRecoveryControllers[key]
    if not controller or controller.blocked() or type(cfg) ~= "table" then return false end
    cfg.enabled = false
    local p = lbRecoveryPanels[key]
    if p and p.titleWidget then
      pcall(function() p.titleWidget:setOn(false) end)
    end
    controller.changed()
    return true
  end,
  -- Configure only known, user-supplied values; nil preserves the old value.
  setRuleTiming = function(panelName, kind, index, cooldownMs, manaCost)
    local key = panelName or "healbot"
    local controller = lbRecoveryControllers[key]
    local cfg = storage and storage[key]
    local listKey = (kind == "items" or kind == "itemTable") and "itemTable"
      or (kind == "spells" or kind == "spellTable") and "spellTable"
    if not controller or controller.blocked() or type(cfg) ~= "table" or not listKey
        or type(cfg[listKey]) ~= "table" or not recoveryEngine.isFiniteNumber(index)
        or index < 1 or index % 1 ~= 0 then return false, "invalid rule index" end
    local rule = cfg[listKey][index]
    if type(rule) ~= "table" then return false, "rule not found" end
    local copy = {}
    for k, v in pairs(rule) do copy[k] = v end
    if cooldownMs ~= nil then copy.cooldownMs = cooldownMs end
    if manaCost ~= nil then
      if listKey ~= "spellTable" then return false, "mana cost applies to spells" end
      copy.manaCost = manaCost
    end
    local valid, err = recoveryEngine.validateRule(copy)
    if not valid then return false, err end
    rule.cooldownMs, rule.manaCost = copy.cooldownMs, copy.manaCost
    controller.changed()
    return true
  end,
  getRules = function(panelName, kind)
    local key = panelName or "healbot"
    local cfg = storage and storage[key]
    if not lbRecoveryControllers[key] or type(cfg) ~= "table" then
      return nil
    end
    if kind == "items" or kind == "itemTable" then
      return cfg.itemTable
    end
    if kind == "spells" or kind == "spellTable" then
      return cfg.spellTable
    end
    return {
      spells = cfg.spellTable,
      items = cfg.itemTable,
    }
  end,
}

-- Dual regen now belongs to Curas. Retain legacy data for rollback.
do
  local ok,err=pcall(function()
    dofile("/vBot/recovery_regen.lua")
    if not Lancelloth.ndboUI then dofile("/vBot/ndbo_ui.lua") end
    local M=assert(Lancelloth.recoveryRegen)
    local UIConfig=assert(Lancelloth.ndboUI)
    local key="lancellothRecoveryRegenV1"
    local config,why
    if storage[key]~=nil then config,why=M.validate(storage[key])
    else config,why=M.fromLegacy(storage.lancellothNdboExtensionsV1) end
    assert(config,why)
    local controller=M.new(config)
    local open=UIConfig.create(function() return {regen=controller.config()} end,
      function(v)
        local c,reason=M.validate(v.regen)
        if not c then return nil,reason end
        return {regen=c}
      end,
      function(v)
        assert(controller.configure(v.regen))
        storage[key]=controller.config()
      end,{only=2,title="Regen Duplo | Curas"})
    assert(type(open)=="function","regen editor unavailable")
    onTalk(function(name,level,mode,text)
      if lbRegen and lbRegenSession and player and g_game.isOnline() and name==player:getName()
          and lbRegen.sync(lbRegenSession,player,now) then lbRegen.echo(text,now) end
    end)
    local button=UI.Button("Regen Duplo",open,hpPanel)
    assert(button,"regen button unavailable")
    button:setTooltip("Cura alternativa: Big, Big, Resurrection. Pausa enquanto Cura convencional estiver ativa.")
    if storage[key]==nil and storage.lancellothNdboExtensionsV1~=nil then storage[key]=controller.config() end
    lbRegen=controller
    Lancelloth.Recovery.regenOwned=function() return true end
    Lancelloth.Recovery.regenConfig=controller.config
  end)
  if not ok then warn("Regen Duplo: "..tostring(err).."; adaptador anterior preservado") end
end

-- HP/mana events only mark work; the shared scheduler evaluates fresh state.
-- Legacy periodic macros remain the fallback and share the same dispatch gate.
do
  local R=Lancelloth.Recovery
  local rt=Lancelloth.Runtime
  local owner="recovery.events"
  local enabled=false
  local function detach()
    enabled=false
    if rt then rt.offOwner(owner);rt.unregister(owner) end
  end
  local function attachTask()
    if not enabled then return false end
    local status=rt.status()
    if not status.session then return true end
    if status.tasks[owner] then return true end
    return rt.register(owner,{interval=50,priority=100,handler=function()
      if enabled then lbRecoveryDispatch.pulse() end
    end})
  end
  function R.setEventDriven(value)
    if value~=true then detach();return true end
    if enabled then return true end
    if not lbRecoveryDispatch or not rt then return false,"runtime unavailable" end
    local caps=rt.capabilities()
    if not caps.health and not caps.mana then return false,"resource events unavailable" end
    enabled=true
    local ok,why=pcall(function()
      assert(rt.on("session:changed",owner,function(event)
        if enabled and event.session then attachTask() end
      end,100))
      assert(rt.on("player:health",owner,function() if enabled then lbRecoveryDispatch.notify() end end,100))
      assert(rt.on("player:mana",owner,function() if enabled then lbRecoveryDispatch.notify() end end,100))
      local started,reason=rt.start()
      assert(started,reason)
      local hooks=rt.status().hooks
      assert(hooks.health or hooks.mana,"resource callbacks unavailable")
      assert(attachTask(),"recovery scheduler registration failed")
    end)
    if not ok then detach();return false,tostring(why) end
    return true
  end
  function R.eventStatus()
    local status=rt and rt.status() or {}
    return {enabled=enabled,active=enabled and status.active==true,
      task=enabled and status.tasks and status.tasks[owner] or nil,
      metrics=lbRecoveryDispatch and lbRecoveryDispatch.status() or {}}
  end
  -- No new UI or persisted toggle; existing Cura/Potion/Fuga switches are authoritative.
  local ok,started,reason=pcall(R.setEventDriven,true)
  if not ok or not started then warn("Recovery event fallback: "..tostring(ok and reason or started)) end
end

-- Read-only context for Combo Lab. No runtime gating or reserve policy.
function Lancelloth.Recovery.resourceContext()
  if not player or (g_game.isOnline and not g_game.isOnline()) then return nil, "offline" end
  local R = Lancelloth.Recovery
  local state = {cura=R.isEnabled("healbot"), fuga=R.isEnabled("healbot2"),
    known=0, unknown=0, largestKnownCostPP=nil}
  local ok, value = pcall(manapercent)
  if ok and recoveryEngine.isFiniteNumber(value) and value >= 0 and value <= 100 then state.chakra = value end
  ok, value = pcall(hasManaShield)
  if ok and type(value) == "boolean" then state.manaShield = value end
  local seen = {}
  for _, panel in ipairs({"healbot", "healbot2"}) do
    if (panel == "healbot" and state.cura) or (panel == "healbot2" and state.fuga) then
      local rules = R.getRules(panel, "spells")
      for _, rule in ipairs(type(rules) == "table" and rules or {}) do
        if type(rule) == "table" and rule.enabled == true and type(rule.spell) == "string" and recoveryEngine.validateRule(rule) then
          local key = rule.spell:match("^%s*(.-)%s*$"):lower()
          if not seen[key] then
            seen[key] = true
            local spells = Lancelloth.Spells
            local resolved, meta = false, nil
            if spells and type(spells.resolve) == "function" then resolved, meta = pcall(spells.resolve, rule.spell, "percent") end
            local cost = resolved and type(meta) == "table" and meta.manaCost or nil
            if recoveryEngine.isFiniteNumber(cost) and cost >= 0 and cost <= 100 then
              state.known = state.known + 1
              state.largestKnownCostPP = math.max(state.largestKnownCostPP or 0, cost)
            else state.unknown = state.unknown + 1 end
          end
        end
      end
    end
  end
  return state
end

-- Optional named profiles: keep the legacy active storage and UI unchanged.
-- Explicit switching is allowed only when editors and Recovery toggles are off.
do
  Lancelloth.loadErrors = Lancelloth.loadErrors or {}
  local ok, mod = pcall(dofile, "/vBot/recovery_profiles.lua")
  local loadError = not ok and tostring(mod) or "recovery_profiles.lua did not publish its module"
  if ok and type(mod) ~= "table" then mod = Lancelloth.recoveryProfiles end
  if ok and type(mod) == "table" and type(mod.new) == "function" then
    Lancelloth.loadErrors.Recovery = nil
    local profiles = mod.new(storage, recoveryEngine.validateRule)
    local R = Lancelloth.Recovery
    local function scope(explicitWorld)
      if not player or (g_game.isOnline and not g_game.isOnline()) then
        return nil, nil, "character offline"
      end
      local character = player:getName()
      local world
      if type(g_game.getWorldName) == "function" then
        local success, value = pcall(g_game.getWorldName)
        if success and type(value) == "string" and value:match("%S") then world = value end
      end
      if world and explicitWorld ~= nil and explicitWorld ~= world then
        return nil, nil, "world differs from current session"
      end
      world = world or explicitWorld
      if type(world) ~= "string" or not world:match("%S") then
        return nil, nil, "world unavailable; supply its name explicitly"
      end
      return world, character
    end
    local function ready()
      for _, key in ipairs({"healbot", "healbot2"}) do
        local c, p = lbRecoveryControllers[key], lbRecoveryPanels[key]
        if not c or c.blocked() or not p or not p.window then return false, "Recovery panel unavailable" end
        if p.window:isVisible() then return false, "close Recovery and Fuga editors first" end
      end
      return true
    end
    local function refresh()
      for _, key in ipairs({"healbot", "healbot2"}) do
        local p = lbRecoveryPanels[key]
        local success, err = pcall(function()
          p.refreshSpells()
          p.refreshItems()
          lbRecoveryControllers[key].changed()
        end)
        if not success then
          warn("Recovery profile applied; reload the bot to refresh its editor: " .. tostring(err))
          return false, "applied; reload editor"
        end
      end
      return true
    end
    function R.listProfiles(worldName)
      local w, c, err = scope(worldName)
      if err then return nil, err end
      return profiles.list(w, c)
    end
    function R.getActiveProfile(worldName)
      local _, err, active = R.listProfiles(worldName)
      if err then return nil, err end
      return active
    end
    function R.saveProfile(name, overwrite, worldName)
      local w, c, err = scope(worldName)
      if err then return false, err end
      local allowed, why = ready()
      if not allowed then return false, why end
      return profiles.save(w, c, name, overwrite)
    end
    function R.composeProfile(name, curaName, fugaName, overwrite, worldName)
      local w, c, err = scope(worldName)
      if err then return false, err end
      return profiles.compose(w, c, name, curaName, fugaName, overwrite)
    end
    function R.setActiveProfile(name, confirmed, worldName)
      local w, c, err = scope(worldName)
      if err then return false, err end
      local allowed, why = ready()
      if not allowed then return false, why end
      local applied, reason = profiles.activate(w, c, name, confirmed)
      if not applied then return false, reason end
      local refreshed, refreshReason = refresh()
      return true, refreshed and nil or refreshReason
    end
    function R.restorePreviousProfile(confirmed, worldName)
      local w, c, err = scope(worldName)
      if err then return false, err end
      local allowed, why = ready()
      if not allowed then return false, why end
      local applied, reason = profiles.restorePrevious(w, c, confirmed)
      if not applied then return false, reason end
      local refreshed, refreshReason = refresh()
      return true, refreshed and nil or refreshReason
    end
  else
    Lancelloth.loadErrors.Recovery = loadError
    warn("Recovery profiles unavailable: " .. loadError .. "; existing Cura/Fuga unchanged.")
  end
end

        UI.Separator(hpPanel)

color= UI.Label("Curar Amigos:",hpPanel)
color:setColor("green")
color:setFont("verdana-11px-rounded")


g_ui.loadUIFromString(lbSilverLayout([[

LbSioListWindow < MainWindow
  !text: tr('Curas Op��es')
  size: 200 310
  @onEscape: self:hide()


  BotSwitch
    id: spell
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    text: Magia de Cura
    text-align: center

  BotTextEdit
    id: spellName
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: spell.bottom
    margin-top: 3

  BotItem
    id: itemId
    anchors.top: prev.bottom
    anchors.left: parent.left
    margin-top: 10

  BotSwitch
    id: item
    anchors.top: prev.top
    anchors.left: prev.right
    anchors.right: parent.right
    anchors.bottom: prev.verticalCenter
    text-align: center
    text: Item de Cura  
    margin-left: 2

  BotLabel
    id: distText
    anchors.top: itemId.verticalCenter
    anchors.left: itemId.right
    anchors.right: parent.right
    anchors.bottom: itemId.bottom
    text-align: center
    text: Max Distance

  HorizontalScrollBar
    id: Distance
    anchors.left: parent.left
    anchors.top: itemId.bottom
    anchors.right: parent.right
    margin-top: 3
    minimum: 1
    maximum: 10
    step: 1  

  BotLabel
    id: manaInfo
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: Distance.bottom
    text-align: center
    margin-top: 15

  HorizontalScrollBar
    id: minMana
    anchors.left: spellName.left
    anchors.right: spellName.right
    anchors.top: manaInfo.bottom
    margin-top: 2
    minimum: 1
    maximum: 100
    step: 1

  BotLabel
    id: friendHp
    anchors.left: spellName.left
    anchors.right: spellName.right
    anchors.top: prev.bottom
    text-align: center
    margin-top: 10

  HorizontalScrollBar
    id: minFriendHp
    anchors.left: spellName.left
    anchors.right: spellName.right
    anchors.top: friendHp.bottom
    margin-top: 2
    minimum: 1
    maximum: 100
    step: 1   

  HorizontalSeparator
    id: separator
    anchors.right: parent.right
    anchors.left: parent.left
    anchors.bottom: closeButton.top
    margin-bottom: 8    

  Button
    id: closeButton
    !text: tr('Close')
    font: cipsoftFont
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    size: 45 21
    margin-top: 15
    margin-right: 5    

]]))


function siofriendz(parent)
  if not parent then
    parent = panel
  end
  local panelName = "advancedFriendHealer"
  local ui = setupUI(lbSilverLayout([[
Panel
  height: 19

  BotSwitch
    id: title
    anchors.top: parent.top
    anchors.left: parent.left
    text-align: center
    width: 130
    !text: tr('Curar Amigos')

  Button
    id: editList
    anchors.top: prev.top
    anchors.left: prev.right
    anchors.right: parent.right
    margin-left: 3
    height: 17
    text: Edite
    color: #00FFFF
    font: verdana-11px-rounded
      
  ]]), parent)
  ui:setId(panelName)

  if not storage[panelName] then
    storage[panelName] = {
      minMana = 60,
      minFriendHp = 40,
      spellName = "exura sio",
      spellHeal = true,
      distance = 8,
      itemHeal = true,
      id = 3160
    }
  end


  rootWidget = g_ui.getRootWidget()
  sioListWindow = g_ui.createWidget('LbSioListWindow', rootWidget)
  sioListWindow:hide()

  ui.title:setOn(storage[panelName].enabled)
  sioListWindow.spell:setOn(storage[panelName].spellHeal)
  sioListWindow.item:setOn(storage[panelName].itemHeal)  

  ui.title.onClick = function(widget)
    storage[panelName].enabled = not storage[panelName].enabled
    widget:setOn(storage[panelName].enabled)
  end

  ui.editList.onClick = function(widget)
    sioListWindow:show()
    sioListWindow:raise()
    sioListWindow:focus()
  end
  sioListWindow.spell.onClick = function(widget)
    storage[panelName].spellHeal = not storage[panelName].spellHeal
    widget:setOn(storage[panelName].spellHeal)
  end
  sioListWindow.item.onClick = function(widget)
    storage[panelName].itemHeal = not storage[panelName].itemHeal
    widget:setOn(storage[panelName].itemHeal)
  end
  sioListWindow.closeButton.onClick = function(widget)
    sioListWindow:hide()
  end
  sioListWindow.spellName.onTextChange = function(widget, text)
    storage[panelName].spellName = text
  end
  local updateMinManaText = function()
    sioListWindow.manaInfo:setText("Minimo de Mana >= " .. storage[panelName].minMana .. "%")
  end
  local updateFriendHpText = function()
    sioListWindow.friendHp:setText("HP do Amigo: " .. storage[panelName].minFriendHp .. "% hp")  
  end
  local updateDistanceText = function()
    sioListWindow.distText:setText("Distancia Maxima: " .. storage[panelName].distance)
  end
  sioListWindow.Distance.onValueChange = function(scroll, value)
    storage[panelName].distance = value
    updateDistanceText()
  end
  updateDistanceText()
  sioListWindow.minMana.onValueChange = function(scroll, value)
    storage[panelName].minMana = value
    updateMinManaText()
  end
  sioListWindow.minFriendHp.onValueChange = function(scroll, value)
    storage[panelName].minFriendHp = value

    updateFriendHpText()
  end
  sioListWindow.itemId:setItemId(storage[panelName].id)
  sioListWindow.itemId.onItemChange = function(widget)
    storage[panelName].id = widget:getItemId()
  end
  sioListWindow.spellName:setText(storage[panelName].spellName)
  sioListWindow.minMana:setValue(storage[panelName].minMana)
  sioListWindow.minFriendHp:setValue(storage[panelName].minFriendHp)
  sioListWindow.Distance:setValue(storage[panelName].distance)

  Lancelloth.loadErrors = Lancelloth.loadErrors or {}
  local loaded, allyEngine = pcall(dofile, "/vBot/ally_recovery.lua")
  local loadError = not loaded and tostring(allyEngine) or "ally_recovery.lua did not publish its module"
  if loaded and type(allyEngine) ~= "table" then allyEngine = Lancelloth.allyRecovery end
  if not loaded or type(allyEngine) ~= "table" or type(allyEngine.select) ~= "function" then
    Lancelloth.loadErrors.FriendHealer = loadError
    warn("Curar Amigos: " .. loadError .. "; nenhum cast automatico.")
    return
  end
  Lancelloth.loadErrors.FriendHealer = nil

  local function positionSnapshot(p)
    if not p then return nil end
    return {x = p.x, y = p.y, z = p.z}
  end

  -- Preserve the existing toggle, formula, sliders and item selection.
  -- Resolve current eligibility once per cycle, without cached friendship.
  macro(200, function()
    local cfg = storage[panelName]
    if type(cfg) ~= "table" or cfg.enabled ~= true or not player
        or (g_game.isOnline and not g_game.isOnline()) then return end
    local pos = positionSnapshot(player:getPosition())
    if not pos then return end
    local candidates, refs = {}, {}
    for _, spec in ipairs(getSpectators() or {}) do
      if spec:isPlayer() and not spec:isLocalPlayer() then
        local id = spec:getId()
        local name = spec:getName()
        if id ~= nil and type(name) == "string" then
          refs[id] = spec
          candidates[#candidates+1] = {
            id = id, name = name, hp = spec:getHealthPercent(),
            position = positionSnapshot(spec:getPosition()),
            isPlayer = true, isLocalPlayer = false,
            friend = isFriend(spec) == true,
            enemy = isEnemy(spec) == true,
            visible = spec.canShoot and spec:canShoot() == true or false,
          }
        end
      end
    end
    local state = {
      position = pos, mpPercent = manapercent(),
      isUsing = vBot and vBot.isUsing or false,
    }
    local runtime = {
      canSpell = function(spell)
        if canCast and not canCast(spell) then return false end
        if Lancelloth and Lancelloth.Spells then
          return Lancelloth.Spells.canAttempt(spell) == true
        end
        return type(saySpell) == "function"
      end,
      canItem = function(item)
        return findItem(item) ~= nil
      end,
    }
    local action = allyEngine.select(cfg, state, candidates, runtime)
    if not action then return end
    local target = refs[action.targetId]
    if not target or target:getName() ~= action.targetName
        or not target:isPlayer() or target:isLocalPlayer()
        or not target:canShoot() or not isFriend(target) or isEnemy(target) then return end
    local targetPos, currentPos = target:getPosition(), player:getPosition()
    local health = target:getHealthPercent()
    if not targetPos or not currentPos or targetPos.z ~= currentPos.z
        or math.max(math.abs(targetPos.x-currentPos.x), math.abs(targetPos.y-currentPos.y)) > cfg.distance
        or not health or health <= 0 or health > cfg.minFriendHp then return end
    if action.kind == "spell" then
      if Lancelloth and Lancelloth.Spells then
        Lancelloth.Spells.tryCast(action.spell, "friend_healer", action.targetName)
      else
        saySpell(action.spell .. ' "' .. action.targetName, 100)
      end
    elseif action.kind == "item" and not (vBot and vBot.isUsing) and findItem(action.item) then
      useWith(action.item, target)
    end
  end)
 end
siofriendz(hpPanel)




        UI.Separator(hpPanel)

g_ui.loadUIFromString(lbSilverLayout([[

PlayerName < Label
  background-color: alpha
  text-offset: 2 0
  focusable: true
  height: 16

  $focus:
    background-color: #00000055

  Button
    id: remove
    !text: tr('x')
    anchors.right: parent.right
    margin-right: 15
    width: 15
    height: 15

PlayerListsWindow < MainWindow
  !text: tr('Lista de Amigos')
  size: 210 350
  @onEscape: self:hide()

  Label
    anchors.left: FriendList.left
    anchors.top: parent.top
    anchors.right: FriendList.right
    text-align: center
    text: Lista de Amigos:
    margin-right: 3 

  TextList
    id: FriendList
    anchors.top: parent.top
    anchors.left: parent.left
    margin-top: 15
    margin-bottom: 5
    margin-right: 3
    padding: 1
    width: 180
    height: 180
    vertical-scrollbar: FriendListScrollBar

  VerticalScrollBar
    id: FriendListScrollBar
    anchors.top: FriendList.top
    anchors.bottom: FriendList.bottom
    anchors.right: FriendList.right
    step: 14
    pixels-scroll: true

  TextEdit
    id: FriendName
    anchors.right: FriendList.right
    anchors.left: FriendList.left
    anchors.top: FriendList.bottom
    margin-right: 3    
    margin-top: 5

  Button
    id: AddFriend
    !text: tr('Adicionar Amigo')
    anchors.right: FriendList.right
    anchors.left: FriendList.left
    anchors.top: prev.bottom
    margin-right: 3    
    margin-top: 3


  BotSwitch
    id: Members
    anchors.left: FriendList.left
    anchors.right: FriendList.right
    anchors.top: FriendList.bottom
    margin-top: 55
    width: 130
    text-align: center
    text: Party Membros       

  HorizontalSeparator
    id: separator
    anchors.right: parent.right
    anchors.left: parent.left
    anchors.bottom: closeButton.top
    margin-bottom: 8    

  Button
    id: closeButton
    !text: tr('Close')
    font: cipsoftFont
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    size: 45 21
    margin-top: 15
    margin-right: 5    

]]))


function siofriendz2(parent)
  if not parent then
    parent = panel
  end
  local listPanelName = "playerList"
  local ui = setupUI(lbSilverLayout([[
Panel
  height: 18

  Button
    id: editList
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    height: 18
    text: Lista de Amigos
    Font: verdana-11px-rounded
    color: #00FFFF
  ]]), parent)
  ui:setId(listPanelName)

  if not storage[listPanelName] then
    storage[listPanelName] = {
      enemyList = {},
      friendList = {},
      blackList = {},
      groupMembers = true,
      outfits = false,
      marks = false
    }
  end
  -- for backward compability
  if not storage[listPanelName].blackList then
    storage[listPanelName].blackList = {}
  end


  rootWidget = g_ui.getRootWidget()
  playerListWindow = g_ui.createWidget('PlayerListsWindow', rootWidget)
  playerListWindow:hide()

  playerListWindow.Members:setOn(storage[listPanelName].groupMembers)
  playerListWindow.Members.onClick = function(widget)
    storage[listPanelName].groupMembers = not storage[listPanelName].groupMembers
    widget:setOn(storage[listPanelName].groupMembers)
  end



  if storage[listPanelName].friendList and #storage[listPanelName].friendList > 0 then
    for _, name in ipairs(storage[listPanelName].friendList) do
      local label = g_ui.createWidget("PlayerName", playerListWindow.FriendList)
      label.remove.onClick = function(widget)
              label:destroy()
        table.removevalue(storage[listPanelName].friendList, label:getText())
      end
      label:setText(name)
    end
  end
 

  playerListWindow.AddFriend.onClick = function(widget)
    local friendName = playerListWindow.FriendName:getText()
    if friendName:len() > 0 and not table.contains(storage[listPanelName].friendList, friendName, true) then
      table.insert(storage[listPanelName].friendList, friendName)
      local label = g_ui.createWidget("PlayerName", playerListWindow.FriendList)
      label.remove.onClick = function(widget)
              label:destroy()
        table.removevalue(storage[listPanelName].friendList, label:getText())
      end
      label:setText(friendName)
      playerListWindow.FriendName:setText('')
    end
  end
  


  ui.editList.onClick = function(widget)
    playerListWindow:show()
    playerListWindow:raise()
    playerListWindow:focus()
  end
  playerListWindow.closeButton.onClick = function(widget)
    playerListWindow:hide()
  end



onCreatureAppear(function(creature)
  if creature:isPlayer() then
  end
end)
end
siofriendz2(hpPanel)












TabBar:addTab("Utilidades", hpPanel6)
        color= UI.Label("by: @Lancelloth",hpPanel6)
        color:setFont("verdana-11px-rounded")
color:setColor("orange")
        UI.Separator(hpPanel6)
        color= UI.Label("Comidas:",hpPanel6)
color:setColor("green")
color:setFont("verdana-11px-rounded")
Panels.Eating(hpPanel6)
        UI.Separator(hpPanel6)
        color= UI.Label("Stamina:",hpPanel6)
    color:setColor("green")
    color:setFont("verdana-11px-rounded")

function staminaItems(parent)
  if not parent then
    parent = panel
  end
  local panelName = "staminaItemsUser"
  local ui = setupUI(lbSilverLayout([[
Panel
  height: 65
  margin-top: 2

  SmallBotSwitch
    id: title
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    text-align: center

  HorizontalScrollBar
    id: scroll1
    anchors.left: parent.left
    anchors.right: parent.horizontalCenter
    anchors.top: title.bottom
    margin-right: 2
    margin-top: 2
    minimum: 0
    maximum: 42
    step: 1
    
  HorizontalScrollBar
    id: scroll2
    anchors.left: parent.horizontalCenter
    anchors.right: parent.right
    anchors.top: prev.top
    margin-left: 2
    minimum: 0
    maximum: 42
    step: 1    

  ItemsRow
    id: items
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: prev.bottom
  ]]), parent)
  ui:setId(panelName)

  if not storage[panelName] then
    storage[panelName] = {
      min = 25,
      max = 40,
    }
  end

  local updateText = function()
    ui.title:setText("" .. storage[panelName].min .. " <= stamina >= " .. storage[panelName].max .. "")  
  end
 
  ui.scroll1.onValueChange = function(scroll, value)
    storage[panelName].min = value
    updateText()
  end
  ui.scroll2.onValueChange = function(scroll, value)
    storage[panelName].max = value
    updateText()
  end
 
  ui.scroll1:setValue(storage[panelName].min)
  ui.scroll2:setValue(storage[panelName].max)
 
  ui.title:setOn(storage[panelName].enabled)
  ui.title.onClick = function(widget)
    storage[panelName].enabled = not storage[panelName].enabled
    widget:setOn(storage[panelName].enabled)
  end
 
  if type(storage[panelName].items) ~= 'table' then
    storage[panelName].items = { 11588 }
  end
 
  for i=1,5 do
    ui.items:getChildByIndex(i).onItemChange = function(widget)
      storage[panelName].items[i] = widget:getItemId()
    end
    ui.items:getChildByIndex(i):setItemId(storage[panelName].items[i])    
  end
 
  macro(500, function()
    if not storage[panelName].enabled or stamina() / 60 < storage[panelName].min or stamina() / 60 > storage[panelName].max then
      return
    end
    local candidates = {}
    for i, item in pairs(storage[panelName].items) do
      if item >= 100 then
        table.insert(candidates, item)
      end
    end
    if #candidates == 0 then
      return
    end    
    use(candidates[math.random(1, #candidates)])
  end)
end
staminaItems(hpPanel6)



        UI.Separator(hpPanel6)


        color= UI.Label("Drop itens:",hpPanel6)
color:setColor("green")
color:setFont("verdana-11px-rounded")

if type(storage.dropItems) ~= "table" then
  storage.dropItems = {283, 284, 285}
end

local foodContainer = UI.Container(function(widget, items)
  storage.dropItems = items
end, true, hpPanel6)
foodContainer:setHeight(35)
foodContainer:setItems(storage.dropItems)

macro(1000, "Drop Itens", function()
  if not storage.dropItems[1] then return end
  if TargetBot and TargetBot.isActive() then return end -- pause when attacking
  for _, container in pairs(g_game.getContainers()) do
    for __, item in ipairs(container:getItems()) do
      for i, dropItem in ipairs(storage.dropItems) do
        if item:getId() == dropItem.id then
          if item:isStackable() then
            return g_game.move(item, player:getPosition(), item:getCount())
          else
            return g_game.move(item, player:getPosition(), dropItem.count) -- count is also subtype
          end
        end
      end
    end
  end
end, hpPanel6)









TabBar:addTab("Equip", hpPanel7)
        color= UI.Label("by: @Lancelloth",hpPanel7)
        color:setFont("verdana-11px-rounded")
color:setColor("orange")
        UI.Separator(hpPanel7)
        color= UI.Label("Equipar:",hpPanel7)
color:setColor("green")
color:setFont("verdana-11px-rounded")
Panels.AutoEquip(hpPanel7)
        UI.Separator(hpPanel7)
Panels.AutoEquip(hpPanel7)
        UI.Separator(hpPanel7)


        UI.Separator(hpPanel7)




-- Optional coordination of existing gear moves. Emergency Cure/Fuga item
-- actions intentionally remain outside this inventory gate.
local function lbGearDispatch(operation, fn, ...)
  local gate = Lancelloth and Lancelloth.InventoryGate
  if gate and gate.isEnabled and gate.isEnabled() then
    return gate.dispatch("equipment", operation, 300, fn, ...)
  end
  return fn(...)
end

function jewelleryEquip(parent)
  if not parent then
    parent = panel
  end
  panelName = "jewelleryEquipper"
  local ui = setupUI(lbSilverLayout([[
Panel
  height: 130
  margin-top: 2

  BotItem
    id: ringId
    anchors.left: parent.left
    anchors.top: parent.top

  SmallBotSwitch
    id: ringSwitch
    anchors.left: ringId.right
    anchors.right: parent.right
    anchors.top: parent.top
    text-align: center
    text: Equipe Anel
    margin-left: 3
    margin-right: 45

  SmallBotSwitch
    id: valueRing
    anchors.left: ringSwitch.right
    anchors.right: parent.right
    anchors.top: parent.top
    text-align: center
    text: Mana
    margin-left: 3
    margin-right: 0  

  BotLabel
    id: ringTitle
    anchors.left: ringId.right
    anchors.right: parent.right
    anchors.top: ringId.verticalCenter
    text-align: center

  HorizontalScrollBar
    id: ringScroll1
    anchors.left: parent.left
    anchors.right: parent.horizontalCenter
    anchors.top: ringId.bottom
    margin-right: 2
    margin-top: 2
    minimum: 0
    maximum: 100
    step: 1
    
  HorizontalScrollBar
    id: ringScroll2
    anchors.left: parent.horizontalCenter
    anchors.right: parent.right
    anchors.top: prev.top
    margin-left: 2
    minimum: 0
    maximum: 100
    step: 1
    
  BotItem
    id: ammyId
    anchors.left: parent.left
    anchors.top: ringScroll1.bottom
    margin-top: 5

  SmallBotSwitch
    id: ammySwitch
    anchors.left: ammyId.right
    anchors.right: parent.right
    anchors.top: ringScroll2.bottom
    text-align: center
    text: Equipe Amuleto
    margin-top: 5
    margin-left: 3
    margin-right: 45

  SmallBotSwitch
    id: valueAmmy
    anchors.left: ammySwitch.right
    anchors.right: parent.right
    anchors.top: ringScroll2.bottom
    text-align: center
    text: Mana
    margin-top: 5
    margin-left: 3

  BotLabel
    id: ammyTitle
    anchors.left: ammyId.right
    anchors.right: parent.right
    anchors.top: ammyId.verticalCenter
    text-align: center

  HorizontalScrollBar
    id: ammyScroll1
    anchors.left: parent.left
    anchors.right: parent.horizontalCenter
    anchors.top: ammyId.bottom
    margin-right: 2
    margin-top: 2
    minimum: 0
    maximum: 100
    step: 1
    
  HorizontalScrollBar
    id: ammyScroll2
    anchors.left: parent.horizontalCenter
    anchors.right: parent.right
    anchors.top: prev.top
    margin-left: 2
    minimum: 0
    maximum: 100
    step: 1

  Button
    id: resetDefault
    anchors.top: ammyScroll2.bottom
    anchors.left: parent.left
    anchors.right: parent.horizontalCenter
    margin-top: 8
    margin-left: 2
    text: Reset Default
    
  SmallBotSwitch
    id: pzCheck
    anchors.top: ammyScroll2.bottom
    anchors.left: resetDefault.right
    anchors.bottom: resetDefault.bottom
    anchors.right: parent.right
    margin-top: 8
    margin-right: 2
    margin-left: 1
    text: Ignorar na PZ

  ]]), parent)
  ui:setId(panelName)
  if not storage[panelName] or not storage[panelName].ringId or not storage[panelName].ammyId then
    storage[panelName] = {
      pzCheck = true,
      ringSwitch = true,
      ammySwitch = true,
      ringId = 3048,
      ammyId = 3081,
      ringMin = 30,
      ringMax = 80,
      ammyMin = 30,
      ammyMax = 80,
      valueAmmy = false,
      valueRing = false,
      ringValue = "HP",
      ammyValue = "HP"
    }
  end


  ui.ringSwitch:setOn(storage[panelName].ringEnabled)
  ui.ringSwitch.onClick = function(widget)
    storage[panelName].ringEnabled = not storage[panelName].ringEnabled
    widget:setOn(storage[panelName].ringEnabled)
  end
  ui.ammySwitch:setOn(storage[panelName].ammyEnabled)
  ui.ammySwitch.onClick = function(widget)
    storage[panelName].ammyEnabled = not storage[panelName].ammyEnabled
    widget:setOn(storage[panelName].ammyEnabled)
  end
  ui.pzCheck:setOn(storage[panelName].pzCheck)
  ui.pzCheck.onClick = function(widget)
    storage[panelName].pzCheck = not storage[panelName].pzCheck
    widget:setOn(storage[panelName].pzCheck)
  end

  local updateRingText = function()
    ui.ringTitle:setText("" .. storage[panelName].ringMin .. "% <= " .. storage[panelName].ringValue .. " >= " .. storage[panelName].ringMax .. "%")
    ui.ringTitle:setColor("pink")
    ui.ringTitle:setFont("verdana-11px-rounded")
  end
  local updateAmmyText = function()
    ui.ammyTitle:setText("" .. storage[panelName].ammyMin .. "% <= " .. storage[panelName].ammyValue .. " >= " .. storage[panelName].ammyMax .. "%") 
    ui.ammyTitle:setColor("pink")
    ui.ammyTitle:setFont("verdana-11px-rounded")  
  end

  ui.valueRing:setOn(storage[panelName].valueRing)
  ui.valueRing.onClick = function(widget)
    storage[panelName].valueRing = not storage[panelName].valueRing
    widget:setOn(storage[panelName].valueRing)
    if storage[panelName].valueRing then
      storage[panelName].ringValue = "MP"
    else
      storage[panelName].ringValue = "HP"
    end
    updateRingText()
  end
  ui.valueAmmy:setOn(storage[panelName].valueAmmy)
  ui.valueAmmy.onClick = function(widget)
    storage[panelName].valueAmmy = not storage[panelName].valueAmmy
    widget:setOn(storage[panelName].valueAmmy)
    if storage[panelName].valueAmmy then
      storage[panelName].ammyValue = "MP"
    else
      storage[panelName].ammyValue = "HP"
    end
    updateAmmyText()
  end
 
  ui.ringScroll1.onValueChange = function(scroll, value)
    storage[panelName].ringMin = value
    updateRingText()
  end
  ui.ringScroll2.onValueChange = function(scroll, value)
    storage[panelName].ringMax = value
    updateRingText()
  end
  ui.ammyScroll1.onValueChange = function(scroll, value)
    storage[panelName].ammyMin = value
    updateAmmyText()
  end
  ui.ammyScroll2.onValueChange = function(scroll, value)
    storage[panelName].ammyMax = value
    updateAmmyText()
  end  
  ui.ringId.onItemChange = function(widget)
    storage[panelName].ringId = widget:getItemId()
  end
  ui.ammyId.onItemChange = function(widget)
    storage[panelName].ammyId = widget:getItemId()
  end


  ui.ringScroll1:setValue(storage[panelName].ringMin)
  ui.ringScroll2:setValue(storage[panelName].ringMax)
  ui.ammyScroll1:setValue(storage[panelName].ammyMin)
  ui.ammyScroll2:setValue(storage[panelName].ammyMax)  
  ui.ringId:setItemId(storage[panelName].ringId)
  ui.ammyId:setItemId(storage[panelName].ammyId)

  local defaultRing
  local defaultAmmy
  local ringToEquip
  local ammyToEquip


  -- basic ring check
  function defaultRingFind()
    if storage[panelName].ringEnabled then
      if getFinger() and (getFinger():getId() ~= storage[panelName].ringId and getFinger():getId() ~= getActiveItemId(storage[panelName].ringId)) then
        defaultRing = getFinger():getId()
      else
        defaultRing = false
      end
    end
  end
  defaultRingFind()

  -- basic amulet check
  function defaultAmmyFind()
    if storage[panelName].ammyEnabled then
      if getNeck() and (getNeck():getId() ~= storage[panelName].ammyId and getNeck():getId() ~= getActiveItemId(storage[panelName].ammyId)) then
        defaultAmmy = getNeck():getId()
      else
        defaultAmmy = false
      end
    end
  end
  defaultAmmyFind()
  
  ui.resetDefault.onClick = function(widget)
    defaultRingFind()
    defaultAmmyFind()
  end

  macro(20, function()
    ammyToEquip = findItem(storage[panelName].ammyId)
    ringToEquip = findItem(storage[panelName].ringId)

    -- basic conditions to met 
    if not storage[panelName].ringEnabled and not storage[panelName].ammyEnabled then return end
    if not storage[panelName].ringEnabled and storage[panelName].ammyEnabled and not ammyToEquip and (not getNeck() or (getNeck():getId() ~= storage[panelName].ammyId and getNeck():getId() ~= getActiveItemId(storage[panelName].ammyId))) then return end
    if storage[panelName].ringEnabled and not storage[panelName].ammyEnabled and not ringToEquip and (not getFinger() or (getFinger():getId() ~= storage[panelName].ringId and getFinger():getId() ~= getActiveItemId(storage[panelName].ringId))) then return end

    -- ring unequip conditions
    if storage[panelName].ringEnabled and getFinger() and getFinger():getId() == getActiveItemId(storage[panelName].ringId) and ((storage[panelName].pzCheck and isInPz()) or (not storage[panelName].valueRing and hppercent() >= storage[panelName].ringMax) or (storage[panelName].valueRing and manapercent() >= storage[panelName].ringMax)) then
      if defaultRing then
        local item = findItem(defaultRing)
        if item then lbGearDispatch("restore_ring", moveToSlot, item, SlotFinger, 1) end
      else
        for _,container in pairs(getContainers()) do
          if container:getItemsCount() < container:getCapacity() and not container.lootContainer then
            lbGearDispatch("unequip_ring", g_game.move, getFinger(), container:getSlotPosition(container:getItemsCount()), 1)
            return
          end
        end
      end
    end

    -- amulet unequip conditions
    if storage[panelName].ammyEnabled and getNeck() and getNeck():getId() == getActiveItemId(storage[panelName].ammyId) and ((storage[panelName].pzCheck and isInPz()) or (not storage[panelName].valueAmmy and hppercent() >= storage[panelName].ammyMax) or (storage[panelName].valueAmmy and manapercent() >= storage[panelName].ammyMax)) then
      if defaultAmmy then
        local item = findItem(defaultAmmy)
        if item then lbGearDispatch("restore_amulet", moveToSlot, item, SlotNeck, 1) end
      else
        for _,container in pairs(getContainers()) do
          if container:getItemsCount() < container:getCapacity() and not container.lootContainer then
            lbGearDispatch("unequip_amulet", g_game.move, getNeck(), container:getSlotPosition(container:getItemsCount()), 1)
            return
          end
        end
      end
    end

    -- ring equip conditions
    if storage[panelName].ringEnabled and (not getFinger() or getFinger():getId() ~= getActiveItemId(storage[panelName].ringId)) and (not storage[panelName].pzCheck or not isInPz()) and ((not storage[panelName].valueRing and hppercent() <= storage[panelName].ringMin) or (storage[panelName].valueRing and manapercent() <= storage[panelName].ringMin)) then
      if ringToEquip then lbGearDispatch("equip_ring", moveToSlot, ringToEquip, SlotFinger, 1) end
    end
    -- amulet equip conditions
    if storage[panelName].ammyEnabled and (not getNeck() or getNeck():getId() ~= getActiveItemId(storage[panelName].ammyId)) and (not storage[panelName].pzCheck or not isInPz()) and ((not storage[panelName].valueAmmy and hppercent() <= storage[panelName].ammyMin) or (storage[panelName].valueAmmy and manapercent() <= storage[panelName].ammyMin)) then
      if ammyToEquip then lbGearDispatch("equip_amulet", moveToSlot, ammyToEquip, SlotNeck, 1) end
    end
  end)
  -- end of function
end
jewelleryEquip(hpPanel7)












        color= UI.Label("Trocar arma Distancia / Perto:",hpPanel5)
color:setColor("green")
color:setFont("verdana-11px-rounded")

macro(100, "Trocar arma, Dist/perto", "shift+s", function()
distancia = tonumber(storage.dist)
perto = tonumber(storage.melee)
  if not g_game.isAttacking() then return end
  targett = g_game.getAttackingCreature()
    if getDistanceBetween(pos(),targett:getPosition())>1 then
        if distancia and distancia > 0 then lbGearDispatch("weapon", moveToSlot, distancia, SlotLeft) end
  else
        if perto and perto > 0 then lbGearDispatch("weapon", moveToSlot, perto, SlotLeft) end
    end
end,hpPanel5)

-- Native item selectors; retain the existing storage keys and numeric ID contract.
do
  local weapons = setupUI(lbSilverLayout([[
Panel
  height: 52
  margin-top: 2

  Label
    id: rangedLabel
    text: Distancia
    font: verdana-11px-rounded
    color: #00FFFF
    text-align: center
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.horizontalCenter
    height: 15

  Label
    id: meleeLabel
    text: Perto
    font: verdana-11px-rounded
    color: #00FFFF
    text-align: center
    anchors.top: parent.top
    anchors.left: parent.horizontalCenter
    anchors.right: parent.right
    height: 15

  BotItem
    id: rangedItem
    anchors.top: rangedLabel.bottom
    anchors.horizontalCenter: rangedLabel.horizontalCenter
    margin-top: 2
    tooltip: Arma para alvo a mais de 1 SQM

  BotItem
    id: meleeItem
    anchors.top: meleeLabel.bottom
    anchors.horizontalCenter: meleeLabel.horizontalCenter
    margin-top: 2
    tooltip: Arma para alvo adjacente
]]), hpPanel5)

  local function bindWeaponSlot(slot, key)
    local id = tonumber(storage[key])
    if not id or id < 1 or id > 65535 or id % 1 ~= 0 then id = 0 end
    -- Initialize before binding so loading the panel cannot rewrite legacy values.
    slot:setItemId(id)
    slot.onItemChange = function(widget)
      storage[key] = widget:getItemId()
    end
  end
  bindWeaponSlot(weapons.rangedItem, "dist")
  bindWeaponSlot(weapons.meleeItem, "melee")
end

        UI.Separator(hpPanel5)
        color= UI.Label("Atacar usando item:",hpPanel5)
        color:setFont("verdana-11px-rounded")
color:setColor("green")

function kill(parent)
  if not parent then
    parent = panel
  end
local panelName = "killSteal"
local ui = setupUI(lbSilverLayout([[
Panel
  height: 50
  margin-top: 2

  BotItem
    id: item
    anchors.top: parent.top
    anchors.left: parent.left
    margin-top: 2
    
  BotSwitch
    id: title
    anchors.top: parent.top
    anchors.left: item.right
    anchors.bottom: item.verticalCenter
    text-align: center
    !text: tr('Ativar')
    margin-left: 2
    width: 90
  
  Button
    id: Target
    anchors.top: item.top
    anchors.left: title.right
    anchors.right: parent.right
    anchors.bottom: item.verticalCenter
    margin-left: 3
    text-align: center
    !text: tr('Trocar')
    color: #00FFFF
    font: verdana-11px-rounded
  
  BotLabel
    id: help
    anchors.top: item.verticalCenter
    anchors.left: item.right
    anchors.right: parent.right
    anchors.bottom: item.bottom
    text-align: center
    margin-left: 2

  HorizontalScrollBar
    id: HP
    anchors.top: item.bottom
    anchors.left: parent.left
    anchors.right: parent.right
    margin-top: 3
    minimum: 1
    maximum: 100
    step: 1
    
]]), parent)
ui:setId(panelName)

if not storage[panelName] then
  storage[panelName] = {
      id = 3070,
      enabled = false,
      setting = true,
      hp = 20
  }
end

ui.title:setOn(storage[panelName].enabled)
ui.title.onClick = function(widget)
  storage[panelName].enabled = not storage[panelName].enabled
  widget:setOn(storage[panelName].enabled)
end
local updateHpText = function()
    local desc
    if storage[panelName].setting then
        desc = "Target"
    else
        desc = "inimigo"
    end
    ui.help:setText("Se " .. desc .. " Estiver com HP < " .. storage[panelName].hp .. "%")
  ui.help:setColor("#00FFFF")
  ui.help:setFont("verdana-11px-rounded")
end
updateHpText()
ui.HP.onValueChange = function(scroll, value)
  storage[panelName].hp = value
  updateHpText()
end
ui.item:setItemId(storage[panelName].id)
ui.item.onItemChange = function(widget)
  storage[panelName].id = widget:getItemId()
end
ui.HP:setValue(storage[panelName].hp)

ui.Target.onClick = function(widget)
    storage[panelName].setting = not storage[panelName].setting
    updateHpText()
end

macro(200, function()
 if not storage[panelName].enabled then return end

 if storage[panelName].setting then
    if target() and target():canShoot() and target():getHealthPercent() <= storage[panelName].hp then
        useWith(storage[panelName].id, target())
    end
 else
    for _, spec in pairs(getSpectators()) do
        if spec:isPlayer() and spec:canShoot() and isEnemy(spec:getName()) and spec:getHealthPercent() <= storage[panelName].hp then
            useWith(storage[panelName].id, spec)
        end
    end
 end
end)
end
kill(hpPanel5)

end
end


  PainelsWindow.closeButton.onClick = function(widget)
    PainelsWindow:hide()
  end


  
ui.editPainel.onClick = function(widget)
    PainelsWindow:show()
    PainelsWindow:raise()
    PainelsWindow:focus()
  end
  UI.Separator()

 

-- Training based on the server-provided Ndbo Game/2_HP.lua.
do
  local label = UI.Label("-- [[ TREINO ]] --")
  label:setColor("green")
  UI.Separator()
  UI.Separator()

  local function installTrainer(key)
    if type(storage[key]) ~= "table" then
      storage[key] = {on=false, title="mana%", text="Treinar Mana", min=0, max=90}
    end
    local cfg = storage[key]
    local function validPercent(value, fallback)
      if type(value) ~= "number" or value ~= value or value < 0 or value > 100 then return fallback end
      return value
    end
    cfg.min = validPercent(cfg.min, 0)
    cfg.max = validPercent(cfg.max, 90)
    if type(cfg.text) ~= "string" then cfg.text = "Treinar Mana" end
    cfg.title = "mana%"
    cfg.on = cfg.on == true
    local trainer = macro(200, function()
      if not cfg.on or not cfg.text:match("%S") then return end
      local mp = manapercent()
      -- Both sliders are lower bounds in the server's implementation.
      if cfg.max <= mp and mp >= cfg.min then
        if TargetBot and type(TargetBot.saySpell) == "function" then
          TargetBot.saySpell(cfg.text)
        else
          say(cfg.text)
        end
      end
    end)
    trainer.setOn(cfg.on)
    UI.DualScrollPanel(cfg, function(widget, newParams)
      cfg = newParams
      storage[key] = newParams
      trainer.setOn(cfg.on == true)
    end)
  end

  installTrainer("manatrainer")
  installTrainer("manatrainer2")
end
-- End configurable training

lblInfo= UI.Label("-- [[Dance]] --")
lblInfo:setColor("green")
macro(20, "Dance", function()
    turn(math.random(0, 3))
end)