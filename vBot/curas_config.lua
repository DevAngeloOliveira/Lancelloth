-- Lancelloth F1' (D-T1 b, T-L06): Curas do hp.lua da raiz.
-- A config das Curas fica no storage do framework (storage.healbot:
-- Regeneracao, Cura e Potion; storage.healbot2: Fuga), e quem grava o storage
-- e o framework: storage/profile_<N>.json com json.encode(storage, 2), ao
-- sair do jogo ou recarregar, sem copia (OTCv8 publico, hipotese H-7).
--
-- O que este modulo faz, sem mudar o formato nem a cura:
--   * check(t): o que o original apaga em silencio (troca por lista vazia)
--     ou nao consegue carregar vira "invalido": o valor fica como esta (o
--     framework o grava de volta igual) e as Curas daquela lista ficam
--     pausadas. Regras estranhas so viram aviso: a cura segue exatamente como
--     no original. Detalhe da regra em M.check.
--   * copia de seguranca: json.encode(valor, 2), o mesmo codificador do
--     framework, gravada pelo lancelloth_store (releitura conferida, .bak
--     rotativo) em vBot_configs/profile_<N>/lancelloth_bak/curas_<nome>.json.
--     Nunca grava o storage.
--   * restaurar: so com confirmacao; guarda o valor atual em
--     curas_<nome>.invalido.json (conferido) e troca o valor do storage pela
--     copia. As Curas desse painel ficam pausadas ate recarregar.
-- Nao liga nem desliga nada. Lua 5.1 (LuaJIT do OTClientV8).
-- Publica Lancelloth.curasConfig.
local M = {}

M.SIGNS = { ["<"] = true, [">"] = true, ["="] = true }
M.ORIGINS = { HP = true, MP = true, ["HP%"] = true, ["MP%"] = true }
M.BACKUP_DIR = "lancelloth_bak"
M.MAX_LIST = 3 -- regras citadas na dica; o resto vira "e mais N"

local function isSeq(t)
  local n = 0
  for k in pairs(t) do
    if type(k) ~= "number" or k < 1 or k % 1 ~= 0 then return false, 0 end
    n = n + 1
  end
  for i = 1, n do if t[i] == nil then return false, 0 end end
  return true, n
end

local function num(v) return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge end

-- problemas de uma regra (nao bloqueiam): lista de textos curtos
local function ruleProblems(e, kind)
  local p = {}
  if kind == "spell" then
    if type(e.spell) ~= "string" or e.spell == "" then p[#p + 1] = "sem magia" end
  else
    if not num(e.item) then p[#p + 1] = "item sem id" end
  end
  if not M.SIGNS[e.sign] then p[#p + 1] = "sinal " .. tostring(e.sign) end
  if not M.ORIGINS[e.origin] then p[#p + 1] = "origem " .. tostring(e.origin) end
  if not num(e.value) then p[#p + 1] = "valor nao e numero" end
  if type(e.enabled) ~= "boolean" then p[#p + 1] = "marcador sem valor" end
  if not num(e.index) then p[#p + 1] = "sem posicao" end
  return p
end

-- Regra (fiel ao hp.lua original, conferida pelo diferencial):
--   BLOQUEIA ("invalido") so o que o original apaga ou nao consegue carregar:
--     * valor que nao e tabela (texto: o original troca por lista vazia;
--       numero/booleano: o original da erro e o resto do hp.lua nao carrega);
--     * sem spellTable ou itemTable (o original troca por lista vazia);
--     * spellTable/itemTable que nao e tabela;
--     * lista com tamanho > 0 e alguma regra (pairs) que nao e tabela ou sem
--       origin/sign/value/spell (ou item) em texto ou numero: o original monta
--       o texto da linha com "..", da erro ao carregar e o resto do hp.lua
--       (Haste, Buff, Outros...) nao carrega.
--   So AVISA (a cura segue exatamente como no original): lista fora de ordem
--   (buraco ou chave que nao e posicao), sinal/origem desconhecidos, valor que
--   nao e numero, marcador ou posicao estranhos, enabled/potenabled estranhos.
-- { state = "ausente" } | { state = "ok", spells, items, warnings = {...} }
-- | { state = "invalido", err }
-- warnings: { { list = "magia"|"item"|"chave", n = posicao, problems = {...} } }
local function concatenavel(v) local t = type(v); return t == "string" or t == "number" end

function M.check(t)
  if t == nil then return { state = "ausente" } end
  if type(t) ~= "table" then return { state = "invalido", err = "valor do tipo " .. type(t) .. ", nao lista" } end
  local faltam = {}
  if not t.spellTable then faltam[#faltam + 1] = "spellTable" end
  if not t.itemTable then faltam[#faltam + 1] = "itemTable" end
  if #faltam > 0 then return { state = "invalido", err = "sem " .. table.concat(faltam, " e ") } end
  local warnings = {}
  local counts = {}
  for _, par in ipairs({ { "spellTable", "magia", "spell" }, { "itemTable", "item", "item" } }) do
    local list = t[par[1]]
    if type(list) ~= "table" then
      return { state = "invalido", err = par[1] .. " do tipo " .. type(list) .. ", nao lista" }
    end
    local n = 0
    for _ in pairs(list) do n = n + 1 end
    if #list > 0 then
      for k, e in pairs(list) do
        if type(e) ~= "table" then
          return { state = "invalido", err = par[1] .. " tem a posicao " .. tostring(k) .. " que nao e uma regra" }
        end
        for _, campo in ipairs({ "origin", "sign", "value", par[3] }) do
          if not concatenavel(e[campo]) then
            return { state = "invalido", err = par[1] .. " posicao " .. tostring(k) .. " sem " .. campo }
          end
        end
      end
    end
    local seq = isSeq(list)
    if not seq then
      warnings[#warnings + 1] = { list = par[2], n = 0, problems = { "lista fora de ordem" } }
    end
    for i = 1, #list do
      local e = list[i]
      if type(e) == "table" then
        local probs = ruleProblems(e, par[3])
        if #probs > 0 then warnings[#warnings + 1] = { list = par[2], n = i, problems = probs } end
      end
    end
    counts[par[1]] = n
  end
  for _, f in ipairs({ "enabled", "potenabled" }) do
    if t[f] ~= nil and type(t[f]) ~= "boolean" then
      warnings[#warnings + 1] = { list = "chave", n = 0, problems = { f .. " nao e sim/nao" } }
    end
  end
  return { state = "ok", spells = counts.spellTable, items = counts.itemTable, warnings = warnings }
end

-- bloqueia so o que o original apagaria (estrutura)
function M.isValid(t) return M.check(t).state == "ok" end

function M.isEmpty(t)
  local c = M.check(t)
  return c.state == "ok" and c.spells == 0 and c.items == 0
end

local function copy(v)
  if type(v) ~= "table" then return v end
  local t = {}
  for k, x in pairs(v) do t[k] = copy(x) end
  return t
end
M.copy = copy

function M.paths(configName, profile, name)
  local dir = "/bot/" .. tostring(configName) .. "/vBot_configs/profile_" .. tostring(profile) .. "/" .. M.BACKUP_DIR
  local file = dir .. "/curas_" .. name .. ".json"
  return { dir = dir, file = file, bak = file .. ".bak", invalid = dir .. "/curas_" .. name .. ".invalido.json" }
end

---------------------------------------------------------------------------
-- textos (sem acento ate o render de UTF-8 ser confirmado; N01)
---------------------------------------------------------------------------
M.text = {}
M.text.ACTION = "Restaurar" -- IRIS K1: 68 px, cabe na Fuga
M.text.CONFIRM = "Confirmar"
M.text.RELOAD = "Recarregue o bot (reabra o cliente ou escolha a config de novo no painel Bot)."

local function arquivo(p) return tostring(p):match("[^/]+$") or tostring(p) end

function M.text.describeWarnings(w)
  local partes = {}
  for i, x in ipairs(w) do
    if i > M.MAX_LIST then partes[#partes + 1] = ("e mais %d"):format(#w - M.MAX_LIST); break end
    if x.list == "chave" or x.n == 0 then
      partes[#partes + 1] = (x.list == "chave" and "" or ((x.list == "magia" and "Magias" or "Itens") .. ": "))
        .. table.concat(x.problems, ", ")
    else partes[#partes + 1] = ("%s %d: %s"):format(x.list == "magia" and "Magia" or "Item", x.n, table.concat(x.problems, ", ")) end
  end
  return table.concat(partes, "; ")
end

function M.text.warnings(w)
  local n = #w
  local t = n == 1 and "Aviso: 1 regra" or (n <= 99 and ("Aviso: %d regras"):format(n) or "Aviso: 99+ regras") -- IRIS F1-4
  return t, M.text.describeWarnings(w) .. ". Nada foi alterado: o bot usa a lista como esta, como antes."
end

function M.text.copied(hhmm, path, info)
  local tip = "Copia de seguranca gravada e relida em " .. tostring(path) .. "."
  if info and info.backup then tip = tip .. " A copia anterior ficou em " .. arquivo(path) .. ".bak." end
  return ("Copia %s, conferida"):format(hhmm),
    tip .. " A lista ja vale no bot; o proprio bot a grava ao sair do jogo ou recarregar."
end

function M.text.notCopied(err)
  return "Erro: copia nao gravada", "Nao gravou a copia de seguranca: " .. tostring(err)
    .. ". As Curas seguem funcionando; a lista fica so no bot ate ele gravar."
end

function M.text.empty(canRestore, path)
  local tip = "Nenhuma regra nesta lista."
  if canRestore then tip = tip .. " Ha uma copia com regras em " .. tostring(path) .. ": use Restaurar." end
  return canRestore and "Vazio: ha backup" or "Vazio: nenhuma cura", tip
end

function M.text.openError(name, err, canRestore, path)
  local tip = ("A lista de curas (storage.%s) esta fora do formato (%s). Nada foi apagado nem gravado: o valor fica como esta, "
    .. "e as Curas desta lista ficam pausadas."):format(name, tostring(err))
  if canRestore then tip = tip .. " Ha copia valida em " .. tostring(path) .. "."
  else tip = tip .. " Nao ha copia valida para restaurar." end
  return "Erro: lista invalida", tip
end

function M.text.restored(invalidPath)
  local tip = "A copia voltou para a lista. " .. M.text.RELOAD .. " Ate la, as Curas desta lista ficam pausadas."
  if invalidPath then tip = tip .. " O valor com erro foi guardado em " .. tostring(invalidPath) .. "." end
  return "Restaurado: recarregue", tip
end

function M.text.restoreFailed(err)
  return "Erro: nao restaurou", "Nao restaurou: " .. tostring(err) .. ". A lista ficou como estava."
end

function M.text.unavailable(err)
  return "Indisponivel: sem copia", "Modulos Lancelloth ausentes (" .. tostring(err)
    .. "). As Curas funcionam como no original, sem copia de seguranca."
end

function M.text.actionTip(path)
  return "Restaurar backup: troca a lista pela copia " .. arquivo(path) .. ". Clique duas vezes para confirmar."
end

function M.text.confirmTip(segundos)
  return ("Clique de novo em ate %d s para restaurar."):format(segundos)
end

function M.text.blockedWarn(name, err, canRestore)
  return ("Lancelloth: storage.%s nao abriu (%s). As Curas desta lista ficam pausadas e nada foi apagado."
    .. " Abra Edite%s"):format(name, tostring(err), canRestore and " e use Restaurar." or " para ver a causa.")
end

function M.text.refused(name)
  return ("Lancelloth: storage.%s esta com erro; nada foi alterado. Abra Edite para ver a causa."):format(name)
end

---------------------------------------------------------------------------
-- painel: estado de uma lista (healbot ou healbot2)
-- deps = { store, encode(v) -> texto, decode(texto) -> v, ensureDir(p),
--          get() -> valor atual em storage, set(v), hhmm() -> "HH:MM" }
---------------------------------------------------------------------------
local Panel = {}
Panel.__index = Panel

function M.panel(name, paths, deps)
  return setmetatable({ name = name, paths = paths, deps = deps, state = nil, last = nil }, Panel)
end

-- le uma copia (principal, depois .bak): valor | nil, erro
function Panel:readCopy()
  local d = self.deps
  local erros = {}
  for _, p in ipairs({ self.paths.file, self.paths.bak }) do
    local r = d.store:inspect(p, { decode = d.decode, isValid = M.isValid })
    if r.state == "ok" then return r.value, nil, p end
    erros[#erros + 1] = arquivo(p) .. ": " .. tostring(r.err or r.state)
  end
  return nil, table.concat(erros, "; ")
end

-- grava a copia se o conteudo mudou. true, info | nil, erro | false (nada a fazer)
function Panel:writeCopy(v)
  local d = self.deps
  local okE, s = pcall(d.encode, v)
  if not okE or type(s) ~= "string" then return nil, "nao foi possivel codificar (" .. tostring(s) .. ")" end
  local atual = d.store:read(self.paths.file)
  if atual == s then return false end
  pcall(d.ensureDir, self.paths.dir)
  local ok, err, info = d.store:save(self.paths.file, s, {
    isValid = function(old)
      local okD, x = pcall(d.decode, old)
      return okD and M.isValid(x)
    end,
  })
  if ok then return true, err end
  return nil, err, info
end

-- chamado depois do bloco original de inicializacao (que so roda quando
-- allowDefaults() e true). Devolve o estado.
function Panel:allowDefaults()
  local c = M.check(self.deps.get())
  return c.state ~= "invalido"
end

function Panel:open()
  local c = M.check(self.deps.get())
  self.check = c
  if c.state == "invalido" then
    local v, err, p = self:readCopy()
    self.state = "invalido"
    self.copyPath = p
    self.canRestore = v ~= nil
    self.copyErr = err
    return self.state
  end
  self.state = "ok"
  -- lista vazia nunca vai por cima de uma copia (pode ser storage perdido)
  if M.isEmpty(self.deps.get()) then
    local v, _, p = self:readCopy()
    self.canRestore = v ~= nil and not M.isEmpty(v)
    self.copyPath = p
    return self.state
  end
  self:changed()
  return self.state
end

function Panel:blocked() return self.state == "invalido" or self.state == "restaurado" end

-- depois de uma mudanca feita pelo usuario (ou na abertura): copia conferida
function Panel:changed()
  if self:blocked() then return end
  local v = self.deps.get()
  self.check = M.check(v)
  if self.check.state ~= "ok" then return end -- (nao acontece: blocked cobre)
  local vazio = self.check.spells == 0 and self.check.items == 0
  if vazio then
    -- esvaziar a lista pelo usuario tambem e copiado, mas so se ja havia copia
    -- gravada nesta sessao (senao, e o caso "storage perdido" da abertura)
    if not self.last then return end
  end
  local ok, err, info = self:writeCopy(v)
  if ok then
    self.last = { ok = true, hhmm = self.deps.hhmm(), info = err }
    self.canRestore = false
  elseif ok == nil then
    self.last = { ok = false, err = err, info = info }
  elseif not self.last then
    self.last = { ok = true, hhmm = nil } -- copia ja igual no disco
  end
end

-- confirmado: true | nil, erro (a falha tambem fica em self.restoreFail)
function Panel:restore(confirmed)
  local ok, err = self:doRestore(confirmed)
  self.restoreFail = (not ok) and err or nil
  return ok, err
end

function Panel:doRestore(confirmed)
  if confirmed ~= true then return nil, "sem confirmacao; nada foi alterado" end
  if not self.canRestore then return nil, "nao ha copia valida" end
  local v, err = self:readCopy()
  if v == nil then return nil, err end
  local d = self.deps
  local atual = d.get()
  local invalidPath
  if self.state == "invalido" then
    local okE, s = pcall(d.encode, atual)
    if not okE or type(s) ~= "string" then
      return nil, "nao foi possivel guardar o valor com erro (" .. tostring(s) .. ")"
    end
    pcall(d.ensureDir, self.paths.dir)
    -- isValid (AEGIS F0 R2): um .invalido anterior e so registro; ele vai
    -- para .invalido.json.bak em vez de sumir
    local ok, serr = d.store:save(self.paths.invalid, s, { isValid = function() return true end })
    if not ok then return nil, "nao foi possivel guardar o valor com erro: " .. tostring(serr) end
    invalidPath = self.paths.invalid
  elseif not M.isEmpty(atual) then
    return nil, "a lista nao esta vazia nem com erro; nada foi alterado"
  end
  d.set(copy(v))
  self.state = "restaurado"
  self.invalidPath = invalidPath
  self.canRestore = false
  return true
end

local function F(style, t, tip, action) return { style = style, text = t, tip = tip, action = action } end

-- rodape: { style, text, tip, action = "restore" | nil } | nil (sem rodape)
-- prioridade: restaurado > falha ao restaurar > erro ao abrir > copia nao
-- gravada > regras com problema > vazio > copia conferida
function Panel:footer()
  if self.state == "restaurado" then
    return F("LbStatusPending", M.text.restored(self.invalidPath))
  end
  local acao = self.canRestore and "restore" or nil
  if self.restoreFail then
    local t, tip = M.text.restoreFailed(self.restoreFail)
    return F("LbStatusError", t, tip, acao)
  end
  if self.state == "invalido" then
    local t, tip = M.text.openError(self.name, self.check and self.check.err, self.canRestore, self.copyPath)
    return F("LbStatusError", t, tip, acao)
  end
  if self.last and not self.last.ok then
    return F("LbStatusError", M.text.notCopied(self.last.err))
  end
  local c = self.check or M.check(self.deps.get())
  if c.state == "ok" and #c.warnings > 0 then
    return F("LbStatusPending", M.text.warnings(c.warnings)) -- IRIS F1-4: nao bloqueia, nao e erro
  end
  if c.state == "ok" and c.spells == 0 and c.items == 0 then
    local t, tip = M.text.empty(self.canRestore, self.copyPath)
    return F("LbStatusUnavailable", t, tip, acao)
  end
  if self.last and self.last.ok and self.last.hhmm then
    return F("LbStatusSaved", M.text.copied(self.last.hhmm, self.paths.file, self.last.info))
  end
  return nil
end

-- aviso quando o usuario mexe numa lista pausada
function Panel:refusedText()
  if self.state == "restaurado" then
    return ("Lancelloth: storage.%s foi restaurada; recarregue o bot para usar. Nada foi alterado."):format(self.name)
  end
  return M.text.refused(self.name)
end

-- aviso no console ao carregar uma lista com erro (AEGIS F4-1)
function Panel:openWarning()
  if self.state ~= "invalido" then return nil end
  return M.text.blockedWarn(self.name, self.check and self.check.err, self.canRestore)
end

-- dependencias reais do cliente (globais do contexto do bot)
function M.deps(env, name)
  local L = env.Lancelloth
  return {
    store = L.store.new(L.gresourcesBackend(env.g_resources)),
    encode = function(v) return env.json.encode(v, 2) end,
    decode = function(s) return env.json.decode(s) end,
    ensureDir = function(p)
      local base = p:match("^(.*)/[^/]+$")
      if base and not env.g_resources.directoryExists(base) then env.g_resources.makeDir(base) end
      if not env.g_resources.directoryExists(p) then env.g_resources.makeDir(p) end
    end,
    get = function() return env.storage[name] end,
    set = function(v) env.storage[name] = v end,
    hhmm = function() return env.os.date("%H:%M") end,
  }
end

Lancelloth = Lancelloth or {}
Lancelloth.curasConfig = M
return M
