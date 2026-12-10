-- Native Lancelloth modal; edits one feature at a time, never mutates live config.
local M={}
local sections={
  {"Geral",nil,{"enabled","schedulerMs"}},
  {"Regeneracao dupla","regen",{"enabled","big","resurrection","hp","bigMs","resurrectionMs"}},
  {"Especiais","special",{"enabled","spell","hp","range","cooldownMs"}},
  {"Super Speed","speed",{"enabled","spell","cooldownMs"}},
  {"Treino de chakra","trainer",{"enabled","spell","mana","cooldownMs"}},
  {"Pet","pet",{"enabled","name","item","absentMs","cooldownMs"}},
  {"Summon 1","summon1",{"enabled","name","spell","count","absentMs","cooldownMs"}},
  {"Summon 2","summon2",{"enabled","name","spell","count","absentMs","cooldownMs"}},
  {"Summon 3","summon3",{"enabled","name","spell","count","absentMs","cooldownMs"}},
  {"Pocao de EXP","exp",{"enabled","item","minutes"}},
  {"Follow","follow",{"enabled","name","attackTarget","distance","cooldownMs"}},
  {"Escadas","stairs",{"enabled","ids","hotkey","range","useItem","followFloors"}},
  {"Travessia especial","crossing",{"enabled","ids","item","spell","up","down","doorIds"}},
  {"Desvio de boss","dodge",{"enabled","effect","cooldownMs"}},
  {"Party","party",{"enabled","leader","members","share","cooldownMs"}},
  {"Travel","travel",{"npc","destination","delayMs","learn"}},
  {"Sense","sense",{"enabled","name","spell","cooldownMs","hud","auto"}}
}
local labels={enabled="Ativar",schedulerMs="Tick (ms)",big="Big Regen",resurrection="Resurrection",
  hp="HP (%)",mana="Chakra (%)",bigMs="Big (ms)",resurrectionMs="Resurrection (ms)",spell="Magia",
  range="Alcance",cooldownMs="Intervalo (ms)",name="Nome",item="ID do item",count="Quantidade",
  absentMs="Ausencia (ms)",minutes="Duracao (min)",attackTarget="Seguir alvo atacado",
  distance="Distancia",ids="IDs (virgula)",hotkey="Tecla",useItem="Usar escada",
  followFloors="Seguir entre pisos",effect="ID do efeito",leader="Lider",members="Membros (virgula)",
  share="Shared EXP",npc="NPC",destination="Destino",delayMs="Dialogo (ms)",learn="Aprender destinos",
  hud="Exibir indicador",auto="Sense automatico",up="Magia subir",down="Magia descer",doorIds="IDs de portas"}
local function copy(t)
  local out={}
  for k,v in pairs(t) do out[k]=type(v)=="table" and copy(v) or v end
  return out
end
local function specialSeconds(index,k)
  return index==3 and k=="cooldownMs"
end
local function displayValue(index,k,v)
  if specialSeconds(index,k) then
    return (string.format("%.3f",v/1000):gsub("0+$",""):gsub("[.,]$",""))
  end
  return tostring(v)
end
local function parseValue(index,k,v)
  if not specialSeconds(index,k) then return tonumber(v) end
  if type(v)=="string" then
    v=v:match("^%s*(.-)%s*$"):gsub(",",".")
    if not v:match("^%d+%.?%d*$") and not v:match("^%.%d+$") then return nil end
    local decimals=v:match("%.(%d*)$")
    if decimals and #decimals>3 then return nil end
  elseif type(v)~="number" then return nil end
  local n=tonumber(v)
  if not n or n~=n or n<0.15 or n>3600 then return nil end
  local ms=n*1000
  local rounded=math.floor(ms+0.5)
  if math.abs(ms-rounded)>0.000001 then return nil end
  return rounded
end
function M.applySection(current,index,values,validate,customSections)
  local section=(customSections or sections)[index]
  if not section or type(values)~="table" then return nil,"secao invalida" end
  local draft=copy(current)
  local target=section[2] and draft[section[2]] or draft
  for _,k in ipairs(section[3]) do
    local v=values[k]
    if type(target[k])=="number" then v=parseValue(customSections and 0 or index,k,v) end
    if type(v)~=type(target[k]) then return nil,"campo invalido: "..k end
    target[k]=v
  end
  return validate(draft)
end
function M.create(getConfig,validate,commit,options)
  options=options or {}
  local sectionList=options.sections or sections
  local function fieldLabel(k) return (options.labels and options.labels[k]) or labels[k] or k end
  local pages={}
  local function refreshPages()
    pages={}
    for i=1,#sectionList do
      if (not options.only or options.only==i) and (not options.exclude or not options.exclude(i)) then pages[#pages+1]=i end
    end
  end
  refreshPages()
  local window=g_ui.createWidget("LbNdboConfigWindow",g_ui.getRootWidget())
  if not window then return nil end
  window:hide()
  if options.title then window:setText(options.title) end
  local page,fields=1,{}
  local baseline
  local function render()
    baseline=getConfig()
    local section=sectionList[pages[page]]
    local data=section[2] and baseline[section[2]] or baseline
    window.fields:destroyChildren();fields={}
    window.heading:setText(section[1].." ("..page.."/"..#pages..")")
    window.status:setText("Altere os campos e clique em Salvar.")
    for _,k in ipairs(section[3]) do
      local v=data[k]
      local row
      if type(v)=="boolean" then
        row=g_ui.createWidget("LbNdboBoolRow",window.fields)
        row.value:setText(fieldLabel(k))
        row.value:setChecked(v)
      elseif options.itemPicker and k=="item" then
        row=g_ui.createWidget("LbNdboItemRow",window.fields)
        row.caption:setText(fieldLabel(k));row.value:setItemId(v)
      else
        row=g_ui.createWidget("LbNdboTextRow",window.fields)
        local i=options.sections and 0 or pages[page]
        row.caption:setText(specialSeconds(i,k) and "Cooldown (s)" or fieldLabel(k))
        row.value:setText(displayValue(i,k,v))
      end
      fields[k]={widget=row.value,kind=options.itemPicker and k=="item" and "item" or type(v)}
    end
    window.previous:setEnabled(page>1)
    window.next:setEnabled(page<#pages)
  end
  local function values()
    local out={}
    for k,f in pairs(fields) do
      if f.kind=="boolean" then out[k]=f.widget:isChecked()
      elseif f.kind=="item" then out[k]=f.widget:getItemId()
      else out[k]=f.widget:getText() end
    end
    return out
  end
  local function dirty()
    local section=sectionList[pages[page]]
    local data=section[2] and baseline[section[2]] or baseline
    for k,v in pairs(values()) do
      if type(data[k])=="number" then v=parseValue(options.sections and 0 or pages[page],k,v) end
      if data[k]~=v then return true end
    end
    return false
  end
  local function go(delta)
    if dirty() then window.status:setText("Salve ou descarte as alteracoes antes de trocar.");return end
    page=math.max(1,math.min(#pages,page+delta));render()
  end
  window.previous.onClick=function() go(-1) end
  window.next.onClick=function() go(1) end
  window.discard.onClick=render
  window.save.onClick=function()
    local result,err=M.applySection(getConfig(),pages[page],values(),validate,options.sections)
    if not result then window.status:setText(tostring(err));return end
    commit(result);render();window.status:setText("Configuracao salva.")
  end
  window.close.onClick=function() window:hide() end
  return function() refreshPages();page=math.max(1,math.min(page,#pages));render();window:show();window:raise();window:focus() end
end
function M.createHud()
  local interface=modules and modules.game_interface
  local map=interface and interface.getMapPanel and interface.getMapPanel()
  if not map then return nil end
  local widget=g_ui.createWidget("LbNdboSenseHud",map)
  if not widget then return nil end
  widget:hide()
  return function(result)
    if not result then widget:hide();return end
    local dirs={north="N",south="S",east="L",west="O",["north-east"]="NE",
      ["north-west"]="NO",["south-east"]="SE",["south-west"]="SO"}
    widget:setText(result.name.." | "..(dirs[result.direction] or "-").." | "..result.distance.." | SQM: "..tostring(result.sqm or "?"))
    widget:show()
  end
end
Lancelloth=Lancelloth or {}
Lancelloth.ndboUI=M
return M
