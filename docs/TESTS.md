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


## 5. Segunda rodada na main (2026-12-08)

Commits de implementacao: `7796167` (validacao e restauracao de configuracoes), `6591c10` (TargetBot), `cbd7d58` (Cura/Fuga), `a9bb576` (TimeSpell), `3b4d7cc` e `fbcaaed` (perfis legados), `278a623` (vlib), `de90eef` e `379a0ea` (cooldown manual). Testes: `a8ad11b`, `d87988e`, `ce14c94`, `4855b89`. Dois commits externos a esta rodada foram observados (`fb73160`, `335c560`); seus dados foram preservados.

### Execucao local isolada

Ambiente: texlua (LuaTeX 1.18.0), sem OTClient/LuaJIT e sem checkout completo (DNS do GitHub indisponivel no container). Scripts de teste locais conferidos por hash Git contra os arquivos remotos; dependencias executadas a partir de blocos extraidos/transcritos funcionalmente, nao de checkout completo. Supplies module e TargetBot conferidos byte a byte por hash Git.

| Comando | Resultado |
|---|---|
| `texlua tests/combo_rotation_test.lua` | PASS: rotacao, gate, UP, area e fallback |
| `texlua tests/recovery_engine_test.lua` | PASS: 51 assertions |
| `texlua tests/runtime_guards_test.lua` | PASS: 16 assertions |
| `texlua tests/legacy_guards_test.lua` | PASS: 39 assertions |
| `texluac -p targetbot/target.lua` | PASS, blob 64c806fbb4adc3f040f45db160b7498b9f7d5fee |

106 assertions contabilizadas, alem do cenario de Combo. Nao equivalem a teste in-game, compilacao integral ou confirmacao de funcionamento de todos os modulos. Reexecutar os quatro scripts com Lua 5.1/LuaJIT no checkout real e depois testar em OTClient autorizado.

### Rastreabilidade da auditoria original (A01-A30)

Status refere-se a inspecao estatica, nunca aceite de runtime.

| ID | Estado / evidencia |
|---|---|
| A01 | UI percentual ja presente no HEAD inicial da iteracao, teste de limiares no motor. |
| A02 | Parcial: edicao de magias/Combo ja preserva identidade; editor de itens e regressao visual pendentes. |
| A03 | Referencia incorreta ausente nos trechos auditados do HEAD inicial. |
| A04 | Parcial: Cura/Fuga compartilham executores; cooldown manual; arbitro global pendente. |
| A05 | Executor de itens de Fuga existente, integrado ao executor compartilhado. |
| A06 | Pendente: lifecycle de buffs e callbacks reais. |
| A07 | Leitura de conta ausente no HEAD inspecionado; nao reintroduzir. |
| A08 | Parcial: snapshot usa vBot.isUsing; loot/acoes manuais ainda requerem teste integrado. |
| A09 | Save heal ja corrigido no HEAD inicial; indices normalizados nesta rodada. |
| A10 | Parcial: igualdade do custo aceita; standby rearmado em mudanca de perfil/toggle, eventos de inventario e cooldown pendentes. |
| A11 | Parcial: estilos de cura renomeados no HEAD inicial; auditoria completa de estilos pendente. |
| A12 | Combo e UP compartilham round robin e limite de tentativa; confirmar exhaust real. |
| A13 | Parcial: validacoes de tipo/grupo, API opcional, cooldown manual; associacao confiavel dos eventos custom e confirmacao pendentes. |
| A14 | Janela de dano corrigida; teste de expirar amostras e denominador zero. |
| A15 | Pendente: cura de aliados e invalidacao de cache. |
| A16 | Parcial: saves protegidos e TimeSpell valida esquema; esquema profundo Heal/Attack e falhas de filesystem pendentes. |
| A17 | Parcial: schema na abertura/restauracao Supplies; pares nao numericos legados ainda requerem migracao/testes. |
| A18 | Parcial: correcoes iniciais no bootstrap/Combo; validar tipos e VFS real. |
| A19 | Parcial: animacao inicial ja simplificada; medicao das macros ativas e callbacks restante pendente. |
| A20 | Filtra nao-monstros antes de findPath, preserva heuristica de alcance; benchmark pendente. |
| A21 | Pendente: regex, desempates e efeitos colaterais de prioridade. |
| A22 | Pendente: timeout/retry e navegacao real. |
| A23 | Pendente: importacao segura de scripts locais. |
| A24 | Parcial: TimeSpell nao persiste timestamps ativos e valida entrada; confirmacao de cast e HUD incremental pendentes. |
| A25 | Fora da expansao: nao ampliar comportamento de Bug Map nao documentado. |
| A26 | Pendente: coordenacao do inventario. |
| A27 | BotServer permanece inativo; nenhuma rede nova. |
| A28 | Pendente: falhas parciais de backup/rename no filesystem real. |
| A29 | Pendente: validacao de UI, cancelamento, fila e runtime de loot. |
| A30 | Pendente: lifecycle de flags Cave e troca de personagem. |

### Gates restantes do Prompt Master

Perfis completos por personagem/contexto, camadas compostas, Spell Registry/Combo Tester, buffs, cura de aliados, coordenacao global, navegacao e inventario avancados, analytics e integracoes externas ainda nao concluidos. Necessarios checkout integral, ambiente LuaJIT e cliente autorizado para validar contratos, UI, eventos, cooldowns e performance. Nao declarar GOAL concluido antes de satisfazer os criterios de aceite. Nenhum OTUI ou arquivo de perfil alterado por esta iteracao.


## 7. Terceira rodada — navegacao, loot e perfis Recovery (2026-12-08)

Baseline remoto: `2f89ab5e3ea27b476fcbcb45115628c612b3b215`, apos o push do usuario. A diferenca de conteudo em relacao a `2a8dee8` era o backup local de cura. Usuario informou que a versao anterior funcionou no seu cliente; nao e uma execucao observada pelo agente nem aceite dos novos commits.

### Evidencia

- `4f8a47b`: CaveBot reinicia retries por waypoint, passa prev=false em falhas e aceita limite opt-in por acao.
- `46c9008`, `f0868ef`, `0d50743`: limpeza de estado do Looting/TargetBot, validacao de limites, invalidacao de callbacks, espera de abertura de container. Janela de correlacao de abertura de 2 s e heuristica local; nao representa confirmacao de latencia do servidor.
- `807e803`, `54cf77f`: builder de wildcard com escape e tratamento de falha de regex; preserva regex explicita antiga ate edicao. Prioridade pura/desempates ainda nao alterados.
- `a647e57`: `texlua tests/navigation_test.lua` PASS 41 assertions. Usa corpo real do macro e modulos reais, com fronteiras do cliente isoladas.
- Os cinco arquivos completos foram reconstruidos a partir do ZIP auditado e diffs remotos. `git hash-object` coincidiu com os blobs remotos: `cavebot/cavebot.lua` 7bf6134481bdf94ccccf3cf6f065ffbe6ce427d2, `targetbot/creature.lua` 27f51344933a30e339c94d36e8e24ff6ef5ddef0, `targetbot/creature_editor.lua` 57b85c36ce9a2ae427262c43880268d64e06de87, `targetbot/looting.lua` 2483a3fcde50f6d5f663b34a47919294a018c068, `targetbot/target.lua` b6fcb7c99277ba4f39d052c72bbca9042f50c813. `texluac -p` PASS 5/5. Teste navigation blob cb5fc685e6eaa137839f8bffa7982b352941c9b4.
- `a5df2f7`, `a32c5a9`: catalogo manual de perfis Recovery por mundo/personagem; API opcional; preserva snapshot anterior e exige confirmacao e desligamento dos switches para trocar. Nao ha troca automatica nem UI nova.
- `2240543`: `texlua tests/recovery_profiles_test.lua` PASS 37 assertions usando modulo recovery_profiles exato (blob 75745494100afc72886ad49e3a806b3c1485f2b3) e copia local funcionalmente equivalente do validador Recovery da rodada anterior, nao checkout integral. Teste blob 7b0ec5ab48f158c61b4c74410a6df898b3ba596f. `texluac -p` PASS no novo modulo e nos dois scripts de teste; integracao hp.lua requer validacao no cliente.

### Delta de rastreabilidade

- A21 parcial: builder de regex e protecao de matching; efeitos colaterais da prioridade e desempates pendentes.
- A22 parcial: isolamento de retries e limite opcional por acao; timeout/backoff por tempo, recovery de stuck e validacao de rota real pendentes.
- A29 parcial: limites, fila, callbacks e estado transitorio protegidos; correlacao de container por ID e operacoes reais ainda requerem runtime.
- Perfis Recovery: API de snapshots nomeados implementada; persistencia pelo storage do cliente, sem autosave de perfil, seletor visual, troca automatica por contexto ou camadas compostas. Verificar recarga, troca de personagem, restore e arquivos de configuracao no cliente.

### Proximos gates

Buff Management, cura de aliados, coordenacao global de acoes, Spell Registry/Combo Tester, lifecycle de flags Cave, validacao profunda de persistencia, analytics, inventario e integracoes externas permanecem pendentes total ou parcialmente. Nao houve alteracao de OTUI ou perfis reais pelo agente. Sem clone integral (DNS), LuaJIT ou OTClient neste ambiente; nenhum benchmark real. As 78 novas assertions isoladas nao representam aceite in-game. Testar na main atual apos git pull.


## 8. Quarta rodada — catalogo de magias, Combo Tester e Buff

Baseline remoto: `efdddbe4d3a94f9ba74745113f5e2cbd19457fd2`, apos novo push do usuario. Usuario informou que os commits anteriores funcionaram em seu OTClient; nao equivale a teste observado nem a aceite desta rodada. A unica diferenca de conteudo desde `a416881` era backup local de cura; preservado.

- `e9c5377`, `f6aead2`: modulo spell_registry, metadados manuais e simulador puro. Nenhuma duracao/custo de servidor inventados.
- `64dca11`, `7f6e64e`, `e6dd7a7`, `65dcbdb`: API vlib e integracao de Combo, UP, Cura/Fuga e controles de defesa. Shared gap zero por padrao; intervalo legado do Combo permanece 1000 ms. Nao e arbitro de prioridade global.
- `f751ce7`: Buff com uma sequencia cancelavel sem callbacks de conjuracao pendentes. Preserva formulas/controle visual e offsets 0/1200/1400 ms, aguarda 1000 ms apos ultimo passo para novo ciclo. Verifica mudancas detectadas na sessao e nas formulas.
- `dea1207`: `texlua tests/spell_registry_test.lua` PASS 53 assertions. Modulo completo local conferido pelo blob 58760b888a3b473f049be0ffd3af81134f5a0ccb; teste local pelo blob c4d9e2fc1f6dd3d5103fbf84ee1dea09abd5139e.
- `9d2135e`: `texlua tests/buff_sequence_test.lua` PASS 21 assertions. Bloco Buff extraido da fonte remota (1643 caracteres ASCII, checksum FNV-1a 2826960272 coincidente local/remoto); fronteiras OTClient isoladas. Teste local pelo blob b61d34d9fcd5891c9b201e200200374932c8cbd2.
- `texluac -p` PASS em spell_registry e nos dois novos scripts de teste. Nao foi compilado o checkout integral nesta rodada; DNS do GitHub segue bloqueado no container. `hp.lua`, `ingame_editor.lua` e `vlib.lua` completos ainda precisam de parse no checkout real e teste no cliente.

### Pendencias de aceite

- A06 parcial: sequencia de buff sem schedule; confirmar toggles, troca de personagem, PZ, API de status e duracoes reais no cliente.
- A12/A13 parcial: gate opcional compartilhado e metadados manuais, simulacao offline. Faltam prioridade global efetiva, confirmacao confiavel de cast/exhaust, range/target validado e correlacao robusta de eventos. Echo observado nao e sucesso. Nao houve teste de dano ou benchmark real.
- A24 parcial: TimeSpell continua com tempos de sessao e persistencia protegida da rodada anterior; monitoramento confirmado e recast por status especifico ainda pendentes.
- GUI de catalogo/Combo Tester, perfis compostos/contextuais, inventario, friend healer, analytics completo, integracoes externas, demais gates do Prompt Master permanecem pendentes. Nenhum OTUI ou perfil pessoal alterado pelo agente.


## 9. Quinta rodada — cura de aliados, inventario e metricas

Baseline remoto: `bbe8485467e7362ac544417745df9dd1473a8ce6`. Comparacao com `761e50d`: apenas backup local de cura alterado pelo usuario, preservado. A integracao GitHub apresentou dois timeouts no inicio e voltou a responder. DNS do git direto permaneceu indisponivel.

- `acbae6e`, `f8ab481`, `8c96eb7`: motores independentes de selecao de aliado, reserva cooperativa de inventario e metricas observadas.
- `662d1cd`, `37794aa`: classificacao atual de amigos/inimigos sem cache permanente, formula base de magia com alvo opcional e integracao do seletor ao painel Curar Amigos existente. Verifica HP, piso, distancia, visibilidade, mana e switches. Item autorizado pode ser selecionado quando a magia nao for elegivel, nao apos um despacho de resultado desconhecido. Nao ha teste in-game do adaptador hp.lua, da formula de magia com alvo, nem regressao PvP completa.
- `6608037`, `82c8571`: API opcional de reserva de inventario e coleta de XP, sem inicializacao automatica de hunt nem interceptacao dos produtores legados.
- `659e7d9`: `texlua tests/round5_test.lua` PASS 61 assertions; `699fc28`: `texlua tests/auxiliary_runtime_test.lua` PASS 28 assertions. Executados localmente em arquivos completos cujos hashes Git coincidem com os blobs remotos:
  - ally_recovery.lua `7716d5acbdf76d5fc57d7a176bd380b802add015`
  - inventory_gate.lua `496cefb7f8305b7d1f2ef8445be40d32d9da3e55`
  - hunt_metrics.lua `ea9c6bb7a3595f55290256726a77679535642f15`
  - auxiliary_runtime.lua `49c2e410a302983d516fbf85d28bf62bd4b54833`
  - round5_test.lua `e8d13fe317ac4dc103f9da7d5b909791d45039ed`
  - auxiliary_runtime_test.lua `c89067d933bf8e9e3a43cd6bc39405a7b03ae7a9`.
- `texluac -p` PASS nos seis arquivos acima. Testes dos adaptadores isolam as fronteiras do cliente; nao produzem telemetria real. `hp.lua` e `vBot/vlib.lua` integrais nao compilados localmente nesta rodada.

### Delta de aceite

A15 parcial: seletor integrado, consulta atual de amizade e fallback autorizado; falta validar a API de visibilidade e magia com alvo no OTClient, catalogo de aliados independente por personagem e regressao de classificacao PvP. A26 parcial: reserva cooperativa com timeout/token, sem integracao de loot, equip, reopen ou demais produtores. Analytics parcial: coleta de XP opt-in e API de observacoes; kills/loot/consumo ainda sem fontes automaticas verificadas, sem dashboard ou estimativa de lucro total. A03/A13: alvo opcional registra tentativa de formula base, nao confirma cura. Pendentes tambem GUI Combo Tester, arbitro de prioridades, camadas de perfis, navegacao avancada e integracoes seletivas. Nenhum OTUI ou perfil pessoal alterado pelo agente. Validar a nova rodada no cliente antes de ampliar os consumidores.
