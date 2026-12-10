# NDBO Navigation — integração isolada, NÃO homologada

## Proveniência

Árvore principal custom ndbo/ exclusivamente. Arquivo (3) não montado nesta sessão. As cópias (1) e (2) disponíveis possuem SHA-256 bead891370db59b08b5c0c2c9c458600bf9402308d0c61947d31b3cdba4758fd, igual ao registrado no levantamento de (3); integridade ZIP conferida. Nenhuma configuração pessoal, rota privada ou árvore custom bleach importada. Base Lancelloth: 8204bd0576736729c9a2d89197238138b7c6e93d (Combo preservado).

Inventário: 39 arquivos de módulos (32 Lua e 7 OTUI), mais scripts/cavebot.lua. Dos 39, 38 têm caminho correspondente na Lancelloth, 1 idêntico em bytes (targetbot/walking.lua), 37 diferem em bytes (inclui diferenças de formatação), 1 ausente (cavebot/follow.lua, alternativa que também registra OpenDoors). Presença de arquivo não prova paridade funcional.

## Matriz de paridade

| Fluxo | ZIP | Lancelloth / candidato | Evidência e lacuna |
|---|---|---|---|
| Bootstrap CaveBot | scripts/cavebot.lua | vBot/cavebot.lua | Loader existente; não reinicializar CaveBot, que já contém helpers. Teste completo pendente |
| Editor / gravação de waypoints | editor.lua, actions.lua | mesmos módulos, Config.setup e gravação protegida | Equivalência estrutural; save/load e OTUI pendentes |
| Recorder | recorder.lua | recorder.lua | Presente, não homologado |
| Execução de rotas | cavebot.lua: macro 20 ms | macro única, retryOwner, retry guard | Handoff isolado testado; ações reais e persistência pendentes |
| Ações básicas | label, gotolabel, delay, follow, function, goto, use, usewith, say, npcsay | mesmos registros | Mapeadas; casos de execução reais pendentes |
| Movimento | walking.lua | walking.lua | Presente, transições reais pendentes |
| Combate interrompe rota | isActive / isCaveBotActionAllowed | mesmo contrato + InventoryGate | 23 asserções offline, foco/retry/allowance/defer |
| Suprimentos e depositer | supply.lua e depositer.lua carregados, run retorna true (stub) | supply_check, buy_supplies, depositor e Supplies já integrados | Não copiar stubs. Fluxos reais precisam validação |
| Extensões adicionais | bank, buy_supplies, clear_tile, depositor, doors, d_withdraw, inbox_withdraw, lure, pos_check, sell_all, supply_check, tasker, travel, withdraw presentes mas não carregados no loader ZIP | todos carregados no loader Lancelloth | Registro mapeado; comportamento e NPCs pendentes |
| Follow / portas | follow.lua também registra OpenDoors | doors.lua já registrado | Não duplicar OpenDoors. Comparação detalhada pendente |
| Targeting e prioridade | creature.lua, creature_priority.lua | cache, glob seguro, desempate, rpSafe | Lista de ignorados portada; demais diferenças precisam validação |
| Creature List | storage.creatureList; ignorar nomes antes do cache | adicionado botão/editor e filtro exato | 35 asserções; UI real pendente; não cancela ataque manual existente |
| Chase / keepDistance | aproxima com chase e HP abaixo de killUnder | aproximação portada, guardas de caminho/andar; mantém limiar existente de lure | 12 asserções offline; opções de lure/delay não integralmente equivalentes |
| Ataques / runas | creature_attack.lua | mesmos campos de ataque existentes | Fluxos nativos e integração com Combo pendentes |
| Loot | looting.lua: fila, capacidade, perigo, itens, containers, food | implementação com InventoryGate e correlacionamento/reset | Estrutura presente; validação de loot e persistência ponta a ponta pendente |
| UI | 7 OTUI | 7 caminhos correspondentes | Arquivos mapeados; parser e renderização OTUI não executados |

## Testes executados

- 33/33 arquivos Lua originais (32 módulos + loader) compilam com loadfile em LuaTeX; sem executar perfis do ZIP.
- tests/ndbo_target_ignore_test.lua: 35 asserções, arquivo completo testado; fronteiras UI e regex simuladas.
- tests/ndbo_target_finish_test.lua: 12 asserções, trecho de movimento (5105 bytes, FNV-1a c5c9e607) comparado com candidato.
- tests/ndbo_route_handoff_test.lua: 23 asserções, trecho de loop CaveBot (5897 bytes, FNV-1a b5097752) comparado com base.
- Total: 70 asserções de navegação/targeting isoladas. Não são E2E nem teste de servidor.

## Gate para promoção

Checkout integral indisponível no ambiente de execução (rede/DNS); cliente NDBO ausente. Não foram executados loader completo, parser OTUI, save/load real, loot completo nem fluxo de NPCs. Não declarar paridade integral. A branch é incremental e não deve ser promovida antes de concluir estes testes. Sem mudanças em perfis existentes, Combo, hotkeys, ou outros módulos. Rollback: permanecer na main ou reverter os commits da branch; nenhuma migração destrutiva.

Referência: pacote NDBO fornecido pelo usuário; mudanças reimplementadas sobre Lancelloth, sem redistribuir o ZIP.
