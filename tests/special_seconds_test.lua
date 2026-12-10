local M=dofile('vBot/combat_special.lua')
local UI=dofile('vBot/ndbo_ui.lua')
local cfg={special={enabled=true,spell='Special',hp=30,range=5,cooldownMs=3000},speed={enabled=true,spell='haste',cooldownMs=1200}}
local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local function validate(v)
  local s,err=M.validate(v.special)
  if not s then return nil,err end
  return v
end
local function apply(v)
  return UI.applySection(cfg,3,{enabled=true,spell='Special',hp='30',range='5',cooldownMs=v},validate)
end
for _,case in ipairs({{'3',3000},{'2.5',2500},{'2,5',2500},{'0.15',150},{'1.001',1001},{'3600',3600000},{' .5 ',500}}) do
  eq(assert(apply(case[1])).special.cooldownMs,case[2])
end
for _,v in ipairs({'0','-1','0.149','3601','1.0001','nan','1e3','1,2.3','',{},false}) do eq(apply(v),nil) end
eq(cfg.special.cooldownMs,3000)
eq(assert(UI.applySection(cfg,4,{enabled=true,spell='haste',cooldownMs='1200'},validate)).speed.cooldownMs,1200)
-- Simulated UI boundary: exercise the actual editor render, save and dirty check.
local function widget()
  return {setText=function(self,v) self.text=v end,getText=function(self) return self.text end,
    setChecked=function(self,v) self.checked=v end,isChecked=function(self) return self.checked end,
    setEnabled=function(self,v) self.enabled=v end,hide=function() end,show=function() end,raise=function() end,focus=function() end}
end
local window
local rows={}
g_ui={getRootWidget=function() return {} end,createWidget=function(kind)
  if kind=='LbNdboConfigWindow' then
    window=widget();for _,k in ipairs({'fields','heading','status','previous','next','discard','save','close'}) do window[k]=widget() end
    window.fields.destroyChildren=function() rows={} end
    return window
  end
  local row={caption=widget(),value=widget()};rows[#rows+1]=row;return row
end}
local open=assert(UI.create(function() return cfg end,validate,function(v) cfg=v end,{only=3}))
open();eq(rows[5].caption.text,'Cooldown (s)');eq(rows[5].value.text,'3')
rows[5].value:setText('2,5');window.save.onClick();eq(cfg.special.cooldownMs,2500);eq(rows[5].value.text,'2.5')
window.discard.onClick();eq(rows[5].value.text,'2.5')
rows[5].value:setText('0.1');window.save.onClick();eq(cfg.special.cooldownMs,2500)
local mixed=assert(UI.create(function() return cfg end,validate,function(v) cfg=v end,{exclude=function(i) return i~=3 and i~=4 end}))
mixed();eq(rows[5].value.text,'2.5');window.next.onClick();eq(rows[3].caption.text,'Intervalo (ms)');eq(rows[3].value.text,'1200')
window.previous.onClick();eq(rows[5].value.text,'2.5');rows[5].value:setText('3');window.next.onClick();eq(rows[5].value.text,'3');eq(window.status.text,'Salve ou descarte as alteracoes antes de trocar.')
print('PASS: '..n..' special seconds assertions')
