# Catálogo de APIs e Módulos — Lancelloth

## 1. Namespace `Lancelloth` e Persistência
- **`vBot/lancelloth_store.lua`**:
  - `Store.new(opts)` -> instância de persistência com `.bak` rotativo, validação `isValid` e conferência por releitura.
  - `Store:load()`, `Store:save(data)`, `Store:inspect()`, `Store:restoreBackup(confirmed)`.
- **`vBot/store_gresources.lua`**:
  - Adaptador de filesystem para `g_resources` (`readFileContents`, `writeFileContents`, `fileExists`, `makeDir`, etc.).
- **`vBot/configs.lua`**:
  - `Lancelloth.store`, `Lancelloth.openError`, `Lancelloth.restoreConfig(file, confirmed)`.
  - `vBotConfigSave(file)` (`"supply"`, `"heal"`, `"atk"`).
- **`vBot/supplies_config.lua`**:
  - Validação de `Supplies.json` (`isValidConfig`, `checkPair`, `newInvalidPairs` com `Min <= Max`).
- **`vBot/botconfig_status.lua` & `vBot/botconfig_save.lua`**:
  - Gerenciamento de status e backup isolado em `lancelloth_bak/` para perfis de CaveBot e TargetBot.
- **`vBot/curas_config.lua`**:
  - Validação e cópia de segurança para `storage.healbot` e `storage.healbot2`.

## 2. Biblioteca Principal (`vBot/vlib.lua`)
- `vBot.isUsing`: flag de controle de uso de item/ação.
- `cast(spell, delay)`, `canCast(spell, ignoreLocks, ignoreExhaust)`, `getSpellData(spell)`, `getSpellCoolDown(spell)`.

## 3. Motores Existentes (`cavebot/` e `targetbot/`)
- `CaveBot`: `setOn`, `setOff`, `gotoLabel`, `delay`, `allowCaveBot`, `isOn`, etc.
- `TargetBot`: `setOn`, `setOff`, `isOn`, `luring`, etc.

*(Este catálogo será expandido conforme as correções e o módulo puro de Recovery/Fuga forem implementados.)*


## 4. Recovery ativo (Cura/Fuga)

- `Lancelloth.Recovery.isEnabled(panelName)`, `enable(panelName)`, `disable(panelName)`: painel `healbot` (padrao) ou `healbot2` (Fuga). Configuracao bloqueada/invalida retorna false e nao e modificada.
- `Lancelloth.Recovery.getRules(panelName, kind)`: listas existentes; `kind` = `spells`/`items` (aliases `spellTable`/`itemTable`), omitido retorna ambas. As tabelas sao referencias ao storage; nao modificar diretamente sem validacao.
- `Lancelloth.Recovery.applyMysticPreset(panelName)`: opt-in; adiciona apenas magias ausentes (Kai MP <=30%, Defense HP <=70%), sem ligar o painel. Regras existentes sao preservadas. O overload com tabela opera sobre a tabela fornecida.
- `Lancelloth.Recovery.setRuleTiming(panelName, kind, index, cooldownMs, manaCost)`: atualiza uma regra existente por indice inteiro, valida antes de alterar e aciona o mecanismo de backup/feedback do painel. `nil` conserva campo anterior; cooldown 0 remove a restricao manual. Mana cost aplica-se a magias. Retorna true ou false, motivo.
- `Lancelloth.recoveryEngine.newAttemptTracker()`: estado apenas de sessao, separado por personagem/mundo quando a API estiver disponivel. `sync(session,time)`, `record(rule,time)`, `isCoolingDown(rule,time)`, `reset()`. Tempo em ms; cooldown manual e limite entre tentativas, nao confirmacao do servidor.
- Fuga tem precedencia sobre Cura dentro do mesmo recurso. Ciclos de 100ms (magia) e 500ms (item). Nao ha ainda arbitro global com Combo/TimeSpell/acoes manuais; cooldown desconhecido continua dependente da capacidade do cliente.
- HealBot/AttackBot legados continuam fora do bootstrap explicito. Seus setters aceitam indices inteiros 1–5 (ou texto numerico equivalente), rejeitam argumentos invalidos. Nao ativar simultaneamente para usar a API.

Exemplo de configuracao (valores de cooldown/custo devem vir de medicao real; sem valores padrao inventados):

```lua
local rules = Lancelloth.Recovery.applyMysticPreset("healbot")
-- Encontre o indice da magia desejada nas regras existentes.
-- Lancelloth.Recovery.setRuleTiming("healbot", "spells", indice, cooldownMedido, custoConhecido)
```
