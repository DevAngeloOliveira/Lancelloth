-- Recovery policy for the existing Manashield full control. No client APIs.
local M={}
local function finite(v) return type(v)=="number" and v==v and math.abs(v)<math.huge end
local function threshold(v)
  if type(v)~="string" and type(v)~="number" then return nil end
  local n=tonumber(v)
  if finite(n) then return n end
end
function M.candidates(cfg,state)
  if type(cfg)~="table" or type(state)~="table" or not finite(state.hp)
      or not finite(state.mp) or type(state.shield)~="boolean" then return {} end
  local hpLimit,mpStart=threshold(cfg.vidaa),threshold(cfg.manaas)
  local mpLimit,hpStop=threshold(cfg.manaa),threshold(cfg.vidas)
  if hpLimit and mpStart and state.hp<=hpLimit and state.mp>=mpStart and not state.shield then
    return {"Mystic defense"}
  end
  local result={}
  if state.shield then
    if mpLimit and state.mp<=mpLimit then result[#result+1]="Mystic defense" end
    if hpStop and state.hp>=hpStop then result[#result+1]="Mystic kai" end
  end
  return result
end
function M.select(candidates,allowed)
  for _,spell in ipairs(candidates) do
    if allowed(spell) then return spell end
  end
end
Lancelloth=Lancelloth or {};Lancelloth.mysticPolicy=M
return M
