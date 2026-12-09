-- Optional session-scoped inventory coordination. Does not dispatch anything.
local M={}
local function finite(n) return type(n)=='number' and n==n and n~=math.huge and n~=-math.huge end
local function label(s) return type(s)=='string' and s:match('%S')~=nil end
function M.new()
  local api,session,clock,lease,serial={},nil,nil,nil,0
  local function expire(t)
    if lease and t>=lease.deadline then lease=nil end
  end
  function api.sync(scope,t)
    if not label(scope) or not finite(t) then session,clock,lease=nil,nil,nil;return false end
    if scope~=session or (clock and t<clock) then lease=nil end
    session,clock=scope,t;expire(t);return true
  end
  function api.acquire(owner,operation,timeoutMs,manualBusy)
    if not session or not label(owner) or not label(operation) or not finite(timeoutMs) or timeoutMs<=0
        or not finite(clock+timeoutMs) then return nil,'invalid_request' end
    if manualBusy then return nil,'manual_busy' end
    if lease then return nil,'busy' end
    serial=serial+1
    lease={token=serial,owner=owner,operation=operation,deadline=clock+timeoutMs}
    return serial
  end
  function api.release(token,owner)
    if not lease or lease.token~=token or lease.owner~=owner then return false end
    lease=nil;return true
  end
  function api.status()
    if not lease then return nil end
    return {token=lease.token,owner=lease.owner,operation=lease.operation,deadline=lease.deadline}
  end
  return api
end
-- OTCv8's script loader may discard the chunk return value.
Lancelloth = Lancelloth or {}
Lancelloth.inventoryGateModule = M
return M
