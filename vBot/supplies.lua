setDefaultTab("Cave")
local panelName = "supplies"
if not SuppliesConfig[panelName] or SuppliesConfig[panelName].item1 then
  SuppliesConfig[panelName] = {
    currentProfile = "Default",
    ["Default"] = {}
  }
end

local function convertOldConfig(config)
  if config and config.items then
    return config
  end -- config is new

  local newConfig = {
    items = {},
    capSwitch = config.capSwitch,
    SoftBoots = config.SoftBoots,
    imbues = config.imbues,
    staminaSwitch = config.staminaSwitch,
    capValue = config.capValue,
    staminaValue = config.staminaValue
  }

  local items = {
    config.item1,
    config.item2,
    config.item3,
    config.item4,
    config.item5,
    config.item6
  }
  local mins = {
    config.item1Min,
    config.item2Min,
    config.item3Min,
    config.item4Min,
    config.item5Min,
    config.item6Min
  }
  local maxes = {
    config.item1Max,
    config.item2Max,
    config.item3Max,
    config.item4Max,
    config.item5Max,
    config.item6Max
  }

  for i, item in ipairs(items) do
    if item > 100 then
      local min = mins[i]
      local max = maxes[i]
      newConfig.items[tostring(item)] = {
        min = min,
        max = max,
        avg = 0
      }
    end
  end

  return newConfig
end

-- convert old configs
for k, profile in pairs(SuppliesConfig[panelName]) do
  if type(profile) == 'table' then
    SuppliesConfig[panelName][k] = convertOldConfig(profile)
  end
end

local currentProfile = SuppliesConfig[panelName].currentProfile
local config = SuppliesConfig[panelName][currentProfile]

-- Lancelloth F3 (R-L03/R-L04, DESIGN §5): resultado da ultima gravacao para o
-- rodape. vBotConfigSave("supply") devolve ok, erro, info (gravacao conferida).
-- sem o modulo (AEGIS F3-1): sem validacao nem gravacao, erro no rodape.
-- AEGIS R4 (F4): pede pelo Lancelloth.get, que nao devolve nada com falha de carga.
local lbSC = Lancelloth and Lancelloth.get and Lancelloth.get("suppliesConfig")
-- F4 (T-L06): Supplies.json que nao abriu (configs.lua); a janela mostra os
-- valores padrao e nada e gravado ate recarregar
local lbOE = lbSC and Lancelloth.openError and Lancelloth.openError.supply
local lbRestoreFail -- erro da ultima tentativa de restaurar
local lbLastSave, lbFieldError, lbSnapshot
local lbHint     -- complemento da dica de Pendente ("Max ajustado para N.")
local lbReverted -- itens cujo Min voltou a 0 ao fechar (dito na abertura seguinte)
local lbMaxTouched = setmetatable({}, { __mode = "k" }) -- linha -> Max ja mudou
local lbRefreshFooter -- definido depois da criacao da janela
local function saveSupply()
  local ok, err, info = vBotConfigSave("supply")
  lbLastSave = { ok = ok == true, hhmm = os.date("%H:%M"), err = err, info = info }
  if lbRefreshFooter then lbRefreshFooter() end
  return ok == true
end

saveSupply()

if not config then
  for k, v in pairs(SuppliesConfig[panelName]) do
    if type(v) == "table" then
      SuppliesConfig[panelName].currentProfile = k
      config = SuppliesConfig[panelName][k]
      break
    end
  end
end

function getEmptyItemPanels()
  local panel = SuppliesWindow.items
  local count = 0

  for i, child in ipairs(panel:getChildren()) do
    count = child:getId() == "blank" and count + 1 or count
  end

  return count
end

function deleteFirstEmptyPanel()
  local panel = SuppliesWindow.items

  for i, child in ipairs(panel:getChildren()) do
    if child:getId() == "blank" then
      child:destroy()
      break
    end
  end
end

function clearEmptyPanels()
  local panel = SuppliesWindow.items

  if panel:getChildCount() > 1 then
    if getEmptyItemPanels() > 1 then
      deleteFirstEmptyPanel()
    end
  end
end

-- Lancelloth F3: borda #ff7b7b no campo culpado (DESIGN §3). setBorderWidth e
-- setBorderColor nao aparecem nos scripts da origem: so sao usados se existirem.
local function lbMark(widget, on)
  local okF, fn = pcall(function() return widget.setBorderWidth and widget.setBorderColor end)
  if not okF or not fn then return end
  pcall(function()
    widget:setBorderWidth(on and 1 or 0)
    if on then widget:setBorderColor("#ff7b7b") end
  end)
end

-- Lancelloth F3 (APOLLO A1): item que nao estava na janela ao abrir e cujo
-- Max segue em 0 sem ter sido mexido; nele o Max acompanha o Min.
local function lbNewUntouched(panel)
  if lbMaxTouched[panel] or panel.max:getValue() ~= 0 then return false end
  return not (lbSnapshot and lbSnapshot.items[tostring(panel.id:getItemId())])
end

-- Lancelloth F3 (T-L07): ao sair do campo Min ou Max, par Min > Max volta ao
-- valor que o campo tinha ao receber o foco; erro no rodape, detalhe na dica.
local function lbGuardPair(panel, field, campo)
  local prev
  local orig = field.onFocusChange
  field.onFocusChange = function(widget, focused, reason)
    if orig then orig(widget, focused, reason) end
    if focused then prev = widget:getValue(); return end
    if panel.id:getItemId() <= 100 then return end
    local minV, maxV = panel.min:getValue(), panel.max:getValue()
    if lbSC.checkPair(minV, maxV) then return end
    if campo == "Min" and lbNewUntouched(panel) then
      panel.max:setText(minV)
      lbHint = lbSC.text.adjusted(minV)
      if lbRefreshFooter then lbRefreshFooter() end
      return
    end
    local volta = prev
    if volta == nil then volta = (campo == "Min") and maxV or minV end
    widget:setText(volta)
    lbFieldError = { lbSC.text.validation(minV, maxV, campo, volta) }
    lbMark(widget, true)
    if lbRefreshFooter then lbRefreshFooter() end
  end
end

function addItemPanel()
  local parent = SuppliesWindow.items
  local childs = parent:getChildCount()
  local panel = UI.createWidget("ItemPanel", parent)
  local item = panel.id
  local min = panel.min
  local max = panel.max
  local avg = panel.avg

  -- Lancelloth F3: validacao Min <= Max e estado Pendente
  if lbSC then
    lbGuardPair(panel, min, "Min")
    lbGuardPair(panel, max, "Max")
    for _, field in ipairs({ min, max, avg }) do
      local orig = field.onValueChange
      field.onValueChange = function(widget, value)
        if orig then orig(widget, value) end
        if field == max then lbMaxTouched[panel] = true end
        if lbSC.checkPair(panel.min:getValue(), panel.max:getValue()) then
          lbMark(panel.min, false); lbMark(panel.max, false)
        end
        if lbRefreshFooter then lbFieldError = nil; lbHint = nil; lbRefreshFooter() end
      end
    end
  end

  panel:setId("blank")
  item:setShowCount(false)

  item.onItemChange = function(widget)
    local id = widget:getItemId()
    local panelId = panel:getId()

    -- empty, verify
    if id < 100 then
      config.items[panelId] = nil
      panel:setId("blank")
      clearEmptyPanels() -- clear empty panels if any
      return
    end

    -- itemId was not changed, ignore
    if tonumber(panelId) == id then
      return
    end

    -- check if isnt already added
    if config[tostring(id)] then
      warn("vBot[Drop Tracker]: Item already added!")
      widget:setItemId(0)
      return
    end

    -- new item id
    config.items[tostring(id)] = config.items[tostring(id)] or {} -- min, max, avg
    panel:setId(id)
    addItemPanel() -- add new panel
  end

  return panel
end

SuppliesWindow = UI.createWindow("SuppliesWindow")
SuppliesWindow:hide()

-- Lancelloth F3: rodape de estado (DESIGN §5), faixa entre a borda e o botao -
-- (147 px, 23 caracteres). So le o estado; nao liga nem desliga nada.
-- F4 (IRIS B1): com "Restaurar backup", a faixa vai ate o botao; com + e -
-- escondidos e sem botao, ate o Close. Nunca ancora em widget escondido.
local lbFooter, lbFooterAnchor
local lbAction -- botao "Restaurar backup" (F4), criado mais abaixo
local LB_FOOTER = "%s\n  anchors.left: parent.left\n  anchors.right: %s\n"
  .. "  anchors.verticalCenter: closeButton.verticalCenter\n  margin-left: 3\n  margin-right: 3\n"
local function lbFooterRight()
  if lbAction then return "lbRestore.left" end
  if not SuppliesWindow.decrement:isVisible() then return "closeButton.left" end
  return "decrement.left"
end
local function lbSetFooter(style, text, tip)
  if not style then
    if lbFooter then lbFooter:destroy(); lbFooter = nil end
    return
  end
  local anchor = lbFooterRight()
  if lbFooter and lbFooterAnchor ~= anchor then lbFooter:destroy(); lbFooter = nil end
  -- IRIS A3: reaproveita o widget trocando o estilo; sem setStyle, recria
  if lbFooter and not pcall(function() lbFooter:setStyle(style) end) then
    lbFooter:destroy(); lbFooter = nil
  end
  if not lbFooter then
    lbFooter = g_ui.loadUIFromString(LB_FOOTER:format(style, anchor), SuppliesWindow)
    lbFooterAnchor = anchor
  end
  lbFooter:setText(text)
  lbFooter:setTooltip(tip or "")
end

-- instantaneo do que a janela mostra (para Pendente)
local function lbReadUI()
  local s = { items = {} }
  for _, panel in ipairs(SuppliesWindow.items:getChildren()) do
    local iid = panel.id:getItemId()
    if iid > 100 then
      s.items[tostring(iid)] = { min = panel.min:getValue(), max = panel.max:getValue(), avg = panel.avg:getValue() }
    end
  end
  if lbSC then
    for _, f in ipairs(lbSC.FLAGS) do s[f] = config[f] end
    for _, f in ipairs(lbSC.VALUES) do s[f] = config[f] end
  end
  return s
end

-- pares Min > Max que a janela mostra agora: os iguais aos de quando a janela
-- abriu (vieram do arquivo) e os que estao sendo digitados (IRIS A1)
local function lbInvalidNow()
  local arquivo, edicao = {}, {}
  for id, e in pairs(lbReadUI().items) do
    if not lbSC.checkPair(e.min, e.max) then
      local b = { profile = SuppliesConfig[panelName].currentProfile, item = id, min = e.min, max = e.max }
      local antes = lbSnapshot and lbSnapshot.items[id]
      if antes and antes.min == e.min and antes.max == e.max then arquivo[#arquivo + 1] = b
      else edicao[#edicao + 1] = b end
    end
  end
  local porItem = function(a, b) return a.item < b.item end
  table.sort(arquivo, porItem); table.sort(edicao, porItem)
  return arquivo, edicao
end

-- prioridade: modulo ausente > erro ao abrir (F4) > erro de campo > erro de
-- gravacao > par em edicao > par do arquivo > pendente > salvo
lbRefreshFooter = function()
  if not lbSC then
    return lbSetFooter("LbStatusError", "Erro: nao salvou", "Modulos Lancelloth ausentes ("
      .. tostring(Lancelloth and Lancelloth.unavailable) .. "). Nada foi gravado; o arquivo foi mantido.")
  end
  if lbOE then
    if lbOE.restored then return lbSetFooter("LbStatusPending", lbSC.text.restored(lbOE)) end
    if lbRestoreFail then return lbSetFooter("LbStatusError", lbSC.text.restoreFailed(lbRestoreFail)) end
    return lbSetFooter("LbStatusError", lbSC.text.openError(lbOE))
  end
  if lbFieldError then return lbSetFooter("LbStatusError", lbFieldError[1], lbFieldError[2]) end
  if lbLastSave and not lbLastSave.ok then
    return lbSetFooter("LbStatusError", lbSC.text.saveError(lbLastSave.err, lbLastSave.info))
  end
  local arquivo, edicao = lbInvalidNow()
  if #edicao > 0 then return lbSetFooter("LbStatusError", lbSC.text.typing(edicao[1].min, edicao[1].max)) end
  if #arquivo > 0 then return lbSetFooter("LbStatusError", lbSC.text.preexisting(arquivo)) end
  local pend = lbSnapshot and lbSC.diffCount(lbSnapshot, lbReadUI()) or 0
  if pend > 0 then
    local t, tip = lbSC.text.pending(pend)
    if lbHint then tip = lbHint .. " " .. tip end
    return lbSetFooter("LbStatusPending", t, tip)
  end
  if lbLastSave and lbLastSave.ok then
    return lbSetFooter("LbStatusSaved", lbSC.text.saved(lbLastSave.hhmm, lbLastSave.info))
  end
  lbSetFooter(nil)
end

-- ao fechar: par Min > Max criado nesta abertura volta ao valor de quando a
-- janela abriu. Item novo: Max em 0 nao mexido acompanha o Min (APOLLO A1);
-- senao Min volta a 0 (rede de seguranca, D-F3-2), avisado na abertura seguinte.
-- Par igual ao do arquivo fica.
local function lbRevertInvalid()
  if not lbSC then return end
  for _, panel in ipairs(SuppliesWindow.items:getChildren()) do
    local iid = panel.id:getItemId()
    if iid > 100 then
      local minV, maxV = panel.min:getValue(), panel.max:getValue()
      if not lbSC.checkPair(minV, maxV) then
        local antes = lbSnapshot and lbSnapshot.items[tostring(iid)]
        if not antes and lbNewUntouched(panel) then
          panel.max:setText(minV)
        elseif not antes then
          lbReverted = lbReverted or {}
          lbReverted[#lbReverted + 1] = { item = tostring(iid), min = minV, max = maxV }
          panel.min:setText(0)
        elseif antes.min ~= minV or antes.max ~= maxV then
          panel.min:setText(antes.min)
          panel.max:setText(antes.max)
        end
      end
    end
  end
end

-- Lancelloth F4 (T-L06): "Restaurar backup" so com copia .bak valida. + e -
-- ficam escondidos (mexem em valores padrao que nao serao gravados); o botao
-- fica preso ao Close (IRIS B1), e o rodape vai ate ele.
-- Dois cliques: o primeiro so pede confirmacao; o segundo, em ate 5 s, troca.
-- Esconder a janela desarma (IRIS B2).
-- AEGIS F4-1: aviso fora da janela, ja ao carregar
if lbOE then
  warn("Lancelloth: " .. tostring(lbOE.path) .. " nao abriu (" .. tostring(lbOE.err) .. "). Nada do supply sera"
    .. " gravado e o CaveBot vai tratar como falta de suprimento (reabastecer, nao cacar) ate corrigir."
    .. " Abra Supply Settings" .. (lbOE.canRestore and " para restaurar o backup." or " para ver a causa."))
end
local LB_ACTION_SECONDS = 5
local LB_ACTION = "LbFooterAction\n  id: lbRestore\n  anchors.right: closeButton.left\n  width: 112\n"
  .. "  anchors.verticalCenter: closeButton.verticalCenter\n  margin-right: 6\n"
local lbDisarm
if lbOE then
  SuppliesWindow.increment:hide()
  SuppliesWindow.decrement:hide()
end
if lbOE and lbOE.canRestore then
  local armado, geracao = false, 0
  local function desarmar()
    armado = false
    if lbAction then
      lbAction:setText(lbSC.text.ACTION); lbAction:setTooltip(lbSC.text.actionTip(lbOE))
    end
  end
  lbAction = g_ui.loadUIFromString(LB_ACTION, SuppliesWindow)
  desarmar()
  lbDisarm = desarmar
  lbAction.onClick = function()
    if not armado then
      armado, geracao = true, geracao + 1
      local minha = geracao
      lbAction:setText(lbSC.text.CONFIRM); lbAction:setTooltip(lbSC.text.confirmTip(lbOE, LB_ACTION_SECONDS))
      schedule(LB_ACTION_SECONDS * 1000, function() if armado and geracao == minha then desarmar() end end)
      return
    end
    armado = false
    local ok, err = Lancelloth.restoreConfig("supply", true)
    if ok then
      lbRestoreFail = nil
      lbAction:destroy(); lbAction = nil; lbDisarm = nil
    else
      lbRestoreFail = err
      desarmar()
    end
    lbRefreshFooter()
  end
end

UI.Button(
  "Supply Settings",
  function()
    SuppliesWindow:setVisible(not SuppliesWindow:isVisible())
  end
)

-- load settings
local function loadSettings()
  -- panels
  SuppliesWindow.items:destroyChildren()

  for id, data in pairs(config.items) do
    local widget = addItemPanel()
    widget:setId(id)
    widget.id:setItemId(tonumber(id))
    widget.min:setText(data.min)
    widget.max:setText(data.max)
    widget.avg:setText(data.avg)
  end
  addItemPanel() -- add empty panel

  -- switches and values
  SuppliesWindow.capSwitch:setOn(config.capSwitch)
  SuppliesWindow.SoftBoots:setOn(config.SoftBoots)
  SuppliesWindow.imbues:setOn(config.imbues)
  SuppliesWindow.staminaSwitch:setOn(config.staminaSwitch)
  SuppliesWindow.capValue:setText(config.capValue or 0)
  SuppliesWindow.staminaValue:setText(config.staminaValue or 0)
end
loadSettings()

-- save settings
SuppliesWindow.onVisibilityChange = function(widget, visible)
  if visible then
    -- Lancelloth F3: instantaneo ao abrir (Pendente compara com ele)
    lbSnapshot = lbReadUI()
    lbFieldError, lbHint = nil, nil
    if lbSC and lbReverted then
      lbFieldError = { lbSC.text.reverted(lbReverted) }
      lbReverted = nil
    end
    -- par invalido vindo do arquivo: borda nos dois campos (D-F3-1, ATLAS)
    for _, panel in ipairs(lbSC and SuppliesWindow.items:getChildren() or {}) do
      if panel.id:getItemId() > 100 and not lbSC.checkPair(panel.min:getValue(), panel.max:getValue()) then
        lbMark(panel.min, true); lbMark(panel.max, true)
      end
    end
    lbRefreshFooter()
  end
  if not visible then
    if lbDisarm then lbDisarm() end -- Lancelloth F4 (IRIS B2): fechar desarma a confirmacao
    lbRevertInvalid() -- Lancelloth F3 (T-L07): nunca grava par novo Min > Max
    local currentProfile = SuppliesConfig[panelName].currentProfile
    SuppliesConfig[panelName][currentProfile].items = {}
    local parent = SuppliesWindow.items

    -- items
    for i, panel in ipairs(parent:getChildren()) do
      if panel.id:getItemId() > 100 then
        local id = tostring(panel.id:getItemId())
        local min = panel.min:getValue()
        local max = panel.max:getValue()
        local avg = panel.avg:getValue()

        SuppliesConfig[panelName][currentProfile].items[id] = {
          min = min,
          max = max,
          avg = avg
        }
      end
    end

    saveSupply()
    lbSnapshot = lbReadUI()
  end
end

local function refreshProfileList()
  local profiles = SuppliesConfig[panelName]

  SuppliesWindow.profiles:destroyChildren()
  for k, v in pairs(profiles) do
    if type(v) == "table" then
      local label = UI.createWidget("ProfileLabel", SuppliesWindow.profiles)
      label:setText(k)
      label:setTooltip("Click to load this profile. \nDouble click to change the name.")
      label.remove.onClick = function()
        local childs = SuppliesWindow.profiles:getChildCount()
        if childs == 1 then
          return info("vBot[Supplies] You need at least one profile!")
        end
        profiles[k] = nil
        label:destroy()
        saveSupply()
      end
      label.onDoubleClick = function(widget)
        local window =
          modules.client_textedit.show(
          widget,
          {title = "Set Profile Name", description = "Enter a new name for selected profile"}
        )
        schedule(
          50,
          function()
            window:raise()
            window:focus()
          end
        )
      end
      label.onClick = function()
        SuppliesConfig[panelName].currentProfile = label:getText()
        config = SuppliesConfig[panelName][label:getText()]
        loadSettings()
        lbSnapshot = lbReadUI() -- Lancelloth F3: outro perfil, novo instantaneo
        lbFieldError = nil
        saveSupply()
      end
      label.onTextChange = function(widget, text)
        currentProfile = text
        SuppliesConfig[panelName].currentProfile = text
        profiles[text] = profiles[k]
        profiles[k] = nil
        saveSupply()
      end
    end
  end
end
refreshProfileList()

local function setProfileFocus()
  for i, v in ipairs(SuppliesWindow.profiles:getChildren()) do
    local name = v:getText()
    if name == SuppliesConfig[panelName].currentProfile then
      return v:focus()
    end
  end
end
setProfileFocus()

SuppliesWindow.newProfile.onClick = function()
  local n = SuppliesWindow.profiles:getChildCount()
  if n > 6 then
    return info("vBot[Supplies] - max profile count reached!")
  end
  local name = "Profile #" .. n + 1
  SuppliesConfig[panelName][name] = {items = {}}
  refreshProfileList()
  setProfileFocus()
  saveSupply()
end

SuppliesWindow.capSwitch.onClick = function(widget)
  config.capSwitch = not config.capSwitch
  widget:setOn(config.capSwitch)
  if lbRefreshFooter then lbRefreshFooter() end -- Lancelloth F3: Pendente
end

SuppliesWindow.SoftBoots.onClick = function(widget)
  config.SoftBoots = not config.SoftBoots
  widget:setOn(config.SoftBoots)
  if lbRefreshFooter then lbRefreshFooter() end -- Lancelloth F3: Pendente
end

SuppliesWindow.imbues.onClick = function(widget)
  config.imbues = not config.imbues
  widget:setOn(config.imbues)
  if lbRefreshFooter then lbRefreshFooter() end -- Lancelloth F3: Pendente
end

SuppliesWindow.staminaSwitch.onClick = function(widget)
  config.staminaSwitch = not config.staminaSwitch
  widget:setOn(config.staminaSwitch)
  if lbRefreshFooter then lbRefreshFooter() end -- Lancelloth F3: Pendente
end

SuppliesWindow.capValue.onTextChange = function(widget, text)
  local value = tonumber(SuppliesWindow.capValue:getText())
  if not value then
    SuppliesWindow.capValue:setText(0)
    config.capValue = 0
  else
    text = text:match("0*(%d+)")
    config.capValue = text
  end
  if lbRefreshFooter then lbRefreshFooter() end -- Lancelloth F3: Pendente
end

SuppliesWindow.staminaValue.onTextChange = function(widget, text)
  local value = tonumber(SuppliesWindow.staminaValue:getText())
  if not value then
    SuppliesWindow.staminaValue:setText(0)
    config.staminaValue = 0
  else
    text = text:match("0*(%d+)")
    config.staminaValue = text
  end
  if lbRefreshFooter then lbRefreshFooter() end -- Lancelloth F3: Pendente
end

SuppliesWindow.increment.onClick = function(widget)
  for i, panel in ipairs(SuppliesWindow.items:getChildren()) do
    if panel.id:getItemId() > 100 then
      local max = panel.max:getValue()
      local avg = panel.avg:getValue()

      if avg > 0 then
        panel.max:setText(max + avg)
      end
    end
  end
end

SuppliesWindow.decrement.onClick = function(widget)
  for i, panel in ipairs(SuppliesWindow.items:getChildren()) do
    if panel.id:getItemId() > 100 then
      local max = panel.max:getValue()
      local avg = panel.avg:getValue()

      if avg > 0 then
        -- Lancelloth F3 (R-L03): nao fica abaixo do Min (Min >= 0, entao tambem nao abaixo de 0)
        panel.max:setText(math.max(panel.min:getValue(), max - avg))
      end
    end
  end
end

SuppliesWindow.increment.onMouseWheel = function(widget, mousePos, dir)
  if dir == 1 then
    SuppliesWindow.increment.onClick()
  elseif dir == 2 then
    SuppliesWindow.decrement.onClick()
  end
end

SuppliesWindow.decrement.onMouseWheel = SuppliesWindow.increment.onMouseWheel

Supplies = {} -- public functions
Supplies.show = function()
  SuppliesWindow:show()
  SuppliesWindow:raise()
  SuppliesWindow:focus()
end

Supplies.getItemsData = function()
  local t = {}
  -- items
  for i, panel in ipairs(SuppliesWindow.items:getChildren()) do
    if panel.id:getItemId() > 100 then
      local id = tostring(panel.id:getItemId())
      local min = panel.min:getValue()
      local max = panel.max:getValue()
      local avg = panel.avg:getValue()

      t[id] = {
        min = min,
        max = max,
        avg = avg
      }
    end
  end

  return t
end

Supplies.isSupplyItem = function(id)
  local data = Supplies.getItemsData()
  id = tostring(id)

  if data[id] then
    return data[id]
  else
    return false
  end
end

Supplies.hasEnough = function()
  -- Lancelloth F4 (AEGIS F4-1): com o Supplies.json que nao abriu, a memoria
  -- so tem valores padrao (lista vazia). Responder "tem o suficiente" faria o
  -- CaveBot cacar sem pocoes; responde falta, e o SupplyCheck manda reabastecer.
  if lbOE then return { id = "Supplies.json (nao abriu)", amount = 0 } end
  local data = Supplies.getItemsData()

  for id, values in pairs(data) do
    id = tonumber(id)
    local minimum = values.min
    local current = player:getItemsCount(id) or 0

    if current < minimum then
      return {id=id, amount=current}
    end
  end

  return true
end

hasSupplies = Supplies.hasEnough

Supplies.setAverageValues = function(data)
  for id, amount in pairs(data) do
    local widget = SuppliesWindow.items[id]

    if widget then
      widget.avg:setText(amount)
    end
  end
end

Supplies.addSupplyItem = function(id, min, max, avg)
  if not id then
    return
  end

  local widget = addItemPanel()
  widget:setId(id)
  widget.id:setItemId(tonumber(id))
  widget.min:setText(min or 0)
  widget.max:setText(max or 0)
  widget.avg:setText(avg or 0)
end

Supplies.getAdditionalData = function()
  local data = {
    stamina = {enabled = config.staminaSwitch, value = config.staminaValue},
    capacity = {enabled = config.capSwitch, value = config.capValue},
    softBoots = {enabled = config.SoftBoots},
    imbues = {enabled = config.imbues}
  }
  return data
end

Supplies.getFullData = function()
  local data = {
    items = Supplies.getItemsData(),
    additional = Supplies.getAdditionalData()
  }

  return data
end