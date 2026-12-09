# Lancelloth — entrega incremental e roteiro de aceite

## Estado e limites

Este documento consolida a evolucao da main e os gates do Prompt Master original. "Implementado" significa alteracao presente no codigo; "parcial" significa que requisitos ou validacoes ainda faltam. A aprovacao em runtime nao foi observada pelo agente. O usuario informou funcionamento de checkpoints anteriores e autorizou registrar como PASS o aceite no cliente do checkpoint 7ef97a9. Nao e execucao independente do agente; os commits posteriores de inventario ainda nao tem aceite no cliente. Nao criar ZIP de release enquanto os gates de aceite estiverem abertos. Sem redes externas, IA, modulos concorrentes ativados ou redesign.

## Changelog consolidado

- Recovery/Fuga: quatro condicoes legadas, selecao e fallback, preset Mystic opt-in, cooldown manual, executor compartilhado e API de perfis nomeados.
- Combo/UP: round robin, intervalo preservado de 1000 ms, catalogo manual, simulador offline e gate opcional que reserva prioridade para Recovery/Fuga.
- Buff: sequencia sem callbacks sobrepostos; TimeSpell separa timestamps de sessao e protege arquivos invalidos.
- Navegacao: filtros antes de pathfinding, regex de nomes, veto RP Safe e desempates; retry opt-in por acao, retorno exclusivo por sessao/perfil e invalidacao de fila/callback de loot.
- Friend Healer: seletor de elegibilidade/prioridade, classificacao atual sem cache permanente, item autorizado como fallback.
- Inventario/analytics: APIs cooperativas e XP opt-in; consumidores legados e fontes confirmadas de kill/loot/consumo pendentes.
- Persistencia: protecao de esquemas basicos, copia verificada, tentativa de recuperar backup apos rotacao parcial e recusas de leitura/codec ambiguos.
- Scripts locais: fonte compilada antes de substituir storage; execucao de codigo confiavel continua intencional. Sem sandbox.
- Testes: suites isoladas e runner local. Evidencias, hashes e limitacoes em TESTS.md.

## Rastreabilidade A01–A30

A tabela consolida achados da auditoria original e registros anteriores, nao substitui uma nova auditoria integral do checkout.

| ID | Estado do codigo / gate restante |
|---|---|
| A01 | Quatro origens implementadas/documentadas; testar UI e legado. |
| A02 | Parcial: editores revistos anteriormente; faltam testes integrados de add/edit/cancel/reorder/reload e itens. |
| A03 | Parcial: referencia incorreta corrigida em trechos ativos auditados; revarrer acervo inativo. |
| A04 | Parcial: executor Recovery/Fuga e prioridade cooperativa opt-in; falta confirmar recursos/exhaust e manual. |
| A05 | Executor de itens Fuga implementado; validar cliente. |
| A06 | Sequencia sem callbacks agendados implementada; validar efeito/duracao real. |
| A07 | Leitura de conta ausente no HEAD anteriormente auditado; revarrer checkout. |
| A08 | Parcial: snapshot usa vBot.isUsing; confirmar interacao com loot e manual. |
| A09 | Persistencia heal e indices de perfil corrigidos nos trechos auditados; modulos legados inativos. |
| A10 | Parcial: custo inclusivo, standby em toggle/perfil; eventos de inventario e cooldown pendentes. |
| A11 | Parcial: estilos de cura isolados em parte; colisao OTUI e globais ainda requerem auditoria completa. |
| A12 | Rotacao e gate implementados; confirmar alcance/alvo, exhaust e efeito. |
| A13 | Parcial: registro/manual, protecao de APIs e echo heuristico; correlacao confirmada e metadados reais pendentes. |
| A14 | Janela de dano e denominador corrigidos; validar mensagens reais. |
| A15 | Seletor de aliados integrado; lista por personagem e teste de magia direcionada/PvP pendentes. |
| A16 | Parcial: saves protegidos e schema basico/TimeSpell; esquema profundo de Heal/Attack pendente. |
| A17 | Parcial: abertura/restauracao de Supplies valida schema; legado nao numerico e migracao ainda precisam de aceite. |
| A18 | Parcial: loader/caixa revistos nos trechos ativos; verificar VFS e inicializacao real. |
| A19 | Parcial: correcoes de animacao/scan; medir polling ativo, FPS e latencia antes de alterar frequencias. |
| A20 | Filtragem antes do pathfinding implementada; benchmark e cache invalidavel pendentes. |
| A21 | Wildcard, veto sem side effect no score e empate implementados; teste de perfis sobrepostos e client pendente. |
| A22 | Parcial: retries por waypoint e limite opt-in; stuck, timeout temporal, backoff, travel e escadas pendentes. |
| A23 | Validacao de fonte e falha isolada implementadas; import de fonte externa nao implementado; sem sandbox. |
| A24 | Parcial: timestamps e persistencia protegidos; HUD incremental e estado confirmado pendentes. |
| A25 | Fora da expansao: nao ampliar Bug Map/exploracao de API nao documentada. |
| A26 | Parcial: InventoryGate integrado opt-in ao Looting, bags, stacks, pickup e equipamentos; outros produtores e teste em cliente pendentes. |
| A27 | BotServer permanece fora do bootstrap explicito; nenhuma rede nova. |
| A28 | Falhas parciais testadas com backend controlado, restauracao de backup anterior quando possivel; VFS real e atomicidade nao garantidos. |
| A29 | Parcial: validacao de fila, limites e callbacks; correlacao e operacao real pendentes. |
| A30 | Flags exclusivas e limpeza de sessao/perfil implementadas; validar rotas/retorno real. |

## Atualizacao e migracao sem perder dados

1. Com OTClient desligado, guarde copia local verificavel do diretorio da custom e perfis; nao publique dados pessoais.
2. Confirme `git status`. Preserve alteracoes locais e resolva conflitos conscientemente; nao use reset/force.
3. Atualize com `git pull origin main`. Nao apague profile_N, JSON ou .bak.
4. Execute `powershell -File tests/run_all.ps1 -Lua lua` a partir do checkout; opcionalmente `-Luac luac` para parse de arquivos Lua rastreados. Se usar LuaJIT, passe o executavel apropriado e verifique disponibilidade. O runner foi adicionado, mas nao executado pelo agente.
5. Abra um perfil de teste e verifique mensagens de erro. Os novos catalogos sao opt-in e usam storage existente. Shared gap comeca em zero, e HuntMetrics nao inicia sozinho.
6. Troque perfis Recovery apenas com seus toggles desligados e editores fechados. Salve snapshot antes de trocar; use restorePreviousProfile(true) quando necessario. Nao reutilize nomes sem confirmacao explicita de sobrescrita.
7. Em falha de leitura, preserve o original e use apenas restauracao conferida. Se backup tambem falhou, leia o diagnostico; nao suponha que o VFS seja atomico.

## Smoke test no cliente autorizado

- Boot, reload, logout/login e troca de personagem; tabs, fontes, botoes, foco, Esc, atalhos e janelas iguais ao baseline real.
- Recovery com regras de teste HP 69/70/71, MP 29/30/31, Kai sem mana ou cooldown, potion indisponivel, Cura/Fuga simultaneas; preserve o perfil real.
- Combo e Combo UP, alvo perdido, area insuficiente, prioridade opcional com intervalo medido, toggle de buff durante sequencia e PZ. Diferencie tentativa, echo e efeito do servidor.
- Friend Healer em aliado autorizado, fora do alcance/piso, party removida, item indisponivel e mana baixa; verifique PvP Safe e perfis Target sobrepostos.
- CaveBot perfil vazio/invalido, waypoint retry, pausa, retorno/refill/deposito, troca de perfil e cancelamento. Teste rotas conhecidas sem criar novos destinos.
- Loot com cap/space, abertura atrasada, desconexao e troca de perfil; verifique que nao fecha containers inesperados.
- Persista e reabra perfil de teste, exercite restaure com/sem confirmacao; falha de disco somente em ambiente descartavel.
- Compare screenshots reais e, se disponivel, CPU/FPS/frame time, scans/paths e latencia de Recovery em cenarios equivalentes.

## Pendencias que impedem aceite integral

A integracao completa dos produtores de inventario, UI de perfis/catalogo/Combo Tester, camadas compostas e troca contextual, recuperacao de stuck/travel avancada, revisao completa de OTUI e polling, fontes confirmadas de eventos e analytics completo nao estao concluidas. Nao copiar ou habilitar acervo externo sem verificacao de licenca/compatibilidade e necessidade demonstrada. Faltam checkout integral, LuaJIT/Lua 5.1, regressao de cliente autorizado, screenshots e medidas de desempenho; os testes isolados e hashes nao substituem esses gates. O GOAL original permanece aberto.

### Incremento de inventario

Com o personagem online, `Lancelloth.InventoryGate.setEnabled(true)` ativa a coordenacao cooperativa da sessao; `setEnabled(false)` retorna ao modo legado. Use primeiro em perfil de teste, pois movimentos de equipamento podem esperar uma reserva de loot. O gate nao substitui ACK de servidor nem coordena Cura/Fuga de emergencia. A UI e os switches existentes permanecem. Evidencias da setima rodada em TESTS.md.


### Oitava rodada — inventario e retry timing

A26: os waypoints de depositor, withdraw, inbox/depot withdraw, BuySupplies e SellAll agora cooperam com InventoryGate quando habilitado. Dropper adaptado sem carregamento automatico. A22: retry timeout/backoff opt-in, guardas de depot e destino de retirada. As 56 assertions novas e 131 reexecutadas passaram; consulte TESTS.md. As operacoes assincronas, coordenacao de todos os produtores legados e recuperacao automatica de stuck permanecem parciais. Interfaces adicionais, camadas/contexto de perfis, fontes confirmadas de eventos e analytics integral, benchmarking e revisao de UI continuam pendentes. Nao declarar novo PASS in-game apenas por aceite de checkpoint anterior.


### Nona rodada — controles Tools e TimeSpell

A24: HUD incremental com estimativas explicitas, limpeza de widgets e reset de prazos por sessao observada. Perfis Recovery: UI minima de listagem/save/apply/restore e composicao de snapshot Cura+Fuga, sem sobrescrever automaticamente; nome de contexto selecionado manualmente. Combo Tester: simulacao em UI nativa; Spell Registry e HuntMetrics: consultas e configuracao/controle opt-in pela mesma aba Tools. 125 assertions isoladas novas, 5 arquivos completos com parse e hash conferidos; bloco HUD conferido e exercitado. Detalhes e limitacoes em TESTS.md. A validacao visual no cliente desta rodada ainda nao foi realizada. A composicao dinamica/automatica de N camadas, fontes de kills/loot/consumo confirmadas, allies por personagem, stuck/travel avancado, integracao seletiva externa e revisao completa de polling/OTUI permanecem parciais ou pendentes. Nao declarar GOAL integralmente concluido.
