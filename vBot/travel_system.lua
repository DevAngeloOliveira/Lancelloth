-- Silver Keep: decorate only this file's OTUI literals, preserving native behavior.
if not (Lancelloth and Lancelloth.silverTheme) then pcall(dofile, "/vBot/silver_theme.lua") end
local lbSilverLayout = Lancelloth and Lancelloth.silverTheme and Lancelloth.silverTheme.layout or function(source) return source end

Lancelloth = Lancelloth or {}
if Lancelloth.TravelSystemV2 then return end
setDefaultTab("Tools")
---------------------------------------------------------------------
-- TRAVEL SYSTEM V2 -{LANCELLOTH}-
-- Origem: Guzma Scripts (codigo fornecido pelo usuario).
-- Multi NPC, Auto Learn, CONFIG e Storage
---------------------------------------------------------------------

storage.travelSystemV2 = storage.travelSystemV2 or {}

local travelConfig = storage.travelSystemV2

---------------------------------------------------------------------
-- CONFIGURAÇÕES PADRÃO
---------------------------------------------------------------------

local defaults = {
    enabled = false,
    autoLearn = true,

    npcDistance = 2,

    hiDelay = 300,
    cityDelay = 650,
    yesDelay = 1000,

    npcs = {}
}

for key, value in pairs(defaults) do
    if travelConfig[key] == nil then
        travelConfig[key] = value
    end
end

if type(travelConfig.npcs) ~= "table" then
    travelConfig.npcs = {}
end

---------------------------------------------------------------------
-- FUNÇÕES BÁSICAS
---------------------------------------------------------------------

local function trimTravel(text)
    if not text then
        return ""
    end

    return text:gsub("^%s+", ""):gsub("%s+$", "")
end

local function normalizeTravel(text)
    return trimTravel(text):lower()
end

local function removeFinalPunctuation(text)
    text = trimTravel(text)

    while text:len() > 0 do
        local finalCharacter = text:sub(-1)

        if finalCharacter == "." or
           finalCharacter == ";" or
           finalCharacter == ":" or
           finalCharacter == "!" or
           finalCharacter == "?" then

            text = trimTravel(text:sub(1, -2))
        else
            break
        end
    end

    return text
end

-- Alguns NPCs introduzem a lista com uma frase depois do marcador principal,
-- por exemplo: "Eu posso te levar para os seguintes locais: {Escola, ...}".
-- Esta limpeza mantém somente o nome real do destino e também corrige entradas
-- antigas que tenham sido salvas com o começo da frase.
local travelCityIntroPrefixes = {
    "os seguintes locais:",
    "os seguintes destinos:",
    "seguintes locais:",
    "seguintes destinos:",
    "the following locations:",
    "the following destinations:"
}

local function cleanTravelCityName(cityName)
    cityName = trimTravel(cityName)

    local lowerCityName = cityName:lower()

    for _, prefix in ipairs(travelCityIntroPrefixes) do
        local lowerPrefix = prefix:lower()
        local startPosition, endPosition =
            lowerCityName:find(lowerPrefix, 1, true)

        -- O prefixo só é removido quando está no começo da entrada.
        if startPosition == 1 then
            cityName = trimTravel(cityName:sub(endPosition + 1))
            lowerCityName = cityName:lower()
            break
        end
    end

    cityName = removeFinalPunctuation(cityName)

    -- Remove marcadores visuais usados nos nomes destacados/clicáveis.
    cityName = cityName:gsub("^[%[%{]+", "")
    cityName = cityName:gsub("[%]%}]+$", "")
    cityName = trimTravel(cityName)

    -- Frases ou listas completas nunca podem virar um botão de cidade.
    if cityName:len() == 0 or
       cityName:find(":", 1, true) or
       cityName:find(",", 1, true) then

        return nil
    end

    return cityName
end

local function clearTravelChildren(widget)
    if not widget then
        return
    end

    for _, child in pairs(widget:getChildren()) do
        child:destroy()
    end
end

local function getTravelNpcByName(npcName)
    local normalizedName = normalizeTravel(npcName)

    for _, npc in ipairs(travelConfig.npcs) do
        if normalizeTravel(npc.name) == normalizedName then
            return npc
        end
    end

    return nil
end

-- Busca a criatura pelo nome, mas só aceita correspondência exata.
-- Alguns clientes/customs podem fazer uma busca parcial em
-- getCreatureByName; sem esta confirmação, outro NPC próximo poderia ser
-- confundido com um dos nomes cadastrados no Travel.
local function getExactTravelCreature(npcName)
    local normalizedName = normalizeTravel(npcName)

    if normalizedName:len() == 0 then
        return nil
    end

    local creature = getCreatureByName(npcName)

    if not creature or not creature:getPosition() then
        return nil
    end

    local creatureName = creature:getName()

    if normalizeTravel(creatureName) ~= normalizedName then
        return nil
    end

    return creature
end

local function getTravelNpcIndex(npcConfig)
    for index, npc in ipairs(travelConfig.npcs) do
        if npc == npcConfig then
            return index
        end
    end

    return nil
end

local function travelCityExists(npcConfig, cityName)
    if not npcConfig then
        return false
    end

    local normalizedCity = normalizeTravel(cityName)

    npcConfig.cities = npcConfig.cities or {}

    for _, city in ipairs(npcConfig.cities) do
        if normalizeTravel(city) == normalizedCity then
            return true
        end
    end

    return false
end

local function sortTravelCities(npcConfig)
    if not npcConfig or type(npcConfig.cities) ~= "table" then
        return
    end

    table.sort(npcConfig.cities, function(a, b)
        return normalizeTravel(a) < normalizeTravel(b)
    end)
end

local function createTravelNpc(npcName)
    npcName = trimTravel(npcName)

    if npcName:len() == 0 then
        return nil
    end

    local existingNpc = getTravelNpcByName(npcName)

    if existingNpc then
        return existingNpc
    end

    local npcConfig = {
        name = npcName,
        enabled = true,
        cities = {}
    }

    table.insert(travelConfig.npcs, npcConfig)

    return npcConfig
end

local function addTravelCity(npcConfig, cityName)
    if not npcConfig then
        return false
    end

    cityName = cleanTravelCityName(cityName)

    if not cityName or cityName:len() == 0 then
        return false
    end

    npcConfig.cities = npcConfig.cities or {}

    if travelCityExists(npcConfig, cityName) then
        return false
    end

    table.insert(npcConfig.cities, cityName)
    sortTravelCities(npcConfig)

    return true
end

-- Migração segura: corrige apenas as cidades já armazenadas que tenham vindo
-- com um prefixo de fala do NPC e remove duplicatas geradas por essa correção.
local function cleanStoredTravelCities()
    for _, npcConfig in ipairs(travelConfig.npcs) do
        local cleanedCities = {}
        local seenCities = {}

        for _, savedCityName in ipairs(npcConfig.cities or {}) do
            local cleanedCityName = cleanTravelCityName(savedCityName)

            if cleanedCityName then
                local normalizedCityName = normalizeTravel(cleanedCityName)

                if not seenCities[normalizedCityName] then
                    seenCities[normalizedCityName] = true
                    table.insert(cleanedCities, cleanedCityName)
                end
            end
        end

        npcConfig.cities = cleanedCities
        sortTravelCities(npcConfig)
    end
end

cleanStoredTravelCities()

---------------------------------------------------------------------
-- FALA COM NPC
---------------------------------------------------------------------

local function travelNpcTalk(text)
    text = trimTravel(text)

    if text:len() == 0 then
        return
    end

    if g_game.getClientVersion() >= 810 then
        g_game.talkChannel(11, 0, text)
    else
        say(text)
    end
end

---------------------------------------------------------------------
-- BOTÃO PRINCIPAL
---------------------------------------------------------------------

local travelPanel = setupUI(lbSilverLayout([[
Panel
  height: 20
  margin-top: 2

  BotSwitch
    id: title
    anchors.top: parent.top
    anchors.left: parent.left
    text-align: center
    width: 130
    height: 17
    text: TRAVEL SYSTEM
    font: cipsoftFont

  Button
    id: settings
    anchors.top: title.top
    anchors.left: title.right
    anchors.right: parent.right
    margin-left: 3
    height: 17
    text: CONFIG
    font: cipsoftFont
]]))

---------------------------------------------------------------------
-- ENTRADA DA LISTA DE NPC
---------------------------------------------------------------------

local npcEntryStyle = [[
UIWidget
  height: 24
  focusable: true
  background-color: alpha

  Label
    id: name
    anchors.left: parent.left
    anchors.right: remove.left
    anchors.verticalCenter: parent.verticalCenter
    margin-left: 6
    margin-right: 4
    color: white
    font: verdana-11px-rounded

  Button
    id: remove
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    margin-right: 4
    width: 24
    height: 20
    text: X
    color: #FF4040
    font: verdana-11px-rounded
    tooltip: Excluir NPC

  $focus:
    background-color: #444444
]]

---------------------------------------------------------------------
-- ENTRADA DA LISTA DE CIDADES
---------------------------------------------------------------------

local cityEntryStyle = [[
UIWidget
  height: 24
  focusable: true
  background-color: alpha

  Label
    id: name
    anchors.left: parent.left
    anchors.right: remove.left
    anchors.verticalCenter: parent.verticalCenter
    margin-left: 6
    margin-right: 4
    color: white
    font: verdana-11px-rounded

  Button
    id: remove
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    margin-right: 4
    width: 24
    height: 20
    text: X
    color: #FF4040
    font: verdana-11px-rounded
    tooltip: Excluir cidade

  $focus:
    background-color: #444444
]]

---------------------------------------------------------------------
-- BOTÃO DA JANELA DE VIAGEM
---------------------------------------------------------------------

local travelButtonStyle = [[
Button
  height: 25
  margin-top: 2
  margin-left: 2
  margin-right: 14
  color: white
  font: verdana-11px-rounded
]]

---------------------------------------------------------------------
-- JANELA CONFIG
---------------------------------------------------------------------

local travelConfigWindow = setupUI(lbSilverLayout([[
MainWindow
  id: travelConfigWindow
  text: Travel System -{LANCELLOTH}-
  font: sans-bold-16px
  color: #9D00FF
  size: 650 450
  anchors.centerIn: parent

  Label
    id: npcTitle
    anchors.top: parent.top
    anchors.left: parent.left
    margin-top: 10
    margin-left: 12
    width: 275
    height: 26
    text: NPCS
    text-align: center
    color: #9D00FF
    font: cipsoftFont
    background-color: #303030

  Label
    id: cityTitle
    anchors.top: parent.top
    anchors.right: parent.right
    margin-top: 10
    margin-right: 12
    width: 330
    height: 26
    text: CIDADES
    text-align: center
    color: #9D00FF
    font: cipsoftFont
    background-color: #303030

  TextList
    id: npcList
    anchors.top: npcTitle.bottom
    anchors.left: npcTitle.left
    margin-top: 5
    width: 260
    height: 270
    padding-right: 4
    vertical-scrollbar: npcScroll

  VerticalScrollBar
    id: npcScroll
    anchors.top: npcList.top
    anchors.bottom: npcList.bottom
    anchors.left: npcList.right
    margin-left: 2
    width: 12
    step: 24
    pixels-scroll: true

  TextList
    id: cityList
    anchors.top: cityTitle.bottom
    anchors.left: cityTitle.left
    margin-top: 5
    width: 315
    height: 270
    padding-right: 4
    vertical-scrollbar: cityScroll

  VerticalScrollBar
    id: cityScroll
    anchors.top: cityList.top
    anchors.bottom: cityList.bottom
    anchors.left: cityList.right
    margin-left: 2
    width: 12
    step: 24
    pixels-scroll: true

  Label
    id: npcInputLabel
    anchors.top: npcList.bottom
    anchors.left: npcList.left
    margin-top: 10
    text: Nome do NPC
    color: white
    font: cipsoftFont

  TextEdit
    id: npcInput
    anchors.top: npcInputLabel.bottom
    anchors.left: npcList.left
    margin-top: 3
    width: 198
    height: 23
    background-color: #202020

  Button
    id: addNpc
    anchors.top: npcInput.top
    anchors.left: npcInput.right
    margin-left: 6
    width: 56
    height: 23
    text: ADD
    font: cipsoftFont

  Label
    id: cityInputLabel
    anchors.top: cityList.bottom
    anchors.left: cityList.left
    margin-top: 10
    text: Nome da cidade
    color: white
    font: cipsoftFont

  TextEdit
    id: cityInput
    anchors.top: cityInputLabel.bottom
    anchors.left: cityList.left
    margin-top: 3
    width: 250
    height: 23
    background-color: #202020

  Button
    id: addCity
    anchors.top: cityInput.top
    anchors.left: cityInput.right
    margin-left: 6
    width: 59
    height: 23
    text: ADD
    font: cipsoftFont

  CheckBox
    id: autoLearn
    anchors.left: parent.left
    anchors.bottom: separator.top
    margin-left: 12
    margin-bottom: 10
    text: Aprender cidades automaticamente
    font: cipsoftFont

  HorizontalSeparator
    id: separator
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: closeButton.top
    margin-left: 10
    margin-right: 10
    margin-bottom: 6

  Button
    id: closeButton
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    margin-right: 6
    margin-bottom: 5
    width: 65
    height: 23
    text: FECHAR
    font: cipsoftFont
]]), g_ui.getRootWidget())

travelConfigWindow:hide()

---------------------------------------------------------------------
-- JANELA DE DESTINOS
---------------------------------------------------------------------

local travelDestinationWindow = setupUI(lbSilverLayout([[
MainWindow
  id: travelDestinationWindow
  text: Travel System
  font: sans-bold-16px
  color: #9D00FF
  size: 300 390
  anchors.centerIn: parent

  Label
    id: npcName
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    margin-top: 8
    margin-left: 10
    margin-right: 10
    height: 26
    text: NPC
    text-align: center
    color: #9D00FF
    font: cipsoftFont
    background-color: #303030

  TextList
    id: cityList
    anchors.top: npcName.bottom
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: separator.top
    margin-top: 7
    margin-left: 10
    margin-right: 10
    margin-bottom: 7
    vertical-scrollbar: cityScroll

  VerticalScrollBar
    id: cityScroll
    anchors.top: cityList.top
    anchors.bottom: cityList.bottom
    anchors.right: cityList.right
    margin-right: 2
    width: 12
    step: 25
    pixels-scroll: true

  HorizontalSeparator
    id: separator
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: closeButton.top
    margin-left: 10
    margin-right: 10
    margin-bottom: 6

  Button
    id: closeButton
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    margin-right: 6
    margin-bottom: 5
    width: 65
    height: 23
    text: FECHAR
    font: cipsoftFont
]]), g_ui.getRootWidget())

travelDestinationWindow:hide()

---------------------------------------------------------------------
-- ESTADO DO MÓDULO
---------------------------------------------------------------------

local selectedNpc = nil
local nearbyNpc = nil
local manuallyClosedNpc = nil
local travelInProgress = false

local editingNpc = nil
local editingCityIndex = nil

---------------------------------------------------------------------
-- DECLARAÇÕES ANTECIPADAS
---------------------------------------------------------------------

local refreshNpcList
local refreshCityList
local refreshDestinationList

---------------------------------------------------------------------
-- ATUALIZAR LISTA DE CIDADES DO CONFIG
---------------------------------------------------------------------

refreshCityList = function()
    clearTravelChildren(travelConfigWindow.cityList)

    if not selectedNpc then
        travelConfigWindow.cityTitle:setText("CIDADES")
        return
    end

    selectedNpc.cities = selectedNpc.cities or {}

    travelConfigWindow.cityTitle:setText(
        "CIDADES - " ..
        selectedNpc.name ..
        " (" ..
        #selectedNpc.cities ..
        ")"
    )

    for cityIndex, cityName in ipairs(selectedNpc.cities) do
        local currentIndex = cityIndex
        local currentName = cityName

        local entry = setupUI(
            cityEntryStyle,
            travelConfigWindow.cityList
        )

        entry.name:setText(currentName)

        entry.onClick = function(widget)
            widget:focus()
        end

        entry.onDoubleClick = function()
            editingCityIndex = currentIndex
            travelConfigWindow.cityInput:setText(currentName)
            travelConfigWindow.addCity:setText("SALVAR")
        end

        entry.remove.onClick = function()
            if not selectedNpc then
                return
            end

            table.remove(selectedNpc.cities, currentIndex)

            editingCityIndex = nil
            travelConfigWindow.cityInput:clearText()
            travelConfigWindow.addCity:setText("ADD")

            refreshCityList()

            if nearbyNpc == selectedNpc then
                refreshDestinationList(selectedNpc)
            end
        end
    end
end

---------------------------------------------------------------------
-- ATUALIZAR LISTA DE NPCS
---------------------------------------------------------------------

refreshNpcList = function()
    clearTravelChildren(travelConfigWindow.npcList)

    for _, npcConfig in ipairs(travelConfig.npcs) do
        local currentNpc = npcConfig

        local entry = setupUI(
            npcEntryStyle,
            travelConfigWindow.npcList
        )

        entry.name:setText(currentNpc.name)

        entry.onClick = function(widget)
            selectedNpc = currentNpc
            editingCityIndex = nil

            travelConfigWindow.cityInput:clearText()
            travelConfigWindow.addCity:setText("ADD")

            widget:focus()
            refreshCityList()
        end

        entry.onDoubleClick = function()
            editingNpc = currentNpc
            travelConfigWindow.npcInput:setText(currentNpc.name)
            travelConfigWindow.addNpc:setText("SALVAR")
        end

        entry.remove.onClick = function()
            local npcIndex = getTravelNpcIndex(currentNpc)

            if npcIndex then
                table.remove(travelConfig.npcs, npcIndex)
            end

            if selectedNpc == currentNpc then
                selectedNpc = nil
            end

            if nearbyNpc == currentNpc then
                nearbyNpc = nil
                travelDestinationWindow:hide()
            end

            editingNpc = nil
            editingCityIndex = nil

            travelConfigWindow.npcInput:clearText()
            travelConfigWindow.cityInput:clearText()

            travelConfigWindow.addNpc:setText("ADD")
            travelConfigWindow.addCity:setText("ADD")

            refreshNpcList()
            refreshCityList()
        end
    end
end

---------------------------------------------------------------------
-- REALIZAR VIAGEM
---------------------------------------------------------------------

local function executeTravel(cityName)
    if travelInProgress then
        return
    end

    travelInProgress = true
    travelDestinationWindow:hide()

    say("hi")

    schedule(travelConfig.cityDelay, function()
        travelNpcTalk(cityName)
    end)

    schedule(travelConfig.yesDelay, function()
        travelNpcTalk("yes")
    end)

    schedule(travelConfig.yesDelay + 1200, function()
        travelInProgress = false
    end)
end

---------------------------------------------------------------------
-- ATUALIZAR JANELA DE DESTINOS
---------------------------------------------------------------------

refreshDestinationList = function(npcConfig)
    clearTravelChildren(travelDestinationWindow.cityList)

    if not npcConfig then
        travelDestinationWindow.npcName:setText("NPC")
        return
    end

    travelDestinationWindow.npcName:setText(npcConfig.name)

    npcConfig.cities = npcConfig.cities or {}

    if #npcConfig.cities == 0 then
        local emptyButton = setupUI(
            travelButtonStyle,
            travelDestinationWindow.cityList
        )

        emptyButton:setText("Aguardando lista do NPC...")
        emptyButton:setEnabled(false)

        return
    end

    for _, cityName in ipairs(npcConfig.cities) do
        local currentCity = cityName

        local cityButton = setupUI(
            travelButtonStyle,
            travelDestinationWindow.cityList
        )

        cityButton:setText(currentCity)

        cityButton.onClick = function()
            executeTravel(currentCity)
        end
    end
end

---------------------------------------------------------------------
-- ATIVAR E DESATIVAR
---------------------------------------------------------------------

travelPanel.title:setOn(travelConfig.enabled)

travelPanel.title.onClick = function(widget)
    travelConfig.enabled = not travelConfig.enabled
    widget:setOn(travelConfig.enabled)

    if not travelConfig.enabled then
        nearbyNpc = nil
        manuallyClosedNpc = nil
        travelDestinationWindow:hide()
    end
end

---------------------------------------------------------------------
-- ABRIR CONFIG
---------------------------------------------------------------------

travelPanel.settings.onClick = function()
    if travelConfigWindow:isVisible() then
        travelConfigWindow:hide()
        return
    end

    refreshNpcList()
    refreshCityList()

    travelConfigWindow:show()
    travelConfigWindow:raise()
    travelConfigWindow:focus()
end

travelConfigWindow.closeButton.onClick = function()
    travelConfigWindow:hide()
end

travelDestinationWindow.closeButton.onClick = function()
    if nearbyNpc then
        manuallyClosedNpc = normalizeTravel(nearbyNpc.name)
    end

    travelDestinationWindow:hide()
end

---------------------------------------------------------------------
-- ADICIONAR OU EDITAR NPC
---------------------------------------------------------------------

travelConfigWindow.addNpc.onClick = function()
    local npcName = trimTravel(
        travelConfigWindow.npcInput:getText()
    )

    if npcName:len() == 0 then
        return warn("Digite o nome do NPC.")
    end

    local addedNpc = nil

    if editingNpc then
        local duplicateNpc = getTravelNpcByName(npcName)

        if duplicateNpc and duplicateNpc ~= editingNpc then
            return warn("Já existe um NPC com esse nome.")
        end

        editingNpc.name = npcName
        selectedNpc = editingNpc
        editingNpc = nil

        travelConfigWindow.addNpc:setText("ADD")
    else
        selectedNpc = createTravelNpc(npcName)
        addedNpc = selectedNpc
    end

    travelConfigWindow.npcInput:clearText()

    refreshNpcList()
    refreshCityList()

    -- Ao adicionar um NPC próximo, inicia a conversa para que o Auto Learn
    -- capture imediatamente a lista de cidades enviada por ele.
    if addedNpc and travelConfig.autoLearn then
        local npcCreature = getExactTravelCreature(addedNpc.name)

        if npcCreature and npcCreature:getPosition() and
           getDistanceBetween(pos(), npcCreature:getPosition()) <= travelConfig.npcDistance then

            schedule(150, function()
                local refreshedNpc = getExactTravelCreature(addedNpc.name)

                if refreshedNpc and refreshedNpc:getPosition() and
                   getDistanceBetween(pos(), refreshedNpc:getPosition()) <= travelConfig.npcDistance then

                    say("hi")
                end
            end)
        end
    end
end

---------------------------------------------------------------------
-- ADICIONAR OU EDITAR CIDADE
---------------------------------------------------------------------

travelConfigWindow.addCity.onClick = function()
    if not selectedNpc then
        return warn("Selecione um NPC primeiro.")
    end

    local cityName = removeFinalPunctuation(
        travelConfigWindow.cityInput:getText()
    )

    if cityName:len() == 0 then
        return warn("Digite o nome da cidade.")
    end

    if editingCityIndex then
        for cityIndex, existingCity in ipairs(selectedNpc.cities) do
            if cityIndex ~= editingCityIndex and
               normalizeTravel(existingCity) ==
               normalizeTravel(cityName) then

                return warn("Essa cidade já está cadastrada.")
            end
        end

        selectedNpc.cities[editingCityIndex] = cityName

        editingCityIndex = nil
        travelConfigWindow.addCity:setText("ADD")

        sortTravelCities(selectedNpc)
    else
        addTravelCity(selectedNpc, cityName)
    end

    travelConfigWindow.cityInput:clearText()

    refreshCityList()

    if nearbyNpc == selectedNpc then
        refreshDestinationList(selectedNpc)
    end
end

---------------------------------------------------------------------
-- AUTO LEARN
---------------------------------------------------------------------

travelConfigWindow.autoLearn:setChecked(
    travelConfig.autoLearn
)

travelConfigWindow.autoLearn.onCheckChange = function(widget, checked)
    travelConfig.autoLearn = checked
end

---------------------------------------------------------------------
-- MARCADORES DE LISTA DE DESTINOS
---------------------------------------------------------------------

local travelMessageMarkers = {
    "Olá! Eu posso te levar para",
    "Eu posso te levar para",
    "Posso te levar para",
    "Eu posso lhe levar para",
    "Posso lhe levar para",
    "Eu posso te teleportar para",
    "Posso te teleportar para",
    "Eu posso te transportar para",
    "Posso te transportar para",
    "I can take you to",
    "I can teleport you to",
    "Digite o nome do local que deseja se teletransportar:",
    "Digite o nome do local que deseja se teleportar:",
    "Digite o local que deseja se teletransportar:",
    "Digite o local que deseja se teleportar:",
    "Os seguintes locais:",
    "Os seguintes destinos:",
    "Seguintes locais:",
    "Seguintes destinos:",
    "Locais disponíveis:",
    "Destinos disponíveis:",
    "The following locations:",
    "The following destinations:",
    "Available destinations:",
    "Choose your destination:"
}

---------------------------------------------------------------------
-- EXTRAIR CIDADES DA MENSAGEM
---------------------------------------------------------------------

local function extractTravelCities(text)
    if not text then
        return nil
    end

    local cityText = nil
    local lowerText = text:lower()

    local bestMarkerEndPosition = nil

    for _, marker in ipairs(travelMessageMarkers) do
        local lowerMarker = marker:lower()

        local startPosition, endPosition =
            lowerText:find(lowerMarker, 1, true)

        -- Se houver um marcador genérico e outro mais específico na mesma
        -- frase, usa o último. Ex.: "levar para os seguintes locais:".
        if startPosition and
           (not bestMarkerEndPosition or
            endPosition > bestMarkerEndPosition) then

            bestMarkerEndPosition = endPosition
        end
    end

    if bestMarkerEndPosition then
        cityText = text:sub(bestMarkerEndPosition + 1)
    end

    if not cityText then
        return nil
    end

    cityText = removeFinalPunctuation(cityText)

    -- Alguns NPCs utilizam ponto e vírgula em vez de vírgula.
    cityText = cityText:gsub(";", ",")

    local cities = {}

    for cityName in cityText:gmatch("[^,]+") do
        cityName = cleanTravelCityName(cityName)

        if cityName and cityName:len() > 0 then
            table.insert(cities, cityName)
        end
    end

    if #cities == 0 then
        return nil
    end

    return cities
end

---------------------------------------------------------------------
-- APRENDER NPC E CIDADES AUTOMATICAMENTE
---------------------------------------------------------------------

onTalk(function(name, level, mode, text, channelId, position)
    if not travelConfig.autoLearn then
        return
    end

    if not name or not text then
        return
    end

    if player and name == player:getName() then
        return
    end

    local cities = extractTravelCities(text)

    if not cities then
        return
    end

    -- Auto Learn serve somente para aprender cidades de um NPC que o
    -- usuário já cadastrou. Nunca adiciona automaticamente quem falou.
    local npcConfig = getTravelNpcByName(name)

    if not npcConfig or npcConfig.enabled == false then
        return
    end

    local changed = false

    for _, cityName in ipairs(cities) do
        if addTravelCity(npcConfig, cityName) then
            changed = true
        end
    end

    selectedNpc = npcConfig

    if travelConfigWindow:isVisible() then
        refreshNpcList()
        refreshCityList()
    end

    if nearbyNpc and
       normalizeTravel(nearbyNpc.name) ==
       normalizeTravel(npcConfig.name) then

        if changed then
            refreshDestinationList(npcConfig)
        end
    end
end)

---------------------------------------------------------------------
-- ENCONTRAR NPC PRÓXIMO
---------------------------------------------------------------------

local function findNearbyTravelNpc()
    local closestNpc = nil
    local closestDistance = nil

    for _, npcConfig in ipairs(travelConfig.npcs) do
        if npcConfig.enabled ~= false then
            local creature = getExactTravelCreature(npcConfig.name)

            if creature and creature:getPosition() then
                local distance = getDistanceBetween(
                    pos(),
                    creature:getPosition()
                )

                if distance <= travelConfig.npcDistance then
                    if not closestDistance or
                       distance < closestDistance then

                        closestDistance = distance
                        closestNpc = npcConfig
                    end
                end
            end
        end
    end

    return closestNpc
end

---------------------------------------------------------------------
-- MOSTRAR JANELA AO CHEGAR PERTO
---------------------------------------------------------------------

macro(200, function()
    if not travelConfig.enabled then
        return
    end

    if not g_game.isOnline() then
        nearbyNpc = nil
        manuallyClosedNpc = nil
        travelDestinationWindow:hide()
        return
    end

    local foundNpc = findNearbyTravelNpc()

    if not foundNpc then
        nearbyNpc = nil
        manuallyClosedNpc = nil
        travelDestinationWindow:hide()
        return
    end

    local foundName = normalizeTravel(foundNpc.name)
    local previousName = nearbyNpc and
        normalizeTravel(nearbyNpc.name) or ""

    nearbyNpc = foundNpc

    if manuallyClosedNpc == foundName then
        return
    end

    if previousName ~= foundName or
       not travelDestinationWindow:isVisible() then

        refreshDestinationList(foundNpc)

        travelDestinationWindow:show()
        travelDestinationWindow:raise()
        travelDestinationWindow:focus()
    end
end)

refreshNpcList()
refreshCityList()

---------------------------------------------------------------------
-- FIM DO TRAVEL SYSTEM V2
---------------------------------------------------------------------

-- Ownership is published only after installation completes.
Lancelloth.TravelSystemV2 = true
