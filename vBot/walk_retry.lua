-- Bound repeated path requests without cancelling movement owned by other scripts.
local M={}
local function finite(v) return type(v)=='number' and v==v and math.abs(v)<math.huge end
local function valid(p) return type(p)=='table' and finite(p.x) and finite(p.y) and finite(p.z) end
function M.new()
  local api,id,target,phase,clock,x,y,z,due,streak={},nil,nil,nil,nil,nil,nil,nil,0,0
  local requests,deferred=0,0
  function api.reset()
    id,target,phase,clock,x,y,z,due,streak=nil,nil,nil,nil,nil,nil,nil,0,0
  end
  function api.allow(p,who,kind,position,t)
    if not p or not who or not valid(position) or not finite(t) then api.reset();return false end
    if id~=p or target~=who or phase~=kind or (clock and t<clock)
      or x~=position.x or y~=position.y or z~=position.z then api.reset() end
    id,target,phase,clock,x,y,z=p,who,kind,t,position.x,position.y,position.z
    if t<due then deferred=deferred+1;return false end
    return true
  end
  function api.reserve()
    if not id then return false end
    streak=math.min(streak+1,5);requests=requests+1
    local delays={100,250,500,1000,2000}
    due=clock+delays[streak]
    return true
  end
  function api.status() return {requests=requests,deferred=deferred,streak=streak,due=due} end
  return api
end
Lancelloth=Lancelloth or {};Lancelloth.walkRetry=M
return M
