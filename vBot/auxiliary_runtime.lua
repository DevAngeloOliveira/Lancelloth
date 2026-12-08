-- Optional adapters; no UI, external traffic, inventory dispatch or auto-start.
local M={}
function M.install(namespace, inventoryModule, metricsModule)
  local gate=inventoryModule.new()
  local metrics=metricsModule.new()
  local running, activeScope=false,nil
  local function session()
    if not player or (g_game.isOnline and not g_game.isOnline()) then return nil end
    local name=player:getName()
    if type(name)~="string" or name=="" then return nil end
    local world=""
    if type(g_game.getWorldName)=="function" then
      local ok,value=pcall(g_game.getWorldName)
      if ok and type(value)=="string" then world=value end
    end
    return #world..":"..world..name
  end
  local Inventory={}
  function Inventory.acquire(owner, operation, timeoutMs)
    if not gate.sync(session(),now) then return nil,"offline" end
    return gate.acquire(owner,operation,timeoutMs,vBot and vBot.isUsing)
  end
  function Inventory.release(token,owner)
    gate.sync(session(),now)
    return gate.release(token,owner)
  end
  function Inventory.status()
    gate.sync(session(),now)
    return gate.status()
  end
  namespace.InventoryGate=Inventory

  local Hunt={}
  local function sample()
    if type(exp)~="function" then return false end
    local ok,value=pcall(exp)
    return ok and metrics.observeExperience(value) or false
  end
  local function refresh()
    local scope=session()
    if scope~=activeScope then
      running=false
      activeScope=scope
    end
    return metrics.sync(scope,now,running)
  end
  function Hunt.start()
    local scope=session()
    if not scope then return false,"offline" end
    if running and scope==activeScope then return true end
    activeScope,running=scope,true
    if not metrics.sync(scope,now,true) then running=false;return false,"clock unavailable" end
    sample()
    return true
  end
  function Hunt.stop()
    if refresh() and running then sample() end
    running=false
    metrics.sync(session(),now,false)
    return true
  end
  function Hunt.observeKill(eventId)
    if not refresh() or not running then return false,"not running" end
    return metrics.observeKill(eventId)
  end
  function Hunt.observeValue(kind,count,price)
    if not refresh() or not running then return false,"not running" end
    return metrics.observeValue(kind,count,price)
  end
  function Hunt.snapshot()
    if refresh() and running then sample() end
    local result=metrics.snapshot()
    result.running=running
    return result
  end
  namespace.HuntMetrics=Hunt
  macro(1000,function()
    if running then
      if refresh() and running then sample() end
    end
  end)
  return true
end
return M
