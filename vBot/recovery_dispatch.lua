-- REC-01: shared dispatch gate for periodic fallback and event-driven evaluation.
local M={}
local limits={spell=100,item=500}
function M.new(run,clock,onError)
  assert(type(run)=="function" and type(clock)=="function")
  local api,last,dirty,evaluated,busy={},{},{},{},{}
  local previous
  local stats={events=0,legacy=0,eventEvaluations=0,attempts=0,errors=0}
  function api.reset()
    last,dirty,evaluated={},{},{};previous=nil
  end
  function api.notify()
    stats.events=stats.events+1;dirty.spell=true;dirty.item=true
  end
  local function evaluate(kind,source)
    if not limits[kind] or busy[kind] then return false end
    local t=clock()
    if type(t)~="number" or t~=t or math.abs(t)==math.huge then return false end
    if previous and t<previous then api.reset() end
    previous=t
    if source=="event" and not dirty[kind] then return false end
    if last[kind] and t-last[kind]<limits[kind] then return false end
    if evaluated[kind] and t-evaluated[kind]<50 then return false end
    evaluated[kind]=t;dirty[kind]=nil;busy[kind]=true
    if source=="event" then stats.eventEvaluations=stats.eventEvaluations+1 else stats.legacy=stats.legacy+1 end
    -- Reserve before invocation: an exception after dispatch must not permit a duplicate.
    local old=last[kind];last[kind]=t
    local ok,attempt=pcall(run,kind)
    busy[kind]=nil
    if not ok then
      stats.errors=stats.errors+1
      if onError then pcall(onError,kind,attempt) end
      return false
    end
    if attempt==true then stats.attempts=stats.attempts+1;return true end
    last[kind]=old
    return false
  end
  function api.canEvaluate(kind)
    if not limits[kind] or busy[kind] then return false end
    local t=clock()
    if type(t)~="number" or t~=t or math.abs(t)==math.huge then return false end
    if previous and t<previous then return true end
    return (not last[kind] or t-last[kind]>=limits[kind])
      and (not evaluated[kind] or t-evaluated[kind]>=50)
  end
  function api.legacy(kind) return evaluate(kind,"legacy") end
  function api.pulse() evaluate("spell","event");evaluate("item","event") end
  function api.status()
    local out={};for k,v in pairs(stats) do out[k]=v end;return out
  end
  return api
end
Lancelloth=Lancelloth or {};Lancelloth.recoveryDispatch=M
return M
