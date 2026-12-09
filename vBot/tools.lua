-- Optional controls in the existing Tools tab. No polling or auto-start.
setDefaultTab("Tools")

-- Do not resurrect the retired analysis controls in normal profile mode.
if storage.lancellothLegacyComboLab ~= true then return end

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
