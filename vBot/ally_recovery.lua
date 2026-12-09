-- Pure ally recovery selection; no client actions or persistent state.
local M = {}
local function finite(n) return type(n)=='number' and n==n and n~=math.huge and n~=-math.huge end
local function bounded(n,a,b) return finite(n) and n>=a and n<=b end
local function nameKey(s)
  if type(s)~='string' or s:find('[%c"]') then return nil end
  s=s:match('^%s*(.-)%s*$'):lower()
  return s~='' and s or nil
end
local function pos(p) return type(p)=='table' and finite(p.x) and finite(p.y) and finite(p.z) end
function M.select(cfg,state,candidates,runtime)
  if type(cfg)~='table' or cfg.enabled~=true or type(state)~='table' or not pos(state.position)
      or type(candidates)~='table' or type(runtime)~='table' then return nil,'inactive_or_invalid' end
  if not bounded(cfg.minFriendHp,0,100) or not bounded(cfg.minMana,0,100)
      or not finite(cfg.distance) or cfg.distance<0 then return nil,'invalid_limits' end
  local priorities=cfg.priorities or {}
  if type(priorities)~='table' then return nil,'invalid_priorities' end
  local list={}
  for i,c in ipairs(candidates) do
    if type(c)=='table' and c.friend==true and c.enemy~=true and c.isPlayer==true
        and c.isLocalPlayer~=true and c.visible==true and nameKey(c.name) and c.id~=nil
        and bounded(c.hp,0,100) and c.hp>0 and c.hp<=cfg.minFriendHp and pos(c.position)
        and c.position.z==state.position.z then
      local d=math.max(math.abs(c.position.x-state.position.x),math.abs(c.position.y-state.position.y))
      local priority=priorities[nameKey(c.name)] or 0
      if d<=cfg.distance and finite(priority) then
        list[#list+1]={c=c,dist=d,priority=priority,index=i}
      end
    end
  end
  table.sort(list,function(a,b)
    if a.priority~=b.priority then return a.priority>b.priority end
    if a.c.hp~=b.c.hp then return a.c.hp<b.c.hp end
    if a.dist~=b.dist then return a.dist<b.dist end
    local x,y=nameKey(a.c.name),nameKey(b.c.name)
    if x~=y then return x<y end
    return a.index<b.index
  end)
  local spellValid=nameKey(cfg.spellName)~=nil
  local itemValid=finite(cfg.id) and cfg.id>0 and cfg.id%1==0
  for _,entry in ipairs(list) do
    local c=entry.c
    if cfg.spellHeal==true and spellValid and bounded(state.mpPercent,0,100)
        and state.mpPercent>=cfg.minMana and type(runtime.canSpell)=='function'
        and runtime.canSpell(cfg.spellName,c)==true then
      return {kind='spell',spell=cfg.spellName,targetId=c.id,targetName=c.name},nil
    end
    if cfg.itemHeal==true and itemValid and not state.isUsing and type(runtime.canItem)=='function'
        and runtime.canItem(cfg.id,c)==true then
      return {kind='item',item=cfg.id,targetId=c.id,targetName=c.name},nil
    end
  end
  return nil,'no_eligible_action'
end
-- OTCv8's script loader may discard the chunk return value.
Lancelloth = Lancelloth or {}
Lancelloth.allyRecovery = M
return M
