-- Silver Keep presentation tests, synthetic widget and host boundaries.
local m=assert(dofile("vBot/silver_keep.lua"))
local checks=0
local function eq(a,b) checks=checks+1; assert(a==b,tostring(a).." ~= "..tostring(b)) end
eq(m.assetPath("Lancelloth"),"/bot/Lancelloth/vBot/silver_keep/")
for _,x in ipairs({"",".","..","a/b","a\\b","a\nb"}) do eq(m.assetPath(x),nil) end
eq(m.assetPath(false),nil)
eq(m.layout("a%z"):find("/bot/a%z/vBot/silver_keep/header.png",1,true)~=nil,true)
for _,p in ipairs({{-2,0},{0,0},{25.49,25},{25.5,26},{100,100},{102,100}}) do eq(m.percent(p[1]),p[2]) end
eq(m.percent("5"),nil);eq(m.percent(0/0),nil);eq(m.percent(math.huge),nil)
local missing=true;local files=0;local launcher;local refresh;local warnings={};local uiCreated=0;local readCount=0
function warn(s) warnings[#warnings+1]=s end
g_resources={fileExists=function(path) files=files+1;return not missing end}
UI={Button=function(title,fn) launcher=fn;return {} end}
function macro(ms,fn) eq(ms,500);refresh=fn end
local function widget()
  local w={width=200,visible=false}
  function w:setText(s) self.text=s end
  function w:setColor(s) self.color=s end
  function w:setWidth(n) self.width=n end
  function w:getWidth() return self.width end
  function w:isVisible() return self.visible end
  function w:show() self.visible=true end
  function w:hide() self.visible=false end
  function w:raise() end
  function w:focus() end
  function w:destroy() self.destroyed=true end
  function w:setImageSource(path) self.source=path end
  function w:getStyleName() return self.style end
  return w
end
local w=widget();w.header={online=widget()};w.sidebar={combat={},recovery={},buffs={},scripts={},cave={},target={}};w.closeButton={}
w.workspace={hp=widget(),chakra=widget(),hpTrack=widget(),chakraTrack=widget(),caveState=widget(),targetState=widget(),status=widget(),apply={},restore={}}
w.workspace.hpTrack.fill=widget();w.workspace.chakraTrack.fill=widget()
g_ui={getRootWidget=function() return {} end}
function setupUI(layout,root) uiCreated=uiCreated+1;assert(layout:find("header.png",1,true));return w end
local online=true;g_game={isOnline=function() return online end}
function hppercent() readCount=readCount+1;return 73.5 end
function manapercent() return 35 end
CaveBot={isOn=function() return true end};TargetBot={isOn=function() return false end}
CombosWindow=widget();PainelsWindow=widget();TimeSpellWindow=widget();extrasWindow=widget()
local selected
modules={game_bot={contentsPanel={botTabs={getTab=function(self,name) return name end,selectTab=function(self,tab) selected=tab end}}}}
local a=widget();a.style="hpPanel";local b=widget();b.style="cPanel";local c=widget();c.style="tsPanel";local d=widget();d.style="other"
local function tabs(p) return {getTabs=function() return p end,getTabPanel=function(self,t) return t end} end
TabBar=tabs({a,d});TabBar2=tabs({b});TabBar3=tabs({c})
local absent,why=m.install("Lancelloth");eq(absent,nil);assert(why:find("missing asset",1,true));eq(uiCreated,0);eq(launcher,nil)
missing=false;local service=assert(m.install("Lancelloth"));eq(uiCreated,0);eq(m.install("Lancelloth"),service)
refresh();eq(readCount,0);launcher();eq(uiCreated,1);eq(w.visible,true);eq(w.workspace.hp.text,"Vida: 74%");eq(w.workspace.hpTrack.fill.width,148);eq(w.workspace.chakra.text,"Chakra: 35%");eq(w.workspace.chakraTrack.fill.width,70);eq(w.workspace.caveState.text,"CaveBot: Ativo");eq(w.workspace.targetState.text,"TargetBot: Inativo")
w.workspace.apply.onClick();eq(a.source,"/bot/Lancelloth/vBot/silver_keep/panel.png");eq(b.source,a.source);eq(c.source,a.source);eq(d.source,nil);eq(w.workspace.status.text,"Fundos aplicados: 3 | ignorados: 1.")
w.workspace.restore.onClick();eq(a.source,"/imagens/painel");eq(b.source,"/imagens/x_x2");eq(c.source,"/imagens/timespell");eq(w.workspace.status.text,"Fundos restaurados: 3 | falhas: 0.")
w.sidebar.combat.onClick();eq(CombosWindow.visible,true);eq(w.visible,false);local old=readCount;refresh();eq(readCount,old)
launcher();eq(uiCreated,1);w.sidebar.cave.onClick();eq(selected,"Cave");eq(w.visible,false)
launcher();w.sidebar.target.onClick();eq(selected,"Target");eq(w.visible,false)
launcher();online=false;refresh();eq(w.workspace.hp.text,"Vida: --");eq(w.workspace.hpTrack.fill.width,0);eq(w.header.online.text,"Sessao offline");eq(#warnings,0);w.closeButton.onClick();eq(w.visible,false)
print("PASS: "..checks.." Silver Keep presentation assertions (simulated host).")
