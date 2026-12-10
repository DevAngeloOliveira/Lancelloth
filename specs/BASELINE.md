# Baseline — 2026-12-10

- Lancelloth: 7797196a727651882b3eaefa0ac813a5b1f6349b (main), vBot/version.txt = 4.7; árvore Git não truncada: 140 arquivos Lua, 25 OTUI, 37 scripts *_test.lua. Contagens incluem todos os blobs correspondentes.
- nExBot: 19632d414405e0e9087a11492e39274b14bdfa2d (main observada).
- Referências de código verificadas: [scheduler](https://github.com/mCodex/nExBot/blob/19632d414405e0e9087a11492e39274b14bdfa2d/core/unified_tick.lua), [event bus](https://github.com/mCodex/nExBot/blob/19632d414405e0e9087a11492e39274b14bdfa2d/core/event_bus.lua), [loader](https://github.com/mCodex/nExBot/blob/19632d414405e0e9087a11492e39274b14bdfa2d/_Loader.lua).
- O scheduler upstream usa macro de 50 ms e intervalos por handler. EventBus usa emissão síncrona protegida, fila opcional e callbacks nativos. Loader divide categorias e protege cargas. Não copiar dependências implicitamente.
- README upstream declara MIT; confirmar arquivo/avisos aplicáveis antes de copiar código. Fundação desta entrega é implementação independente.
- Baseline funcional: hp.lua, vBot/ingame_editor.lua, vBot/main.lua, cavebot/, targetbot/, vBot/spell_registry.lua, recovery_engine.lua, inventory_gate.lua, lancelloth_store.lua, auxiliary_runtime.lua e adaptadores NDBO existentes. Contratos específicos descritos em docs/API.md; documentação histórica não substitui testes atuais.
- Capturas de tela, censo integral de callbacks/macros e profiling real ainda pendentes. Não há medição de CPU, latência, estabilidade ou regressão visual nesta etapa. Checkout direto indisponível (DNS); não declarar suíte completa executada.
