setDefaultTab("Tools")

local ui = setupUI([[
Panel
  height: 19

  BotSwitch
    id: title
    anchors.top: parent.top
    anchors.left: parent.left
    text-align: center
    width: 130
    !text: tr('Dropper')

  Button
    id: edit
    anchors.top: prev.top
    anchors.left: prev.right
    anchors.right: parent.right
    margin-left: 3
    height: 17
    text: Edit
]])

local edit = setupUI([[
Panel
  height: 150
    
  Label
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    margin-top: 5
    text-align: center
    text: Trash:

  BotContainer
    id: TrashItems
    anchors.top: prev.bottom
    anchors.left: parent.left
    anchors.right: parent.right
    height: 32

  Label
    anchors.top: prev.bottom
    margin-top: 5
    anchors.left: parent.left
    anchors.right: parent.right
    text-align: center
    text: Use:

  BotContainer
    id: UseItems
    anchors.top: prev.bottom
    anchors.left: parent.left
    anchors.right: parent.right
    height: 32

  Label
    anchors.top: prev.bottom
    margin-top: 5
    anchors.left: parent.left
    anchors.right: parent.right
    text-align: center
    text: Drop if below 150 cap:

  BotContainer
    id: CapItems
    anchors.top: prev.bottom
    anchors.left: parent.left
    anchors.right: parent.right
    height: 32   
]])
edit:hide()

if not storage.dropper then
    storage.dropper = {
      enabled = false,
      trashItems = { 283, 284, 285 },
      useItems = { 21203, 14758 },
      capItems = { 21175 }
    }
end

local config = storage.dropper

local showEdit = false
ui.edit.onClick = function(widget)
  showEdit = not showEdit
  if showEdit then
    edit:show()
  else
    edit:hide()
  end
end

ui.title:setOn(config.enabled)
ui.title.onClick = function(widget)
  config.enabled = not config.enabled
  ui.title:setOn(config.enabled)
end

UI.Container(function()
    config.trashItems = edit.TrashItems:getItems()
    end, true, nil, edit.TrashItems) 
edit.TrashItems:setItems(config.trashItems)

UI.Container(function()
    config.useItems = edit.UseItems:getItems()
    end, true, nil, edit.UseItems) 
edit.UseItems:setItems(config.useItems)

UI.Container(function()
    config.capItems = edit.CapItems:getItems()
    end, true, nil, edit.CapItems) 
edit.CapItems:setItems(config.capItems)

local function properTable(t)
    local r = {}
    if type(t) ~= "table" then return r end
    for _, entry in pairs(t) do
      local id = type(entry) == "table" and entry.id or entry
      if type(id) == "number" and id > 0 and id < math.huge and id % 1 == 0 then
        r[id] = true
      end
    end
    return r
end

macro(200, function()
    if not config.enabled or not player or (g_game.isOnline and not g_game.isOnline()) then return end
    local sets = {properTable(config.capItems), properTable(config.useItems), properTable(config.trashItems)}
    local gate = Lancelloth and Lancelloth.InventoryGate
    for i = 1, 3 do
        -- Never treat a capacity-only item as trash when capacity is sufficient.
        if i ~= 1 or freecap() < 150 then
            for _, container in pairs(getContainers() or {}) do
                for _, item in ipairs(container:getItems()) do
                    if sets[i][item:getId()] then
                        local action = i == 2 and use or dropItem
                        if gate and gate.isEnabled and gate.isEnabled() then
                            gate.dispatch("dropper", i == 2 and "use" or "drop", 300, action, item)
                        else
                            action(item)
                        end
                        return
                    end
                end
            end
        end
    end
end)
