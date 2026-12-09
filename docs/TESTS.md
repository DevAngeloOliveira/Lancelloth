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


## 10. Sexta rodada — falhas de persistencia, lifecycle e prioridade cooperativa

Baseline: `315b65c36e07e350094256d4be8fd572bb990191`. Foram reabertos os dois documentos originais, incluindo A01–A30. Clone direto novamente falhou por DNS; nao houve checkout integral nem cliente OTClient. Nenhuma alteracao OTUI ou de perfil pessoal.

- Store: `22339da`, `400262d`; teste `f90d64a`, `61a6a96`. Rotacao com tentativa de restaurar backup anterior, alias de caminho recusado, codec protegido, fileExists ambiguo bloqueia escrita.
- Cave: `4c6bdf2`, `d562039`, `a600524`; teste `ece7aec`. Intencao exclusiva por sessao/perfil, sem apagar outras chaves.
- Lua local: `f625533`, `d3beb42`. Validacao de fonte antes de persistir/reload, falhas isoladas; nao e sandbox.
- Target: `eeeb72b`, `d6aa74c`, `46c4d51`; teste scripts/target `6577d36`. Veto RP Safe sem efeito colateral dentro do score, desempate deterministico. Um veto de config correspondente tem precedencia sobre configs menos restritivas; validar perfis sobrepostos no cliente.
- Spell gate: `e4e09cf`, `c6e0345`, `433c231`, `83414ba`; testes `0ae65f5`, `40eb593`. Prioridade opt-in de Recovery no intervalo compartilhado, sem cursor avancado em adiamento. Nao arbitra todas as fontes ou acoes de inventario; sem preempcao.

### Execucao local efetiva (texlua, texluac)

| Suite | Resultado |
|---|---|
| tests/store_faults_test.lua | PASS 50 assertions (6f18f47f19218ec7cc17a8e3f60a7b4258b277b0) |
| tests/return_intent_test.lua | PASS 26 assertions (db84ba99c1fb88512d6f8ffbd6a94e39f51052a9) |
| tests/script_and_target_test.lua | PASS 48 assertions (ce147474d5cda38d549382917b21446080d7c06f) |
| tests/priority_gate_test.lua | PASS 26 assertions (c4193c67744381069dcf79d055e68c100f2511ff) |
| tests/spell_registry_test.lua | PASS 53 assertions reexecutadas, nao novas |
| tests/runtime_guards_test.lua | parse PASS; suite modificada ainda nao reexecutada no checkout |

150 novas assertions, mais 53 reexecutadas. Testes de backend usam falhas controladas em memoria, nao falhas fisicas do VFS. Tests de prioridade usam registro real e blocos reais de integracao, com fronteiras do cliente e selecao de regra controladas. O teste de Target verifica score/veto/desempate; nao executa o macro completo de targeting.

Arquivos completos locais reconstruidos, hashes Git coincidentes com blobs remotos e `texluac -p` PASS:
- vBot/lancelloth_store.lua 2f34e34abdec0d0ba42c1a9e85438e103cfa9829
- vBot/store_gresources.lua db1ca730a2e756ded8a3a58b86c5e3c670b9ec69
- vBot/cavebot_control_panel.lua e7c557c467819757de219271c8438a2d6d647b13
- cavebot/supply_check.lua 96725cfb4423bece73c0facd4c5a4a4500d2907e
- cavebot/depositor.lua c3c19f1fb8fc64cedde637229a3e485f7dd5861a
- tools.lua f01e823774f8d4a7b285241313fca510ca391512
- cavebot/actions.lua 2bfbfbc3769c96c083682543cc82eb41e970cbe6
- targetbot/creature_priority.lua 3cf8bcbb715776ff815612ad62d2c2bbba1da17b
- targetbot/creature.lua 9467323e31cbee1fa242e03d57e9679b3d2d0142
- targetbot/target.lua b099fd82cb78e4c5d6ad3d9f82671edb0a90e3b8
- vBot/spell_registry.lua d44bd084e8d457783500f6b549afef3c918abd4a

Blocos de vlib.lua (4398 caracteres, FNV1a 1132413819), hp.lua (1858, 381049743) e ingame_editor.lua (1808, 3953707632) conferidos local/remoto e exercitados no teste. Nao equivale a compilacao desses tres arquivos completos. Os quatro novos testes e o teste atualizado passaram em parse. PowerShell runner `tests/run_all.ps1` adicionado para o checkout real, nao executado neste ambiente (PowerShell indisponivel). Nenhuma alegacao de LuaJIT, UI, FPS, exhaust ou dano real validado.

### Gates de entrega

A21, A23, A28 e A30 avancaram, com validacao isolada acima. A04/A12/A13: arbitragem cooperativa parcial; ainda falta confirmar efeitos reais, outras fontes de cast, manual e recursos separados. A26: gate de inventario ainda sem consumidores legados; A15: validar cura direcionada e classificacao em jogo. Outros gates pendentes e roteiro de aceite em DELIVERY.md. Aprovacao final depende de checkout, LuaJIT/Lua 5.1, cliente autorizado, screenshots e benchmark quando possivel. Nao declarar GOAL integralmente concluido.


## 11. Setima rodada — integracao cooperativa de inventario

Baseline `7ef97a9d6c0c0bd8b9da8c219b34f57b02233991`: o usuario autorizou registrar o teste no cliente como PASS e prosseguir. Aceite informado pelo responsavel pelo cliente, nao uma execucao observada pelo agente. Aplica-se ao checkpoint anterior, nao aos commits abaixo.

- `539b0c69`, `8918060`: despacho cooperativo opt-in, reserva com timeout e lifecycle por sessao.
- `10edbac`, `73d234a`, `5ac8ecb`: Looting coopera com a reserva, diferencia rejeicao de adiamento, associa o container a entrada da fila e invalida pendencias em reset/capacidade insuficiente.
- `d1f2146`, `4579063`, `b1a8c02`, `4c75403`: consumidores de abertura de bags, agrupamento/pickup, equipamentos; correcao do modo chakra na restauracao de amuleto. Nenhuma automacao nova ligada.
- `174e5b0`: teste integrado de inventario.

| Suite executada localmente | Resultado |
|---|---|
| tests/inventory_integration_test.lua | PASS 62 assertions novas |
| tests/navigation_test.lua | PASS 41 assertions reexecutadas |
| tests/auxiliary_runtime_test.lua | PASS 28 assertions reexecutadas |

Arquivos completos testados, com git hash-object coincidente com blobs remotos:
- targetbot/looting.lua `e40fa33c34ba650e1e648bd020f0839ae741f6ac`
- vBot/auxiliary_runtime.lua `ee0e3892a9f588688e8cb2ee32bf5800e16c6c9d`
- tests/inventory_integration_test.lua `396c644d0556c93406d0e969f7a2938bc2f6aebc`

`texluac -p` PASS nos tres arquivos. Testes usam fronteiras controladas de OTClient. Adaptacoes de main.lua, ingame_editor.lua e hp.lua inspecionadas no remoto, mas nao compiladas integralmente nem exercitadas no cliente nesta rodada. Sem inferir ACK de servidor. Abertura aninhada e eventos manuais com IDs iguais exigem validacao real. Gate opt-in; intervalos de 300/500ms sao escolhas locais, nao benchmark. Cura/Fuga nao dependem da reserva; equipamento defensivo pode aguardar reserva quando habilitada. A26 avancou, mas depositor/refill, Dropper e produtores nao integrados continuam fora da coordenacao. Sem alteracao OTUI ou perfil pessoal.


## 13. Oitava rodada — consumidores de inventario e navegacao

Baseline: `ea4d902d7b79e6567ac7e4d99ce36de3eeceae3e`. Nenhum novo aceite no cliente foi observado nesta rodada. O PASS informado anteriormente pelo usuario continua associado ao checkpoint anterior.

- `d8299d0`: reserva cooperativa dos waypoints de inventario existentes, sem consumo de retry em deferral. Janela de 500 ms e escolha local, nao medida nem confirmacao de lote assincrono.
- `268b538`: Dropper inativo, normalizacao de IDs e gate opcional de 300 ms; sem ativacao de descarte.
- `405a869`: protecao contra ausencia de caminho/depot e destino de withdraw invalido ou cheio.
- `17ad7fe`: timeout/backoff opt-in por acao; pausa ao exceder timeout de retry, sem recuperacao automatica.
- `1ab4819`, `54d8846`: testes de regressao adicionais.

| Comando executado localmente | Resultado |
|---|---|
| texlua tests/waypoint_inventory_test.lua | PASS 27 assertions novas |
| texlua tests/navigation_timing_test.lua | PASS 29 assertions novas |
| texlua tests/navigation_test.lua | PASS 41 assertions reexecutadas |
| texlua tests/inventory_integration_test.lua | PASS 62 assertions reexecutadas |
| texlua tests/auxiliary_runtime_test.lua | PASS 28 assertions reexecutadas |

56 assertions novas, 131 reexecutadas, 187 ao todo nesta sessao. Testes exercitam codigo real em ambiente isolado; nao provam operacoes de servidor. Arquivos completos com git hash-object coincidente com o remoto e texluac -p aprovado:
- cavebot/cavebot.lua `0eb877bac5542da46b1f225797f2b9269e088f99`
- vBot/Dropper.lua `c95133d3a96dc33a0eb82869e794dad17071b84d`
- vBot/new_cavebot_lib.lua `85b0208437ddef9e4fdf91963146c0768753243a`
- tests/waypoint_inventory_test.lua `079ff16649ba349f64807716a48950b46f5a9e32`
- tests/navigation_timing_test.lua `a4c63d9722f119bdd6b09925cf664d760c3d7e2d`.

A22 e A26 avancaram. Timeout depende de retornar ao executor, inclui esperas posteriores ao primeiro retry, nao e detector continuo de stuck. Gate reserva apenas callbacks sincronos dos waypoints listados, nao confirma efeitos ou abrange vendas assincronas, bank, scripts customizados e chamadas diretas. Dropper permanece inativo. Sem mudancas de OTUI ou perfis. Clone integral ainda bloqueado por DNS; sem execucao direta no cliente nem LuaJIT. Requisitos restantes em DELIVERY.md.


## 14. Nona rodada — interfaces, composicao de perfis e HUD incremental

Baseline `36e87c2199225b5c0f76487ad4981fcd917cf128`, dois commits do usuario desde `c274140`; unico arquivo com delta de conteudo: backup pessoal de cura, preservado. Clone direto tentou DNS e falhou novamente. Sem LuaJIT/Lua 5.1/OTClient neste ambiente.

- `804115d`, `dfd2141`: controles nativos em vBot/tools.lua; profile, compose, Combo Tester, Spell Registry e HuntMetrics. API resolvida no clique. Sem novo polling.
- `d82764d`, `91f940b`: composicao de snapshot Cure/Fuga por escopo e adaptador hp.lua. Sem ativacao/overwrite automaticos.
- `324044e`, `7b9cfe2`: TimeSpell atualiza somente texto/cor alterados, limpa widgets e prazos por mudanca de sessao observada e distingue tempo estimado com ~. Sem dado de cast confirmado.
- Testes `74b98c6` / `8548b35`, `b3eeb56`, `0b9c187`.

| Comando executado | Resultado |
|---|---|
| texlua tests/tools_ui_test.lua | PASS 53 assertions (versao final; 47 da versao intermediaria nao somadas) |
| texlua tests/profile_composition_test.lua | PASS 39 assertions |
| texlua tests/timespell_hud_test.lua | PASS 33 assertions |

125 assertions novas. As cinco copias completas abaixo passaram em `texluac -p` e os hashes de `git hash-object` coincidem com os blobs remotos:
- vBot/tools.lua `0c58691735ae34cad927ffc4467e6101450cc97b`
- vBot/recovery_profiles.lua `384edf9e52cff1464b2e8fb470c56bb2fcd3d141`
- tests/tools_ui_test.lua `ad8e100f1fc1d0bc85c85aeeb173ba394b305662`
- tests/profile_composition_test.lua `042e33f0b67d876efea59afa655e92dc45d4403e`
- tests/timespell_hud_test.lua `29a6ed08eef1f808240291dde24e38059fe336f1`.

O teste de UI isola callbacks e APIs existentes, sem renderizar cliente. O teste de composicao usa motor de snapshots real e validador controlado (nao reexecuta a suite completa de recovery_engine). O teste HUD executa o bloco atual extraido, 3958 bytes ASCII, FNV-1a 3761661843 igual ao remoto; nao compila o ingame_editor.lua integral. hp.lua integra uma chamada de API de escopo, alteracao inspecionada, nao compilada integralmente. Sem screenshots nem benchmark real; contabilizar apenas reducao de chamadas redundantes demonstrada no teste. Layout, scroll, foco, modal, reconnect, cast e efeitos continuam sujeitos ao cliente. Sem alteracao de arquivos OTUI, configuracoes pessoais ou branches adicionais.

A24 avancou (HUD incremental estimado); perfis compostos de duas fontes e UI minima de gerenciamento/tester/catalogo/analytics disponiveis. Troca automatica contextual, camadas dinamicas adicionais, lista de aliados independente, integracoes de eventos reais e outras pendencias do Prompt Master permanecem abertas. Aceite anterior do cliente nao se estende automaticamente a este HEAD.


## Hotfix — APIs indisponiveis no cliente

Baseline `b2325147627fa72ed0fa0189e05017b0da1304d4`. Usuario reportou "spell registry unavailable" no Combo Tester e indisponibilidade de APIs. Hipotese principal: loader do cliente executa dofile sem propagar retorno Lua, enquanto modulos antigos se publicam no namespace Lancelloth. Corrigido contrato dos seis modulos novos, vlib e consumidores em hp.lua; UI expoe diagnostico e mensagens de carga. Nao houve execucao no cliente pelo agente, portanto causa especifica ainda depende de confirmacao.

- `texlua tests/loader_contract_test.lua`: PASS 13 assertions. Helper real de vlib (618 bytes, FNV-1a 2875365938 igual ao remoto), fixtures de retorno nil/true/table, falha e modulo ausente, mais modulo real recovery_profiles com retorno descartado.
- `texlua tests/profile_composition_test.lua`: PASS 39 assertions reexecutadas.
- `texluac -p`: PASS em recovery_profiles.lua e loader_contract_test.lua. Blobs locais conferidos: recovery_profiles.lua `037e67c732c571a07d94a5903902346176f835c8`, loader_contract_test.lua `7f12c2524218f3fa7f66341ed3b403f57706ac75`, profile_composition_test.lua `042e33f0b67d876efea59afa655e92dc45d4403e`.
- Clone integral ainda falha por DNS. Nao houve parse integral dos arquivos de integracao nem teste visual. Atualizar main, recarregar a custom e usar Tools > Diagnostico das APIs; se falhar, preservar mensagem real e investigar VFS/ordem de carga/erro de modulo. Nenhum perfil pessoal ou OTUI alterado.


## Combo Lab — integracao solicitada apos validacao do hotfix

Baseline `fc99350bc0cb5b245b29a1f66ef8d7a58f87382a`. Screenshot do usuario confirma que a simulacao anterior voltou a funcionar no cliente. Nova entrega adiciona Combo Lab no painel existente; nenhum aceite visual dos novos dialogos observado.

- `texlua tests/combo_optimizer_test.lua`: PASS 40 assertions usando planner e registry reais, filtros, custo, cooldown de grupo, dano configurado, dados ausentes e preservacao de lista. Uma expectativa inicial de teste de AoE foi corrigida para um cenario de chakra que permite repetir apenas a tecnica de area; suite final passou.
- `texlua tests/combo_lab_test.lua`: PASS 41 assertions usando modulos reais e widgets/callbacks controlados; registro de botoes, cenario, modo, resultado incerto, edicao de metadados e rejeicao apos troca de personagem/remocao da tecnica.
- `texluac -p` PASS em cinco arquivos completos; hashes git conferidos com blobs remotos: combo_optimizer.lua `e806d9121ca8eea2053e33180b1e870c2e822f70`, spell_registry.lua `7e73b0e2305daabb2a40c26c1e4ff828f4b1fd4d`, combo_lab.lua `ebc3dcb9613194dc17dc468cad3e45317d954748`, combo_optimizer_test.lua `d3ae0ec6ca6bed7a0b0770bf005aeb49907e3f3b`, combo_lab_test.lua `08df506b0dd1248b18ca1038d27d1b8170583ec0`.
- Clone direto novamente bloqueado por DNS. Integracoes em ingame_editor.lua e tools.lua inspecionadas, nao compiladas integralmente. Testes nao renderizam o OTClient nem interpretam OTUI; verificar abertura, espaco dos botoes e dialogs no cliente. Sem parser de !jutsu/!tecnicas, sem telemetria real de dano ou benchmark de performance, sem mudanca na rotacao ativa, sem alteracao de arquivos .otui ou perfis pessoais.


## Combo Analyzer — aprendizado passivo e busca temporal

Baseline `41ef77814327d777ab4234b6abb6ba777892c9ed`. Implementacao exclusivamente em Lua, sem binario externo, injetor ou dependencia adicional.

Execucoes locais (texlua):
- `tests/combo_analyzer_test.lua`: 35 assertions PASS; correlacao, sobreposicao, invalidacao, mana ambigua, grupo desconhecido, persistencia e isolamento de identidade.
- `tests/combo_telemetry_test.lua`: 16 assertions PASS; adapter real com callbacks controlados, sem envio de magias.
- `tests/combo_beam_test.lua`: 20 assertions PASS; espera, repeticao, cooldown individual/grupo, orcamento e limites.
- `tests/combo_search_integration_test.lua`: 12 assertions PASS; comparador e busca reais com fronteira do planejador estatico controlada, fallback e incerteza de grupo.

Total: 83 assertions isoladas. Os oito arquivos abaixo passaram em texluac -p e tiveram hashes locais comparados com os blobs remotos:
- vBot/combo_analyzer.lua 74168cc84b9475d06b6b4b57c1b1e8d60f7c2b27
- vBot/combo_telemetry.lua 10e93e4c6d503ea78f6e693eef86e997e4975011
- vBot/combo_beam.lua dec4a9aece39117326dbf3ccf070086a77da7a2a
- vBot/combo_optimizer.lua b8899d3be2e5632a13e33c8ada77c1cd3d697bcb
- tests/combo_analyzer_test.lua 974dd50c317e9a5a3195731661fafa734376184e
- tests/combo_telemetry_test.lua a818480466889392a0db800150271fa5abc3d4e2
- tests/combo_beam_test.lua fa17322675062bb47186c0e46f08f2a281635296
- tests/combo_search_integration_test.lua baa0fdfda45c566557d3e9222c9f0f9b5c20c678

DNS bloqueia clone direto; integracoes de vlib.lua, ingame_editor.lua e combo_lab.lua inspecionadas, sem compilacao integral ou execucao no OTClient. Necessario verificar callbacks e correlacao do DBO em runtime, layout e persistencia real. Janela de 400 ms e minimo de 3 amostras sao escolhas iniciais nao calibradas no servidor. Estimativas nao alteram gates reais. Dano automatico, alcance, importacao de comandos e regeneracao ainda nao implementados. Sem novo aceite in-game, sem alteracao de perfis pessoais ou arquivos .otui.


## Hotfix — aprendizado sem amostras no cliente

Baseline `2d825fecc722f47d2311c4ae3290e1357d7584ab`. Screenshot do usuario: coleta ativa, callbacks registrados, 36 descartes e nenhum metadado aprendido. Causa exata em runtime ainda nao confirmada. O motor exigia eco e cooldown individual para aceitar qualquer amostra e exibia zero quando havia menos de tres. Janela alterada de 400 para 750 ms; diagnostico por evento e motivo, amostras independentes, polling de chakra dentro da janela, e tolerancia a callbacks ausentes. Itens invalidam apenas mana; sobreposicao de casts continua descartada. Chakra isolado sem eco/cooldown permanece preliminar e fora da otimizacao. Ausencia de grupo nao implica cooldown zero. Nao houve casts extras ou mudancas de gates de combate.

- `texlua tests/combo_analyzer_test.lua`: PASS 52 assertions.
- `texlua tests/combo_telemetry_test.lua`: PASS 17 assertions.
- `texluac -p` PASS nos dois modulos e dois testes completos; git hash-object local conferido com blobs remotos: combo_analyzer.lua 979d4c461388428b797aba388d4c0f0651a59489, combo_telemetry.lua 95630bd33111f12c2f20b2f295201a44f83a9442, combo_analyzer_test.lua 418284dcacbf53eca8112fd7023fae7a36842662, combo_telemetry_test.lua 64540961d2b8e02ea84362163e36f28bfeca07cb.
- Alteracao de relatorio combo_lab.lua inspecionada; nao executada no OTClient. Callbacks registrados nao comprovam eventos recebidos. Confirmar com novo relatorio apos aprendizado em combate normal; se houver sobreposicoes, testar temporariamente sem outras automacoes quando seguro. Sem dano atribuido, parser de !jutsu ou garantia de custo bruto.


## Hotfix DBO — chakra percentual

Baseline `aef3ce0d856ee8ac0a7ec8e7bfc2892f061d8794`. Screenshot: 70 tentativas, zero aceitas, 53 esperas, 14 sobreposicoes, 323 eventos de MP, 10 ecos correspondentes, zero eventos de cooldown individual e grupo. Usuario informou que servidor usa mana percentual. Registro de callbacks nao implica envio de cooldown pelo servidor.

- Novo combo_percent.lua mantem catalogo separado `storage.lancellothLearnedSpellsPercent`; catalogo absoluto antigo preservado. Normaliza callback valor/max para 0–100; fallback manapercent() apenas preliminar. Queda correlacionada isolada, mediana de ao menos 3 amostras com dispersao maxima de 1 ponto percentual. Aumento de mana posterior nao invalida sozinho a amostra. Quedas distintas, sobreposicoes ambiguas e itens continuam a restringir aceitacao. Janela 400 ms e fechamento antecipado de amostra com eco+queda antes de nova tentativa; espera nao se prolonga a cada tentativa ignorada. Menor intervalo observado entre despachos correlacionados da mesma formula e diagnostico, nao cooldown real. Sem casts extras.
- vlib seleciona modo percentual para DBO; Combo Lab usa cenario de 0–100, e separa custo manual `manaCostPercent` de manaCost absoluto. Aprendizado e metadados percentuais utilizados exclusivamente pela simulacao; gates de combate nao foram modificados. Sem cooldown observado/configurado, nao declara rotacao vencedora.
- `texlua tests/combo_percent_test.lua`: PASS 34 assertions; `texlua tests/combo_telemetry_test.lua`: PASS 17; `texlua tests/combo_analyzer_test.lua`: PASS 52. Regressao de modos absolutos anterior preservada. `texluac -p` PASS no novo motor, adaptador atualizado e novo teste; hashes locais conferidos: combo_percent.lua bef003397aa4688cdb455c92163b053f7fadc298, combo_telemetry.lua c175ae1d86cc59ddbca19f3ea2a973b600131f67, combo_percent_test.lua ee68d59701efaa11db9b899c5a5e0ee085f442ad. Integracoes de UI/vlib/registry inspecionadas, nao compiladas integralmente nesta rodada.
- Aceite no cliente pendente. Valores observados sao estimativas liquidas correlacionadas, nao custo bruto garantido. Se os eventos de cooldown continuarem em zero, a listagem de !jutsu/!tecnicas (ainda nao inspecionada) pode fornecer outra fonte. Nao inferir cooldown exato por intervalo de rotacao.


## Pesquisa aprofundada — fase 1: evidência e UI do Analyzer

Baseline `fb7d1e98417a3268b25dfa5a6cc4b5851d640551`. Relatório fornecido pelo usuário: Auditoria técnica integral da Lancelloth. Implementação incremental na main, sem alterar casts, rotação ativa, gates ou perfis.

- `combo_percent.lua`: observação passiva padrão; janela de 400 ms; consumo líquido assinado por janela (não custo); contexto de HP, estados, alvo, shield, itens, regeneração e conflitos; rejeita janelas sobrepostas/descontínuas para consumo líquido. Calibração opt-in requer condições controladas declaradas pelo usuário, eco, queda isolada, shield observado inativo, sem sinais concorrentes. Cinco amostras, mediana e amplitude máxima de 1 pp; estimativa, não prova de custo bruto. Ausência de sinal não prova ausência de drain. Catálogo V2 separado, antigo intacto; leitura por mundo/personagem sem iniciar coleta.
- `combo_telemetry.lua`: callbacks opcionais de HP/estados/alvo/text/modal; contadores recebidos separados da disponibilidade; guard de geração via namespace (não remove fisicamente handles antigos); polling de mana apenas se pendente e sem observação; captura opt-in 10 s, 12 mensagens de até 600 caracteres, somente eco próprio/text/modal, em memória, sem envio de comando ou importação. Formato DBO não confirmado.
- `combo_lab.lua`: controles de observação, calibração, fontes e captura; relatório de origem, amostras e rejeições; mantém UI nativa. `ingame_editor.lua`: apenas custo percentual de fonte calibration ou manual entra na simulação. Cooldown desconhecido permanece desconhecido.
- `tests/combo_percent_test.lua` atualizado com fixtures de contaminação, persistência, normalização, captura e guard de reload. Nesta rodada **não executado**: ambiente de chat sem shell/Lua/OTClient; revisão estática dos arquivos e comparação de commits não equivalem a teste. Executar `lua tests/combo_percent_test.lua`, `lua tests/combo_telemetry_test.lua`, `lua tests/combo_analyzer_test.lua` e `luac -p` nos arquivos alterados antes de aceitar. Validação visual e callbacks reais pendentes.
- Aceite: em hunt, consumo líquido pode aparecer mas não promover custo; em ambiente seguro, cinco quedas isoladas e consistentes consolidam estimativa; shield/HP/item/regen rejeitam calibração; testar captura de !jutsu manualmente e fornecer texto real; CD sem pacote permanece ?. Não é detector de mana drain invisível.
- Próximas fases ainda não implementadas: schema de evidência no Registry, replay exportável, lifecycle completo, UI rolável/timeline, objetivos e reserva de chakra no Optimizer, integração Recovery/Mystic e auditoria transversal CaveBot/TargetBot/Loot/Buffs.


## Pesquisa aprofundada — fase 2: resolucao de evidencias e reserva de chakra

Baseline `0d669f70a23e9902bc844737a0299d31a2de6655`.

- `spell_registry.resolve(manual, learned, evidence, unit)` resolve metadados de simulacao sem escrever no catalogo ou alterar gates. API `Lancelloth.Spells.resolve(spell, unit)` retorna metadados, erro e relatorio por campo. Manual tem precedencia; alternativas divergentes ficam visiveis. Custo percentual calibrado requer fonte explicita e pelo menos 5 amostras; valores absolutos legados nao viram pp. Consumo liquido e intervalo observado apenas diagnosticos. Cooldown correlacionado e estimativa, nao ACK do cast; grupo conflitante/ausente em cooldown aprendido impede recomendacao. Captura de servidor sem parser continua pendente.
- Reserva `reserveMana` no planner e beam, mesma unidade do chakra inicial; default 0; com reserva positiva, custo desconhecido nao e elegivel e mana inicial e obrigatoria. Abaixo da reserva, nao recomenda rotacao. Simulacao sem regeneracao/drain; nao altera thresholds nem gates reais.
- Combo Lab: campo de reserva, MP final e evidencias por tecnica. Catalogo manual continua separado. Amplitude de amostras calibradas exposta pelo learner. Nenhuma alteracao automatica de rotacao.
- Testes locais com texlua: `spell_registry_test.lua` 53 PASS, `combo_beam_test.lua` 20 PASS, `combo_optimizer_test.lua` 40 PASS, `combo_search_integration_test.lua` 12 PASS, `spell_evidence_reserve_test.lua` 60 PASS. Total 185 assertions. Modulos puros compilados por texluac -p; blobs testados conferidos com GitHub: spell_registry.lua 45f04bbff534c55f17b8789d5c178510c850e7cb, combo_beam.lua 955a7c35c3fc9b4ab1114fac9f39d2cd44bd3e3f, combo_optimizer.lua a74caf251360edecfeb40866df23e83a69eaa49f; teste novo 7e4ae2e1bd8b0fec39a22c515eb46deca77aff1b. Testes de regressao copiados do baseline e hashes conferidos. Clone direto continua indisponivel por DNS; integracoes vlib/ingame_editor/combo_lab e alteracao de dispersao do learner nao executadas nesta rodada. Validacao visual/DBO pendente.
- Ainda pendentes: replay de eventos reais, parser de resposta, teardown efetivo de callbacks, perfis de objetivo, WAIT por evento (beam atual em intervalos), reserva dinamica Recovery/Mystic, Buffs/TimeSpell e diagnosticos de navegacao/loot.
