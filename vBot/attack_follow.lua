-- Selected-target pursuit. Never acquire or restore an attack automatically.
local M={}
local function finite(n) return type(n)=='number' and n==n and math.abs(n)<math.huge end
local function pos(p)
  if type(p)=='table' and finite(p.x) and finite(p.y) and finite(p.z) then return {x=p.x,y=p.y,z=p.z} end
end
local function dist(a,b) return math.max(math.abs(a.x-b.x),math.abs(a.y-b.y)) end
function M.new()
  local api,session,identity,target,clock,last,trail,due,door={}
  function api.reset() session,identity,target,clock,last,trail,due,door=nil,nil,nil,nil,nil,nil,nil,nil end
  function api.sync(s,id,cid,t)
    if not s or not id or not cid or not finite(t) then api.reset();return false end
    if session~=s or identity~=id or target~=cid or (clock and t<clock) then api.reset() end
    session,identity,target,clock=s,id,cid,t
    if trail and t>=trail.expires then trail=nil end
    if door and t>=door.expires then door=nil end
    return true
  end
  function api.observe(cid,p)
    p=pos(p)
    if not target or target~=cid or not p then return false end
    if last and last.z~=p.z then trail={pos=last,expires=clock+5000,toZ=p.z};door=nil end
    last=p
    return true
  end
  function api.move(cid,old,new)
    old,new=pos(old),pos(new)
    if not target or target~=cid or not old or not new then return false end
    if old.z~=new.z then
      trail={pos=old,expires=clock+5000,toZ=new.z};door=nil
    else
      local policy=Lancelloth.navigationObstacles
      local q=policy and policy.doorBetween(old,new)
      if q then door={pos=q,after=new,expires=clock+2000} end
    end
    last=new;return true
  end
  function api.localMove(old,new)
    old,new=pos(old),pos(new)
    if not old or not new or old.z~=new.z or dist(old,new)>1 then trail,last,door=nil,nil,nil end
  end
  function api.destination(p)
    p=pos(p)
    if not target or not p or (due and clock<due) then return nil end
    local q,precision
    if last and last.z==p.z then q,precision=last,1
    elseif trail and trail.pos.z==p.z then q,precision=trail.pos,0 end
    if q and dist(p,q)>precision then return pos(q),precision end
  end
  function api.crossing(p)
    p=pos(p)
    if not target or not p or not trail or not last or (due and clock<due) then return nil end
    if trail.pos.z==p.z and last.z==trail.toZ and last.z~=p.z then return pos(trail.pos),trail.toZ end
  end
  function api.door(p)
    if not target or not door or not last or last.z~=door.pos.z or (due and clock<due) then return nil end
    local policy=Lancelloth.navigationObstacles
    if policy and policy.beforeDoor(p,door.pos,door.after) then return pos(door.pos) end
  end
  function api.reserve() if target then due=clock+100 end end
  return api
end
Lancelloth=Lancelloth or {};Lancelloth.attackFollow=M
return M
