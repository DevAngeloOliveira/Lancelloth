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


## 5. Navegacao e targeting (terceira rodada)

- `CaveBot.setRetryLimit(actionName, limit)`: define um limite de retries adicional, por nome de acao registrada, apenas na sessao atual. Inteiro positivo; zero remove o override e restaura o comportamento legado. Retorna true ou false, motivo. O limite e a quantidade de novas tentativas permitidas depois da tentativa inicial; ao exceder, pausa CaveBot e emite aviso. Nenhum limite e aplicado automaticamente. Nao confundir retries com segundos ou timeout.
- `TargetBot.Creature.buildRegex(name)`: nomes separados por virgula, case-insensitive via lower, `*` (qualquer sequencia) e `?` (zero ou um caractere, semantica legada). Escapa outros metacaracteres. Retorna regex ou nil. Regex explicita existente e preservada ate edicao do nome.
- `TargetBot.Looting.resetRuntime()`: limpa fila, esperas, marcadores de container e invalida callbacks agendados da sessao. Nao fecha containers. Chamado na troca de perfil e quando a sessao fica indisponivel.

## 6. Perfis nomeados de Recovery (opt-in)

O modulo `vBot/recovery_profiles.lua` conserva snapshots de Cura/Potion e Fuga por mundo/personagem dentro de `storage.lancellothRecoveryProfiles` (versao 1). Nao converte ou substitui os dados legados automaticamente. O framework continua responsavel por persistir storage; nenhum arquivo de perfil e regravado diretamente pelo modulo.

- `Lancelloth.Recovery.saveProfile(name, overwrite, worldName)`: copia as regras atuais, incluindo metadados e ordem. Sobrescrita exige `overwrite == true`. Feche os editores primeiro.
- `Lancelloth.Recovery.listProfiles(worldName)`: nomes ordenados, erro (nil em sucesso), ultimo nome carregado (se houver).
- `Lancelloth.Recovery.getActiveProfile(worldName)`: ultimo perfil nomeado carregado nesta catalogacao. Edicoes posteriores no painel nao atualizam automaticamente o snapshot salvo.
- `Lancelloth.Recovery.setActiveProfile(name, confirmed, worldName)`: exige confirmacao true, Cura/Potion/Fuga desligadas e editores fechados. Valida as regras, guarda snapshot anterior e aplica copia independente. Nunca liga automacoes. Retorna true ou false, motivo; se a UI falhar apos aplicar, retorna true com aviso de recarga.
- `Lancelloth.Recovery.restorePreviousProfile(confirmed, worldName)`: restaura a configuracao anterior, nas mesmas condicoes de seguranca; a troca e reversivel.
- Se `g_game.getWorldName()` nao estiver disponivel, informe explicitamente o mundo real em `worldName`; se estiver disponivel, um valor divergente e recusado. A API exige personagem online.
- Escopo: catalogo manual, API apenas. Nao ha troca automatica por personagem/contexto, seletor visual, combinacao de camadas ou autosave de perfil. O backup do painel existente continua sendo chamado depois da ativacao; o modulo nao garante flush do storage em disco.

Exemplo (depois de configurar as regras e fechar os editores):

```lua
local R = Lancelloth.Recovery
R.saveProfile("Farm")
-- Desligue Cura, Potion e Fuga antes de trocar.
R.setActiveProfile("Farm", true)
R.restorePreviousProfile(true)
```
