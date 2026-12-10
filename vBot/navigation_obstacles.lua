-- Conservative obstacle geometry; never infer an item from the top of a tile.
local M={}
local function valid(p)
  if type(p)~='table' then return false end
  for _,k in ipairs({'x','y','z'}) do
    local v=p[k];if type(v)~='number' or v~=v or math.abs(v)==math.huge or v%1~=0 then return false end
  end
  return true
end
local function copy(p) return {x=p.x,y=p.y,z=p.z} end
function M.adjacent(origin,known)
  if not valid(origin) or type(known)~='function' then return nil,'invalid' end
  if known(origin) then return copy(origin) end
  local found
  for dx=-1,1 do for dy=-1,1 do
    if dx~=0 or dy~=0 then
      local q={x=origin.x+dx,y=origin.y+dy,z=origin.z}
      if known(q) then
        if found then return nil,'ambiguous' end
        found=q
      end
    end
  end end
  if found then return found end
  return nil,'not_found'
end
function M.doorBetween(a,b)
  if not valid(a) or not valid(b) or a.z~=b.z then return nil end
  local dx,dy=b.x-a.x,b.y-a.y
  if not ((math.abs(dx)==2 and dy==0) or (math.abs(dy)==2 and dx==0)) then return nil end
  return {x=a.x+dx/2,y=a.y+dy/2,z=a.z}
end
function M.beforeDoor(p,door,after)
  if not valid(p) or not valid(door) or not valid(after) or p.z~=door.z or after.z~=door.z then return false end
  return (p.x-door.x)*(after.x-door.x)+(p.y-door.y)*(after.y-door.y)<0
end
function M.doorAction(p,door,pathable,walkable,known)
  if not valid(p) or not valid(door) or p.z~=door.z or pathable~=true or walkable~=false or known~=true then return nil end
  local d=math.max(math.abs(p.x-door.x),math.abs(p.y-door.y))
  if d==0 then return nil end
  return d==1 and 'use' or 'approach'
end
Lancelloth=Lancelloth or {};Lancelloth.navigationObstacles=M
return M
