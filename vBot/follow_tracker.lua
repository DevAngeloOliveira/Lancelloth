-- Session-local trail for the existing named Follow controls.
local M={}
local function finite(v) return type(v)=='number' and v==v and math.abs(v)<math.huge end
local function name(v) if type(v)=='string' then return v:match('^%s*(.-)%s*$'):lower() end end
local function pos(v)
  if type(v)=='table' and finite(v.x) and finite(v.y) and finite(v.z) then return {x=v.x,y=v.y,z=v.z} end
end
function M.new()
  local api,session,identity,wanted,mode,clock,current,trail={}
  local function clear() current,trail=nil,nil end
  function api.sync(s,id,n,m,t)
    n=name(n)
    if not s or not id or not n or n=='' or (m~='native' and m~='walk') or not finite(t) then
      session,identity,wanted,mode,clock=nil,nil,nil,nil,nil;clear();return false
    end
    if session~=s or identity~=id or wanted~=n or mode~=m or (clock and t<clock) then clear() end
    session,identity,wanted,mode,clock=s,id,n,m,t
    if trail and t>=trail.expires then trail=nil end
    if current and t>=current.expires then current=nil end
    return true
  end
  function api.observe(cid,n,p,t)
    p=pos(p)
    if not session or not cid or name(n)~=wanted or not p or t~=clock then return false end
    if current and current.id~=cid then clear() end
    current={id=cid,pos=p,expires=t+5000}
    trail={pos=p,expires=t+5000,transition=false}
    return true
  end
  function api.move(cid,n,old,new,t)
    old,new=pos(old),pos(new)
    if not session or not current or current.id~=cid or name(n)~=wanted or not old or not new or t~=clock then return false end
    if old.z~=new.z then
      current={id=cid,pos=new,expires=t+5000}
      trail={pos=old,expires=t+5000,transition=true}
      return true
    end
    if trail and trail.transition and trail.pos.z~=new.z then
      current={id=cid,pos=new,expires=t+5000};return true
    end
    return api.observe(cid,n,new,t)
  end
  function api.localMove(old,new)
    old,new=pos(old),pos(new)
    if not old or not new then clear();return end
    if old.z~=new.z or math.max(math.abs(old.x-new.x),math.abs(old.y-new.y))>1 then clear() end
  end
  function api.destination(p)
    p=pos(p)
    if not session or mode~='walk' or not p or not trail or trail.pos.z~=p.z then return nil end
    local q=trail.pos
    local precision=trail.transition and 0 or 1
    if math.max(math.abs(q.x-p.x),math.abs(q.y-p.y))<=precision then return nil end
    return pos(q),precision
  end
  return api
end
Lancelloth=Lancelloth or {};Lancelloth.followTracker=M
return M
