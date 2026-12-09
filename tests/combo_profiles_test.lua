local M=dofile('vBot/combo_profiles.lua')
local n=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b));n=n+1 end
local original={{spellz='one',originz='COMBO',enabled=true,index=1},{spellz='area',originz='AREA',enabled=false,index=2}}
local cfg={spellzTablez=original,enabled=true,checkboxz=false}
local api=assert(M.new(cfg));local i,name=api.current();eq(i,1);eq(name,'Perfil 1');eq(cfg.spellzTablez,original);eq(#cfg.comboProfiles.slots,10)
eq(api.select(2),true);eq(#cfg.spellzTablez,0);eq(cfg.enabled,true);cfg.spellzTablez[1]={spellz='other',index=1};eq(api.rename(2,'  Boss  '),true)
eq(api.select(1),true);eq(cfg.spellzTablez,original);eq(cfg.spellzTablez[2].enabled,false);eq(api.select(2),true);eq(cfg.spellzTablez[1].spellz,'other');i,name=api.current();eq(i,2);eq(name,'Boss')
for _,bad in ipairs({0,11,1.5,'2',false,math.huge,0/0}) do eq(api.select(bad),false) end
for _,bad in ipairs({'','  ','a\nb',string.rep('a',33),false}) do eq(api.rename(2,bad),false) end
-- Simulate native JSON reload, where active slot and legacy list no longer alias.
local replacement={{spellz='latest',index=1}};cfg.spellzTablez=replacement
api=assert(M.new(cfg));eq(cfg.comboProfiles.slots[2].spells,replacement);eq(api.select(1),true);eq(api.select(2),true);eq(cfg.spellzTablez[1].spellz,'latest')
local corrupt={spellzTablez=original,comboProfiles={version=99}};local got=M.new(corrupt);eq(got,nil);eq(corrupt.comboProfiles.version,99);eq(corrupt.spellzTablez,original)
print('PASS: '..n..' combo profile assertions')
