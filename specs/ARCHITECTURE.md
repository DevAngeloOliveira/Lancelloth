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

## Bridge opt-in (Fase 01)
cavebot.lua instala a API passivamente após as cargas legadas, sob pcall. Lancelloth.Runtime.start()/stop() operam somente na sessão do executor, sem persistência. start registra uma macro anônima de 50 ms e callbacks de HP percentual, mana bruta (inclui máximo) e posição, quando presentes; não registra novos callbacks a cada reinício. O callback nativo remove() de OTCv8 pode comparar a tabela de callbacks ao invés do wrapper individual, por isso não se depende de remoção: stop desativa a macro e torna callbacks inertes até o executor ser descartado. O OTCv8 upstream recria o executor em refresh/login e o limpa em logout.
Runtime.capabilities() distingue funções disponíveis; status().hooks distingue tentativas de registro bem sucedidas (não prova entrega do evento). status() retorna cópias dos contadores e tarefas; generation muda em logout, troca de identidade/mundo/personagem, retrocesso do relógio ou stop. Tarefas registradas são destruídas na mudança de sessão; listeners explícitos permanecem até off/offOwner ou descarte do executor. World pode ser nil, nunca usado como chave persistente aqui. Nenhum userdata é exposto nos snapshots. Não conectar ações de combate até validar ciclo de vida real e reforçar contratos de coordenação.
Referências nativas consultadas: https://github.com/OTCv8/otcv8-dev/blob/master/modules/game_bot/functions/callbacks.lua ; https://github.com/OTCv8/otcv8-dev/blob/master/modules/game_bot/functions/main.lua ; https://github.com/OTCv8/otcv8-dev/blob/master/modules/game_bot/executor.lua ; https://github.com/OTCv8/otcv8-dev/blob/master/modules/game_bot/bot.lua .

## Compatibilidade do relógio no executor OTCv8
- O executor OTCv8 expõe `now` em milissegundos e não inclui necessariamente `g_clock` no contexto dos scripts ([executor.lua](https://github.com/OTCv8/otcv8-dev/blob/master/modules/game_bot/executor.lua)). A bridge seleciona `g_clock.realMillis` se a chamada inicial retornar número finito; caso contrário usa uma função que lê `now` dinamicamente. A fonte não muda durante a instalação. `Runtime.capabilities().clockSource` identifica a fonte.
- O relógio `now` é atualizado pelo executor entre ciclos e pode não avançar durante um callback. Nessa modalidade, métricas de duração e orçamento temporal por handler não constituem profiling real; o limite de handlers permanece ativo. Não inferir desempenho a partir de tempos zerados.
- A inicialização distingue falhas de clock, sessão e macro. O fallback legado do Recovery permanece, e nenhuma alteração de interface, storage ou regras é necessária.
