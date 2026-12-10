-- Additive native workspace. No combat logic, storage writes or reparenting of legacy widgets.
local M={}
local colors={on="#4ade80",off="#a1a6b8",unknown="#eabf61",error="#f87171"}
function M.statusText(value)
  if value==true then return "ATIVO",colors.on end
  if value==false then return "INATIVO",colors.off end
  return "INDISPONIVEL",colors.unknown
end
local function invoke(fn,...)
  if type(fn)~="function" then return nil end
  local ok,a,b=pcall(fn,...)
  if ok then return a,b end
  return nil
end
local function service(name)
  return Lancelloth and Lancelloth[name]
end
local function call(name,method,...)
  local s=service(name)
  return s and invoke(s[method],...)
end
local function nativeState(bot)
  return bot and invoke(bot.isOn)
end
local function switchBot(bot,value)
  if not bot then return false end
  local fn
  if value then fn=bot.setOn else fn=bot.setOff end
  if type(fn)~="function" then return false end
  fn()
  return nativeState(bot)==value
end
local function openWindow(w)
  if not w then return false end
  w:show();w:raise();w:focus()
  return true
end
local function selectTab(name)
  local p=modules and modules.game_bot and modules.game_bot.contentsPanel
  local bar=p and p.botTabs
  if not bar or not bar.getTab or not bar.selectTab then return false end
  local tab=bar:getTab(name)
  if not tab and name=="Target" then tab=bar:getTab("Cave") end
  if not tab then return false end
  bar:selectTab(tab)
  return true
end
local function openHealing(tab)
  if not PainelsWindow then return false end
  local bar=PainelsWindow.paTabBar
  if tab and bar and bar.getTab and bar.selectTab then
    local found=bar:getTab(tab)
    if not found then return false end
    bar:selectTab(found)
  end
  return openWindow(PainelsWindow)
end
local function ndboOpen(page)
  local m=service("ndboExtensions")
  if not m or not m.openPanel then return false end
  m.openPanel(page)
  return true
end
local function ndboAction(name)
  local m=service("ndboExtensions")
  local action=m and m.actions and m.actions["NDBO | "..name]
  if type(action)~="function" then return false end
  action()
  return true
end
local function ndboState(key,s)
  if not s or not s.config or s.faulted then return nil end
  if not s.config.enabled then return false end
  if not s.ready then return nil end
  if not key then return true end
  local r=s.config[key]
  if type(r)~="table" then return nil end
  if key=="travel" then return r.learn==true end
  return r.enabled==true
end
local function comboState(key)
  local s=call("Combo","status")
  if s then return s[key] end
end
local function recoveryState(key) return call("Recovery","isEnabled",key) end
local function recoveryToggle(key,value)
  return call("Recovery",value and "enable" or "disable",key)==true
end
local function buffState()
  if buffs and type(buffs.isOn)=="function" then return invoke(buffs.isOn,buffs) end
end
local function ruleSummary(key)
  local r=call("Recovery","getRules",key)
  if not r then return "Regras indisponiveis." end
  return tostring(type(r.spells)=="table" and #r.spells or 0).." magias | "..tostring(type(r.items)=="table" and #r.items or 0).." itens"
end
local function profile(bot)
  local name=bot and invoke(bot.getCurrentProfile)
  return type(name)=="string" and name~="" and name or "Nao informado"
end
local pages={
  {"home","Visao geral","Visao geral","Controle central dos modulos e perfis existentes."},
  {"combo","Combo","Combo e magias","Rotacao real, metadados registrados e perfis de combate."},
  {"healing","Healing","Healing e recovery","Curas, fuga, regeneracao, haste e buffs."},
  {"cave","CaveBot","CaveBot","Rotas, waypoints, suprimentos e retorno."},
  {"target","TargetBot","TargetBot","Prioridades, criaturas, loot e seguranca."},
  {"ndbo","NDBO","Utilitarios NDBO","Follow, escadas, party, viagem, Sense e summons."},
  {"config","Configuracoes","Configuracoes e perfis","Editores nativos, dados e ferramentas da Lancelloth."}
}
local ndboSections={
 {"Regeneracao dupla","regen",2,"Big / Resurrection"},
 {"Especiais","special",3,"Regras de HP e alcance"},
 {"Super Speed","speed",4,"Haste e paralyze"},
 {"Treino","trainer",5,"Chakra percentual"},
 {"Pet","pet",6,"Nome e item"},
 {"Summon 1","summon1",7,"Magia e quantidade"},
 {"Summon 2","summon2",8,"Magia e quantidade"},
 {"Summon 3","summon3",9,"Magia e quantidade"},
 {"EXP Potion","exp",10,"Consumivel e intervalo"},
 {"Follow","follow",11,"Alvo ou personagem"},
 {"Auto Escadas","stairs",12,"IDs e tecla"},
 {"Jump / Kunai / Skip","crossing",13,"Travessia especial"},
 {"Desvio de boss","dodge",14,"Efeito configurado"},
 {"Party","party",15,"Lider e membros"},
 {"Travel Learn","travel",16,"NPC e destinos"},
 {"Sense","sense",17,"Rastreamento e HUD"}
}
function M.install()
  if M.installed then return true end
  local window,view,navButtons,tracked
  local page=1
  local previewRows,previewScenario
  local function note(message)
    if view then view.footer:setText(message) end
  end
  local function refreshStatus()
    if not window or not window:isVisible() then return end
    local online=g_game and invoke(g_game.isOnline)
    view.online:setText(online==true and "ONLINE" or (online==false and "OFFLINE" or "SEM STATUS"))
    view.online:setColor(online==true and colors.on or colors.unknown)
    local snapshot
    if page==1 or page==6 then snapshot=call("ndboExtensions","snapshot") end
    for _,item in ipairs(tracked or {}) do
      local value=invoke(item.read,snapshot)
      local label,color=M.statusText(value)
      item.row.state:setText(label);item.row.state:setColor(color)
      if item.toggle then
        item.row.toggle:setEnabled(type(value)=="boolean")
        item.row.toggle:setText(value==true and "Pausar" or "Ativar")
      end
    end
  end
  local function action(fn,hide)
    local ok,result=pcall(fn)
    if not ok or result==false then
      note("Acao indisponivel. Consulte o painel original.")
      return false
    end
    if hide and window then window:hide() end
    return true
  end
  local function section(title)
    local w=g_ui.createWidget("LbCcSection",view.rows)
    w:setText(title)
  end
  local function card(title,detail,read,open,toggle,label,stay)
    local w=g_ui.createWidget("LbCcCard",view.rows)
    w.heading:setText(title);w.detail:setText(detail)
    w.state:setText("")
    w.action:setText(label or "Configurar")
    w.action:setEnabled(type(open)=="function")
    w.action.onClick=function() if open then action(open,not stay) end end
    w.toggle:setVisible(toggle~=nil)
    if toggle then
      w.detail:addAnchor(AnchorRight,"toggle",AnchorLeft)
      w.toggle.onClick=function()
        local value=invoke(read)
        if type(value)~="boolean" then return end
        action(function() return toggle(not value) end,false)
        refreshStatus()
      end
    end
    if read then tracked[#tracked+1]={row=w,read=read,toggle=toggle} end
  end
  local function comboCard(mode,title)
    card(title,"Rotacao original e cooldowns existentes.",function() return comboState(mode) end,
      function() return openWindow(CombosWindow) end,
      function(v) return call("Combo","setEnabled",mode,v)==true end)
  end
  local function healCard(key,title)
    card(title,ruleSummary(key),function() return recoveryState(key) end,
      function() return openHealing("Curas") end,function(v) return recoveryToggle(key,v) end)
  end
  local function caveCard()
    card("CaveBot","Perfil: "..profile(CaveBot),function() return nativeState(CaveBot) end,
      function() return selectTab("Cave") end,function(v) return switchBot(CaveBot,v) end)
  end
  local function targetCard()
    card("TargetBot","Perfil: "..profile(TargetBot),function() return nativeState(TargetBot) end,
      function() return selectTab("Target") end,function(v) return switchBot(TargetBot,v) end)
  end
  local function render()
    if not view then return end
    tracked={}
    view.rows:destroyChildren()
    local current=pages[page]
    view.heading:setText(current[3]);view.subtitle:setText(current[4])
    for i,w in ipairs(navButtons) do w:setOn(i==page) end
    note("Dados do cliente; sem estados simulados.")
    local id=current[1]
    if id=="home" then
      local cs=call("Combo","status")
      section("PERFIL DE COMBATE: "..tostring(cs and cs.profile or "Nao informado"))
      comboCard("normal","Combo");comboCard("up","Combo UP")
      healCard("healbot","Healing");healCard("healbot2","Fuga")
      caveCard();targetCard()
      card("Buffs","Sequencia e tempos originais.",buffState,function() return openHealing("Buff") end)
      card("NDBO","Configuracao e automacoes auxiliares.",function(snapshot) return ndboState(nil,snapshot) end,function() return ndboOpen(1) end)
      card("Time Spell","Temporizadores e HUD.",nil,function() return openWindow(TimeSpellWindow) end)
      card("Scripts","Macros e utilidades existentes.",nil,function() return openWindow(extrasWindow) end)
    elseif id=="combo" then
      comboCard("normal","Combo");comboCard("up","Combo UP")
      local s=call("Combo","status")
      if s then
        section("AREA: "..s.areaPlayers.." jogadores OU "..s.areaMonsters.." monstros / "..s.areaDistance.." SQM")
        section("INTERVALO: "..s.intervalMs.." ms | PERFIL: "..tostring(s.profile or "-"))
      end
      card("Editor de magias e perfis","Alteracao da lista no editor original.",nil,function() return openWindow(combozWindow) end)
      card("Previa temporal","Simulacao de oito passos; nao envia magias.",nil,function()
        local rows,scenario=call("Combo","preview")
        if type(rows)~="table" or type(scenario)~="table" then return false end
        previewRows,previewScenario=rows,scenario;render();return true
      end,nil,"Simular",true)
      if previewRows and previewScenario then
        section("SIMULACAO | "..previewScenario.players.." jogadores / "..previewScenario.monsters.." monstros")
        section("Estimativa; cooldown/consumo desconhecido pode alterar o resultado.")
        for _,r in ipairs(previewRows) do
          local w=g_ui.createWidget("LbCcSpellRow",view.rows)
          w.formula:setText(r.spell or "Aguardar")
          w.kind:setText(tostring(r.time).." ms")
          w.timing:setText("Chakra: "..(type(r.mana)=="number" and string.format("%.1f%%",r.mana) or "?"))
        end
      end
      section("MAGIA / TIPO / CD E CHAKRA REGISTRADOS")
      local entries=call("Combo","entries")
      if type(entries)~="table" or #entries==0 then section("Nenhuma magia disponivel.") end
      for i,e in ipairs(type(entries)=="table" and entries or {}) do
        if i>256 then break end
        local w=g_ui.createWidget("LbCcSpellRow",view.rows)
        w.formula:setText(tostring(i)..". "..tostring(e.spellz or "-"))
        w.formula:setColor(e.enabled and colors.on or colors.off)
        w.kind:setText(tostring(e.originz or "-"))
        local meta=type(e.spellz)=="string" and call("Spells","get",e.spellz)
        local cd=meta and meta.cooldownMs
        local mana=meta and meta.manaCostPercent
        local absolute=meta and meta.manaCost
        w.timing:setText((cd and tostring(cd).." ms" or "? ms").." | "..(mana and tostring(mana).."%" or (absolute and tostring(absolute).." abs" or "?")))
      end
    elseif id=="healing" then
      healCard("healbot","Curas");healCard("healbot2","Fuga")
      card("Regeneracao","Regras nativas de vida e mana.",nil,function() return openHealing("Curas") end)
      card("Haste","Velocidade e condicoes.",nil,function() return openHealing("Haste") end)
      card("Buffs","Sequencia existente.",buffState,function() return openHealing("Buff") end)
      card("Outros","Aliados, defesa e outras regras.",nil,function() return openHealing("Outros") end)
      card("Utilidades","Stamina e consumiveis.",nil,function() return openHealing("Utilidades") end)
      card("Equip","Equipamentos e itens.",nil,function() return openHealing("Equip") end)
    elseif id=="cave" then
      caveCard()
      card("Rotas e waypoints","Gravador, editor e acoes da rota.",nil,function() return selectTab("Cave") end)
      card("Suprimentos","Configurar reposicao e retorno.",nil,function() return selectTab("Cave") end)
      card("Travel","Configurar NPC e destino.",nil,function() return ndboOpen(16) end)
    elseif id=="target" then
      targetCard()
      card("Prioridades de alvo","Editor nativo de criaturas e regras.",nil,function() return selectTab("Target") end)
      card("Loot e seguranca","Configuracoes do TargetBot.",nil,function() return selectTab("Target") end)
      card("Battle","Filtros nativos do cliente.",nil,function() return ndboAction("Filtro Battle") end)
    elseif id=="ndbo" then
      card("Geral NDBO","Ativacao global e tick.",function(snapshot) return ndboState(nil,snapshot) end,function() return ndboOpen(1) end)
      for _,entry in ipairs(ndboSections) do
        local title,key,index,description=entry[1],entry[2],entry[3],entry[4]
        card(title,description,function(snapshot) return ndboState(key,snapshot) end,function() return ndboOpen(index) end)
      end
      card("Destinos aprendidos","Consultar e selecionar destino.",nil,function() return ndboAction("Destinos") end)
      card("Viajar","Dialogo nativo com NPC configurado.",nil,function() return ndboAction("Viajar") end,nil,"Executar",true)
      card("Sense","Solicitar consulta manual.",nil,function() return ndboAction("Sense") end,nil,"Executar",true)
    elseif id=="config" then
      card("Perfis de Combo","Dez slots no editor existente.",nil,function() return openWindow(CombosWindow) end)
      card("Perfis CaveBot","Perfil: "..profile(CaveBot),nil,function() return selectTab("Cave") end)
      card("Perfis TargetBot","Perfil: "..profile(TargetBot),nil,function() return selectTab("Target") end)
      card("Recovery e perfis","Configuracoes de cura e fuga.",nil,function() return openHealing("Curas") end)
      card("NDBO avancado","Editar JSON validado.",nil,function() return ndboAction("Configurar JSON") end)
      card("Scripts e hotkeys","Ferramentas nativas existentes.",nil,function() return selectTab("Tools") end)
      card("Time Spell","HUD e temporizadores.",nil,function() return openWindow(TimeSpellWindow) end)
    end
    refreshStatus()
  end
  local function open()
    if not window then
      local root=g_ui.getRootWidget()
      local w=math.min(760,root:getWidth()-24)
      local h=math.min(520,root:getHeight()-24)
      if w<600 or h<390 then
        warn("Lancelloth: janela pequena; use a interface original.")
        return
      end
      window=UI.createWidget("LbCcWindow",root)
      window:setWidth(w);window:setHeight(h)
      local shell=window.shell
      view=shell.content
      navButtons={}
      for i,def in ipairs(pages) do
        local index=i
        local b=g_ui.createWidget("LbCcNav",shell.sidebar.navigation)
        b:setText(def[2]);b.onClick=function() page=index;previewRows,previewScenario=nil,nil;render() end
        navButtons[i]=b
      end
      shell.sidebar.legacy.onClick=function() window:hide() end
      view.closeButton.onClick=function() window:hide() end
      view.refresh.onClick=function() previewRows,previewScenario=nil,nil;render() end
    end
    previewRows,previewScenario=nil,nil
    window:show();window:raise();window:focus();render()
  end
  setDefaultTab("Main")
  UI.Button("Lancelloth | Central",function()
    local ok,err=pcall(open)
    if not ok then
      if window then pcall(function() window:destroy() end) end
      window,view,navButtons,tracked=nil,nil,nil,nil
      warn("Lancelloth: central indisponivel: "..tostring(err))
    end
  end)
  macro(750,function()
    if window and window:isVisible() then
      local ok,err=pcall(refreshStatus)
      if not ok then window:hide();warn("Lancelloth: status da central: "..tostring(err)) end
    end
  end)
  M.installed=true
  return true
end
Lancelloth=Lancelloth or {}
Lancelloth.controlCenter=M
return M
