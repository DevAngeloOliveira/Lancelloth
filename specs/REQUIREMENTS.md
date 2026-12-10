# Requisitos e aceite

| ID | Requisito / aceite |
|---|---|
| CONST-UI-01 | Preservar UI/OTUI original; comparação de capturas e contratos de widgets no cliente. |
| CONST-COMP-01 | Storage legado carrega sem perda; fixtures e rollback. |
| CORE-EVT-01 | Eventos nativos preferidos quando comprovados; bridge validada por callback. |
| CORE-EVT-02 | EventBus permite unsubscribe, isolamento de erro, alteração segura da lista e limite de reentrância. |
| CORE-TICK-01 | Scheduler com intervalo/prioridade individual e coexistência legada; nenhum cast duplicado. |
| CORE-TICK-02 | Medir duração e atraso por handler; p50/p95/p99 em cliente real. |
| CORE-TICK-03 | Orçamento cooperativo e aging; teste de tarefas atrasadas sob carga. |
| CORE-TICK-04 | Sem catch-up em rajadas após atraso/relog. |
| CORE-LIFE-01 | Instalação/reload/encerramento idempotentes; sem listeners órfãos. |
| CORE-SESSION-01 | Invalidar estado da sessão anterior; testar troca de mundo/personagem/relog. |
| CORE-CAP-01 | Verificar funções/callbacks reais antes de habilitar feature. |
| CORE-FAIL-01 | Falhas isoladas; módulo opcional não derruba loader. |
| CORE-MEM-01 | Caches, filas e históricos limitados. |
| CORE-ACT-01 | Um emissor efetivo por recurso após migração. |
| CORE-ACT-02 | Distinguir tentativa/ACK/rejeição/timeout; não inferir efeito de retorno nil. |
| CORE-ACT-03 | Revalidar antes de despacho, rejeitar contexto obsoleto. |
| REC-01 | Recovery Engine preserva prioridades, Mystic/Fuga/regen e regras. |
| REC-PERF-01 | Hipótese p95 <=75 ms do evento observado até tentativa; medir no cliente. |
| SPELL-META-01 | Metadados configurados, observados e inferidos com proveniência. |
| SPELL-META-02 | Drenagem externa de chakra não atribuída automaticamente à magia. |
| COMBAT-01 | Preservar Combo UP: três outros jogadores visíveis no piso ou condição legada de monstros. |
| TARGET-01 | Filtros eliminatórios, score, estabilidade e reachability. |
| MOVE-01 | Coordenação de intenções de movimento sem produtores concorrentes. |
| LOOT-01 | Identidade/generation e descarte de callbacks obsoletos. |
| LOOT-02 | Fila O(1) amortizado, BFS O(V+E); benchmark distinto. |
| STORE-01 | Fachada equivalente ao backend legado antes de migração. |
| STORE-02 | Schema versionado, backups, recuperação explícita, downgrade. |
| UI-ITEM-01 | BotItem para itens quando suportado; manter IDs e regras, inclusive arma distância/perto. |
| UI-ANCHOR-01 | Verificar ciclos de âncoras nos layouts alterados. |
| NDBO-01 | Distribuir features em Main/HP/Combo/Scripts/Cave/Target; sem nova aba ou central. |
| NDBO-02 | Consolidar duplicados, registrar origem e testar compatibilidade antes de portar. |
| TEST-01 | Teste de contrato legado/novo e homologação separada. |
| ROLL-01 | Reversão seletiva de cada migração, sem reescrever histórico. |
