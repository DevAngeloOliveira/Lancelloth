local M=dofile('vBot/silver_theme.lua')
local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local function has(s,x) eq(s:find(x,1,true)~=nil,true) end
local path='/bot/Lancelloth/vBot/silver_keep/'
local src=[[
MyWindow < MainWindow
  size: 300 200
  @onEscape: self:hide()
  Button
    id: launch
    anchors.top: parent.top
    text: Open
    @onClick: |
      self:setOn(true)
  BotSwitch
    id: enabled
    $on:
      color: green
  FlatPanel
    id: body
  Panel
    id: original
    image-source: /imagens/painel
  Label
    color: pink
    $focus:
      background-color: #3d5a78
  Button
    id: custom
    image-source: /images/ui/icon_add
  Button
    id: stateful
    $pressed:
      text: A
  TextEdit
    color: #272727
]]
local out=M.transform(src,path)
has(out,'image-source: '..path..'panel.png');has(out,'image-border-top: 27');has(out,'image-source: '..path..'button.png');has(out,'image-source: '..path..'button_hover.png');has(out,'image-source: '..path..'button_pressed.png');has(out,'image-clip: 0 0 250 38');has(out,'id: launch');has(out,'anchors.top: parent.top');has(out,'@onEscape: self:hide()');has(out,'@onClick: |\n      self:setOn(true)');has(out,'BotSwitch\n    id: enabled\n    $on:\n      color: green');has(out,'Panel\n    id: original\n    image-source: '..path..'panel.png');has(out,'color: #c6cbd8');has(out,'background-color: #483568');has(out,'Button\n    id: custom\n    image-source: /images/ui/icon_add');has(out,'Button\n    id: stateful\n    $pressed:\n      text: A');has(out,'TextEdit\n    color: #272727')
eq(M.transform(out,path),out);eq(M.transform(src,'invalid'),src);eq(M.assetPath('Lancelloth'),path)
for _,v in ipairs({'','.','..','a/b','a\\b','a\nb'}) do eq(M.assetPath(v),nil) end
eq(M.layout(src),src)
modules={game_bot={contentsPanel={config={getCurrentOption=function() return {text='Lancelloth'} end}}}}
g_resources={fileExists=function() return false end};eq(M.layout(src),src)
g_resources.fileExists=function() return true end;eq(M.layout(src),out)
g_resources.fileExists=function() error('unavailable') end;eq(M.layout(src),src)
print('PASS: '..n..' silver theme assertions')
