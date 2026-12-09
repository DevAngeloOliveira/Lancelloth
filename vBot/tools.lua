-- Optional controls in the existing Tools tab. No polling or auto-start.
setDefaultTab("Tools")
UI.Separator()
UI.Label("-- Lancelloth | Diagnosticos --")

local function info(title, message)
  message = tostring(message or "OK")
  if modules and modules.corelib and modules.corelib.displayInfoBox then
    modules.corelib.displayInfoBox(title, message)
  else
    print(title .. ": " .. message)
  end
end
local function api(name, method)
  local service = Lancelloth and Lancelloth[name]
  if type(service) ~= "table" or type(service[method]) ~= "function" then
    local errors = Lancelloth and Lancelloth.loadErrors
    local detail = errors and errors[name]
    return nil, "API indisponivel: " .. name .. "." .. method .. (detail and ("\n" .. tostring(detail)) or "")
  end
  return service[method]
end
local function button(title, fn)
  UI.Button(title, function()
    local ok, message = pcall(fn)
    if not ok then info(title, "Falha: " .. tostring(message))
    elseif message ~= nil then info(title, message) end
  end)
end
local function invoke(name, method, ...)
  local fn, err = api(name, method)
  if not fn then return false, err end
  return fn(...)
end
local function result(ok, reason)
  if not ok then return "Nao aplicado: " .. tostring(reason or "indisponivel") end
  return reason and ("OK: " .. tostring(reason)) or "OK"
end
local function trim(s) return s:match("^%s*(.-)%s*$") end
local function fields(s)
  local out = {}
  for value in (s .. "|"):gmatch("(.-)|") do out[#out+1] = trim(value) end
  return out
end
local function number(s)
  local n = tonumber(s)
  if not n or n ~= n or n < 0 or n == math.huge then return nil end
  return n
end

-- Require two deliberate clicks for an active-profile replacement. The
-- confirmation is tied to the observed session, action and input, not stored.
local profileName, worldName, pending = "", "", nil
local function worldArg() return worldName ~= "" and worldName or nil end
local function sessionKey()
  if not player or (g_game.isOnline and not g_game.isOnline()) then return nil end
  local name = player:getName()
  if type(name) ~= "string" or name == "" then return nil end
  local world = worldName
  if type(g_game.getWorldName) == "function" then
    local ok, value = pcall(g_game.getWorldName)
    if ok and type(value) == "string" and value:match("%S") then world = value end
  end
  if world == "" then return nil end
  return #world .. ":" .. world .. name
end
local function confirm(action, name)
  local key = sessionKey()
  if not key or type(now) ~= "number" or now ~= now or math.abs(now) == math.huge then
    pending = nil; return false, "Sessao indisponivel; informe o mundo se necessario."
  end
  if pending and pending.action == action and pending.name == name and pending.key == key
      and now >= pending.time and now - pending.time <= 10000 then
    pending = nil; return true
  end
  pending = {action=action, name=name, key=key, time=now}
  return false, "Desligue Cura, Potion e Fuga e feche os editores. Repita este botao em ate 10 s para confirmar."
end
UI.Label("Perfil Recovery / Fuga")
UI.TextEdit("", function(_, text) profileName = trim(text); pending = nil end)
UI.Label("Mundo (se API indisponivel)")
UI.TextEdit("", function(_, text) worldName = trim(text); pending = nil end)
button("Listar perfis", function()
  local names, err, active = invoke("Recovery", "listProfiles", worldArg())
  if type(names) ~= "table" then return result(false, err) end
  return "Ativo: " .. tostring(active or "sem nome") .. "\n" .. (#names > 0 and table.concat(names, "\n") or "Nenhum perfil salvo")
end)
button("Salvar novo perfil", function()
  pending = nil
  return result(invoke("Recovery", "saveProfile", profileName, false, worldArg()))
end)
button("Aplicar perfil (2 cliques)", function()
  if profileName == "" then return "Informe o nome do perfil." end
  local ok, reason = confirm("apply", profileName)
  if not ok then return reason end
  return result(invoke("Recovery", "setActiveProfile", profileName, true, worldArg()))
end)
button("Restaurar anterior (2 cliques)", function()
  local ok, reason = confirm("restore", "")
  if not ok then return reason end
  return result(invoke("Recovery", "restorePreviousProfile", true, worldArg()))
end)

UI.Label("Compor: novo | Cura | Fuga")
local compositionInput = ""
UI.TextEdit("", function(_, text) compositionInput = text; pending = nil end)
button("Compor novo perfil", function()
  pending = nil
  local p = fields(compositionInput)
  if #p ~= 3 or p[1] == "" or p[2] == "" or p[3] == "" then
    return "Informe nome novo e dois perfis salvos, separados por |."
  end
  return result(invoke("Recovery", "composeProfile", p[1], p[2], p[3], false, worldArg()))
end)

-- Legacy controls remain available when the native Combo Lab fails to load.
if not (Lancelloth and Lancelloth.ComboLabReady) then
UI.Separator()
UI.Label("Combo Tester | somente simulacao")
UI.Label("Passos | intervalo ms | monstros | mana")
local comboInput = "8|1000|3|"
UI.TextEdit(comboInput, function(_, text) comboInput = text end)
button("Simular Combo / UP", function()
  local p = fields(comboInput)
  if #p ~= 4 then return "Informe quatro campos separados por |. Mana vazia = desconhecida." end
  local steps, interval, monsters, mp = number(p[1]), number(p[2]), number(p[3]), number(p[4])
  if not steps or steps % 1 ~= 0 or steps < 1 or steps > 16 or not interval or interval <= 0
      or not monsters or monsters % 1 ~= 0 or (p[4] ~= "" and not mp) then return "Parametros invalidos (1 a 16 passos)." end
  local rows, err = invoke("Combo", "plan", {steps=steps, intervalMs=interval, monsters=monsters, mana=mp, allowArea=true})
  if type(rows) ~= "table" then return result(false, err) end
  local lines = {"Simulacao UP; nao envia magias. Mana/cooldown desconhecidos nao sao estimados."}
  for _, row in ipairs(rows) do
    lines[#lines+1] = tostring(row.time) .. " ms: " .. tostring(row.spell or "aguardar") .. " | MP: " .. tostring(row.mana or "?")
  end
  return table.concat(lines, "\n")
end)

UI.Separator()
UI.Label("Spell Registry | dados manuais")
UI.Label("Formula | mana | CD ms | grupo | CD grupo")
local spellInput = ""
UI.TextEdit("", function(_, text) spellInput = text end)
button("Consultar magia", function()
  local p = fields(spellInput)
  local meta, err = invoke("Spells", "get", p[1])
  if type(meta) ~= "table" then return result(false, err) end
  local lines = {p[1]}
  for _, key in ipairs({"manaCost", "cooldownMs", "group", "groupCooldownMs", "range", "kind"}) do
    lines[#lines+1] = key .. ": " .. tostring(meta[key] == nil and "desconhecido" or meta[key])
  end
  return table.concat(lines, "\n")
end)
button("Salvar dados da magia", function()
  local p = fields(spellInput)
  if #p ~= 5 or p[1] == "" then return "Informe cinco campos separados por |. Vazio preserva o valor atual." end
  local meta, err = invoke("Spells", "get", p[1])
  if type(meta) ~= "table" then return result(false, err) end
  for i, key in pairs({[2]="manaCost",[3]="cooldownMs",[5]="groupCooldownMs"}) do
    if p[i] ~= "" then
      local value = number(p[i])
      if not value then return "Numero invalido: " .. key end
      meta[key] = value
    end
  end
  if p[4] ~= "" then meta.group = p[4] end
  return result(invoke("Spells", "configure", p[1], meta))
end)

end

UI.Separator()
UI.Label("Hunt Analytics | local")
button("Iniciar metricas", function() return result(invoke("HuntMetrics", "start")) end)
button("Parar metricas", function() return result(invoke("HuntMetrics", "stop")) end)
button("Consultar metricas", function()
  local s, err = invoke("HuntMetrics", "snapshot")
  if type(s) ~= "table" then return result(false, err) end
  return table.concat({
    "Coleta: " .. (s.running and "ativa" or "parada"),
    "Tempo ativo (s): " .. tostring((s.activeMs or 0)/1000),
    "XP observado: " .. tostring(s.xp or "desconhecido"),
    "XP/h: " .. (s.xpPerHour and string.format("%.0f", s.xpPerHour) or "desconhecido"),
    "Kills registrados: " .. tostring(s.kills or 0),
    "Subtotal precificado: " .. tostring(s.knownBalance or 0),
    "Kills/loot/consumo dependem de observacoes explicitas; subtotal nao e lucro total."
  }, "\n")
end)

-- Explicit report, no attempts to initialize or enable an automation.
button("Diagnostico das APIs", function()
  local errors = Lancelloth and Lancelloth.loadErrors or {}
  local lines = {}
  for _, entry in ipairs({
    {"Recovery", "listProfiles"}, {"Combo", "plan"}, {"Spells", "get"},
    {"HuntMetrics", "snapshot"}, {"InventoryGate", "status"}
  }) do
    local fn, err = api(entry[1], entry[2])
    lines[#lines+1] = entry[1] .. ": " .. (fn and "carregada" or tostring(err))
  end
  if errors.FriendHealer then lines[#lines+1] = "FriendHealer: " .. tostring(errors.FriendHealer) end
  return table.concat(lines, "\n")
end)
