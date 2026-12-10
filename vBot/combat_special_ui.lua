-- Silver Keep: decorate only this file's OTUI literals, preserving native behavior.
if not (Lancelloth and Lancelloth.silverTheme) then pcall(dofile, "/vBot/silver_theme.lua") end
local lbSilverLayout = Lancelloth and Lancelloth.silverTheme and Lancelloth.silverTheme.layout or function(source) return source end

-- Native editor, one draft rule at a time. No casts from UI.
local M={}
function M.create(controller,profile,commit,catch)
  local window=setupUI(lbSilverLayout([[
MainWindow
  size: 610 365
  text: Especiais -{LANCELLOTH}-
  font: verdana-11px-rounded
  color: pink
  @onEscape: self:hide()

  Label
    id: heading
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    height: 22
    color: yellow
    text-align: center

  TextList
    id: rules
    anchors.top: heading.bottom
    anchors.left: parent.left
    width: 220
    anchors.bottom: add.top
    margin-bottom: 5
    vertical-scrollbar: scroll
    layout:
      type: verticalBox

  VerticalScrollBar
    id: scroll
    anchors.top: rules.top
    anchors.bottom: rules.bottom
    anchors.left: rules.right
    width: 12
    step: 22
    pixels-scroll: true

  Button
    id: add
    text: Novo
    anchors.bottom: status.top
    anchors.left: parent.left
    size: 60 22

  Button
    id: remove
    text: Excluir
    anchors.top: add.top
    anchors.left: add.right
    margin-left: 3
    size: 60 22

  Button
    id: up
    text: Subir
    anchors.top: add.top
    anchors.left: remove.right
    margin-left: 3
    size: 44 22

  Button
    id: down
    text: Descer
    anchors.top: add.top
    anchors.left: up.right
    margin-left: 3
    size: 52 22

  Panel
    id: fields
    anchors.top: heading.bottom
    anchors.left: scroll.right
    anchors.right: parent.right
    anchors.bottom: status.top
    margin-left: 12
    margin-bottom: 4
    layout:
      type: verticalBox

  Label
    id: status
    anchors.bottom: save.top
    anchors.left: parent.left
    anchors.right: parent.right
    height: 28
    text-auto-resize: false
    color: yellow

  Button
    id: catchStart
    text: CATCH
    anchors.bottom: parent.bottom
    anchors.left: parent.left
    size: 75 22

  Button
    id: catchRead
    text: Ler CATCH
    anchors.bottom: parent.bottom
    anchors.left: catchStart.right
    margin-left: 4
    size: 90 22

  Button
    id: save
    text: Salvar
    anchors.bottom: parent.bottom
    anchors.right: discard.left
    margin-right: 4
    size: 75 22
    color: green

  Button
    id: discard
    text: Descartar
    anchors.bottom: parent.bottom
    anchors.right: close.left
    margin-right: 4
    size: 80 22

  Button
    id: close
    text: Fechar
    anchors.bottom: parent.bottom
    anchors.right: parent.right
    size: 65 22
]]),g_ui.getRootWidget())
  assert(window,"special list window unavailable")
  window:hide()
  local fields={}
  for _,d in ipairs({{"enabled","Ativar magia"},{"spell","Magia"},{"echo","Eco alternativo"},{"hp","HP alvo (%)"},{"range","Alcance (SQM)"},{"cooldownMs","Cooldown (s)"},{"target","Tipo de alvo"}}) do
    local row=g_ui.createWidget(d[1]=="enabled" and "LbNdboBoolRow" or "LbNdboTextRow",window.fields)
    if d[1]=="enabled" then row.value:setText(d[2]) else row.caption:setText(d[2]) end
    fields[d[1]]=row.value
  end
  local index,selected,baseline
  local targetNames={both="Ambos",player="Jogador",monster="Monstro"}
  local targetKeys={ambos="both",jogador="player",monstro="monster"}
  local function seconds(ms) return (string.format("%.3f",ms/1000):gsub("0+$",""):gsub("[.,]$","")) end
  local function snapshot()
    return {enabled=fields.enabled:isChecked(),spell=fields.spell:getText(),echo=fields.echo:getText(),hp=fields.hp:getText(),range=fields.range:getText(),cooldownMs=fields.cooldownMs:getText(),target=fields.target:getText()}
  end
  local function dirty()
    if not baseline then return false end
    for k,v in pairs(snapshot()) do if v~=baseline[k] then return true end end
    return false
  end
  local function ready(checkDirty)
    if profile()~=index then window:hide();warn("Perfil alterado. Reabra Especiais.");return false end
    if checkDirty and dirty() then window.status:setText("Salve ou descarte as alteracoes.");return false end
    return true
  end
  local render
  render=function(which)
    local rules=controller.config().slots[index]
    selected=which and rules[which] and which or nil
    window.rules:destroyChildren()
    for i,r in ipairs(rules) do
      local rowIndex=i
      local row=setupUI(lbSilverLayout([[
Button
  height: 22
  font: verdana-11px-rounded
]]),window.rules)
      row:setText((r.enabled and "[ON] " or "[OFF] ")..r.spell)
      if selected==i then row:setColor("yellow") end
      row.onClick=function() if ready(true) then render(rowIndex) end end
    end
    local r=selected and rules[selected] or {enabled=false,spell="",hp=30,range=5,cooldownMs=3000,target="both"}
    fields.enabled:setChecked(r.enabled);fields.spell:setText(r.spell);fields.echo:setText(r.echo or "")
    fields.hp:setText(tostring(r.hp));fields.range:setText(tostring(r.range))
    fields.cooldownMs:setText(seconds(r.cooldownMs));fields.target:setText(targetNames[r.target])
    baseline=snapshot()
    window.heading:setText("Perfil "..index.." | "..#rules.."/32 especiais")
    window.status:setText("Alvo: Ambos, Jogador ou Monstro.")
    window.remove:setEnabled(selected~=nil);window.up:setEnabled(selected~=nil and selected>1)
    window.down:setEnabled(selected~=nil and selected<#rules)
  end
  local function persist(rules,which)
    local ok,why=controller.replace(index,rules)
    if not ok then window.status:setText(tostring(why));return end
    commit(controller.config());render(which);window.status:setText("Configuracao salva.")
  end
  window.catchStart:setEnabled(catch~=nil and catch.available)
  window.catchRead:setEnabled(catch~=nil and catch.available)
  window.catchStart.onClick=function()
    if not catch or not ready(false) then return end
    local v=snapshot()
    local ok,why=catch.start(v.spell,v.echo)
    window.status:setText(ok and "CATCH: use a magia duas vezes (ate 120 s)." or "CATCH: "..tostring(why))
  end
  window.catchRead.onClick=function()
    if not catch or not ready(false) then return end
    local v=snapshot()
    local ms,why=catch.read(v.spell,v.echo)
    if ms then
      fields.cooldownMs:setText(seconds(ms))
      catch.cancel()
      window.status:setText("Intervalo observado. Revise e salve se desejar.")
    else
      local messages={idle="Inicie o CATCH.",waiting_first="Aguardando primeiro eco.",waiting_second="Aguardando segundo eco.",expired="CATCH expirado.",session_changed="Sessao ou perfil alterado.",draft_changed="Magia ou eco alterado. Reinicie CATCH."}
      window.status:setText(messages[why] or tostring(why))
    end
  end
  window.add.onClick=function() if ready(true) then render(nil) end end
  window.discard.onClick=function() if ready(false) then render(selected) end end
  window.close.onClick=function() if ready(true) then if catch then catch.cancel() end;window:hide() end end
  window.save.onClick=function()
    if not ready(false) then return end
    local v=snapshot()
    local n=tonumber((v.cooldownMs:gsub(",",".")))
    local ms=n and n>=0.15 and n<=3600 and n*1000
    local rounded=ms and math.floor(ms+0.5)
    if not rounded or math.abs(ms-rounded)>0.000001 then window.status:setText("Cooldown invalido (0,15 a 3600 s).");return end
    local r={enabled=v.enabled,spell=v.spell,echo=v.echo,hp=tonumber(v.hp),range=tonumber(v.range),cooldownMs=rounded,target=targetKeys[v.target:match("^%s*(.-)%s*$"):lower()]}
    local rules=controller.config().slots[index]
    local i=selected or #rules+1;rules[i]=r;persist(rules,i)
  end
  window.remove.onClick=function()
    if not selected or not ready(true) then return end
    local rules=controller.config().slots[index];table.remove(rules,selected);persist(rules,math.min(selected,#rules))
  end
  local function move(delta)
    if not selected or not ready(true) then return end
    local rules=controller.config().slots[index];local j=selected+delta
    if not rules[j] then return end
    rules[selected],rules[j]=rules[j],rules[selected];persist(rules,j)
  end
  window.up.onClick=function() move(-1) end
  window.down.onClick=function() move(1) end
  return function()
    if catch then catch.cancel() end
    index=profile();if not index then return warn("Perfil de Combo indisponivel.") end
    local rules=controller.config().slots[index]
    render(#rules>0 and 1 or nil);window:show();window:raise();window:focus()
  end,function() if catch then catch.cancel() end;window:hide() end
end
Lancelloth=Lancelloth or {};Lancelloth.combatSpecialUI=M
return M
