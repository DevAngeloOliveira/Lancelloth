--[[ 
    Configs for modules
    Based on Kondrah storage method  
--]]
local configName = modules.game_bot.contentsPanel.config:getCurrentOption().text

-- Lancelloth F3: gravacao conferida do Supplies.json (refinado-lua, montado
-- em vBot/ na F11). Os modulos se publicam na global Lancelloth.
-- AEGIS F3-1: modulo ausente ou com erro nao derruba o vBot; so o supply
-- deixa de gravar (erro no rodape) e heal/atk seguem como no original.
local lbSupplies, lbStore
local lbLoaded, lbLoadErr = pcall(function()
  dofile("/vBot/lancelloth_store.lua")
  dofile("/vBot/store_gresources.lua")
  dofile("/vBot/supplies_config.lua")
  assert(Lancelloth and Lancelloth.store and Lancelloth.gresourcesBackend and Lancelloth.suppliesConfig,
    "modulos Lancelloth incompletos")
  lbSupplies = Lancelloth.suppliesConfig
  lbStore = Lancelloth.store.new(Lancelloth.gresourcesBackend(g_resources))
end)
Lancelloth = Lancelloth or {}
Lancelloth.unavailable = nil
if not lbLoaded then
  lbSupplies, lbStore = nil, nil
  Lancelloth.suppliesConfig = nil
  Lancelloth.unavailable = tostring(lbLoadErr)
end
-- AEGIS R4 (F4): quem usa um modulo Lancelloth pede por aqui; com falha de
-- carga nada e devolvido, mesmo o que chegou a se publicar.
function Lancelloth.get(name)
  if Lancelloth.unavailable then return nil end
  return Lancelloth[name]
end
-- F4 (T-L06): arquivo que nao abriu, por nome do vBotConfigSave. Enquanto
-- houver erro ao abrir, aquele arquivo nao e gravado (o original fica).
Lancelloth.openError = {}
-- F9 (R-L10): estado do perfil do cavebot/targetbot, so leitura. Carga
-- separada: se faltar, as linhas Status mostram so On/Off, como antes.
if not pcall(dofile, "/vBot/botconfig_status.lua") then
  Lancelloth.botConfigStatus = nil
end
-- F9b (T-L06): gravacao conferida dos perfis do cavebot/targetbot. Se faltar,
-- eles gravam como no original (Config.save do framework).
if not pcall(dofile, "/vBot/botconfig_save.lua") then
  Lancelloth.botConfigSave = nil
end

-- Lancelloth F11.1 inicio (hotfix): tabelas do storage que os scripts
-- carregados leem, mas que so scripts NAO carregados criavam. Com storage
-- vazio (config nova), a carga parava em vBot/cavebot.lua:5 ("attempt to
-- index field 'extras'"). Aqui so se cria o que falta: valor existente nunca
-- e trocado, e um storage.extras que nao seja tabela fica como esta.
-- extras: so as chaves lidas pelos scripts carregados, com os padroes do
-- vBot/extras.lua original (que nao e carregado), menos pathfinding e
-- lootLast: la sao true, mas aqui ficam false, que e o efeito de nil (o
-- comportamento que a Lancelloth sempre teve; AEGIS F111-1). As outras
-- chaves dele ficam de fora de proposito: "bless" = true, por exemplo,
-- ligaria o !bless do vBot/ingame_editor.lua, que usa a mesma tabela.
if storage.extras == nil then storage.extras = {} end
if type(storage.extras) == "table" then
  local lbExtrasPadrao = {
    machete = 9596, pathfinding = false, talkDelay = 1000, looting = 40, huntRoutes = 50,
    killUnder = 1, gotoMaxDistance = 30, lootLast = false, joinBot = false
  }
  for k, v in pairs(lbExtrasPadrao) do
    if storage.extras[k] == nil then storage.extras[k] = v end
  end
end
-- listt: vBot/ingame_editor.lua:741-742 testa storage["listt"] mas cria
-- storage[ComboPanelName] (global nil), o que da "table index is nil" se o
-- hp.lua (que cria "listt" vazio) ainda nao rodou. Mesmo valor que ele cria.
if storage.listt == nil then storage.listt = {} end
-- Lancelloth F11.1 fim

-- make vBot config dir
if not g_resources.directoryExists("/bot/".. configName .."/vBot_configs/") then
  g_resources.makeDir("/bot/".. configName .."/vBot_configs/")
end

-- make profile dirs
for i=1,10 do
  local path = "/bot/".. configName .."/vBot_configs/profile_"..i
  if not g_resources.directoryExists(path) then
    g_resources.makeDir(path)
  end
end

local profile = g_settings.getNumber('profile')

HealBotConfig = {}
local healBotFile = "/bot/" .. configName .. "/vBot_configs/profile_".. profile .. "/HealBot.json"
AttackBotConfig = {}
local attackBotFile = "/bot/" .. configName .. "/vBot_configs/profile_".. profile .. "/AttackBot.json"
SuppliesConfig = {}
local suppliesFile = "/bot/" .. configName .. "/vBot_configs/profile_".. profile .. "/Supplies.json"


-- Lancelloth F1 (N02): JSON ilegivel do HealBot/AttackBot nao encerra mais o
-- configs.lua (antes "return onError" parava o resto: supplies e
-- vBotConfigSave nao existiam). O arquivo fica como esta e nao e gravado
-- nesta sessao (openError, como o supply na F4); a configuracao comeca
-- vazia, como sem arquivo. Restaurar pela janela fica com a A16 (F2).
local function lbValidBotConfig(value)
  return type(value) == "table"
end

local function lbLerConfig(path, key)
  if not g_resources.fileExists(path) then return {} end
  local status, result = pcall(function()
    return json.decode(g_resources.readFileContents(path))
  end)
  if status and lbValidBotConfig(result) then return result end
  if status then result = "configuracao deve ser uma tabela" end
  Lancelloth.openError[key] = { state = "invalido", err = tostring(result), path = path }
  pcall(onError, "Erro ao ler " .. path .. ". Nada sera gravado nele nesta sessao; o arquivo foi mantido. Detalhes: " .. tostring(result))
  return {}
end

--healbot
HealBotConfig = lbLerConfig(healBotFile, "heal")

--attackbot
AttackBotConfig = lbLerConfig(attackBotFile, "atk")

--supplies
-- Lancelloth F4 (T-L06): JSON ilegivel nao para o vBot nem e sobrescrito.
-- A janela abre com "Erro ao abrir" e, se o .bak for valido, "Restaurar
-- backup" (com confirmacao). Sem os modulos, segue o caminho do original.
local function lbDecode(s) return json.decode(s) end
-- Aceita a estrutura legada plana que supplies.lua converte. O perfil
-- selecionado de uma estrutura nova precisa existir, ou o painel falha.
local function lbValidSupplyConfig(v)
  if type(v) ~= "table" then return false end
  if v.supplies == nil then return next(v) == nil end
  local p = v.supplies
  if type(p) ~= "table" then return false end
  if p.item1 ~= nil then return type(p.item1) == "number" end
  if type(p.currentProfile) ~= "string" or type(p[p.currentProfile]) ~= "table" then return false end
  return lbSupplies ~= nil and lbSupplies.isValidConfig(v)
end
if lbStore then
  local r = lbStore:inspect(suppliesFile, { decode = lbDecode, isValid = lbValidSupplyConfig })
  if r.state == "ok" then
    SuppliesConfig = r.value
  elseif r.state ~= "ausente" then
    r.path = suppliesFile
    Lancelloth.openError.supply = r
  end
elseif g_resources.fileExists(suppliesFile) then
    local status, result = pcall(function() 
      return json.decode(g_resources.readFileContents(suppliesFile)) 
    end)
    if not status then
      -- Lancelloth F3: nome certo do arquivo e sem conselho de apagar; nada e gravado
      local copia = g_resources.fileExists(suppliesFile .. ".bak")
        and (" A versao anterior esta em " .. suppliesFile .. ".bak.") or ""
      return onError("Erro ao ler " .. suppliesFile .. ". Nada foi gravado; o arquivo foi mantido." .. copia .. " Detalhes: " .. result)
    end
    SuppliesConfig = result
end
-- linha de base: o que veio do disco (par Min > Max que ja estava no arquivo nao bloqueia)
if lbSupplies then Lancelloth.supplyBaseline = lbSupplies.copy(SuppliesConfig) end

function vBotConfigSave(file)
  -- file can be either
  --- heal
  --- atk
  --- supply
  local configFile 
  local configTable
  if type(file) ~= "string" then return false, "configuracao desconhecida" end
  file = file:lower()
  if file == "heal" then
      configFile = healBotFile
      configTable = HealBotConfig
  elseif file == "atk" then
      configFile = attackBotFile
      configTable = AttackBotConfig
  elseif file == "supply" then
      configFile = suppliesFile
      configTable = SuppliesConfig
  else
    return
  end

  -- Lancelloth F4: arquivo que nao abriu nao e gravado nesta sessao
  local oe = Lancelloth.openError and Lancelloth.openError[file]
  if oe then
    return false, (oe.restored and "copia restaurada; recarregue o bot antes de gravar"
      or ("arquivo nao abriu (" .. tostring(oe.err) .. ")")), { altered = false, openError = true }
  end

  -- Lancelloth F3 (R-L03): nunca grava par Min > Max novo
  if file == "supply" and not lbSupplies then
    return false, "modulos Lancelloth indisponiveis (" .. tostring(Lancelloth.unavailable) .. ")",
      { altered = false, unavailable = true }
  end
  if file == "supply" then
    local bad = lbSupplies.newInvalidPairs(configTable, Lancelloth.supplyBaseline)
    if #bad > 0 then
      return false, lbSupplies.describeInvalid(bad), { altered = false, invalid = bad }
    end
  end

  if type(configTable) ~= "table" then return false, "configuracao invalida", { altered = false } end
  local status, result = pcall(function()
    return json.encode(configTable, 2) 
  end)
  if not status then
    return onError("Error while saving config. it won't be saved. Details: " .. result)
  end
  
  if result:len() > 100 * 1024 * 1024 then
    return onError("config file is too big, above 100MB, it won't be saved")
  end

  -- Lancelloth F3 (R-L04): supply grava com .bak conferido e releitura;
  -- o .bak so rotaciona se o atual for um Supplies.json utilizavel (AEGIS R1)
  if file == "supply" then
    local ok, err, info = lbStore:save(configFile, result, {
      isValid = function(old)
        local s, v = pcall(json.decode, old)
        return s and lbSupplies.isValidConfig(v)
      end
    })
    if ok then Lancelloth.supplyBaseline = lbSupplies.copy(configTable) end
    return ok, err, info
  end

  if lbStore then
    local ok, err, info = lbStore:save(configFile, result, {
      isValid = function(old)
        local s, v = pcall(json.decode, old)
        return s and type(v) == "table"
      end
    })
    return ok, err, info
  end

  return false, "persistencia protegida indisponivel", { altered = false, unavailable = true }
end

-- Lancelloth F4: troca o arquivo que nao abriu pela copia .bak conferida.
-- confirmed precisa ser true (a UI so passa depois do segundo clique). O
-- original ilegivel vai antes para <arquivo>.invalido. Depois de restaurar,
-- a gravacao continua bloqueada ate recarregar o bot: a memoria ainda tem
-- os valores padrao, nao os restaurados.
function Lancelloth.restoreConfig(file, confirmed)
  local oe = Lancelloth.openError[file]
  if not oe or not lbStore then return nil, "nada a restaurar", { altered = false } end
  if oe.restored then return nil, "ja restaurado; recarregue o bot", { altered = false } end
  local validator = file == "supply" and lbValidSupplyConfig or lbValidBotConfig
  local ok, err, info = lbStore:restoreBackup(oe.path, { confirmed = confirmed, decode = lbDecode, isValid = validator })
  if ok then oe.restored, oe.restoredAt = true, os.date("%H:%M") end
  return ok, err, info
end