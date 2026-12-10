# Roadmap

Cada fase tem testes, documentação, verificação de equivalência, validação no cliente quando necessária e rollback.
- 00 — baseline, constituição, inventário, fixtures e profiling inicial.
- 01 — fundação: EventBus, scheduler, lifecycle, contexto, capacidades, telemetria. Primeiro módulo puro, depois bridge opt-in.
- 02 — Recovery: consolidar regen/Mystic/Fuga; evento de HP/chakra; medir latência.
- 03 — Combat: Combo/UP/especiais, metadados, arbitragem e limites de cast.
- 04 — Navigation: consolidar Follow, Jump, Kunai, escadas, CaveBot; MovementCoordinator.
- 05 — Targeting: cache de criaturas, score, AttackStateMachine, reachability.
- 06 — Inventory/Loot: evoluir gate, equipamentos, containers, fila e correlação.
- 07 — Utilidades: Party, Travel, Sense, Pet, Summons; retirar painel NDBO após equivalência e migração. Consolidar duplicados de cada domínio antes da sua fase.
- 08 — Persistência: StorageFacade, isolamento, schemas, migrações.
- 09 — Homologação integral: LuaJIT, cliente real, perfis, reconnect, carga, regressão visual.

Gate atual: instalação passiva da bridge homologada qualitativamente pelo usuário; piloto Recovery com eventos e fallback compartilhado em homologação. Preservar UI e regras; confirmar callbacks e ações em cliente real antes de avançar. Não prometer 75 ms nem CPU sem profiling.
