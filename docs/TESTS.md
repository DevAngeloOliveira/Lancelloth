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


## 4. Iteração na main — Combo e Recovery

- Baseline remoto desta iteração: `3a3b3731b0ea6808e95e1214e22b97d90171ff46`.
- `4975f520`: rotação compartilhada entre Combo e Combo UP, intervalo de tentativa de 1000 ms (valor previamente validado pelo usuário no Combo normal), precedência de UP quando ambos ativos. O intervalo não é confirmação de exhaust do servidor.
- `09b12e2e`: validação de regras do Recovery antes da seleção; regras inválidas são ignoradas, sem apagar dados. `enabled` deve ser booleano explícito; item deve ser inteiro positivo; uma regra não pode conter magia e item simultaneamente.
- Suíte reproduzível a partir da raiz:
  - `lua tests/combo_rotation_test.lua`
  - `lua tests/recovery_engine_test.lua`
- Verificações locais em Lua 5.4 (biblioteca liblua via ctypes): bloco de rotação e transcrição funcional dos módulos remotos, com fronteiras do cliente substituídas por fakes. Resultado: cenário de rotação passou; 39 assertions do Recovery passaram. Não foi possível clonar o GitHub neste ambiente (DNS indisponível), portanto a execução integral dos arquivos do checkout remoto não foi realizada.
- Pendente: execução das suítes no checkout real, sintaxe LuaJIT, validação de UI/OTClient, confirmação de casts, custos e cooldowns reais, arbitragem compartilhada entre Recovery/Fuga e combate, demais achados da auditoria e recursos adicionais. Nenhum benchmark de cliente realizado.
