-- Isolated UI boundary test: real controls, fake OTClient widget callbacks.
local checks = 0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));checks=checks+1 end
local buttons, inputs, messages = {}, {}, {}
local calls = {save=0,compose=0,apply=0,restore=0,plan=0,configure=0,start=0,stop=0}
local name, world, online = 'A', 'World', true
now=0
player={getName=function() return name end}
g_game={isOnline=function() return online end,getWorldName=function() return world end}
function setDefaultTab(tab) eq(tab,'Tools') end
UI={Separator=function() end,Label=function() end,
  TextEdit=function(_,cb) inputs[#inputs+1]=cb end,Button=function(title,cb) buttons[title]=cb end}
modules={corelib={displayInfoBox=function(_,message) messages[#messages+1]=message end}}
local meta={range=4,kind='attack',cooldownMs=500}
local options, savedMeta
Lancelloth={Recovery={listProfiles=function(w) eq(w,nil);return {'Farm','Boss'},nil,'Farm' end,
  saveProfile=function(n,overwrite) eq(n,'Boss');eq(overwrite,false);calls.save=calls.save+1;return true end,
  composeProfile=function(n,c,f,overwrite) eq(n,"Hybrid");eq(c,"Farm");eq(f,"Boss");eq(overwrite,false);calls.compose=calls.compose+1;return true end,
  setActiveProfile=function(n,confirmed) eq(n,'Boss');eq(confirmed,true);calls.apply=calls.apply+1;return true end,
  restorePreviousProfile=function(confirmed) eq(confirmed,true);calls.restore=calls.restore+1;return true end},
  Combo={plan=function(o) options=o;calls.plan=calls.plan+1;return {{time=0,spell='one',mana=o.mana},{time=1000}} end},
  Spells={get=function(spell) eq(spell,'spell');local r={};for k,v in pairs(meta) do r[k]=v end;return r end,
    configure=function(spell,m) eq(spell,'spell');savedMeta=m;calls.configure=calls.configure+1;return true end},
  HuntMetrics={start=function() calls.start=calls.start+1;return true end,stop=function() calls.stop=calls.stop+1;return true end,
    snapshot=function() return {running=false,activeMs=1000,knownBalance=0,kills=0} end}}
dofile('vBot/tools.lua')
local function click(title) buttons[title]() end
local function input(i,s) inputs[i](nil,s) end
local function has(s) eq(messages[#messages]:find(s,1,true)~=nil,true) end
eq(#inputs,5);eq(calls.start,0);eq(calls.plan,0)
click('Listar perfis');has('Ativo: Farm');has('Boss')
input(1,' Boss ');click('Salvar novo perfil');eq(calls.save,1)
click('Aplicar perfil (2 cliques)');eq(calls.apply,0);now=100;click('Aplicar perfil (2 cliques)');eq(calls.apply,1)
click('Aplicar perfil (2 cliques)');name='B';now=200;click('Aplicar perfil (2 cliques)');eq(calls.apply,1)
input(1,'Boss');click('Aplicar perfil (2 cliques)');now=10201;click('Aplicar perfil (2 cliques)');eq(calls.apply,1)
online=false;click('Aplicar perfil (2 cliques)');eq(calls.apply,1);has('Sessao indisponivel');online=true
click('Restaurar anterior (2 cliques)');eq(calls.restore,0);click('Restaurar anterior (2 cliques)');eq(calls.restore,1)
input(3,'Hybrid|Farm|Boss');click('Compor novo perfil');eq(calls.compose,1)
input(3,'Hybrid||Boss');click('Compor novo perfil');eq(calls.compose,1)
click('Simular Combo / UP');eq(calls.plan,1);eq(options.mana,nil);eq(options.steps,8);has('nao envia magias')
input(4,'17|1000|3|');click('Simular Combo / UP');eq(calls.plan,1)
input(4,'2|1000|3|0');click('Simular Combo / UP');eq(calls.plan,2);eq(options.mana,0);has('MP: 0')
input(5,'spell');click('Consultar magia');has('manaCost: desconhecido')
input(5,'spell|25||attack|750');click('Salvar dados da magia');eq(calls.configure,1);eq(savedMeta.manaCost,25);eq(savedMeta.cooldownMs,500);eq(savedMeta.range,4);eq(savedMeta.groupCooldownMs,750)
input(5,'spell|-2|||');click('Salvar dados da magia');eq(calls.configure,1);has('Numero invalido')
click('Consultar metricas');has('XP observado: desconhecido');has('subtotal nao e lucro total')
click('Iniciar metricas');eq(calls.start,1);click('Parar metricas');eq(calls.stop,1)
Lancelloth=nil;click('Listar perfis');has('API indisponivel');click('Simular Combo / UP');has('API indisponivel')
print('PASS: '..checks..' UI boundary assertions')
