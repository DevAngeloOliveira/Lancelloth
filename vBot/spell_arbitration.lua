-- Session-local arbitration, no client APIs and no global cooldown.
local M={}
local deferred={combo=true,combo_up=true,buff=true,friend_healer=true,anti_paralyze=true,manashield=true,ndbo_special=true,pet_summon=true}
local recovery={cura=true,fuga=true,mystic_recovery=true,ndbo_regen=true}
local function finite(t) return type(t)=='number' and t==t and math.abs(t)<math.huge end
local function key(s) if type(s)=='string' then return s:match('^%s*(.-)%s*$'):lower() end end
function M.new()
  local api,scope,tick,used,recovered,enabled={},nil,nil,{},false,true
  function api.sync(session,t)
    if not session or not finite(t) then scope,tick,used,recovered=nil,nil,{},false;return false end
    if scope~=session or tick~=t then scope,tick,used,recovered=session,t,{},false end
    return true
  end
  function api.setEnabled(value) enabled=value==true end
  function api.isEnabled() return enabled end
  function api.canAttempt(spell,source,preview)
    if not enabled then return true end
    local k=key(spell)
    if not scope or not k or k=='' then return false,'invalid arbitration context' end
    if used[k] then return false,'same_tick_spell' end
    if deferred[source] then
      if recovered then return false,'recovery_tick' end
      if type(preview)=='function' then
        local ok,pending=pcall(preview)
        if not ok then return false,'recovery_preview_failed' end
        if pending then return false,'recovery_priority' end
      end
    end
    return true
  end
  function api.reserve(spell,source)
    local k=key(spell)
    if not k or k=='' or not scope then return end
    used[k]=true
    if recovery[source] then recovered=true end
  end
  return api
end
Lancelloth=Lancelloth or {};Lancelloth.spellArbitration=M
return M
