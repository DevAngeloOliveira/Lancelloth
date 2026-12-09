-- Local explicit observations only; no inferred kills, loot or server success.
local M={}
local function finite(n) return type(n)=='number' and n==n and n~=math.huge and n~=-math.huge end
local function nonneg(n) return finite(n) and n>=0 end
local function label(s) return type(s)=='string' and s:match('%S')~=nil end
function M.new()
  local api,session,last,active,elapsed,xpBaseline,xp,kills,loot,expense,unknownLoot,unknownExpense,events={},nil,nil,false,0,nil,nil,0,0,0,0,0,{}
  local function reset()
    active,elapsed,xpBaseline,xp,kills,loot,expense,unknownLoot,unknownExpense,events=false,0,nil,nil,0,0,0,0,0,{}
  end
  function api.sync(scope,time,isActive)
    if not label(scope) or not finite(time) then reset();session,last=nil,nil;return false end
    if scope~=session or (last and time<last) then reset();last=nil end
    if last and active then elapsed=elapsed+time-last end
    if active~=(isActive==true) then xpBaseline=nil end
    session,last,active=scope,time,isActive==true
    return true
  end
  function api.observeExperience(total)
    if not session or not nonneg(total) then return false end
    if not active then xpBaseline=total;return true end
    if xpBaseline~=nil and total>=xpBaseline then xp=(xp or 0)+total-xpBaseline end
    xpBaseline=total
    return true
  end
  function api.observeKill(eventId)
    if not session or not active or not label(eventId) or events[eventId] then return false end
    events[eventId]=true;kills=kills+1;return true
  end
  function api.observeValue(kind,count,price)
    if not session or not active or not nonneg(count) or count%1~=0 or count==0 then return false end
    if kind~='loot' and kind~='expense' then return false end
    if price==nil then
      if kind=='loot' then unknownLoot=unknownLoot+count else unknownExpense=unknownExpense+count end
      return true
    end
    if not nonneg(price) or not finite(count*price) then return false end
    if kind=='loot' then
      if not finite(loot+count*price) then return false end
      loot=loot+count*price
    else
      if not finite(expense+count*price) then return false end
      expense=expense+count*price
    end
    return true
  end
  function api.snapshot()
    local hours=elapsed/3600000
    local r={activeMs=elapsed,xp=xp,kills=kills,knownLootValue=loot,knownExpenseValue=expense,
      unpricedLootCount=unknownLoot,unpricedExpenseCount=unknownExpense}
    if hours>0 then r.killsPerHour=kills/hours;if xp~=nil then r.xpPerHour=xp/hours end end
    -- Only a subtotal from explicitly priced observations, not total profit.
    r.knownBalance=loot-expense
    return r
  end
  return api
end
-- OTCv8's script loader may discard the chunk return value.
Lancelloth = Lancelloth or {}
Lancelloth.huntMetricsModule = M
return M
