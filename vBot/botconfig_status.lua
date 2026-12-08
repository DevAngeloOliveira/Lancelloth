-- Lancelloth F9 (R-L10): estado do perfil do BotConfig (cavebot e targetbot)
-- em texto, conforme a DECISAO-F9 da IRIS.
--
-- So leitura: rele o arquivo do perfil escolhido na mesma ordem do
-- Config.load do framework (primeiro <nome>.json, depois <nome>.cfg) e diz se
-- ele abre. Nao grava, nao chama setOn e nao muda rota, alvo nem loot.
-- Lua 5.1 (LuaJIT do OTClientV8). Publica Lancelloth.botConfigStatus.
local M = {}

M.ERROR_COLOR = "#ff7b7b" -- a mesma do LbStatusError
M.MAX_CHARS = 21          -- limite da coluna da direita (DECISAO-F9, ajuste 2)

-- ASCII ate o N01 (padrao do ATLAS); On/Off iguais ao switch do framework
M.text = {
  OFF = "Off",
  ON = "On",
  sem_perfil = "Erro: sem perfil",
  invalido = "Erro: perfil invalido",
  nao_abriu = "Erro: nao abriu",
  -- F9b
  vazio = "Vazio: sem rota",
  nao_salvou = "Erro: nao salvou",
}

local TIPS = {
  sem_perfil = "Nenhum perfil escolhido: o botao mostra On, mas nada anda. Crie ou escolha um perfil na lista acima.",
  -- APOLLO R2: aviso de gravacao por cima (o original grava sem conferir)
  invalido = "O perfil %s nao abriu (arquivo invalido): a lista ficou vazia e nada anda. Nao edite a lista: gravar pode sobrescrever o perfil. Corrija o arquivo ou escolha outro perfil.",
  nao_abriu = "Nao foi possivel ler %s. Confira se o arquivo existe ou escolha outro perfil.",
}
-- F9b: com a gravacao conferida ativa, o perfil que nao abriu nao e gravado
local TIPS_PROTEGIDO = {
  invalido = "O perfil %s nao abriu (arquivo invalido): a lista ficou vazia e nada anda. Edicoes nao sao gravadas ate o perfil abrir. Corrija o arquivo ou escolha outro perfil.",
  nao_abriu = "Nao foi possivel ler %s. Edicoes nao sao gravadas ate o perfil abrir. Confira se o arquivo existe ou escolha outro perfil.",
}
-- IRIS (REVISAO-F9): estado Vazio, so no cavebot, cor normal
M.TIP_VAZIO = "O perfil abriu, mas nao tem passos: o cavebot fica parado. Grave ou adicione waypoints. Se o arquivo devia ter rota, ele pode estar corrompido."
-- IRIS (REVISAO-F9, F9b): dica e aviso proprios
M.TIP_NAO_SALVOU = "Nao salvou %s: a alteracao esta na lista, mas pode nao estar no arquivo. Edite de novo para tentar gravar ou recarregue o perfil. Detalhe: %s."
M.WARN_FALHOU = "Lancelloth: nao salvou %s: %s"

-- deps: { configDir, exists(path), read(path), jsonDecode(s), pairDecode(s) }
-- Devolve { state = "ok" | "sem_perfil" | "invalido" | "nao_abriu", file = "<nome>.<ext>" }.
function M.check(deps, dir, name, ext)
  if type(name) ~= "string" or name == "" then
    return { state = "sem_perfil" }
  end
  local base = tostring(deps.configDir) .. "/" .. dir .. "/" .. name
  local function exists(path)
    local ok, r = pcall(deps.exists, path)
    return ok and r and true or false
  end
  local function read(path)
    local ok, r = pcall(deps.read, path)
    if ok and type(r) == "string" then return r end
    return nil
  end
  local function decodes(fn, data)
    local ok, r = pcall(fn, data)
    return ok and type(r) == "table"
  end
  if exists(base .. ".json") then
    local file = name .. ".json"
    local data = read(base .. ".json")
    if not data then return { state = "nao_abriu", file = file } end
    -- Config.load: menos de 2 bytes vira perfil vazio, nao erro
    if data:len() < 2 or decodes(deps.jsonDecode, data) then return { state = "ok", file = file } end
    return { state = "invalido", file = file }
  end
  if exists(base .. ".cfg") then
    local file = name .. ".cfg"
    local data = read(base .. ".cfg")
    if not data then return { state = "nao_abriu", file = file } end
    if decodes(deps.pairDecode, data) then return { state = "ok", file = file } end
    return { state = "invalido", file = file }
  end
  -- missing (F9b): o arquivo nao existe; gravar cria, nao sobrescreve
  return { state = "nao_abriu", file = name .. "." .. ext, missing = true }
end

-- O que a linha Status mostra. Com o switch Off nao ha erro (DECISAO-F9).
-- Devolve { text, tip, isError }.
-- protected (F9b): a gravacao conferida esta ativa e recusa perfil que nao abriu.
function M.view(enabled, result, protected)
  if not enabled then
    return { text = M.text.OFF, tip = "", isError = false }
  end
  local state = result and result.state or "ok"
  if state == "ok" then
    return { text = M.text.ON, tip = "", isError = false }
  end
  local text = TIPS[state] and M.text[state]
  local tip = protected and TIPS_PROTEGIDO[state] or TIPS[state]
  if not text or not tip then -- estado desconhecido: nao inventa erro
    return { text = M.text.ON, tip = "", isError = false }
  end
  return { text = text, tip = string.format(tip, tostring(result.file)), isError = true }
end

-- F9b: rota vazia (so cavebot): aviso, nao erro
function M.emptyView()
  return { text = M.text.vazio, tip = M.TIP_VAZIO, isError = false }
end

-- F9b: gravacao que nao conferiu (erro do store). A recusa por perfil que nao
-- abriu mantem o erro de perfil na linha (a dica protegida ja explica).
function M.saveErrorView(file, err)
  return { text = M.text.nao_salvou, tip = string.format(M.TIP_NAO_SALVOU, tostring(file), tostring(err)), isError = true }
end
M.WARN_RECUSADO = "Lancelloth: o perfil %s nao abriu; a alteracao nao foi gravada (o arquivo fica como esta)."
M.WARN_SEM_PERFIL = "Lancelloth: nenhum perfil escolhido; a alteracao nao foi gravada."

-- F9b: aviso (warn) de uma gravacao recusada ou que falhou; nil se gravou.
function M.saveWarning(r)
  if r.refused == "sem_perfil" then return M.WARN_SEM_PERFIL end
  if r.refused then return string.format(M.WARN_RECUSADO, tostring(r.file)) end
  if r.failed then return string.format(M.WARN_FALHOU, tostring(r.file), tostring(r.failed)) end
  return nil
end

-- Dependencias reais do cliente (globais do contexto do bot).
function M.deps(env)
  return {
    configDir = env.configDir,
    exists = function(p) return env.g_resources.fileExists(p) end,
    read = function(p) return env.g_resources.readFileContents(p) end,
    jsonDecode = function(s) return env.json.decode(s) end,
    pairDecode = function(s) return env.table.decodeStringPairList(s) end,
  }
end

Lancelloth = Lancelloth or {}
Lancelloth.botConfigStatus = M
return M
