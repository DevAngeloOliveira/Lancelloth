TargetBot.Looting = {}
TargetBot.Looting.list = {} -- list of containers to loot

local ui
local items = {}
local containers = {}
local itemsById = {}
local containersById = {}
local dontSave = false
local waitTill = 0
local waitingForContainer = nil
local waitingLoot, waitingParent = nil, nil
local waitingUntil = 0
local status = ""
local lastFoodConsumption = 0
local generation = 0

local function inventoryGate()
  local gate = Lancelloth and Lancelloth.InventoryGate
  if gate and gate.isEnabled and gate.isEnabled() then return gate end
end

local function dispatchInventory(operation, timeoutMs, fn, ...)
  local gate = inventoryGate()
  if gate then return gate.dispatch("target_loot", operation, timeoutMs, fn, ...) end
  local ok, result = pcall(fn, ...)
  if not ok then return false, "dispatch_failed" end
  if result == false then return false, "dispatch_rejected" end
  return true, result
end

local function wasAttempted(sent, reason)
  return sent or reason == "dispatch_failed" or reason == "dispatch_rejected"
end

local function clearPending()
  waitingForContainer, waitingLoot, waitingParent, waitingUntil = nil, nil, nil, 0
end

local function removeEntry(entry)
  if not entry then return false end
  for index, value in ipairs(TargetBot.Looting.list) do
    if value == entry then table.remove(TargetBot.Looting.list, index);return true end
  end
  return false
end

local function nonnegative(value)
  local n = tonumber(value)
  if not n or n ~= n or n == math.huge or n < 0 then return nil end
  return n
end

local function validPosition(p)
  return (type(p) == "table" or type(p) == "userdata")
    and type(p.x) == "number" and type(p.y) == "number" and type(p.z) == "number"
end

-- Discard stale work on profile switches, disable and logout. Do not close
-- containers the user may be inspecting.
TargetBot.Looting.resetRuntime = function()
  generation = generation + 1
  TargetBot.Looting.list = {}
  clearPending()
  waitTill, status, lastFoodConsumption = 0, "", 0
  if g_game.getContainers then
    for _, container in pairs(g_game.getContainers() or {}) do
      if container.lootContainer then container.lootContainer = false;container.lootEntry = nil end
    end
  end
end

TargetBot.Looting.setup = function()
  ui = UI.createWidget("TargetBotLootingPanel")
  UI.Container(TargetBot.Looting.onItemsUpdate, true, nil, ui.items)
  UI.Container(TargetBot.Looting.onContainersUpdate, true, nil, ui.containers) 
  ui.everyItem.onClick = function()
    ui.everyItem:setOn(not ui.everyItem:isOn())
    TargetBot.save()
  end
  ui.maxDangerPanel.value.onTextChange = function()
    local value = tonumber(ui.maxDangerPanel.value:getText())
    if not value then
      ui.maxDangerPanel.value:setText(0)
    end
    if dontSave then return end
    TargetBot.save()
  end
  ui.minCapacityPanel.value.onTextChange = function()
    local value = tonumber(ui.minCapacityPanel.value:getText())
    if not value then
      ui.minCapacityPanel.value:setText(0)
    end
    if dontSave then return end
    TargetBot.save()
  end
end

TargetBot.Looting.onItemsUpdate = function()
  if dontSave then return end
  TargetBot.save()
  TargetBot.Looting.updateItemsAndContainers()
end

TargetBot.Looting.onContainersUpdate = function()
  if dontSave then return end
  TargetBot.save()
  TargetBot.Looting.updateItemsAndContainers()
end

TargetBot.Looting.update = function(data)
  dontSave = true
  TargetBot.Looting.resetRuntime()
  data = type(data) == "table" and data or {}
  ui.items:setItems(type(data.items) == "table" and data.items or {})
  ui.containers:setItems(type(data.containers) == "table" and data.containers or {})
  ui.everyItem:setOn(data['everyItem'])
  ui.maxDangerPanel.value:setText(data['maxDanger'] or 10)
  ui.minCapacityPanel.value:setText(data['minCapacity'] or 100)
  TargetBot.Looting.updateItemsAndContainers()
  dontSave = false
  --vBot
  vBot.lootConainers = {}
  vBot.lootItems = {}
  for i, item in ipairs(ui.containers:getItems()) do
    table.insert(vBot.lootConainers, item['id'])
  end
  for i, item in ipairs(ui.items:getItems()) do
    table.insert(vBot.lootItems, item['id'])
  end
end

TargetBot.Looting.save = function(data)
  data['items'] = ui.items:getItems()
  data['containers'] = ui.containers:getItems()
  data['maxDanger'] = tonumber(ui.maxDangerPanel.value:getText())
  data['minCapacity'] = tonumber(ui.minCapacityPanel.value:getText())
  data['everyItem'] = ui.everyItem:isOn()
end

TargetBot.Looting.updateItemsAndContainers = function()
  items = ui.items:getItems()
  containers = ui.containers:getItems()
  itemsById = {}
  containersById = {}
  for i, item in ipairs(items) do
    itemsById[item.id] = 1
  end
  for i, container in ipairs(containers) do
    containersById[container.id] = 1
  end
end

TargetBot.Looting.getStatus = function()
  return status
end

TargetBot.Looting.process = function(targets, dangerLevel)
  if not player or (g_game.isOnline and not g_game.isOnline()) then
    TargetBot.Looting.resetRuntime()
    return false
  end
  if waitingForContainer and now >= waitingUntil then clearPending() end
  if (not items[1] and not ui.everyItem:isOn()) or not containers[1] then
    status = ""
    return false
  end
  local maxDanger = nonnegative(ui.maxDangerPanel.value:getText())
  local minCapacity = nonnegative(ui.minCapacityPanel.value:getText())
  if not maxDanger or not minCapacity or type(dangerLevel) ~= "number" then
    status = "Invalid loot limits"
    return false
  end
  if dangerLevel > maxDanger then
    status = "High danger"
    return false
  end
  if player:getFreeCapacity() < minCapacity then
    TargetBot.Looting.resetRuntime()
    status = "No cap"
    return false
  end
  local loot = storage.extras.lootLast and TargetBot.Looting.list[#TargetBot.Looting.list] or TargetBot.Looting.list[1]
  if loot == nil then
    status = ""
    return false
  end

  if waitTill > now or waitingForContainer then
    return true
  end
  local gate = inventoryGate()
  if gate and not gate.canDispatch() then
    status = "Inventory busy"
    return false
  end
  local containers = g_game.getContainers() or {}
  local lootContainers = TargetBot.Looting.getLootContainers(containers)

  -- check if there's container for loot and has empty space for it
  if not lootContainers[1] then
    -- there's no space, don't loot
    status = "No space"
    return false
  end

  status = "Looting"

  for index, container in pairs(containers) do
    if container.lootContainer then
      TargetBot.Looting.lootContainer(lootContainers, container)
      return true
    end
  end

  local pos = player:getPosition()
  if not validPosition(pos) then return false end
  if type(loot) ~= "table" or not validPosition(loot.pos) then
    table.remove(TargetBot.Looting.list, storage.extras.lootLast and #TargetBot.Looting.list or 1)
    status = "Invalid loot entry"
    return false
  end
  loot.tries = nonnegative(loot.tries) or 0
  local dist = math.max(math.abs(pos.x-loot.pos.x), math.abs(pos.y-loot.pos.y))
  local maxRange = nonnegative(storage.extras.looting) or 40
  if loot.tries > 30 or loot.pos.z ~= pos.z or dist > maxRange then
    table.remove(TargetBot.Looting.list, storage.extras.lootLast and #TargetBot.Looting.list or 1)
    return true
  end

  local tile = g_map.getTile(loot.pos)
  if dist >= 3 or not tile then
    loot.tries = loot.tries + 1
    TargetBot.walkTo(loot.pos, 20, { ignoreNonPathable = true, precision = 2 })
    return true
  end

  local container = tile:getTopUseThing()
  if not container or not container:isContainer() then
    table.remove(TargetBot.Looting.list, storage.extras.lootLast and #TargetBot.Looting.list or 1)
    return true
  end

  waitingForContainer = container:getId()
  waitingLoot, waitingParent = loot, nil
  waitingUntil = now + 2000
  waitTill = now + math.min(g_game.getPing(),100)
  if not dispatchInventory("open_corpse", 500, g_game.open, container) then
    clearPending()
    waitTill = now + 300
    status = "Open deferred"
    return false
  end

  return true
end

TargetBot.Looting.getLootContainers = function(containers)
  local lootContainers = {}
  local openedContainersById = {}
  local toOpen = nil
  for index, container in pairs(containers) do
    openedContainersById[container:getContainerItem():getId()] = 1
    if containersById[container:getContainerItem():getId()] and not container.lootContainer then
      if container:getItemsCount() < container:getCapacity() or container:hasPages() then
        table.insert(lootContainers, container)
      else -- it's full, open next container if possible
        for slot, item in ipairs(container:getItems()) do
          if item:isContainer() and containersById[item:getId()] then
            toOpen = {item, container}
            break
          end
        end
      end
    end
  end
  if not lootContainers[1] then
    if toOpen then
      if dispatchInventory("open_destination", 500, g_game.open, toOpen[1], toOpen[2]) then
        waitTill = now + 500 -- wait 0.5s
      end
      return lootContainers
    end
    -- check containers one more time, maybe there's any loot container
    for index, container in pairs(containers) do
      if not containersById[container:getContainerItem():getId()] and not container.lootContainer then
        for slot, item in ipairs(container:getItems()) do
          if item:isContainer() and containersById[item:getId()] then
            if dispatchInventory("open_destination", 500, g_game.open, item) then
              waitTill = now + 500 -- wait 0.5s
            end
            return lootContainers
          end
        end
      end
    end
    -- can't find any lootContainer, let's check slots, maybe there's one
    for slot = InventorySlotFirst, InventorySlotLast do
      local item = getInventoryItem(slot)
      if item and item:isContainer() and not openedContainersById[item:getId()] then
        -- container which is not opened yet, let's open it
        if dispatchInventory("open_destination", 500, g_game.open, item) then
          waitTill = now + 500 -- wait 0.5s
        end
        return lootContainers
      end
    end
  end
  return lootContainers
end

TargetBot.Looting.lootContainer = function(lootContainers, container)
  -- loot items
  local nextContainer = nil
  for i, item in ipairs(container:getItems()) do
    if item:isContainer() and not itemsById[item:getId()] then
      nextContainer = item
    elseif itemsById[item:getId()] or (ui.everyItem:isOn() and not item:isContainer()) then
      if (item.lootTries or 0) < 4 then
        local sent, reason = TargetBot.Looting.lootItem(lootContainers, item)
        if wasAttempted(sent, reason) then
          item.lootTries = (item.lootTries or 0) + 1
        end
        return
      end
    elseif storage.foodItems and storage.foodItems[1] and lastFoodConsumption + 5000 < now then
      for _, food in ipairs(storage.foodItems) do
        if item:getId() == food.id then
          if dispatchInventory("use_food", 300, g_game.use, item) then
            lastFoodConsumption = now
          end
          return
        end
      end
    end
  end

  -- no more items to loot, open next container
  if nextContainer then
    if (nextContainer.lootTries or 0) < 1 then
      waitingForContainer = nextContainer:getId()
      waitingLoot, waitingParent = container.lootEntry, container
      waitingUntil = now + 2000
      waitTill = now + 300 -- give it 0.3s to open
      local sent, reason = dispatchInventory("open_nested", 500, g_game.open, nextContainer, container)
      if wasAttempted(sent, reason) then nextContainer.lootTries = (nextContainer.lootTries or 0) + 1 end
      if not sent then clearPending();waitTill = now + 300 end
      return
    end
  end
  
  -- looting finished, remove container from list
  local entry = container.lootEntry
  container.lootContainer, container.lootEntry = false, nil
  if not dispatchInventory("close_corpse", 300, g_game.close, container) then
    container.lootContainer, container.lootEntry = true, entry
    return
  end
  removeEntry(entry)
end

onTextMessage(function(mode, text)
  if TargetBot.isOff() or type(text) ~= "string" then return end
  if waitingLoot and string.find(text:lower(), "you are not the owner", 1, true) then
    removeEntry(waitingLoot)
    clearPending()
  end
end)

TargetBot.Looting.lootItem = function(lootContainers, item)
  if item:isStackable() then
    local count = item:getCount()
    for _, container in ipairs(lootContainers) do
      for slot, citem in ipairs(container:getItems()) do
        if item:getId() == citem:getId() and citem:getCount() < 100 then
          local sent, reason = dispatchInventory("move_loot", 300, g_game.move, item, container:getSlotPosition(slot - 1), count)
          if wasAttempted(sent, reason) then waitTill = now + 300 end
          return sent, reason
        end
      end
    end
  end

  local container = lootContainers[1]
  if not container then return false end
  local sent, reason = dispatchInventory("move_loot", 300, g_game.move, item, container:getSlotPosition(container:getItemsCount()), 1)
  if wasAttempted(sent, reason) then waitTill = now + 300 end
  return sent, reason
end

onContainerOpen(function(container, previousContainer)
  if not waitingForContainer or now > waitingUntil or not TargetBot.isOn() then return end
  local item = container and container:getContainerItem()
  if item and item:getId() == waitingForContainer and (not waitingParent or previousContainer == waitingParent) then
    container.lootContainer = true
    container.lootEntry = waitingLoot
    if waitingParent and waitingParent ~= container then
      waitingParent.lootContainer, waitingParent.lootEntry = false, nil
    end
    clearPending()
  end
end)

onCreatureDisappear(function(creature)
  if isInPz() then return end
  if not TargetBot.isOn() then return end
  if not creature:isMonster() then return end
  local config = TargetBot.Creature.calculateParams(creature, {}) -- return {craeture, config, danger, priority}
  if not config.config or config.config.dontLoot then
    return
  end
  local pos = player:getPosition()
  local mpos = creature:getPosition()
  local name = creature:getName()
  if not validPosition(pos) or not validPosition(mpos) then return end
  if pos.z ~= mpos.z or math.max(math.abs(pos.x-mpos.x), math.abs(pos.y-mpos.y)) > 6 then return end
  local epoch = generation
  schedule(20, function() -- check in 20ms if there's container (dead body) on that tile
    if epoch ~= generation or not TargetBot.isOn() or not player then return end
    if g_game.isOnline and not g_game.isOnline() then return end
    if not containers[1] then return end
    if TargetBot.Looting.list[20] then return end -- too many items to loot
    local tile = g_map.getTile(mpos)
    if not tile then return end
    local container = tile:getTopUseThing()
    if not container or not container:isContainer() then return end
    if not findPath(player:getPosition(), mpos, 6, {ignoreNonPathable=true, ignoreCreatures=true, ignoreCost=true}) then return end
    table.insert(TargetBot.Looting.list, {pos=mpos, creature=name, container=container:getId(), added=now, tries=0})

    table.sort(TargetBot.Looting.list, function(a,b) 
      a.dist = distanceFromPlayer(a.pos)
      b.dist = distanceFromPlayer(b.pos)

      return a.dist > b.dist
    end)
    container:setMarked('#000088')
  end)
end)
