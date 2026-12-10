-- Pure crossing decision: configured IDs and observed floor transitions only.
local M={}
local function finite(v) return type(v)=='number' and v==v and math.abs(v)<math.huge end
local function position(p) return type(p)=='table' and finite(p.x) and finite(p.y) and finite(p.z) end
local function spell(s) return type(s)=='string' and s:match('%S')~=nil end
function M.plan(s)
  if type(s)~='table' or not position(s.player) or not position(s.dest) or s.player.z~=s.dest.z or not s.loaded then return nil,'unknown_tile' end
  local d=math.max(math.abs(s.player.x-s.dest.x),math.abs(s.player.y-s.dest.y))
  local r=s.crossing or {}
  local transition=finite(s.toZ) and s.toZ~=s.dest.z
  local item=s.stair or (r.enabled and s.special)
  if transition and r.enabled and s.special and d<=1 then
    if s.special==1948 then return 'use_special' end
    if s.special==386 and d==0 and spell(r.spell) then return 'skip',r.spell end
    if s.special~=386 and type(r.item)=='number' and r.item>=100 and s.hasItem then return 'use_with',r.item end
  end
  if not item then
    if transition and r.enabled then
      if d>0 then return 'walk_strict' end
      if math.abs(s.toZ-s.dest.z)==1 then
        local formula=s.toZ<s.dest.z and r.up or r.down
        if spell(formula) then return 'jump',formula end
      end
    end
    return nil,'no_crossing'
  end
  if d<=1 and s.useItem then return s.stair and 'use_stair' or 'use_special' end
  if d>0 then return 'walk_stair' end
  return nil,'at_destination'
end
Lancelloth=Lancelloth or {};Lancelloth.crossingPolicy=M
return M
