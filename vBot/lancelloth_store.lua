-- lancelloth_store.lua - leitura e gravacao conferidas de arquivos de config. F0.
-- Lua 5.1/LuaJIT. Nao chama g_resources diretamente: recebe um backend com
--   backend.exists(path) -> true|false  | nil, erro
--   backend.read(path)   -> texto       | nil, erro
--   backend.write(path, texto)          (retorno ignorado: so a releitura vale)
-- No cliente o backend vem de store_gresources.lua; nos testes, do stub.
-- Publica-se em Lancelloth.store e tambem devolve o modulo.
--
-- Gravacao segura sem rename (D-T3, aceita pelo ATLAS):
--   1. se o arquivo existe: le o atual; se ele for valido (opts.isValid),
--      grava em <path>.bak e confere por releitura. Se falhar, para: o
--      arquivo principal nao foi tocado. Atual invalido (ex.: truncado por
--      uma queda): o .bak nao e tocado, porque pode ser a ultima versao boa.
--   2. grava o novo e confere por releitura.
--   3. se divergir: regrava o original (da memoria) e confere.
--   4. se a restauracao falhar: o erro aponta o <path>.bak conferido.
-- O .bak e rotativo (sobrescrito a cada gravacao) e nunca apagado: nao ha
-- API de apagar observada nos scripts da origem.
-- Em qualquer instante, a versao anterior esta inteira no arquivo principal
-- ou no .bak conferido. Lacunas: sem tamanho antes de ler (o limite e
-- conferido depois da leitura) e sem semantica conhecida do retorno de escrita.
local M = {}

M.MAX_BYTES = 100 * 1024 * 1024 -- mesmo teto que o vBot usa ao salvar
M.BACKUP_SUFFIX = ".bak"

local Store = {}
Store.__index = Store

-- Cada chamada ao backend passa por pcall: erro lancado vira nil, mensagem.
local function call(fn, ...)
  local ok, a, b = pcall(fn, ...)
  if not ok then return nil, tostring(a) end
  return a, b
end

function M.new(backend, json)
  assert(type(backend) == "table" and type(backend.read) == "function"
    and type(backend.write) == "function" and type(backend.exists) == "function",
    "lancelloth_store: backend precisa de exists, read e write")
  return setmetatable({ backend = backend, json = json or (Lancelloth and Lancelloth.json) }, Store)
end

-- true | false | nil, erro
function Store:exists(path)
  local e, err = call(self.backend.exists, path)
  if type(e) ~= "boolean" then
    return nil, "nao foi possivel verificar " .. path .. ": " .. tostring(err or "resultado nao booleano")
  end
  return e
end

-- texto | nil, erro, codigo ("ausente", "leitura", "tamanho")
function Store:read(path)
  local e, err = self:exists(path)
  if e == nil then return nil, err, "leitura" end
  if not e then return nil, "arquivo ausente: " .. path, "ausente" end
  local s, rerr = call(self.backend.read, path)
  if type(s) ~= "string" then
    return nil, "falha ao ler " .. path .. (rerr and (": " .. rerr) or ""), "leitura"
  end
  if #s > M.MAX_BYTES then return nil, "arquivo grande demais: " .. path, "tamanho" end
  return s
end

-- Grava e confere por releitura. true | nil, erro
local function writeVerified(self, path, data)
  local _, werr = call(self.backend.write, path, data)
  local back, rerr = self:read(path)
  if back == data then return true end
  local motivo = werr or rerr or "conteudo relido diferente do gravado"
  return nil, motivo
end

-- opts.isValid(texto) -> bool: o conteudo atual so vai para o .bak se for
-- valido (AEGIS F0-1). Sem isso, um principal truncado por uma queda iria
-- por cima da ultima versao boa no .bak. saveJson sempre passa isValid.
-- opts.backupPath (F9b): onde fica a copia; padrao <path>.bak.
-- true, { backup = bool, backupKept = bool } |
-- nil, erro, { altered = bool, restored = bool, backupPath = texto|nil }
function Store:save(path, data, opts)
  if type(data) ~= "string" then return nil, "conteudo a gravar deve ser texto", { altered = false } end
  if #data > M.MAX_BYTES then return nil, "conteudo grande demais", { altered = false } end
  if type(path) ~= "string" or path == "" then return nil, "caminho invalido", { altered = false } end
  local isValid = opts and opts.isValid
  local e, eerr = self:exists(path)
  if e == nil then return nil, eerr .. "; nada foi alterado", { altered = false } end

  local old, bak, rotated = nil, (opts and opts.backupPath) or (path .. M.BACKUP_SUFFIX), false
  if type(bak) ~= "string" or bak == "" or bak == path then
    return nil, "caminho de backup invalido", { altered = false }
  end
  if e then
    local rerr
    old, rerr = self:read(path)
    if not old then return nil, rerr .. "; nada foi alterado", { altered = false } end
    local valido = true
    if isValid then
      local okV, res = pcall(isValid, old)
      valido = okV and res and true or false
    end
    if valido then
      -- Preserve an existing backup in memory before rotating it. If the
      -- rotation fails, try to restore the old backup; principal stays intact.
      local previous, priorError, priorCode = self:read(bak)
      if previous == nil and priorCode ~= "ausente" then
        return nil, "copia anterior ilegivel: " .. tostring(priorError), { altered = false }
      end
      local ok, berr = writeVerified(self, bak, old)
      if not ok then
        local backupRestored = previous ~= nil and writeVerified(self, bak, previous) == true
        return nil, "copia de seguranca " .. bak .. " nao conferida (" .. tostring(berr) .. "); "
          .. path .. " nao foi alterado; "
          .. (backupRestored and "backup anterior restaurado" or "backup pode estar incompleto"),
          { altered = false, backupAltered = not backupRestored, backupRestored = backupRestored }
      end
      rotated = true
    end
    -- principal invalido: o .bak fica como esta (pode ser a ultima versao boa)
  end

  local ok, nerr = writeVerified(self, path, data)
  if ok then return true, { backup = rotated, backupKept = (old ~= nil and not rotated) } end

  if not old then
    return nil, "gravacao de " .. path .. " falhou (" .. nerr .. "); nao havia versao anterior "
      .. "e o arquivo pode estar incompleto", { altered = true, restored = false }
  end
  local rok, rerr = writeVerified(self, path, old)
  if rok then
    return nil, "gravacao de " .. path .. " falhou (" .. nerr .. "); versao anterior restaurada",
      { altered = false, restored = true }
  end
  local onde = rotated and ("a versao anterior conferida esta em " .. bak)
    or ("a versao anterior nao foi copiada; " .. bak .. " nao foi alterado")
  return nil, "gravacao de " .. path .. " falhou (" .. nerr .. ") e a restauracao tambem ("
    .. rerr .. "); " .. onde,
    { altered = true, restored = false, backupPath = rotated and bak or nil }
end

-- valor | nil, erro, codigo, info
-- codigo: "ausente", "leitura", "tamanho", "json" ou "corrompido_com_bak"
-- (principal ilegivel como JSON ou grande demais, e <path>.bak decodifica:
-- info.backupPath aponta a copia; nada e gravado aqui).
function Store:readJson(path, opts)
  assert(self.json, "lancelloth_store: modulo JSON nao carregado")
  local s, err, code = self:read(path)
  local jerr
  if s then
    local v
    v, jerr = call(self.json.decode, s, opts)
    if v ~= nil then return v end
    err, code = path .. ": " .. tostring(jerr or "JSON invalido"), "json"
  end
  if code == "json" or code == "tamanho" then
    local bak = path .. M.BACKUP_SUFFIX
    local bs = self:read(bak)
    if bs and call(self.json.decode, bs, opts) ~= nil then
      return nil, err .. "; ha copia valida em " .. bak, "corrompido_com_bak", { backupPath = bak }
    end
  end
  return nil, err, code
end

-- Le a copia de seguranca (nunca grava). valor | nil, erro, codigo
function Store:readBackupJson(path, opts)
  return self:readJson(path .. M.BACKUP_SUFFIX, opts)
end

---------------------------------------------------------------------------
-- F4 (R-L04, T-L06): erro ao abrir e restauracao do .bak, generico.
---------------------------------------------------------------------------
M.INVALID_SUFFIX = ".invalido"

-- decodifica com opts.decode (texto -> valor | nil, erro; pode lancar) ou com
-- o json do store; opts.isValid(valor) -> bool confere o esquema, se houver.
local function decodeValid(self, s, opts)
  local decode = opts and opts.decode
  if not decode then
    assert(self.json, "lancelloth_store: sem decode e sem modulo JSON")
    decode = self.json.decode
  end
  local ok, v, derr = pcall(decode, s)
  if not ok then return nil, tostring(v) end
  if v == nil then return nil, tostring(derr or "JSON invalido") end
  if opts and opts.isValid then
    local okV, res = pcall(opts.isValid, v)
    if not (okV and res) then return nil, "conteudo fora do esquema" end
  end
  return v
end

-- Estado de um arquivo de config ao abrir. Nunca grava.
-- { state = "ok", value } | { state = "ausente" } |
-- { state = "invalido" | "leitura" | "tamanho", err, backup = { path, valid, err }, canRestore }
function Store:inspect(path, opts)
  local s, err, code = self:read(path)
  if s then
    local v, derr = decodeValid(self, s, opts)
    if v ~= nil then return { state = "ok", value = v } end
    err, code = derr, "invalido"
  elseif code == "ausente" then
    return { state = "ausente" }
  end
  local bak = path .. M.BACKUP_SUFFIX
  local b = { path = bak, valid = false }
  local bs, berr = self:read(bak)
  if bs then
    local bv, bderr = decodeValid(self, bs, opts)
    b.valid, b.err = bv ~= nil, bderr
  else
    b.err = berr
  end
  -- so se restaura quando o principal foi lido (vai inteiro para .invalido)
  return { state = code, err = err, backup = b, canRestore = (code == "invalido" and b.valid) }
end

-- Troca o principal ilegivel pela copia <path>.bak, so com opts.confirmed.
-- Ordem: (1) .bak precisa ser valido; (2) o principal precisa continuar
-- invalido (se alguem consertou, nada e feito); (3) o principal invalido vai
-- para <path>.invalido, conferido; (4) o .bak vai para o principal, conferido;
-- (5) se (4) falhar, o conteudo invalido volta ao principal, conferido.
-- O .bak nunca e alterado. Nada e apagado.
-- true, { invalidPath, restoredBytes } |
-- nil, erro, { altered = bool, invalidPath = texto|nil }
function Store:restoreBackup(path, opts)
  opts = opts or {}
  if opts.confirmed ~= true then
    return nil, "restauracao sem confirmacao; nada foi alterado", { altered = false }
  end
  local bak, inv = path .. M.BACKUP_SUFFIX, path .. M.INVALID_SUFFIX
  local bs, berr = self:read(bak)
  if not bs then return nil, "sem copia em " .. bak .. " (" .. berr .. "); nada foi alterado", { altered = false } end
  local _, bderr = decodeValid(self, bs, opts)
  if bderr then
    return nil, "copia " .. bak .. " invalida (" .. bderr .. "); nada foi alterado", { altered = false }
  end
  local e, eerr = self:exists(path)
  if e == nil then return nil, eerr .. "; nada foi alterado", { altered = false } end
  -- AEGIS F4 (baixa): so troca um arquivo que existe e nao abre
  if not e then return nil, path .. " nao existe; nada a restaurar", { altered = false } end
  local cur
  if e then
    -- sem conseguir ler (inclusive grande demais) nao ha como guardar o
    -- original em .invalido: entao nao se restaura
    local rerr
    cur, rerr = self:read(path)
    if not cur then return nil, rerr .. "; nada foi alterado", { altered = false } end
    if decodeValid(self, cur, opts) ~= nil then
      return nil, path .. " ja esta valido; nada foi alterado", { altered = false }
    end
    local ok, ierr = writeVerified(self, inv, cur)
    if not ok then
      return nil, "nao foi possivel guardar o arquivo com erro em " .. inv .. " (" .. ierr .. "); "
        .. path .. " nao foi alterado", { altered = false }
    end
  end
  local ok, werr = writeVerified(self, path, bs)
  if ok then return true, { invalidPath = cur and inv or nil, restoredBytes = #bs } end
  if not cur then
    return nil, "restauracao de " .. path .. " falhou (" .. werr .. ")", { altered = true }
  end
  local rok, rerr = writeVerified(self, path, cur)
  if rok then
    return nil, "restauracao de " .. path .. " falhou (" .. werr .. "); o arquivo voltou como estava",
      { altered = false, invalidPath = inv }
  end
  return nil, "restauracao de " .. path .. " falhou (" .. werr .. ") e o arquivo nao voltou (" .. rerr
    .. "); o arquivo com erro esta em " .. inv .. " e a copia em " .. bak, { altered = true, invalidPath = inv }
end

-- Codifica antes de tocar no disco: erro de codificacao nao altera nada.
function Store:saveJson(path, value, opts)
  assert(self.json, "lancelloth_store: modulo JSON nao carregado")
  local s, err = call(self.json.encode, value, opts)
  if type(s) ~= "string" then return nil, "nao foi possivel codificar: " .. tostring(err or "sem texto") .. "; nada foi alterado", { altered = false } end
  local json = self.json
  return self:save(path, s, { isValid = function(old) return json.decode(old) ~= nil end })
end

Lancelloth = Lancelloth or {}
Lancelloth.store = M
return M
