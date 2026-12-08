local cavebotMacro = nil
local config = nil

-- ui
local configWidget = UI.Config()
local ui = UI.createWidget("CaveBotPanel")

ui.list = ui.listPanel.list -- shortcut
CaveBot.actionList = ui.list

if CaveBot.Editor then
  CaveBot.Editor.setup()
end
if CaveBot.Config then
  CaveBot.Config.setup()
end
for extension, callbacks in pairs(CaveBot.Extensions) do
  if callbacks.setup then
    callbacks.setup()
  end
end

-- main loop, controlled by config
local actionRetries = 0
local prevActionResult = true
local retryOwner
local retryLimits = {}
local retryPolicies = {}
local retryStarted, retryLast

-- Optional timing for retry sequences; no new route behavior by default.
CaveBot.setRetryTiming = function(actionName, timeoutMs, backoffMs)
  if type(actionName) ~= "string" or not CaveBot.Actions[actionName] then return false, "invalid action" end
  local function valid(n) return type(n) == "number" and n >= 0 and n < math.huge and n % 1 == 0 end
  if not valid(timeoutMs) or not valid(backoffMs) then return false, "invalid timing" end
  retryPolicies[actionName] = (timeoutMs > 0 or backoffMs > 0) and {timeout=timeoutMs,backoff=backoffMs} or nil
  return true
end

-- Optional per-action guard. Existing routes keep their current retry policy.
-- Limits are session-local; zero removes the override.
CaveBot.setRetryLimit = function(actionName, limit)
  if type(actionName) ~= "string" or not CaveBot.Actions[actionName]
      or type(limit) ~= "number" or limit < 0 or limit == math.huge
      or limit ~= math.floor(limit) then
    return false, "invalid action or retry limit"
  end
  retryLimits[actionName] = limit > 0 and limit or nil
  return true
end

-- Reserve the existing synchronous waypoint batch, not individual nested
-- helper calls. A denied reservation must not consume a route retry.
local inventoryActions = {
  depositor=true, withdraw=true, inwithdraw=true, dpwithdraw=true,
  buysupplies=true, sellall=true,
}
local function executeWaypoint(name, callback, value, retries, prev)
  local gate = Lancelloth and Lancelloth.InventoryGate
  local function invoke()
    CaveBot.resetWalking()
    return callback(value, retries, prev)
  end
  if type(name) ~= "string" or not inventoryActions[name:lower()]
      or not gate or not gate.isEnabled or not gate.isEnabled() then
    return invoke()
  end
  local dispatched, result = gate.dispatch("cavebot_inventory", name, 500, function()
    -- Preserve false/nil as waypoint results, not transport rejection.
    return {value = invoke()}
  end)
  if not dispatched then
    if result == "busy" or result == "manual_busy" or result == "offline" then
      return "inventory_deferred"
    end
    error("inventory waypoint dispatch: " .. tostring(result))
  end
  return result.value
end

cavebotMacro = macro(20, function()
  if TargetBot and TargetBot.isActive() and not TargetBot.isCaveBotActionAllowed() then
    CaveBot.resetWalking()
    return -- target bot or looting is working, wait
  end
  
  if CaveBot.doWalking() then
    return -- executing walking3
  end
  
  local actions = ui.list:getChildCount()
  if actions == 0 then return end
  local currentAction = ui.list:getFocusedChild()
  if not currentAction then
    currentAction = ui.list:getFirstChild()
  end
  if not currentAction then return end
  if retryOwner ~= currentAction then
    actionRetries = 0
    retryStarted, retryLast = nil, nil
    retryOwner = currentAction
  end
  local action = CaveBot.Actions[currentAction.action]  
  local value = currentAction.value
  local policy = retryPolicies[currentAction.action]
  local clock = type(now) == "number" and now == now and math.abs(now) < math.huge and now or nil
  if not clock or (retryLast and clock < retryLast) then retryStarted, retryLast = nil, nil end
  if policy and clock and retryStarted and policy.timeout > 0 and clock - retryStarted >= policy.timeout then
    actionRetries, retryOwner, prevActionResult = 0, nil, false
    warn("CaveBot: retry timeout for " .. tostring(currentAction.action) .. "; paused.")
    CaveBot.setOff()
    return
  end
  if policy and clock and retryLast and clock - retryLast < policy.backoff then return end
  local retry = false
  if action then
    local status, result = pcall(function()
      return executeWaypoint(currentAction.action, action.callback, value, actionRetries, prevActionResult)
    end)
    if status then
      if result == "inventory_deferred" then
        return
      elseif result == "retry" then
        actionRetries = actionRetries + 1
        if policy and clock then retryStarted = retryStarted or clock; retryLast = clock end
        local limit = retryLimits[currentAction.action]
        if limit and actionRetries > limit then
          actionRetries, retryOwner, prevActionResult = 0, nil, false
          warn("CaveBot: retry limit reached for " .. tostring(currentAction.action) .. "; paused.")
          CaveBot.setOff()
          return
        end
        retry = true
      elseif type(result) == 'boolean' then
        actionRetries = 0
        prevActionResult = result
      else
        actionRetries, prevActionResult = 0, false
        warn("Invalid return from cavebot action (" .. currentAction.action .. "), should be \"retry\", false or true, is: " .. tostring(result))
      end
    else
      actionRetries, prevActionResult = 0, false
      warn("warn while executing cavebot action (" .. currentAction.action .. "):\n" .. tostring(result))
    end    
  else
    actionRetries, prevActionResult = 0, false
    warn("Invalid cavebot action: " .. tostring(currentAction.action))
  end
  
  if retry then
    return
  end
  
  local focused = ui.list:getFocusedChild()
  if focused and currentAction ~= focused then
    -- focused child can change durring action, get it again and reset state
    currentAction = ui.list:getFocusedChild() or ui.list:getFirstChild()
    actionRetries = 0
    prevActionResult = true
  end
  retryOwner = nil
  actions = ui.list:getChildCount()
  if actions == 0 then return end
  local currentIndex = ui.list:getChildIndex(currentAction)
  if not currentIndex or currentIndex < 1 then
    ui.list:focusChild(ui.list:getFirstChild())
    return
  end
  local nextAction = currentIndex + 1
  if nextAction > actions then
    nextAction = 1
  end
  ui.list:focusChild(ui.list:getChildByIndex(nextAction))
end)

-- Lancelloth F9 (R-L10, DECISAO-F9 da IRIS): linha Status com On, Off ou o
-- erro de perfil. So apresentacao: le o perfil, nao grava, nao liga nem
-- desliga nada (o macro segue o switch como antes).
-- AEGIS F9-3: sem a linha no .otui (pacote antigo), nada disto roda.
-- AEGIS F9-2: perfil que o framework carregou com dados nao e relido.
local lbBCS = Lancelloth and Lancelloth.get and Lancelloth.get("botConfigStatus")
local lbStatusColor
if ui.status then
  ui.status.left:setText("Status:")
  lbStatusColor = ui.status.right:getColor()
end
-- F9b (T-L06): com botconfig_save, o perfil grava conferido com .bak (isValid
-- no formato do perfil, pelo lancelloth_store) e perfil que nao abriu nao e
-- gravado. Sem os modulos, CaveBot.save grava como o original.
local lbEnv = { configDir = configDir, g_resources = g_resources, json = json, table = table }
local lbSave = Lancelloth and Lancelloth.get and Lancelloth.get("botConfigSave")
local lbSaveStore
if lbSave and lbBCS then
  local ok, s = pcall(function() return Lancelloth.get("store").new(Lancelloth.get("gresourcesBackend")(g_resources)) end)
  lbSaveStore = ok and s or nil
end
local lbView, lbSaveErr -- estado do perfil (F9) e erro da ultima gravacao (F9b)
local function lbShowStatus()
  if not ui.status then return end
  local v = lbSaveErr or lbView
  -- F9b (IRIS): perfil que abriu sem passos: aviso na cor normal
  if lbBCS and not v.semEstado and not v.isError and v.text == lbBCS.text.ON and ui.list:getChildCount() == 0 then
    v = lbBCS.emptyView()
  end
  ui.status.right:setText(v.text)
  ui.status.right:setColor(v.isError and lbBCS.ERROR_COLOR or lbStatusColor)
  for _, w in ipairs({ ui.status, ui.status.left, ui.status.right }) do w:setTooltip(v.tip) end -- IRIS C1
end
local function lbProfileStatus(name, enabled, data)
  if not ui.status then return end
  -- semEstado: sem modulo ou com erro nele, so On/Off (nem Vazio)
  local v = { text = enabled and "On" or "Off", tip = "", isError = false, semEstado = true }
  if lbBCS then
    local ok, r = pcall(function()
      local loaded = type(data) == "table" and next(data) ~= nil
      local c = enabled and not loaded and lbBCS.check(lbBCS.deps(lbEnv), "cavebot_configs", name, "cfg") or nil
      return lbBCS.view(enabled, c, lbSaveStore ~= nil)
    end)
    if ok then v = r end
  end
  lbView, lbSaveErr = v, nil
  lbShowStatus()
end
-- true: tratado aqui (gravou, recusou ou falhou sem gravar); false: grava como o original
local function lbProtectedSave(data)
  if not lbSaveStore then return false end
  local name
  local ok, r = pcall(function() -- AEGIS F9b-2: o storage tambem e lido no pcall
    name = storage._configs.cavebot_configs.selected
    return lbSave.guarded(lbSaveStore, lbSave.deps(lbEnv), function(d, n, e)
      return lbBCS.check(lbBCS.deps(lbEnv), d, n, e)
    end, "cavebot_configs", name, "cfg", data)
  end)
  if not ok then r = lbSave.internalFailure(name, "cfg", r) end
  if r.saved then
    lbSaveErr = nil
    if lbView and lbView.isError then lbView = lbBCS.view(config.isOn(), nil, true) end -- o perfil agora abre
  else
    if r.failed then lbSaveErr = lbBCS.saveErrorView(r.file, r.failed) end
    warn(lbBCS.saveWarning(r))
  end
  lbShowStatus()
  return true
end

-- config, its callback is called immediately, data can be nil
local lastConfig = ""
config = Config.setup("cavebot_configs", configWidget, "cfg", function(name, enabled, data)
  lbProfileStatus(name, enabled, data) -- F9: so o texto da linha Status
  if enabled and CaveBot.Recorder.isOn() then
    CaveBot.Recorder.disable()
    CaveBot.setOff()
    return    
  end

  local currentActionIndex = ui.list:getChildIndex(ui.list:getFocusedChild())
  ui.list:destroyChildren()
  if not data then
    actionRetries, retryOwner, prevActionResult = 0, nil, true
    CaveBot.resetWalking()
    return cavebotMacro.setOff()
  end
  
  local cavebotConfig = nil
  for k,v in ipairs(data) do
    if type(v) == "table" and #v == 2 then
      if v[1] == "config" then
        local status, result = pcall(function()
          return json.decode(v[2])
        end)
        if not status then
          warn("warn while parsing CaveBot extensions from config:\n" .. result)
        else
          cavebotConfig = result
        end
      elseif v[1] == "extensions" then
        local status, result = pcall(function()
          return json.decode(v[2])
        end)
        if not status then
          warn("warn while parsing CaveBot extensions from config:\n" .. result)
        else
          for extension, callbacks in pairs(CaveBot.Extensions) do
            if callbacks.onConfigChange then
              callbacks.onConfigChange(name, enabled, result[extension])
            end
          end
        end
      else
        CaveBot.addAction(v[1], v[2])
      end
    end
  end

  CaveBot.Config.onConfigChange(name, enabled, cavebotConfig)
  
  actionRetries, retryOwner = 0, nil
  CaveBot.resetWalking()
  prevActionResult = true
  cavebotMacro.setOn(enabled)
  cavebotMacro.delay = nil
  lbShowStatus() -- F9b: Vazio so depois de montar a lista
  if lastConfig == name then 
    -- restore focused child on the action list
    ui.list:focusChild(ui.list:getChildByIndex(currentActionIndex))
  end
  lastConfig = name  
end)

-- ui callbacks
ui.showEditor.onClick = function()
  if not CaveBot.Editor then return end
  if ui.showEditor:isOn() then
    CaveBot.Editor.hide()
    ui.showEditor:setOn(false)
  else
    CaveBot.Editor.show()
    ui.showEditor:setOn(true)
  end
end

ui.showConfig.onClick = function()
  if not CaveBot.Config then return end
  if ui.showConfig:isOn() then
    CaveBot.Config.hide()
    ui.showConfig:setOn(false)
  else
    CaveBot.Config.show()
    ui.showConfig:setOn(true)
  end
end

-- public function, you can use them in your scripts
CaveBot.isOn = function()
  return config.isOn()
end

CaveBot.isOff = function()
  return config.isOff()
end

CaveBot.setOn = function(val)
  if val == false then  
    return CaveBot.setOff(true)
  end
  config.setOn()
end

CaveBot.setOff = function(val)
  if val == false then  
    return CaveBot.setOn(true)
  end
  config.setOff()
end

CaveBot.getCurrentProfile = function()
  return storage._configs.cavebot_configs.selected
end

CaveBot.lastReachedLabel = function()
  return vBot.lastLabel
end

CaveBot.gotoNextWaypointInRange = function()
  local currentAction = ui.list:getFocusedChild()
  local index = ui.list:getChildIndex(currentAction)
  local actions = ui.list:getChildren()

  -- start searching from current index
  for i, child in ipairs(actions) do
    if i > index then
      local text = child:getText()
      if string.starts(text, "goto:") then
        local re = regexMatch(text, [[(?:goto:)([^,]+),([^,]+),([^,]+)]])
        local pos = {x = tonumber(re[1][2]), y = tonumber(re[1][3]), z = tonumber(re[1][4])}
        
        if posz() == pos.z then
          local maxDist = storage.extras.gotoMaxDistance
          if distanceFromPlayer(pos) <= maxDist then
            if findPath(player:getPosition(), pos, maxDist, { ignoreNonPathable = true }) then
              ui.list:focusChild(ui.list:getChildByIndex(i-1))
              return true
            end
          end
        end
      end
    end
  end

  -- if not found then damn go from start
  for i, child in ipairs(actions) do
    if i <= index then
      local text = child:getText()
      if string.starts(text, "goto:") then
        local re = regexMatch(text, [[(?:goto:)([^,]+),([^,]+),([^,]+)]])
        local pos = {x = tonumber(re[1][2]), y = tonumber(re[1][3]), z = tonumber(re[1][4])}

        if posz() == pos.z then
          local maxDist = storage.extras.gotoMaxDistance
          if distanceFromPlayer(pos) <= maxDist then
            if findPath(player:getPosition(), pos, maxDist, { ignoreNonPathable = true }) then
              ui.list:focusChild(ui.list:getChildByIndex(i-1))
              return true
            end
          end
        end
      end
    end
  end

  -- not found
  return false
end

local function reverseTable(t, max)
  local reversedTable = {}
  local itemCount = max or #t
  for i, v in ipairs(t) do
      reversedTable[itemCount + 1 - i] = v
  end
  return reversedTable
end

function rpairs(t)
  test()
	return function(t, i)
		i = i - 1
		if i ~= 0 then
			return i, t[i]
		end
	end, t, #t + 1
end

CaveBot.gotoFirstPreviousReachableWaypoint = function()
  local currentAction = ui.list:getFocusedChild()
  local currentIndex = ui.list:getChildIndex(currentAction)
  local index = ui.list:getChildIndex(currentAction)

  -- check up to 100 childs
  for i=0,100 do
    index = index - i
    if index <= 0 or index > currentIndex or math.abs(index-currentIndex) > 100 then
      break
    end

    local child = ui.list:getChildByIndex(index)

    if child then
      local text = child:getText()
      if string.starts(text, "goto:") then
        local re = regexMatch(text, [[(?:goto:)([^,]+),([^,]+),([^,]+)]])
        local pos = {x = tonumber(re[1][2]), y = tonumber(re[1][3]), z = tonumber(re[1][4])}

        if posz() == pos.z then
          if distanceFromPlayer(pos) <= storage.extras.gotoMaxDistance/2 then
            print("found pos, going back "..currentIndex-index.. " waypoints.")
            return ui.list:focusChild(child)
          end
        end
      end
    end
  end

  -- not found
  print("previous pos not found, proceeding")
  return false
end

CaveBot.getFirstWaypointBeforeLabel = function(label)
  label = "label:"..label
  label = label:lower()
  local actions = ui.list:getChildren()
  local index

  -- find index of label
  for i, child in pairs(actions) do
    local name = child:getText():lower()
    if name == label then
      index = i
      break
    end
  end

  -- if there's no index then label was not found
  if not index then return false end

  for i=1,#actions do
    if index - 1 < 1 then
      -- did not found any waypoint in range before label 
      return false
    end

    local child = ui.list:getChildByIndex(index-i)
    if child then
      local text = child:getText()
      if string.starts(text, "goto:") then
        local re = regexMatch(text, [[(?:goto:)([^,]+),([^,]+),([^,]+)]])
        local pos = {x = tonumber(re[1][2]), y = tonumber(re[1][3]), z = tonumber(re[1][4])}

        if posz() == pos.z then
          if distanceFromPlayer(pos) <= storage.extras.gotoMaxDistance/2 then
            return ui.list:focusChild(child)
          end
        end
      end
    end
  end
end

CaveBot.getPreviousLabel = function()
  local actions = ui.list:getChildren()
  -- check if config is empty
  if #actions == 0 then return false end

  local currentAction = ui.list:getFocusedChild()
  --check we made any progress in waypoints, if no focused or first then no point checking
  if not currentAction or currentAction == ui.list:getFirstChild() then return false end

  local index = ui.list:getChildIndex(currentAction)

  -- if not index then something went wrong and there's no selected child
  if not index then return false end

  for i=1,#actions do
    if index - i < 1 then
      -- did not found any waypoint in range before label 
      return false
    end

    local child = ui.list:getChildByIndex(index-i)
    if child then
      if child.action == "label" then
        return child.value
      end
    end
  end
end

CaveBot.getNextLabel = function()
  local actions = ui.list:getChildren()
  -- check if config is empty
  if #actions == 0 then return false end

  local currentAction = ui.list:getFocusedChild() or ui.list:getFirstChild()
  local index = ui.list:getChildIndex(currentAction)

  -- if not index then something went wrong
  if not index then return false end

  for i=1,#actions do
    if index + i > #actions then
      -- did not found any waypoint in range before label 
      return false
    end

    local child = ui.list:getChildByIndex(index+i)
    if child then
      if child.action == "label" then
        return child.value
      end
    end
  end
end

local botConfigName = modules.game_bot.contentsPanel.config:getCurrentOption().text
CaveBot.setCurrentProfile = function(name)
  if not g_resources.fileExists("/bot/"..botConfigName.."/cavebot_configs/"..name..".cfg") then
    return warn("there is no cavebot profile with that name!")
  end
  CaveBot.setOff()
  storage._configs.cavebot_configs.selected = name
  CaveBot.setOn()
end

CaveBot.delay = function(value)
  cavebotMacro.delay = math.max(cavebotMacro.delay or 0, now + value)
end

CaveBot.gotoLabel = function(label)
  label = label:lower()
  for index, child in ipairs(ui.list:getChildren()) do
    if child.action == "label" and child.value:lower() == label then    
      ui.list:focusChild(child)
      return true
    end
  end
  return false
end

CaveBot.save = function()
  local data = {}
  for index, child in ipairs(ui.list:getChildren()) do
    table.insert(data, {child.action, child.value})
  end
  
  if CaveBot.Config then
    table.insert(data, {"config", json.encode(CaveBot.Config.save())})
  end
  
  local extension_data = {}
  for extension, callbacks in pairs(CaveBot.Extensions) do
    if callbacks.onSave then
      local ext_data = callbacks.onSave()
      if type(ext_data) == "table" then
        extension_data[extension] = ext_data
      end
    end
  end
  table.insert(data, {"extensions", json.encode(extension_data, 2)})
  if lbProtectedSave(data) then return end -- F9b (T-L06): gravacao conferida (isValid + .bak)
  config.save(data)
end

CaveBotList = function()
  return ui.list
end