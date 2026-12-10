-- Native Pet Manager adapter. The legacy checkbox/fields remain compatible.
local M={}
function M.install(settings,parent)
  if Lancelloth.PetManager then return Lancelloth.PetManager end
  dofile("/vBot/pet_manager.lua")
  if not Lancelloth.ndboUI then dofile("/vBot/ndbo_ui.lua") end
  local model,ui=assert(Lancelloth.petManager),assert(Lancelloth.ndboUI)
  local key="lancellothPetManagerV1"
  local cfg,why
  if storage[key]~=nil then cfg,why=model.validate(storage[key])
  else
    local old
    if storage.lancellothNdboExtensionsV1~=nil then
      if not Lancelloth.ndboExtensions then dofile("/vBot/ndbo_extensions.lua") end
      old,why=Lancelloth.ndboExtensions.validate(storage.lancellothNdboExtensionsV1)
      assert(old,why)
    end
    cfg,why=model.migrate(old)
  end
  assert(cfg,why)
  local controller=model.new(cfg)
  local sections={
    {"Geral",nil,{"enabled","loginProtectionMs","summonPriorityMs"}},
    {"Pet principal","pet",{"enabled","name","item","absentMs","waitMs","cooldownMs"}},
    {"Summon 1","summon1",{"enabled","name","spell","count","absentMs","cooldownMs"}},
    {"Summon 2","summon2",{"enabled","name","spell","count","absentMs","cooldownMs"}},
    {"Summon 3","summon3",{"enabled","name","spell","count","absentMs","cooldownMs"}}
  }
  local open=ui.create(controller.config,model.validate,function(v)
    assert(controller.configure(v));storage[key]=controller.config()
  end,{title="Pet Manager -{LANCELLOTH}-",sections=sections,itemPicker=true,labels={loginProtectionMs="Login (ms)",summonPriorityMs="Entre summons (ms)",waitMs="Espera Pet (ms)",item="Item do Pet"}})
  assert(type(open)=="function","Pet Manager editor unavailable")
  local service={owns=function() return true end,config=controller.config}
  local function legacy()
    return {enabled=settings.summon==true,name=storage.summonnome or "",spell=storage.summonmagia or "",count=1,absentMs=1500,cooldownMs=10000}
  end
  local function tick()
    if Lancelloth.PetManager~=service then return end
    local p=g_game.isOnline() and g_game.getLocalPlayer()
    if not p then controller.sync(nil,nil,now);return end
    local world=""
    if type(g_game.getWorldName)=="function" then
      local ok,value=pcall(g_game.getWorldName)
      if ok and type(value)=="string" then world=value end
    end
    if not controller.sync(#world..":"..world..p:getName(),p,now) then return end
    local old=legacy()
    if not controller.active(old) or isInPz() then controller.tick(nil,old);return end
    local cache=Lancelloth.Creatures
    local list=(cache and cache.get()) or getSpectators()
    local pos=p:getPosition()
    if type(list)~="table" or not pos then controller.tick(nil,old);return end
    local counts={}
    for _,c in ipairs(list) do
      if c~=p and not c:isPlayer() then
        local q=c:getPosition()
        if q and q.z==pos.z then
          local name=c:getName():match("^%s*(.-)%s*$"):lower()
          counts[name]=(counts[name] or 0)+1
        end
      end
    end
    local R,S,G=Lancelloth.Recovery,Lancelloth.Spells,Lancelloth.InventoryGate
    local preview=R and (R.hasDispatchableSpell or R.hasEligibleSpell)
    local ok,pending=false,true
    if type(preview)=="function" then ok,pending=pcall(preview) end
    controller.tick(counts,old,function(k,r)
      if not ok or pending then return false end
      if k=="pet" then return G and G.dispatch and findItem(r.item)~=nil and (not G.canDispatch or G.canDispatch()) end
      return S and S.canAttempt and S.tryCast and S.canAttempt(r.spell,"pet_summon")
    end,function(k,r)
      if k=="pet" then return G.dispatch("pet_manager","pet",1000,use,r.item) end
      return S.tryCast(r.spell,"pet_summon")
    end)
  end
  local faulted=false
  macro(250,function()
    if faulted or Lancelloth.PetManager~=service then return end
    local ok,err=pcall(tick)
    if not ok then faulted=true;controller.sync(nil,nil,now);warn("Pet Manager: "..tostring(err).."; desativado ate recarregar") end
  end)
  local button=assert(UI.Button("Pet Manager",open,parent),"Pet Manager button unavailable")
  button:setTooltip("Pet principal e 3 summons. Auto Summon antigo continua independente.")
  if storage[key]==nil then storage[key]=controller.config() end
  Lancelloth.PetManager=service
  return service
end
Lancelloth=Lancelloth or {};Lancelloth.petManagerClient=M
return M
