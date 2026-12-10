# Arquitetura-alvo incremental

Presentation (UI original) → engines existentes → coordenadores por recurso → Runtime Core → APIs nativas. StorageFacade e Telemetry são serviços transversais. Dependências síncronas explícitas são permitidas. EventBus é usado para notificações.

## ADRs
- ADR-001: runtime incremental, sem rewrite de UI ou engines.
- ADR-002: EventBus híbrido; entrega síncrona inicialmente, reentrância limitada, unsubscribe por token/dono.
- ADR-003: TickScheduler com intervalo por tarefa, prioridade, envelhecimento, orçamento cooperativo e sem catch-up em rajadas. Tick base de 50 ms é hipótese de integração; preservar timers legados.
- ADR-004: coordenação por domínio; Spell Registry e Inventory Gate permanecem bases, não um mutex global.
- ADR-005: storage facade antes de migração; manter IDs, schemas, backups e perfis atuais.
- ADR-006: capability detection por funções reais, sem presumir compatibilidade OTCR.
- ADR-007: contexto de sessão pequeno; geração invalida tarefas obsoletas. Não guardar userdata em storage.
- ADR-008: NDBO distribuído; consolidar duplicidades antes de migrar cada domínio.
- ADR-009: Monster Insights e tuning automático fora da primeira entrega.
- ADR-010: fundação pura sem loader ativo até testes e bridge nativa validados.

## Contratos iniciais
runtimeCore.newEventBus({onError=fn, maxDepth=n}); on(event, owner, handler, priority), off(token), offOwner(owner), emit(event,payload), close(). Emissão síncrona; listeners adicionados durante emissão só entram na próxima emissão; removidos antes de chamada são ignorados; erro isolado; profundidade limitada.

runtimeCore.newScheduler({clock=fn, budgetMs=n, maxHandlers=n, agingMs=n, onError=fn}); register(id,{interval,priority,handler}), unregister(id), tick(), reset(), snapshot(), close(). Clock monotônico em ms injetado. Primeiro despacho após intervalo; máximo uma execução por tarefa por tick; atrasos não acumulam execuções. Orçamento cooperativo não interrompe callbacks já iniciados. Falha desativa tarefa até registro explícito; métricas agregadas limitadas, sem histórico infinito. Nenhuma macro nativa na fundação.
