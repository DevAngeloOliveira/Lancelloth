-- Silver Keep: optional visual entry point over the existing Lancelloth UI.
-- No engine registration, changes to profile/storage, or automatic gameplay actions.
local M={}
local files={"crest.png","panel.png","button.png","button_hover.png","button_pressed.png","header.png","sidebar.png","icons.png","hero.png"}
local template=[[
MainWindow
  id: lbSilverKeepPreview
  text: Lancelloth | Silver Keep
  font: verdana-11px-rounded
  color: #c6cbd8
  size: 720 400
  @onEscape: self:hide()

  Panel
    id: header
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    height: 50
    image-source: @ASSET@header.png
    UIWidget
      id: crest
      phantom: true
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      margin-left: 8
      size: 40 40
      image-source: @ASSET@crest.png
    Label
      id: brand
      text: LANCELLOTH II
      font: verdana-11px-rounded
      color: #e8eaf1
      anchors.left: crest.right
      anchors.top: parent.top
      margin-left: 9
      margin-top: 9
    Label
      id: edition
      text: THE SILVER KEEP
      color: #c4ae81
      font: verdana-11px-rounded
      anchors.left: brand.left
      anchors.top: brand.bottom
      margin-top: 3
    Label
      id: online
      text: Sessao --
      color: #87c6aa
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      margin-right: 12

  Panel
    id: sidebar
    anchors.top: header.bottom
    anchors.left: parent.left
    anchors.bottom: footer.top
    margin-top: 7
    margin-bottom: 7
    width: 166
    image-source: @ASSET@sidebar.png
    Label
      id: navTitle
      text: MODULOS
      color: #c4ae81
      anchors.top: parent.top
      anchors.left: parent.left
      margin-top: 8
      margin-left: 10
    Button
      id: combat
      anchors.top: parent.top
      anchors.left: parent.left
      anchors.right: parent.right
      margin-top: 28
      margin-left: 8
      margin-right: 8
      height: 30
      font: verdana-11px-rounded
      color: #e8eaf1
      text: Combate
      text-offset: 11 0
      image-source: @ASSET@button.png
      image-clip: 0 0 250 38
      image-border: 5
      $hover !disabled:
        image-source: @ASSET@button_hover.png
        image-clip: 0 0 250 38
      $pressed:
        image-source: @ASSET@button_pressed.png
        image-clip: 0 0 250 38
      UIWidget
        id: glyph
        phantom: true
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        margin-left: 7
        size: 20 20
        image-source: @ASSET@icons.png
        image-clip: 48 0 48 48

    Button
      id: recovery
      anchors.top: parent.top
      anchors.left: parent.left
      anchors.right: parent.right
      margin-top: 65
      margin-left: 8
      margin-right: 8
      height: 30
      font: verdana-11px-rounded
      color: #e8eaf1
      text: Recuperacao
      text-offset: 11 0
      image-source: @ASSET@button.png
      image-clip: 0 0 250 38
      image-border: 5
      $hover !disabled:
        image-source: @ASSET@button_hover.png
        image-clip: 0 0 250 38
      $pressed:
        image-source: @ASSET@button_pressed.png
        image-clip: 0 0 250 38
      UIWidget
        id: glyph
        phantom: true
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        margin-left: 7
        size: 20 20
        image-source: @ASSET@icons.png
        image-clip: 96 0 48 48

    Button
      id: buffs
      anchors.top: parent.top
      anchors.left: parent.left
      anchors.right: parent.right
      margin-top: 102
      margin-left: 8
      margin-right: 8
      height: 30
      font: verdana-11px-rounded
      color: #e8eaf1
      text: Time Spell
      text-offset: 11 0
      image-source: @ASSET@button.png
      image-clip: 0 0 250 38
      image-border: 5
      $hover !disabled:
        image-source: @ASSET@button_hover.png
        image-clip: 0 0 250 38
      $pressed:
        image-source: @ASSET@button_pressed.png
        image-clip: 0 0 250 38
      UIWidget
        id: glyph
        phantom: true
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        margin-left: 7
        size: 20 20
        image-source: @ASSET@icons.png
        image-clip: 336 0 48 48

    Button
      id: scripts
      anchors.top: parent.top
      anchors.left: parent.left
      anchors.right: parent.right
      margin-top: 139
      margin-left: 8
      margin-right: 8
      height: 30
      font: verdana-11px-rounded
      color: #e8eaf1
      text: Scripts
      text-offset: 11 0
      image-source: @ASSET@button.png
      image-clip: 0 0 250 38
      image-border: 5
      $hover !disabled:
        image-source: @ASSET@button_hover.png
        image-clip: 0 0 250 38
      $pressed:
        image-source: @ASSET@button_pressed.png
        image-clip: 0 0 250 38
      UIWidget
        id: glyph
        phantom: true
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        margin-left: 7
        size: 20 20
        image-source: @ASSET@icons.png
        image-clip: 336 0 48 48

    Button
      id: cave
      anchors.top: parent.top
      anchors.left: parent.left
      anchors.right: parent.right
      margin-top: 176
      margin-left: 8
      margin-right: 8
      height: 30
      font: verdana-11px-rounded
      color: #e8eaf1
      text: CaveBot
      text-offset: 11 0
      image-source: @ASSET@button.png
      image-clip: 0 0 250 38
      image-border: 5
      $hover !disabled:
        image-source: @ASSET@button_hover.png
        image-clip: 0 0 250 38
      $pressed:
        image-source: @ASSET@button_pressed.png
        image-clip: 0 0 250 38
      UIWidget
        id: glyph
        phantom: true
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        margin-left: 7
        size: 20 20
        image-source: @ASSET@icons.png
        image-clip: 192 0 48 48

    Button
      id: target
      anchors.top: parent.top
      anchors.left: parent.left
      anchors.right: parent.right
      margin-top: 213
      margin-left: 8
      margin-right: 8
      height: 30
      font: verdana-11px-rounded
      color: #e8eaf1
      text: TargetBot
      text-offset: 11 0
      image-source: @ASSET@button.png
      image-clip: 0 0 250 38
      image-border: 5
      $hover !disabled:
        image-source: @ASSET@button_hover.png
        image-clip: 0 0 250 38
      $pressed:
        image-source: @ASSET@button_pressed.png
        image-clip: 0 0 250 38
      UIWidget
        id: glyph
        phantom: true
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        margin-left: 7
        size: 20 20
        image-source: @ASSET@icons.png
        image-clip: 240 0 48 48

  Panel
    id: workspace
    anchors.top: sidebar.top
    anchors.left: sidebar.right
    anchors.right: parent.right
    anchors.bottom: sidebar.bottom
    margin-left: 8
    image-source: @ASSET@panel.png
    image-border: 5
    Panel
      id: banner
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: parent.top
      margin-left: 8
      margin-right: 8
      margin-top: 8
      height: 65
      image-source: @ASSET@hero.png
      Label
        id: title
        text: CENTRAL DE COMANDO
        font: verdana-11px-rounded
        color: #e8eaf1
        anchors.top: parent.top
        anchors.left: parent.left
        margin-top: 13
        margin-left: 10
      Label
        id: subtitle
        text: Painel visual | motores originais
        color: #c6cbd8
        anchors.top: title.bottom
        anchors.left: title.left
        margin-top: 5
    Label
      id: hp
      text: Vida: --
      color: #e1687d
      anchors.top: banner.bottom
      anchors.left: banner.left
      margin-top: 13
      margin-left: 3
    Label
      id: chakra
      text: Chakra: --
      color: #74b4f5
      anchors.top: hp.top
      anchors.left: parent.horizontalCenter
    Panel
      id: hpTrack
      anchors.top: hp.bottom
      anchors.left: hp.left
      width: 184
      height: 9
      margin-top: 5
      background-color: #0b0c12
      UIWidget
        id: fill
        phantom: true
        anchors.left: parent.left
        anchors.top: parent.top
        height: 9
        width: 0
        background-color: #e1687d
    Panel
      id: chakraTrack
      anchors.top: hpTrack.top
      anchors.left: chakra.left
      width: 184
      height: 9
      background-color: #0b0c12
      UIWidget
        id: fill
        phantom: true
        anchors.left: parent.left
        anchors.top: parent.top
        height: 9
        width: 0
        background-color: #74b4f5
    Label
      id: caveState
      text: CaveBot: --
      anchors.top: hpTrack.bottom
      anchors.left: hp.left
      margin-top: 17
      color: #c6cbd8
    Label
      id: targetState
      text: TargetBot: --
      anchors.top: caveState.top
      anchors.left: chakra.left
      color: #c6cbd8
    Label
      id: themeTitle
      text: FUNDOS DE HP / COMBO / TIME SPELL
      anchors.top: caveState.bottom
      anchors.left: hp.left
      margin-top: 22
      color: #c4ae81
    Button
      id: apply
      text: Reaplicar fundos
      anchors.top: themeTitle.bottom
      anchors.left: themeTitle.left
      margin-top: 8
      size: 130 25
    Button
      id: restore
      text: Fundos legados
      anchors.top: apply.top
      anchors.left: apply.right
      margin-left: 7
      size: 130 25
    Label
      id: status
      text: Reaplique antes de restaurar os fundos legados.
      color: #abb0c2
      anchors.top: apply.bottom
      anchors.left: themeTitle.left
      anchors.right: parent.right
      margin-top: 8
      margin-right: 10
      text-wrap: true
      text-auto-resize: true

  Label
    id: footer
    text: Silver Keep | controles originais preservados
    anchors.left: parent.left
    anchors.bottom: parent.bottom
    height: 20
    color: #abb0c2
    font: verdana-11px-rounded

  Button
    id: closeButton
    text: Fechar
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    size: 65 20
]]
function M.assetPath(config)
  if type(config)~="string" or config=="" or config:find("[%c/\\]") or config=="." or config==".." then return nil end
  return "/bot/"..config.."/vBot/silver_keep/"
end
function M.layout(config)
  local path=M.assetPath(config)
  if not path then return nil end
  return (template:gsub("@ASSET@",function() return path end))
end
function M.percent(v)
  if type(v)~="number" or v~=v or math.abs(v)==math.huge then return nil end
  return math.floor(math.max(0,math.min(100,v))+0.5)
end
local function call(fn,...)
  if type(fn)~="function" then return nil end
  local ok,value=pcall(fn,...)
  if ok then return value end
end
local function state(bot)
  local s=bot and call(bot.isOn)
  if s==true then return "Ativo","#87c6aa" end
  if s==false then return "Inativo","#abb0c2" end
  return "Indisponivel","#dab475"
end
function M.install(config)
  Lancelloth=Lancelloth or {}
  if Lancelloth.SilverKeep then return Lancelloth.SilverKeep end
  local path=M.assetPath(config)
  if not path or not g_resources or type(g_resources.fileExists)~="function" then return nil,"asset path unavailable" end
  for _,name in ipairs(files) do
    if not call(g_resources.fileExists,path..name) then return nil,"missing asset "..name end
  end
  local window,failed
  local modified={}
  local service={}
  local function notify(message)
    if window then window.workspace.status:setText(message) end
  end
  local function openWindow(w)
    if not w then return false end
    w:show();w:raise();w:focus();return true
  end
  local function selectTab(name)
    local contents=modules.game_bot and modules.game_bot.contentsPanel
    local tabs=contents and contents.botTabs
    if not tabs or type(tabs.getTab)~="function" or type(tabs.selectTab)~="function" then return false end
    local tab=tabs:getTab(name);if not tab then return false end
    tabs:selectTab(tab);return true
  end
  local function showAction(fn)
    local ok,opened=pcall(fn)
    if ok and opened then window:hide()
    else notify("Painel indisponivel; use o controle original.") end
  end
  local function readBar(value,label,track,prefix)
    value=M.percent(value)
    label:setText(prefix..(value and tostring(value).."%" or "--"))
    track.fill:setWidth(value and math.floor(track:getWidth()*value/100) or 0)
  end
  local function refresh()
    if not window or not window:isVisible() then return end
    local online=call(g_game.isOnline)==true
    window.header.online:setText(online and "Sessao online" or "Sessao offline")
    window.header.online:setColor(online and "#87c6aa" or "#abb0c2")
    local w=window.workspace
    readBar(online and call(hppercent) or nil,w.hp,w.hpTrack,"Vida: ")
    readBar(online and call(manapercent) or nil,w.chakra,w.chakraTrack,"Chakra: ")
    local a,b=state(CaveBot);w.caveState:setText("CaveBot: "..a);w.caveState:setColor(b)
    a,b=state(TargetBot);w.targetState:setText("TargetBot: "..a);w.targetState:setColor(b)
  end
  -- Only the original tab-panel styles with explicitly known image paths.
  local function applyTheme()
    local count,skipped=0,0
    local groups={{bar=TabBar,style="hpPanel",original="/imagens/painel"},{bar=TabBar2,style="cPanel",original="/imagens/x_x2"},{bar=TabBar3,style="tsPanel",original="/imagens/timespell"}}
    for _,g in ipairs(groups) do
      local b=g.bar
      if b and type(b.getTabs)=="function" and type(b.getTabPanel)=="function" then
        local ok,tabs=pcall(function() return b:getTabs() end)
        if ok and type(tabs)=="table" then
          for _,tab in ipairs(tabs) do
            local got,p=pcall(function() return b:getTabPanel(tab) end)
            if got and p and not modified[p] then
              local success,changed=pcall(function()
                if p:getStyleName()~=g.style or not g_resources.fileExists(g.original..".png") then return false end
                if type(p.setImageSource)~="function" then return false end
                p:setImageSource(path.."panel.png");return true
              end)
              if success and changed then modified[p]=g.original;count=count+1 else skipped=skipped+1 end
            end
          end
        end
      end
    end
    notify("Fundos aplicados: "..count.." | ignorados: "..skipped..".")
  end
  local function restoreTheme()
    local count,errors=0,0
    for p,original in pairs(modified) do
      local ok=pcall(function() p:setImageSource(original) end)
      if ok then modified[p]=nil;count=count+1 else errors=errors+1 end
    end
    notify("Fundos restaurados: "..count.." | falhas: "..errors..".")
  end
  function service.open()
    if failed then return false,"reload required" end
    if not window then
      local candidate
      local ok,err=pcall(function()
        candidate=assert(setupUI(M.layout(config),g_ui.getRootWidget()))
        candidate:hide()
        local w=candidate
        local side=assert(w.sidebar)
        local work=assert(w.workspace)
        assert(w.header and w.closeButton and work.hpTrack.fill and work.chakraTrack.fill)
        side.combat.onClick=function() showAction(function() return openWindow(CombosWindow) end) end
        side.recovery.onClick=function() showAction(function() return openWindow(PainelsWindow) end) end
        side.buffs.onClick=function() showAction(function() return openWindow(TimeSpellWindow) end) end
        side.scripts.onClick=function() showAction(function() return openWindow(extrasWindow) end) end
        side.cave.onClick=function() showAction(function() return selectTab("Cave") end) end
        side.target.onClick=function() showAction(function() return selectTab("Target") end) end
        work.apply.onClick=applyTheme
        work.restore.onClick=restoreTheme
        w.closeButton.onClick=function() w:hide() end
      end)
      if not ok then
        if candidate then pcall(function() candidate:destroy() end) end
        failed=true;warn("Silver Keep: "..tostring(err));return false,err
      end
      window=candidate
    end
    window:show();window:raise();window:focus()
    local ok,err=pcall(refresh)
    if not ok then notify("Telemetria indisponivel.");warn("Silver Keep: "..tostring(err)) end
    return true
  end
  local launcher=UI.Button("Silver Keep | Previa visual",function() service.open() end)
  if not launcher then return nil,"launcher unavailable" end
  -- One read-only refresh, early return while closed; never dispatch gameplay.
  local refreshFailed=false
  macro(500,function()
    if not window or refreshFailed then return end
    local ok,err=pcall(refresh)
    if not ok then refreshFailed=true;warn("Silver Keep refresh: "..tostring(err)) end
  end)
  Lancelloth.SilverKeep=service
  return service
end
Lancelloth=Lancelloth or {};Lancelloth.silverKeep=M
return M
