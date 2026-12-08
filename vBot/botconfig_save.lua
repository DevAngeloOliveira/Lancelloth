-- Lancelloth F9b (T-L06): gravacao conferida, com .bak, dos perfis do
-- cavebot e do targetbot, sem mudar o formato.
--
-- Escolhe o arquivo e codifica o conteudo pela mesma regra do Config.save do
-- framework (OTCv8 publico, hipotese H-7):
--   (isStringPairList(valor) e ext ~= "json") ou ext == "cfg"
--     -> <configDir>/<dir>/<nome>.cfg com encodeStringPairList(valor)
--   senao -> <configDir>/<dir>/<nome>.json com json.encode(valor, 2)
-- e grava pelo lancelloth_store (F0/F4): .bak conferido do atual valido,
-- releitura do novo e volta do original se divergir.
-- Nao liga nada e nao toca em widget. Lua 5.1 (LuaJIT do OTClientV8).
-- Publica Lancelloth.botConfigSave.
local M = {}

-- deps: { configDir, isStringPairList, encodePairs, decodePairs, jsonEncode, jsonDecode, ensureDir }
-- Devolve path, conteudo, formato | nil, erro.
function M.target(deps, dir, name, ext, value)
  if type(name) ~= "string" or name == "" then return nil, "nenhum perfil escolhido" end
  if type(value) ~= "table" then return nil, "valor do perfil invalido (" .. type(value) .. ")" end
  local file = tostring(deps.configDir) .. "/" .. dir .. "/" .. name
  local ok, s
  if (deps.isStringPairList(value) and ext ~= "json") or ext == "cfg" then
    ok, s = pcall(deps.encodePairs, value)
    if ok and type(s) == "string" then return file .. ".cfg", s, "cfg" end
  else
    ok, s = pcall(deps.jsonEncode, value, 2)
    if ok and type(s) == "string" then return file .. ".json", s, "json" end
  end
  return nil, "nao foi possivel codificar o perfil: " .. tostring(s)
end

-- O conteudo atual so vai para o .bak se abrir no mesmo formato (AEGIS F0-1).
function M.isValidFor(deps, kind)
  if kind == "cfg" then
    return function(old)
      local ok, r = pcall(deps.decodePairs, old)
      -- AEGIS F9b-3: arquivo com conteudo que decodifica sem nenhum par e
      -- lixo para o regex do framework; nao vai por cima do .bak bom
      if ok and type(r) == "table" and next(r) == nil and old:find("%S") then return false end
      return ok and type(r) == "table"
    end
  end
  return function(old)
    if old:len() < 2 then return true end -- o Config.load abre como perfil vazio
    local ok, r = pcall(deps.jsonDecode, old)
    return ok and type(r) == "table"
  end
end

-- A copia NAO fica ao lado do perfil: o Config.list do framework filtra com
-- v:gsub(".json", ""):gsub(".cfg", "") (sem escape nem ancora), entao um
-- "rota.cfg.bak" na pasta viraria o perfil "rota.bak" na lista. Na subpasta
-- (nome sem "json" nem "cfg") ela nao aparece: <dir>/lancelloth_bak/<arquivo>.bak
M.BACKUP_DIR = "lancelloth_bak"
function M.backupPath(path)
  local pasta, arquivo = path:match("^(.*)/([^/]+)$")
  return pasta .. "/" .. M.BACKUP_DIR, pasta .. "/" .. M.BACKUP_DIR .. "/" .. arquivo .. ".bak"
end

-- true, info, path | nil, erro, info, path   (info do store: altered, restored...)
function M.save(store, deps, dir, name, ext, value)
  local path, content, kind = M.target(deps, dir, name, ext, value)
  if not path then return nil, content .. "; nada foi gravado", { altered = false } end
  local pasta, bak = M.backupPath(path)
  -- sem a pasta, a copia nao confere e o store nao toca no perfil
  pcall(deps.ensureDir, pasta)
  local ok, err, info = store:save(path, content, { isValid = M.isValidFor(deps, kind), backupPath = bak })
  return ok, err, info, path
end

-- Gravacao com recusa: check(dir, name, ext) e o botConfigStatus.check do
-- perfil. Perfil que existe e nao abriu (ou nenhum perfil) nao e gravado: o
-- arquivo fica como esta. Perfil que nao existe e criado, como no original.
-- Devolve { saved = true, path, info } | { refused = estado, file }
--       | { failed = erro, file, info }.
function M.guarded(store, deps, check, dir, name, ext, value)
  local c = check(dir, name, ext)
  if type(c) ~= "table" then
    return { failed = "estado do perfil desconhecido; nada foi gravado", file = tostring(name), info = { altered = false } }
  end
  if c.state ~= "ok" and not c.missing then
    return { refused = c.state, file = c.file }
  end
  local ok, err, info, path = M.save(store, deps, dir, name, ext, value) -- isValid: M.save passa M.isValidFor ao store
  if ok then return { saved = true, path = path, info = err } end
  local file = path and path:match("[^/]+$") or (tostring(name) .. "." .. tostring(ext))
  return { failed = tostring(err), file = file, info = info }
end

-- Erro dentro do guarded (pego pelo pcall da cola): nada foi gravado.
function M.internalFailure(name, ext, err)
  return { failed = "erro interno (" .. tostring(err) .. "); nada foi gravado", file = tostring(name) .. "." .. tostring(ext) }
end

-- Dependencias reais do cliente (globais do contexto do bot).
function M.deps(env)
  return {
    configDir = env.configDir,
    isStringPairList = function(v) return env.table.isStringPairList(v) end,
    encodePairs = function(v) return env.table.encodeStringPairList(v) end,
    decodePairs = function(s) return env.table.decodeStringPairList(s) end,
    jsonEncode = function(v, n) return env.json.encode(v, n) end,
    jsonDecode = function(s) return env.json.decode(s) end,
    ensureDir = function(p)
      if not env.g_resources.directoryExists(p) then env.g_resources.makeDir(p) end
    end,
  }
end

Lancelloth = Lancelloth or {}
Lancelloth.botConfigSave = M
return M
