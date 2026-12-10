-- Native Combo dialogs; reuse the current list, never write its order.
local M={}
local function info(title,message)
  if modules and modules.corelib and modules.corelib.displayInfoBox then
    modules.corelib.displayInfoBox(title,tostring(message))
  else warn(title..": "..tostring(message)) end
end
local function button(parent,title,fn)
  return UI.Button(title,function()
    local ok,message=pcall(fn)
    if not ok then info(title,"Falha: "..tostring(message))
    elseif message then info(title,message) end
  end,parent)
end
local function field(parent,label,value)
  UI.Label(label,parent)
  return UI.TextEdit(tostring(value or ""),function() end,parent)
end
local function trim(s) return s:match("^%s*(.-)%s*$") end
local function numeric(s)
  local v=tonumber(s)
  if not v or v~=v or v<0 or v==math.huge then return nil end
  return v
end
local function session()
  if not player or (g_game.isOnline and not g_game.isOnline()) then return nil end
  local name=player:getName()
  local world
  if type(g_game.getWorldName)=="function" then
    local ok,value=pcall(g_game.getWorldName)
    if ok and type(value)=="string" and value:match("%S") then world=value end
  end
  if type(name)~="string" or name=="" or not world then return nil end
  return #world..":"..world..name
end
function M.install(parent,root,callbacks)
  g_ui.loadUIFromString([[
LancellothComboLabWindow < MainWindow
  !text: tr('Combo Lab')
  font: verdana-11px-rounded
  color: pink
  size: 390 460
  @onEscape: self:hide()

  Panel
    id: body
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: closeButton.top
    margin: 5
    margin-bottom: 8
    layout:
      type: verticalBox

  Button
    id: closeButton
    !text: tr('Fechar')
    color: yellow
    font: verdana-11px-rounded
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    size: 60 22
    margin-right: 5
]])
  local function window(title)
    local w=UI.createWidget("LancellothComboLabWindow",root)
    w:setText(title)
    w:hide()
    w.closeButton.onClick=function() w:hide() end
    return w
  end
  local function show(w)
    w:show();w:raise();w:focus()
  end
  local scenarioWindow,mode,stepEdit,intervalEdit,mobEdit,manaEdit,reserveEdit,areaLabel,playersEdit
  local area=true
  local scenarioUnit
  local function report(r,optimized)
    local suffix=scenarioUnit=="percent" and " pp" or ""
    local mpSuffix=scenarioUnit=="percent" and "%" or ""
    local lines={"Simulacao local; nenhum cast enviado.",
      "Cooldowns desconhecidos podem superestimar casts; sem regeneracao.",
      scenarioUnit=="percent" and "Chakra em %, custo em pontos percentuais (estimado)." or "Chakra em unidades absolutas."}
    lines[#lines+1]="Reserva de chakra: "..tostring(r.reserveMana or 0)..suffix.." (somente simulacao)."
    if r.reserveShortfall then lines[#lines+1]="Chakra inicial abaixo da reserva: nenhuma tecnica executavel." end
    if #r.unknown>0 then
      lines[#lines+1]="Metadados faltantes: "..#r.unknown.." tecnica(s)."
      for i=1,math.min(#r.unknown,4) do lines[#lines+1]=r.unknown[i] end
      if #r.unknown>4 then lines[#lines+1]="Outras: consulte o catalogo." end
    end
    if optimized then
      lines[#lines+1]="Candidatas comparadas: "..#r.results
      if r.best then
        lines[#lines+1]="Melhor entre candidatas: "..r.results[r.best].label
        lines[#lines+1]="Objetivo: "..(r.objective=="damage" and "dano configurado" or "quantidade de casts, nao DPS")
      else lines[#lines+1]="Sem recomendacao: reserva insuficiente ou faltam dados de chakra/cooldown." end
      for i=1,math.min(#r.results,6) do
        local x=r.results[i]
        lines[#lines+1]=x.label..": "..x.casts.." casts | custo conhecido "..x.knownCost..suffix
          ..(x.estimatedDamage and (" | dano estimado "..x.estimatedDamage) or "").. " | MP final "..tostring(x.remainingMana or "?")..mpSuffix
      end
      if r.beamNote then lines[#lines+1]="Busca temporal nao executada: "..r.beamNote end
      if r.best then
        local best=r.results[r.best]
        local order=best.order
        lines[#lines+1]="Melhor: "..best.casts.." casts | custo "..best.knownCost..suffix
        if best.dynamic then
          lines[#lines+1]="Sequencia temporal (nao e lista fixa):"
          for _,row in ipairs(best.rows) do
            lines[#lines+1]=row.time.." ms: "..(row.spell or "aguardar").." | MP: "..tostring(row.knownMana)..mpSuffix
          end
        else
          lines[#lines+1]="Ordem sugerida:"
          for i=1,math.min(#order,8) do lines[#lines+1]=i..". "..order[i] end
          if #order>8 then lines[#lines+1]="... ("..#order.." tecnicas)" end
        end
      end
    else
      local x=r.results[1]
      for _,row in ipairs(x.rows) do
        lines[#lines+1]=row.time.." ms: "..(row.spell or "aguardar").." | MP: "..tostring(row.knownMana or "?")..mpSuffix
      end
    end
    return table.concat(lines,"\n")
  end
  local function openScenario(optimize)
    mode=optimize
    if not scenarioWindow then
      scenarioWindow=window("Combo Tester")
      local body=scenarioWindow.body
      UI.Label("Usa a lista de Combo atual; nao altera a rotacao.",body)
      stepEdit=field(body,"Passos (1-16)",8)
      intervalEdit=field(body,"Intervalo (ms)",1000)
      mobEdit=field(body,"Monstros elegiveis (ate 3 SQM)",0)
      manaEdit=field(body,"Chakra inicial (0-100 em modo %, vazio = ?)", "")
      reserveEdit=field(body,"Reserva de chakra (mesma unidade, simulacao)",0)
      playersEdit=field(body,"Outros jogadores visiveis (somente UP)",0)
      button(body,"Consultar custos de Recovery",function()
        local recovery=Lancelloth and Lancelloth.Recovery
        if not recovery or type(recovery.resourceContext)~="function" then return "Recovery indisponivel." end
        local state,err=recovery.resourceContext()
        if not state then return tostring(err) end
        local shield=state.manaShield==nil and "desconhecido" or (state.manaShield and "ativo" or "inativo")
        return table.concat({
          "Chakra atual: "..tostring(state.chakra or "?").."%",
          "Mana shield (cliente): "..shield,
          "Cura: "..(state.cura and "ON" or "OFF").." | Fuga: "..(state.fuga and "ON" or "OFF"),
          "Tecnicas habilitadas: "..state.known.." custo(s) conhecido(s), "..state.unknown.." desconhecido(s).",
          "Maior custo individual conhecido: "..tostring(state.largestKnownCostPP or "?").." pp",
          "Referencia para reserva manual; nao estima consumo total nem drain.",
          "Nenhuma configuracao ou acao foi alterada."
        },"\n")
      end)
      areaLabel=UI.Label("Modo: Combo UP",body)
      button(body,"Alternar Combo / UP",function()
        area=not area;areaLabel:setText(area and "Modo: Combo UP" or "Modo: Combo")
      end)
      button(body,"Executar simulacao",function()
        local steps,interval,monsters=numeric(stepEdit:getText()),numeric(intervalEdit:getText()),numeric(mobEdit:getText())
        local raw=trim(manaEdit:getText());local mp=numeric(raw)
        local reserve=numeric(trim(reserveEdit:getText()))
        local visiblePlayers=numeric(trim(playersEdit:getText()))
        if not steps or steps<1 or steps>16 or steps%1~=0 or not interval or interval<=0 or interval>60000
            or not monsters or monsters%1~=0 or not visiblePlayers or visiblePlayers%1~=0 or (raw~="" and not mp) or not reserve
            or (reserve>0 and not mp) or (scenarioUnit=="percent" and ((mp and mp>100) or reserve>100)) then return "Parametros invalidos." end
        local result,err=callbacks.compare({steps=steps,intervalMs=interval,monsters=monsters,mana=mp,manaUnit=scenarioUnit,reserveMana=reserve,allowArea=true,mode=area and "combo_up" or "combo",visiblePlayers=visiblePlayers},mode)
        if not result then return "Nao aplicado: "..tostring(err) end
        return report(result,mode)
      end)
    end
    scenarioWindow:setText(optimize and "Combo Optimizer" or "Combo Tester")
    local s=callbacks.scenario()
    scenarioUnit=s.manaUnit
    intervalEdit:setText(tostring(s.intervalMs or 1000))
    mobEdit:setText(tostring(s.monsters or 0))
    playersEdit:setText(tostring(s.visiblePlayers or 0))
    manaEdit:setText(tostring(s.mana or ""))
    show(scenarioWindow)
  end
  local catalogWindow,selected,label,edits,entries,identity
  local fields={"manaCost","cooldownMs","group","groupCooldownMs","expectedDamage","manaCostPercent"}
  local function selectSpell()
    local e=entries[selected]
    if not e then
      label:setText("Nenhuma tecnica cadastrada")
      for _,k in ipairs(fields) do edits[k]:setText("") end
      return
    end
    label:setText(selected.."/"..#entries.." - "..e.spellz)
    local meta,err=callbacks.getMeta(e.spellz)
    for _,k in ipairs(fields) do edits[k]:setText(tostring(meta and meta[k] or "")) end
    if not meta then info("Catalogo",err or "Metadados indisponiveis") end
  end
  local function openCatalog()
    if not catalogWindow then
      catalogWindow=window("Catalogo de Tecnicas")
      local body=catalogWindow.body
      label=UI.Label("Tecnica",body)
      button(body,"Anterior",function() if selected>1 then selected=selected-1;selectSpell() end end)
      button(body,"Proxima",function() if selected<#entries then selected=selected+1;selectSpell() end end)
      edits={}
      local names={"Custo absoluto (legado)","Cooldown (ms)","Grupo","Cooldown do grupo (ms)","Dano total por cast (medido)","Custo de chakra (% do maximo)"}
      for i,k in ipairs(fields) do edits[k]=field(body,names[i],"") end
      button(body,"Salvar metadados",function()
        if not identity or identity~=session() then return "Sessao mudou ou mundo indisponivel; reabra o catalogo." end
        local e=entries[selected]
        if not e then return "Nenhuma tecnica selecionada." end
        local current=callbacks.entries()
        local present=false
        for _,entry in ipairs(current or {}) do if entry.spellz==e.spellz then present=true;break end end
        if not present then return "Tecnica removida; reabra o catalogo." end
        local meta,err=callbacks.getMeta(e.spellz)
        if not meta then return tostring(err) end
        for _,k in ipairs(fields) do
          local value=trim(edits[k]:getText())
          if value~="" then
            if k=="group" then meta[k]=value
            else
              local v=numeric(value)
              if not v then return "Valor invalido: "..k end
              meta[k]=v
            end
          end
        end
        local ok,why=callbacks.configure(e.spellz,meta)
        return ok and "Metadados salvos." or ("Nao aplicado: "..tostring(why))
      end)
      if type(callbacks.resolve)=="function" then
        button(body,"Evidencias da tecnica",function()
          if not identity or identity~=session() then return "Sessao mudou; reabra o catalogo." end
          local e=entries[selected]
          if not e then return "Nenhuma tecnica selecionada." end
          local resolved,err,report=callbacks.resolve(e.spellz,"percent")
          if not resolved then return tostring(err) end
          local lines={e.spellz,"Valores resolvidos para simulacao; manual tem precedencia."}
          local fields=report and report.fields or {}
          local sources={manual="manual",calibration="calibracao",correlated_protocol="protocolo correlacionado",
            observed_interval="intervalo observado",net_window="consumo liquido",unknown="desconhecido"}
          for _,name in ipairs({"manaCost","cooldownMs","group","groupCooldownMs","expectedDamage","observedRecast","netConsumption"}) do
            local v=fields[name]
            if v then
              local line=name..": "..tostring(v.value or "?").." "..tostring(v.unit or "").." ["..(sources[v.source] or tostring(v.source)).."]"
              if v.samples then line=line.." | n="..v.samples end
              if v.dispersion then line=line.." | amplitude="..v.dispersion end
              lines[#lines+1]=line
              if v.alternative then lines[#lines+1]="  Alternativa: "..tostring(v.alternative.value).." "..tostring(v.alternative.unit or "").." ["..(sources[v.alternative.source] or tostring(v.alternative.source)).."]" end
            end
          end
          if report and report.groupUnknown then lines[#lines+1]="Grupo/cooldown compartilhado incerto ou divergente." end
          return table.concat(lines,"\n")
        end)
      end
      UI.Label("Campos vazios preservam valores. Sem importacao automatica.",body)
    end
    local current,err=callbacks.entries()
    if not current then return info("Catalogo",err) end
    entries={};local seen={}
    for _,e in ipairs(current) do
      if type(e.spellz)=="string" and e.spellz:match("%S") then
        local k=trim(e.spellz):lower()
        if not seen[k] then seen[k]=true;entries[#entries+1]=e end
      end
    end
    identity=session();selected=1;selectSpell();show(catalogWindow)
  end
  local analyzerWindow
  local function analyzerReport()
    local api=Lancelloth and Lancelloth.ComboAnalyzer
    if not api then return "Analyzer indisponivel." end
    local status=api.status()
    local lines={"Coleta: "..(status.running and "ativa" or "parada"),
      "Modo: "..(status.mode=="calibration" and "calibracao controlada" or "observacao passiva"),
      "Amostras: "..(status.persisted and "por mundo/personagem" or "apenas sessao"),
      "Descartes: "..status.discarded,
      "MP calibrado: estimativa; consumo liquido nao e custo da tecnica.",
      "Dano ainda nao atribuido a tecnicas."}
    if status.error then lines[#lines+1]="Erro: "..status.error end
    local c=status.counters or {}
    lines[#lines+1]="Tentativas: "..(c.attempts or 0).." | aceitas: "..(c.accepted or 0).." | espera: "..(c.quietSkipped or 0)
    lines[#lines+1]="Eventos: eco "..(c.matchedEcho or 0).." | MP "..(c.manaEvents or 0)..
      " | CD "..(c.cooldownEvents or 0).." | grupo "..(c.groupEvents or 0)
    lines[#lines+1]="Sem eco/CD/MP: "..(c.missingEcho or 0).."/"..(c.missingCooldown or 0).."/"..(c.missingMana or 0)
    lines[#lines+1]="Conflitos: sobreposicao "..(c.overlap or 0).." | outro eco "..(c.otherEcho or 0)..
      " | itens "..(c.itemEvents or 0).." | MP "..(c.manaConflict or 0)
    lines[#lines+1]="Invalidas: "..(c.invalidated or 0).." | sem evidencia: "..(c.noEvidence or 0)
    lines[#lines+1]="Janela: "..tostring(status.windowMs or "?").." ms"
    lines[#lines+1]="Calibradas: "..(c.manaSamples or 0).." | rejeitadas: "..(c.calibrationRejected or 0)
    lines[#lines+1]="Quedas sem cast associado: "..(c.unassociatedDrops or 0)
    lines[#lines+1]="Contexto: HP "..(c.healthEvents or 0).." | estados "..(c.statesEvents or 0).." | alvo "..(c.targetEvents or 0)
    local unavailable={}
    for _,name in ipairs({"echo","mana","cooldown","group","use","useWith","health","states","target","text"}) do
      if not status.capabilities[name] then unavailable[#unavailable+1]=name end
    end
    if #unavailable>0 then lines[#lines+1]="Callbacks ausentes: "..table.concat(unavailable,", ") end
    local seen,count={},0
    for _,entry in ipairs(callbacks.entries() or {}) do
      if type(entry.spellz)=="string" then
        local k=trim(entry.spellz):lower()
        if not seen[k] then
          seen[k]=true;count=count+1
          if count<=10 then
            local m,n=api.get(entry.spellz)
            lines[#lines+1]=entry.spellz..": MP "..tostring(n.manaPercent or m.manaCost or "?")..(n.unit=="percent" and " pp" or "")..
              " ("..tostring(n.mana or 0)..") | CD "..tostring(n.individualCooldown or "?").." ("..tostring(n.cooldown or 0)..")"..
              " ms | grupo "..tostring(m.group or "?").." / "..tostring(m.groupCooldownMs or "?")
            if n.observedIntervalMs then lines[#lines+1]="  Intervalo observado: "..n.observedIntervalMs.." ms (nao e CD)." end
            lines[#lines+1]="  Fonte MP: "..(n.source or "desconhecida").." | minimo "..tostring(status.calibrationMinimum or "?").." amostras."
            if (n.netCount or 0)>0 then
              lines[#lines+1]="  Liquido na janela: "..tostring(n.netMana or "?").." pp ("..n.netCount.."); nao usado como custo."
            end
            local reasons={}
            for reason,total in pairs(n.rejected or {}) do reasons[#reasons+1]=reason..": "..total end
            table.sort(reasons)
            if #reasons>0 then lines[#lines+1]="  Rejeicoes: "..table.concat(reasons,", ") end
          end
        end
      end
    end
    if count>10 then lines[#lines+1]="Apenas as primeiras 10 tecnicas exibidas." end
    return table.concat(lines,"\n")
  end
  button(parent,"Combo Analyzer",function()
    if not analyzerWindow then
      analyzerWindow=window("Combo Analyzer")
      local body=analyzerWindow.body
      UI.Label("Observacao passiva: consumo liquido da hunt.",body)
      UI.Label("Calibracao: sem drain, Mystic ou outras magias.",body)
      UI.Label("Nenhum cast extra; custo exige 5 amostras limpas.",body)
      button(body,"Observar combate",function()
        local api=Lancelloth and Lancelloth.ComboAnalyzer
        if not api then return "Analyzer indisponivel." end
        local ok,err=api.start("passive")
        return ok and "Observacao iniciada. Use o Combo normalmente." or tostring(err)
      end)
      button(body,"Calibrar em ambiente seguro",function()
        local api=Lancelloth and Lancelloth.ComboAnalyzer
        if not api then return "Analyzer indisponivel." end
        local ok,err=api.start("calibration")
        return ok and "Calibracao ativa. Use Combo/UP em ambiente sem drain, Mystic, potions ou outros casts. Nao alteramos suas automacoes." or tostring(err)
      end)
      button(body,"Parar aprendizado",function()
        local api=Lancelloth and Lancelloth.ComboAnalyzer
        if api then api.stop();return "Coleta parada." end
        return "Analyzer indisponivel."
      end)
      button(body,"Consultar tecnicas aprendidas",analyzerReport)
      button(body,"Capturar resposta !jutsu / !tecnicas",function()
        local api=Lancelloth and Lancelloth.ComboAnalyzer
        if not api or not api.captureStart then return "Captura indisponivel." end
        local ok,err=api.captureStart()
        return ok and "Captura por 10 segundos. Feche este aviso e digite !jutsu ou !tecnicas manualmente no chat. Depois consulte a captura." or tostring(err)
      end)
      button(body,"Consultar resposta capturada",function()
        local api=Lancelloth and Lancelloth.ComboAnalyzer
        if not api or not api.captureRead then return "Captura indisponivel." end
        local result,err=api.captureRead()
        if not result then return tostring(err) end
        local lines={result.active and "Captura ativa." or "Captura encerrada.",
          "Texto bruto; pode conter mensagens nao relacionadas. Nada foi importado."}
        for _,line in ipairs(result.lines) do lines[#lines+1]=line end
        if #result.lines==0 then lines[#lines+1]="Nenhuma resposta recebida." end
        return table.concat(lines,"\n")
      end)
      button(body,"Diagnostico de fontes",function()
        local api=Lancelloth and Lancelloth.ComboAnalyzer
        if not api then return "Analyzer indisponivel." end
        local status=api.status()
        local lines={"Eventos recebidos desde a instalacao do adaptador.",
          "Disponivel nao significa que o servidor envia eventos."}
        for _,name in ipairs({"echo","mana","cooldown","group","health","states","target","text","modal","use","useWith"}) do
          lines[#lines+1]=name..": "..(status.capabilities[name] and "disponivel" or "ausente")..
            " | recebidos "..tostring((status.received or {})[name] or 0)
        end
        return table.concat(lines,"\n")
      end)
    end
    show(analyzerWindow)
  end)
  button(parent,"Combo Tester",function() openScenario(false) end)
  button(parent,"Combo Optimizer",function() openScenario(true) end)
  button(parent,"Catalogo de Tecnicas",openCatalog)
  return true
end
Lancelloth=Lancelloth or {}
Lancelloth.comboLab=M
return M
