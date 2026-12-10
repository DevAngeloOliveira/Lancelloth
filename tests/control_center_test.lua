local M=dofile("vBot/control_center.lua")
local s,c=M.statusText(true)
assert(s=="ATIVO" and c=="#4ade80")
s,c=M.statusText(false)
assert(s=="INATIVO" and c=="#a1a6b8")
s,c=M.statusText(nil)
assert(s=="INDISPONIVEL" and c=="#eabf61")
assert(Lancelloth.controlCenter==M)
print("PASS: control center status semantics and module publication")

local registry=dofile("vBot/spell_registry.lua")
local entries={{spellz="area",originz="AREA",enabled=true}}
local opts={steps=1,intervalMs=1000,allowArea=true,monsters=0,minAreaMonsters=3,visiblePlayers=2,minAreaPlayers=3}
local rows=assert(registry.plan(entries,opts))
assert(rows[1].spell==nil)
opts.visiblePlayers=3
rows=assert(registry.plan(entries,opts))
assert(rows[1].spell=="area")
opts.visiblePlayers=0;opts.monsters=3
rows=assert(registry.plan(entries,opts))
assert(rows[1].spell=="area")
opts.allowArea=false
rows=assert(registry.plan(entries,opts))
assert(rows[1].spell==nil)
opts.allowArea=true;opts.monsters=0;opts.minAreaPlayers=nil;opts.visiblePlayers=9
rows=assert(registry.plan(entries,opts))
assert(rows[1].spell==nil)
print("PASS: preview area threshold follows live Combo UP criteria")
