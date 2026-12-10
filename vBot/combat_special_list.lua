-- Profile-scoped special rules; attempt deadlines remain session-local.
local M={}
local function finite(v) return type(v)=='number' and v==v and math.abs(v)<math.huge end
local function int(v,a,b) return finite(v) and v%1==0 and v>=a and v<=b end
local function norm(s) return s:match('^%s*(.-)%s*$'):lower() end
function M.rule(v)
  if type(v)~='table' or type(v.enabled)~='boolean' or type(v.spell)~='string' or #v.spell>160 or v.spell:find('%c') or norm(v.spell)=='' or not int(v.hp,1,100) or not int(v.range,1,12) or not int(v.cooldownMs,150,3600000) or (v.target~='both' and v.target~='player' and v.target~='monster') then return nil,'invalid special rule' end
  local alias=v.echo
  if alias==nil then alias='' end
  if type(alias)~='string' or #alias>160 or alias:find('%c') then return nil,'invalid echo text' end
  return {enabled=v.enabled,spell=v.spell:match('^%s*(.-)%s*
end
function M.validate(root)
  if type(root)~='table' or root.version~=2 or type(root.slots)~='table' then return nil,'invalid special catalog' end
  local out={version=2,slots={}}
  for k in pairs(root.slots) do if not int(k,1,10) then return nil,'invalid profile index' end end
  for i=1,10 do
    local list=root.slots[i]
    if type(list)~='table' or #list>32 then return nil,'invalid profile list' end
    local rules,seen={},{}
    for k in pairs(list) do if not int(k,1,#list) then return nil,'invalid rule index' end end
    for j=1,#list do
      local r,err=M.rule(list[j]);if not r then return nil,err end
      local key=norm(r.spell);if seen[key] then return nil,'duplicate spell in profile' end
      seen[key]=true;rules[j]=r
    end
    out.slots[i]=rules
  end
  return out
end
function M.migrate(legacy,index)
  if not int(index,1,10) or type(legacy)~='table' then return nil,'invalid migration' end
  local root={version=2,slots={}}
  for i=1,10 do root.slots[i]={} end
  if type(legacy.spell)=='string' and norm(legacy.spell)~='' then
    local r,err=M.rule({enabled=legacy.enabled,spell=legacy.spell,hp=legacy.hp,range=legacy.range,cooldownMs=legacy.cooldownMs,target='both'})
    if not r then return nil,err end
    root.slots[index][1]=r
  elseif legacy.enabled then return nil,'missing legacy spell' end
  return M.validate(root)
end
function M.new(raw)
  local root=assert(M.validate(raw))
  local api,scope,identity,previous,readyAt,due,cursors={},nil,nil,nil,0,{},{}
  function api.config() return M.validate(root) end
  function api.replace(index,rules)
    if not int(index,1,10) then return false,'invalid profile' end
    local draft=api.config();draft.slots[index]=rules
    local validated,err=M.validate(draft);if not validated then return false,err end
    root=validated;cursors[index]=nil;return true
  end
  function api.sync(s,id,t)
    if not s or not id or not finite(t) then scope,identity,previous,readyAt,due,cursors=nil,nil,nil,0,{},{};return false end
    if scope~=s or identity~=id or (previous and t<previous) then scope,identity,readyAt,due,cursors=s,id,t+5000,{},{} end
    previous=t;return true
  end
  function api.tick(index,state,t,allowed,cast)
    if not scope or not int(index,1,10) or not finite(t) or t<readyAt or type(state)~='table' or state.pz~=false or state.sameFloor~=true or not finite(state.hp) or state.hp<=0 or state.hp>100 or not finite(state.distance) or state.distance<0 then return false,'not_ready' end
    for k,deadline in pairs(due) do if t>=deadline then due[k]=nil end end
    local rules=root.slots[index];local count=#rules
    if count==0 then return false,'not_ready' end
    local cursor=cursors[index] or 1
    for offset=0,count-1 do
      local i=(cursor+offset-1)%count+1;local r=rules[i];local k=norm(r.spell)
      if r.enabled and (r.target=='both' or r.target==state.target) and state.hp<=r.hp and state.distance<=r.range and not due[k] then
        local ok,reason=allowed(r.spell)
        if ok then
          due[k]=t+r.cooldownMs;cursors[index]=i%count+1
          local success,sent,why=pcall(cast,r.spell)
          if not success then return false,'dispatch_failed' end
          return sent==true,why
        elseif reason=='recovery_priority' or reason=='recovery_tick' or reason=='recovery_preview_failed' or reason=='shared_gap' or reason=='offline' then return false,reason end
      end
    end
    return false,'not_ready'
  end
  return api
end
Lancelloth=Lancelloth or {};Lancelloth.combatSpecialList=M
return M
),hp=v.hp,range=v.range,cooldownMs=v.cooldownMs,target=v.target,echo=alias:match('^%s*(.-)%s*
end
function M.validate(root)
  if type(root)~='table' or root.version~=2 or type(root.slots)~='table' then return nil,'invalid special catalog' end
  local out={version=2,slots={}}
  for k in pairs(root.slots) do if not int(k,1,10) then return nil,'invalid profile index' end end
  for i=1,10 do
    local list=root.slots[i]
    if type(list)~='table' or #list>32 then return nil,'invalid profile list' end
    local rules,seen={},{}
    for k in pairs(list) do if not int(k,1,#list) then return nil,'invalid rule index' end end
    for j=1,#list do
      local r,err=M.rule(list[j]);if not r then return nil,err end
      local key=norm(r.spell);if seen[key] then return nil,'duplicate spell in profile' end
      seen[key]=true;rules[j]=r
    end
    out.slots[i]=rules
  end
  return out
end
function M.migrate(legacy,index)
  if not int(index,1,10) or type(legacy)~='table' then return nil,'invalid migration' end
  local root={version=2,slots={}}
  for i=1,10 do root.slots[i]={} end
  if type(legacy.spell)=='string' and norm(legacy.spell)~='' then
    local r,err=M.rule({enabled=legacy.enabled,spell=legacy.spell,hp=legacy.hp,range=legacy.range,cooldownMs=legacy.cooldownMs,target='both'})
    if not r then return nil,err end
    root.slots[index][1]=r
  elseif legacy.enabled then return nil,'missing legacy spell' end
  return M.validate(root)
end
function M.new(raw)
  local root=assert(M.validate(raw))
  local api,scope,identity,previous,readyAt,due,cursors={},nil,nil,nil,0,{},{}
  function api.config() return M.validate(root) end
  function api.replace(index,rules)
    if not int(index,1,10) then return false,'invalid profile' end
    local draft=api.config();draft.slots[index]=rules
    local validated,err=M.validate(draft);if not validated then return false,err end
    root=validated;cursors[index]=nil;return true
  end
  function api.sync(s,id,t)
    if not s or not id or not finite(t) then scope,identity,previous,readyAt,due,cursors=nil,nil,nil,0,{},{};return false end
    if scope~=s or identity~=id or (previous and t<previous) then scope,identity,readyAt,due,cursors=s,id,t+5000,{},{} end
    previous=t;return true
  end
  function api.tick(index,state,t,allowed,cast)
    if not scope or not int(index,1,10) or not finite(t) or t<readyAt or type(state)~='table' or state.pz~=false or state.sameFloor~=true or not finite(state.hp) or state.hp<=0 or state.hp>100 or not finite(state.distance) or state.distance<0 then return false,'not_ready' end
    for k,deadline in pairs(due) do if t>=deadline then due[k]=nil end end
    local rules=root.slots[index];local count=#rules
    if count==0 then return false,'not_ready' end
    local cursor=cursors[index] or 1
    for offset=0,count-1 do
      local i=(cursor+offset-1)%count+1;local r=rules[i];local k=norm(r.spell)
      if r.enabled and (r.target=='both' or r.target==state.target) and state.hp<=r.hp and state.distance<=r.range and not due[k] then
        local ok,reason=allowed(r.spell)
        if ok then
          due[k]=t+r.cooldownMs;cursors[index]=i%count+1
          local success,sent,why=pcall(cast,r.spell)
          if not success then return false,'dispatch_failed' end
          return sent==true,why
        elseif reason=='recovery_priority' or reason=='recovery_tick' or reason=='recovery_preview_failed' or reason=='shared_gap' or reason=='offline' then return false,reason end
      end
    end
    return false,'not_ready'
  end
  return api
end
Lancelloth=Lancelloth or {};Lancelloth.combatSpecialList=M
return M
)}
end
function M.validate(root)
  if type(root)~='table' or root.version~=2 or type(root.slots)~='table' then return nil,'invalid special catalog' end
  local out={version=2,slots={}}
  for k in pairs(root.slots) do if not int(k,1,10) then return nil,'invalid profile index' end end
  for i=1,10 do
    local list=root.slots[i]
    if type(list)~='table' or #list>32 then return nil,'invalid profile list' end
    local rules,seen={},{}
    for k in pairs(list) do if not int(k,1,#list) then return nil,'invalid rule index' end end
    for j=1,#list do
      local r,err=M.rule(list[j]);if not r then return nil,err end
      local key=norm(r.spell);if seen[key] then return nil,'duplicate spell in profile' end
      seen[key]=true;rules[j]=r
    end
    out.slots[i]=rules
  end
  return out
end
function M.migrate(legacy,index)
  if not int(index,1,10) or type(legacy)~='table' then return nil,'invalid migration' end
  local root={version=2,slots={}}
  for i=1,10 do root.slots[i]={} end
  if type(legacy.spell)=='string' and norm(legacy.spell)~='' then
    local r,err=M.rule({enabled=legacy.enabled,spell=legacy.spell,hp=legacy.hp,range=legacy.range,cooldownMs=legacy.cooldownMs,target='both'})
    if not r then return nil,err end
    root.slots[index][1]=r
  elseif legacy.enabled then return nil,'missing legacy spell' end
  return M.validate(root)
end
function M.new(raw)
  local root=assert(M.validate(raw))
  local api,scope,identity,previous,readyAt,due,cursors={},nil,nil,nil,0,{},{}
  function api.config() return M.validate(root) end
  function api.replace(index,rules)
    if not int(index,1,10) then return false,'invalid profile' end
    local draft=api.config();draft.slots[index]=rules
    local validated,err=M.validate(draft);if not validated then return false,err end
    root=validated;cursors[index]=nil;return true
  end
  function api.sync(s,id,t)
    if not s or not id or not finite(t) then scope,identity,previous,readyAt,due,cursors=nil,nil,nil,0,{},{};return false end
    if scope~=s or identity~=id or (previous and t<previous) then scope,identity,readyAt,due,cursors=s,id,t+5000,{},{} end
    previous=t;return true
  end
  function api.tick(index,state,t,allowed,cast)
    if not scope or not int(index,1,10) or not finite(t) or t<readyAt or type(state)~='table' or state.pz~=false or state.sameFloor~=true or not finite(state.hp) or state.hp<=0 or state.hp>100 or not finite(state.distance) or state.distance<0 then return false,'not_ready' end
    for k,deadline in pairs(due) do if t>=deadline then due[k]=nil end end
    local rules=root.slots[index];local count=#rules
    if count==0 then return false,'not_ready' end
    local cursor=cursors[index] or 1
    for offset=0,count-1 do
      local i=(cursor+offset-1)%count+1;local r=rules[i];local k=norm(r.spell)
      if r.enabled and (r.target=='both' or r.target==state.target) and state.hp<=r.hp and state.distance<=r.range and not due[k] then
        local ok,reason=allowed(r.spell)
        if ok then
          due[k]=t+r.cooldownMs;cursors[index]=i%count+1
          local success,sent,why=pcall(cast,r.spell)
          if not success then return false,'dispatch_failed' end
          return sent==true,why
        elseif reason=='recovery_priority' or reason=='recovery_tick' or reason=='recovery_preview_failed' or reason=='shared_gap' or reason=='offline' then return false,reason end
      end
    end
    return false,'not_ready'
  end
  return api
end
Lancelloth=Lancelloth or {};Lancelloth.combatSpecialList=M
return M
