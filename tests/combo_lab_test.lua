local Lab=dofile('vBot/combo_lab.lua')
local O=dofile('vBot/combo_optimizer.lua')
local R=dofile('vBot/spell_registry.lua')
local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local function widget(s)
  return {text=s,setText=function(self,v) self.text=v end,getText=function(self) return self.text end,
    show=function(self) self.visible=true end,hide=function(self) self.visible=false end,
    raise=function() end,focus=function() end}
end
local parent={buttons={},edits={},labels={}}
local windows,messages={},{}
UI={Button=function(s,cb,p) p.buttons[s]=cb;return widget(s) end,
  Label=function(s,p) local w=widget(s);p.labels[#p.labels+1]=w;return w end,
  TextEdit=function(s,cb,p) local w=widget(s);p.edits[#p.edits+1]=w;return w end,
  createWidget=function(style,root) eq(style,'LancellothComboLabWindow');local w=widget('');w.body={buttons={},edits={},labels={}};w.closeButton={};windows[#windows+1]=w;return w end}
g_ui={loadUIFromString=function(s) eq(s:find('LancellothComboLabWindow < MainWindow',1,true)~=nil,true) end}
modules={corelib={displayInfoBox=function(_,s) messages[#messages+1]=s end}}
local character,online='A',true
player={getName=function() return character end}
g_game={getWorldName=function() return 'World' end,isOnline=function() return online end}
local entries={{spellz='Fire',enabled=true,originz='COMBO'},{spellz='Area',enabled=true,originz='AREA'},
  {spellz='fire',enabled=false,originz='COMBO'}}
local saved={fire={manaCost=5,cooldownMs=1000,range=7},area={}}
local writes=0
local function get(s) local r={};for k,v in pairs(saved[s:lower()] or {}) do r[k]=v end;return r end
local function configure(s,m) local ok,err=R.validate(m);if not ok then return false,err end;saved[s:lower()]=m;writes=writes+1;return true end
local function has(s) eq(messages[#messages]:find(s,1,true)~=nil,true) end
local lastOptions,lastMode
local cb={entries=function() return entries end,getMeta=get,configure=configure,
  scenario=function() return {intervalMs=500,monsters=3,mana=25} end,
  compare=function(opts,mode) lastOptions,lastMode=opts,mode;return O.compare(entries,opts,get,R.plan,mode) end}
eq(Lab.install(parent,{},cb),true);eq(#windows,0);eq(writes,0)
parent.buttons['Combo Tester']();eq(#windows,1);local w=windows[1];eq(w.visible,true);eq(w.text,'Combo Tester')
local b=w.body;eq(b.edits[1].text,'8');eq(b.edits[2].text,'500');eq(b.edits[3].text,'3');eq(b.edits[4].text,'25')
b.buttons['Executar simulacao']();eq(lastMode,false);eq(lastOptions.allowArea,true);has('MP: ?');has('nenhum cast enviado')
b.buttons['Alternar Combo / UP']();b.buttons['Executar simulacao']();eq(lastOptions.allowArea,true);eq(lastOptions.mode,'combo')
b.edits[1]:setText('0');b.buttons['Executar simulacao']();has('Parametros invalidos');b.edits[1]:setText('8')
w.closeButton.onClick();eq(w.visible,false)
parent.buttons['Combo Optimizer']();eq(#windows,1);eq(w.text,'Combo Optimizer');b.buttons['Alternar Combo / UP']();b.buttons['Executar simulacao']();eq(lastMode,true);has('Sem recomendacao')
parent.buttons['Catalogo de Tecnicas']();eq(#windows,2);local c=windows[2].body;eq(c.labels[1].text,'1/2 - Fire');eq(c.edits[1].text,'5');eq(c.edits[2].text,'1000')
c.edits[1]:setText('12');c.edits[5]:setText('200');c.buttons['Salvar metadados']();eq(writes,1);eq(saved.fire.manaCost,12);eq(saved.fire.expectedDamage,200);eq(saved.fire.range,7)
c.buttons['Proxima']();eq(c.labels[1].text,'2/2 - Area');eq(c.edits[1].text,'');c.edits[1]:setText('-1');c.buttons['Salvar metadados']();has('Valor invalido');eq(writes,1)
character='B';c.edits[1]:setText('3');c.buttons['Salvar metadados']();has('Sessao mudou');eq(writes,1)
parent.buttons['Catalogo de Tecnicas']();eq(c.labels[1].text,'1/2 - Fire');entries={{spellz='Area',enabled=true,originz='AREA'}};c.buttons['Salvar metadados']();has('Tecnica removida');eq(writes,1)
print('PASS: '..n..' Combo Lab callback assertions')
