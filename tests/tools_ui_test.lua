-- Legacy Combo Lab fallbacks require explicit opt-in.
local checks=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));checks=checks+1 end
local buttons,inputs,messages,labels,separators={},{},{},{},0
local calls={plan=0,configure=0}
function setDefaultTab(tab) eq(tab,'Tools') end
UI={Separator=function() separators=separators+1 end,Label=function(label) labels[#labels+1]=label end,
  TextEdit=function(_,cb) inputs[#inputs+1]=cb end,Button=function(title,cb) buttons[title]=cb end}
modules={corelib={displayInfoBox=function(_,message) messages[#messages+1]=message end}}
local meta={range=4,kind='attack',cooldownMs=500}
local options,savedMeta
storage={}
Lancelloth={ComboLabReady=true,
  Combo={plan=function(o) options=o;calls.plan=calls.plan+1;return {{time=0,spell='one',mana=o.mana},{time=1000}} end},
  Spells={get=function(spell) eq(spell,'spell');local r={};for k,v in pairs(meta) do r[k]=v end;return r end,
    configure=function(spell,m) eq(spell,'spell');savedMeta=m;calls.configure=calls.configure+1;return true end}}
dofile('vBot/tools.lua')
eq(next(buttons),nil);eq(#inputs,0);eq(#labels,0);eq(separators,0)
Lancelloth.ComboLabReady=false
dofile('vBot/tools.lua')
eq(next(buttons),nil);eq(#inputs,0);eq(#labels,0);eq(separators,0)
storage.lancellothLegacyComboLab=true
dofile('vBot/tools.lua')
local function click(title) assert(buttons[title],title)() end
local function input(i,s) inputs[i](nil,s) end
local function has(s) eq(messages[#messages]:find(s,1,true)~=nil,true) end
eq(#inputs,2);eq(calls.plan,0);eq(calls.configure,0)
eq(#labels,4);eq(separators,2)
for _,name in ipairs({'Listar perfis','Salvar novo perfil','Aplicar perfil (2 cliques)','Restaurar anterior (2 cliques)','Compor novo perfil','Iniciar metricas','Parar metricas','Consultar metricas','Diagnostico das APIs'}) do
  eq(buttons[name],nil)
end
click('Simular Combo / UP');eq(calls.plan,1);eq(options.mana,nil);eq(options.steps,8);has('nao envia magias')
input(1,'17|1000|3|');click('Simular Combo / UP');eq(calls.plan,1)
input(1,'2|1000|3|0');click('Simular Combo / UP');eq(calls.plan,2);eq(options.mana,0);has('MP: 0')
input(2,'spell');click('Consultar magia');has('manaCost: desconhecido')
input(2,'spell|25||attack|750');click('Salvar dados da magia');eq(calls.configure,1);eq(savedMeta.manaCost,25);eq(savedMeta.cooldownMs,500);eq(savedMeta.range,4);eq(savedMeta.groupCooldownMs,750)
input(2,'spell|-2|||');click('Salvar dados da magia');eq(calls.configure,1);has('Numero invalido')
Lancelloth=nil;click('Simular Combo / UP');has('API indisponivel')
print('PASS: '..checks..' UI boundary assertions')
