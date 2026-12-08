# Plano e Registro de Testes — Lancelloth

## 1. Baseline Estático (Executado)
- **Ferramenta:** `luac.exe -p` (Lua 5.4.6)
- **Escopo:** Todos os 84 arquivos `.lua` do workspace.
- **Resultado:** `TOTAL=84 OK=84 FAIL=0`.
- **Varredura Lua 5.1/LuaJIT:** `TOTAL_INCOMPAT_HITS=0`.
- **Varredura OTUI:** `TOTAL_OTUI=24`, `TOTAL_STYLES=142`, `DUPLICATE_STYLES=4`.

## 2. Suíte de Testes Unitários (Planejada)
- Será criada em `tests/run_tests.lua` usando `lua.exe` (Lua 5.4.6) com módulos puros Lua 5.1/LuaJIT-compatíveis:
  - **Recovery/Fuga:** comparadores inclusivos (`<=`, `>=`, `=`), prioridade, fallback em cooldown/mana insuficiente, caso Mystic Defense (`HP <= 70%`) + Mystic Kai (`MP <= 30%`), bordas `69/70/71` e `29/30/31`, `0`/`100`, custo igual à mana, item ausente, `vBot.isUsing`.
  - **Edição e Listas:** add, edit, cancel, remove, reorder sem corromper regras.
  - **Persistência:** schema, `Min <= Max`, JSON inválido, backup e restauração.
  - **Cooldown/Combo/Buffs:** proteção nil em `vlib`, prevenção de burst no mesmo tick, TimeSpell sem persistir timestamps monotônicos.

## 3. Testes de Runtime no OTClientV8
- **Status:** **não validado em runtime** (binário do OTClientV8 e servidor de teste não disponíveis neste ambiente de execução).
