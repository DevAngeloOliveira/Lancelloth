-- supplies_config.lua - regras do Supplies.json (F3, R-L03/R-L04). Lua 5.1/LuaJIT.
-- So dados: sem g_game, g_ui, g_resources, rede, load nem dofile.
-- Publica-se em Lancelloth.suppliesConfig e tambem devolve o modulo.
--
-- Formato (lido da origem, vBot/supplies.lua):
--   { supplies = { currentProfile = "<nome>",
--                  ["<nome>"] = { items = { ["<id>"] = { min, max, avg } },
--                                 capSwitch, SoftBoots, imbues, staminaSwitch,
--                                 capValue, staminaValue } } }
--   Formato antigo de perfil (convertido pelo supplies.lua): item1..item6,
--   item1Min..item6Min, item1Max..item6Max.
-- Regra R-L03: em cada item, Min <= Max. Um par invalido nunca e gravado,
-- exceto o par que ja estava no arquivo e nao mudou (a F3 nao corrige dado
-- do usuario sozinha; a UI mostra o erro).
local M = {}

M.PANEL = "supplies"
M.FOOTER_MAX = 23 -- caracteres na faixa do rodape do SuppliesWindow (DESIGN §5)
M.FLAGS = { "capSwitch", "SoftBoots", "imbues", "staminaSwitch" }
M.VALUES = { "capValue", "staminaValue" }
M.FIELDS = { "min", "max", "avg" }

-- Numero ou texto numerico (capValue sai como texto do onTextChange). nil se nao for.
function M.toNumber(v)
  if type(v) == "number" then
    if v ~= v or v == math.huge or v == -math.huge then return nil end
    return v
  end
  if type(v) == "string" and v:match("^%s*%-?%d+%.?%d*%s*$") then return tonumber(v) end
  return nil
end

-- Formata numero sem tostring (5.1 "3" x 5.3+ "3.0").
function M.fmt(v)
  local n = M.toNumber(v)
  if not n then return tostring(v) end
  if n == math.floor(n) then return ("%.0f"):format(n) end
  return ("%.15g"):format(n)
end

-- true | false, motivo
function M.checkPair(min, max)
  local a, b = M.toNumber(min), M.toNumber(max)
  if a == nil or b == nil then return true end -- sem par numerico, nada a comparar
  if a > b then return false, ("Min %s e maior que Max %s"):format(M.fmt(a), M.fmt(b)) end
  return true
end

-- Esquema minimo para o .bak rotativo (AEGIS F0 R1): so rotaciona se o
-- conteudo atual for um Supplies.json utilizavel.
function M.isValidConfig(v)
  if type(v) ~= "table" then return false end
  local p = v[M.PANEL]
  if type(p) ~= "table" or type(p.currentProfile) ~= "string" then return false end
  local perfis = 0
  for k, prof in pairs(p) do
    if k ~= "currentProfile" then
      if type(k) ~= "string" or type(prof) ~= "table" then return false end
      if prof.items ~= nil then
        if type(prof.items) ~= "table" then return false end
        for id, e in pairs(prof.items) do
          if type(id) ~= "string" or type(e) ~= "table" then return false end
        end
      end
      perfis = perfis + 1
    end
  end
  return perfis > 0
end

local function sortedKeys(t)
  local ks = {}
  for k in pairs(t) do ks[#ks + 1] = k end
  table.sort(ks, function(a, b) return tostring(a) < tostring(b) end)
  return ks
end

-- Pares invalidos de todos os perfis, em ordem estavel.
-- { { profile = nome, item = "<id>", min = n, max = n }, ... }
function M.invalidPairs(cfg)
  local out = {}
  local p = type(cfg) == "table" and cfg[M.PANEL]
  if type(p) ~= "table" then return out end
  for _, nome in ipairs(sortedKeys(p)) do
    local prof = p[nome]
    if type(prof) == "table" and type(prof.items) == "table" then
      for _, id in ipairs(sortedKeys(prof.items)) do
        local e = prof.items[id]
        if type(e) == "table" and not M.checkPair(e.min, e.max) then
          out[#out + 1] = { profile = nome, item = tostring(id), min = M.toNumber(e.min), max = M.toNumber(e.max) }
        end
      end
    end
  end
  return out
end

-- Trincas (id, min, max) presentes na linha de base, nos dois formatos.
local function baselineTriples(base)
  local set = {}
  local p = type(base) == "table" and base[M.PANEL]
  if type(p) ~= "table" then return set end
  local function add(id, min, max)
    local a, b = M.toNumber(min), M.toNumber(max)
    if id ~= nil and a and b then set[M.fmt(id) .. "|" .. M.fmt(a) .. "|" .. M.fmt(b)] = true end
  end
  for _, prof in pairs(p) do
    if type(prof) == "table" then
      if type(prof.items) == "table" then
        for id, e in pairs(prof.items) do
          if type(e) == "table" then add(id, e.min, e.max) end
        end
      end
      for i = 1, 6 do add(prof["item" .. i], prof["item" .. i .. "Min"], prof["item" .. i .. "Max"]) end
    end
  end
  return set
end

-- Pares invalidos que nao vieram iguais do arquivo (linha de base): estes
-- bloqueiam a gravacao. Par invalido que ja estava no arquivo e nao mudou
-- (inclusive renomeado de perfil ou convertido do formato antigo) passa.
function M.newInvalidPairs(cfg, baseline)
  local set, out = baselineTriples(baseline), {}
  for _, b in ipairs(M.invalidPairs(cfg)) do
    if not set[M.fmt(b.item) .. "|" .. M.fmt(b.min) .. "|" .. M.fmt(b.max)] then out[#out + 1] = b end
  end
  return out
end

function M.describeInvalid(list)
  local partes = {}
  for i, b in ipairs(list) do
    if i > 3 then partes[#partes + 1] = ("e mais %d"):format(#list - 3); break end
    partes[#partes + 1] = ("Item %s (%s): Min %s e maior que Max %s"):format(
      b.item, b.profile, M.fmt(b.min), M.fmt(b.max))
  end
  return table.concat(partes, "; ")
end

function M.copy(v, seen)
  if type(v) ~= "table" then return v end
  seen = seen or {}
  if seen[v] then return seen[v] end
  local t = {}
  seen[v] = t
  for k, x in pairs(v) do t[M.copy(k, seen)] = M.copy(x, seen) end
  return t
end

---------------------------------------------------------------------------
-- Pendente: diferenca entre o instantaneo ao abrir e o estado atual.
-- instantaneo = { items = { ["<id>"] = { min, max, avg } }, capSwitch, ..., capValue, ... }
---------------------------------------------------------------------------
local function same(a, b)
  local x, y = M.toNumber(a), M.toNumber(b)
  if x ~= nil and y ~= nil then return x == y end
  if type(a) == "boolean" or type(b) == "boolean" or a == nil or b == nil then
    return (a and true or false) == (b and true or false)
  end
  return a == b
end

function M.diffCount(a, b)
  local n = 0
  local ia, ib = a.items or {}, b.items or {}
  for id, ea in pairs(ia) do
    local eb = ib[id]
    if not eb then n = n + 1
    else for _, f in ipairs(M.FIELDS) do if not same(ea[f], eb[f]) then n = n + 1 end end end
  end
  for id in pairs(ib) do if not ia[id] then n = n + 1 end end
  for _, f in ipairs(M.FLAGS) do if not same(a[f], b[f]) then n = n + 1 end end
  for _, f in ipairs(M.VALUES) do if not same(a[f] or 0, b[f] or 0) then n = n + 1 end end
  return n
end

---------------------------------------------------------------------------
-- Textos do rodape (cabem em FOOTER_MAX caracteres) e dicas
---------------------------------------------------------------------------
function M.ulen(s)
  local _, n = s:gsub("[^\128-\191]", "")
  return n
end

M.text = {}
function M.text.pending(n)
  local t
  if n == 1 then t = "Pendente: 1 alteracao"
  elseif n <= 99 then t = ("Pendente: %d alteracoes"):format(n)
  else t = "Pendente: 99+ alter." end
  return t, "Salva ao fechar (Close ou Esc)."
end

function M.text.saved(hhmm, info)
  local tip = "Gravado e relido do disco."
  if info and info.backup then tip = tip .. " Versao anterior em Supplies.json.bak."
  elseif info and info.backupKept then
    tip = tip .. " O arquivo anterior estava ilegivel; a copia boa continua em Supplies.json.bak."
  end
  return ("Salvo %s, conferido"):format(hhmm), tip
end

function M.text.saveError(err, info)
  local tip = "Nao salvou: " .. tostring(err or "motivo desconhecido") .. "."
  if info and info.invalid then
    tip = "Nao salvou: " .. M.describeInvalid(info.invalid) .. ". Nada foi gravado."
    return "Erro: Min > Max", tip
  end
  if info and info.backupPath then
    tip = tip .. " Copia conferida em " .. info.backupPath .. "."
  elseif info == nil or info.altered == false or info.restored then
    tip = tip .. " Original mantido."
  end
  return "Erro: nao salvou", tip
end

-- campo: "Min" ou "Max"; anterior: valor que voltou ao campo
function M.text.validation(minV, maxV, campo, anterior)
  return "Erro: Min > Max", ("Min %s e maior que Max %s. %s voltou a %s."):format(
    M.fmt(minV), M.fmt(maxV), campo, M.fmt(anterior))
end

-- par invalido sendo digitado (IRIS A1): o valor anterior volta ao sair do campo
function M.text.typing(minV, maxV)
  return "Erro: Min > Max", ("Min %s e maior que Max %s. Ao sair do campo, o valor anterior volta."):format(
    M.fmt(minV), M.fmt(maxV))
end

-- par invalido vindo do arquivo (D-F3-1, APOLLO A2): contagem no rodape,
-- itens na dica; prioridade sobre "Salvo"
function M.text.preexisting(list)
  local n = #list
  local t = n <= 99 and ("Erro: Min > Max (%d)"):format(n) or "Erro: Min > Max (99+)"
  return t, ("%d %s com Min maior que Max: "):format(n, n == 1 and "item" or "itens")
    .. M.describeInvalid(list) .. ". O par veio assim do arquivo e nao foi alterado; corrija Min ou Max."
end

-- item novo com Max ainda em 0 nao tocado (APOLLO A1): Max acompanha o Min
function M.text.adjusted(maxV)
  return ("Max ajustado para %s."):format(M.fmt(maxV))
end

-- rede de seguranca ao fechar (D-F3-2): dito na abertura seguinte
-- list = { { item = "<id>", min = n, max = n } }
function M.text.reverted(list)
  local partes = {}
  for i, b in ipairs(list) do
    if i > 3 then partes[#partes + 1] = ("e mais %d"):format(#list - 3); break end
    partes[#partes + 1] = ("Item %s: Min %s era maior que Max %s"):format(b.item, M.fmt(b.min), M.fmt(b.max))
  end
  return "Erro: Min voltou a 0", table.concat(partes, "; ") .. ". Ao fechar, o Min voltou a 0 e foi gravado assim."
end

---------------------------------------------------------------------------
-- F4 (T-L06): erro ao abrir e restauracao. oe = Lancelloth.openError.supply
-- { state, err, path, backup = { path, valid, err }, canRestore, restored, restoredAt }
---------------------------------------------------------------------------
local function nomeArquivo(p) return tostring(p):match("[^/]+$") or tostring(p) end

function M.text.openError(oe)
  local nome = nomeArquivo(oe.path)
  local t = ({ leitura = "Erro: nao abriu", tamanho = "Erro: arquivo grande" })[oe.state]
    or "Erro: arquivo invalido"
  local tip = nome .. " nao abriu (" .. tostring(oe.err) .. "). Nada desta janela sera gravado;"
    .. " o arquivo foi mantido."
  if oe.canRestore then
    tip = tip .. " Ha copia valida em " .. nome .. ".bak: use Restaurar backup."
  elseif oe.backup and oe.backup.valid then
    tip = tip .. " Ha copia valida em " .. nome .. ".bak, mas o arquivo atual nao pode ser guardado antes;"
      .. " restaure a copia a mao."
  elseif oe.backup and oe.backup.err and not tostring(oe.backup.err):find("ausente", 1, true) then
    tip = tip .. " A copia " .. nome .. ".bak tambem nao serve (" .. tostring(oe.backup.err) .. ")."
  else
    tip = tip .. " Nao ha copia em " .. nome .. ".bak."
  end
  return t, tip
end

function M.text.restored(oe)
  local nome = nomeArquivo(oe.path)
  return "Restaurado: recarregue", nome .. " voltou da copia " .. nome .. ".bak as " .. tostring(oe.restoredAt)
    .. ", conferido no disco. O arquivo com erro esta em " .. nome .. ".invalido. Recarregue o bot para"
    .. " usar os valores restaurados; ate la nada desta janela e gravado."
end

function M.text.restoreFailed(err)
  return "Erro: nao restaurou", "Nao restaurou: " .. tostring(err) .. "."
end

M.text.ACTION = "Restaurar backup"
M.text.CONFIRM = "Confirmar"
function M.text.actionTip(oe)
  local nome = nomeArquivo(oe.path)
  return "Troca " .. nome .. " pela copia " .. nome .. ".bak. O arquivo atual vai antes para " .. nome
    .. ".invalido. Pede confirmacao."
end
function M.text.confirmTip(oe, segundos)
  local nome = nomeArquivo(oe.path)
  return ("Clique de novo em ate %d s para restaurar: troca %s pela copia %s.bak. O arquivo atual vai para %s.invalido.")
    :format(segundos, nome, nome, nome)
end

Lancelloth = Lancelloth or {}
Lancelloth.suppliesConfig = M
return M
