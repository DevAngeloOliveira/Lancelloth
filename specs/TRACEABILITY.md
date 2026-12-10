# Rastreabilidade

| Requisito | Implementação / evidência | Estado |
|---|---|---|
| CORE-EVT-02 | vBot/runtime_core.lua / tests/runtime_core_test.lua | 45 assertions locais aprovadas (suíte conjunta) |
| CORE-TICK-01/03/04 | vBot/runtime_core.lua / tests/runtime_core_test.lua | 45 assertions locais aprovadas; bridge pendente |
| CORE-FAIL-01/CORE-MEM-01 | Isolamento e contadores do runtime puro | Parcial |
| CORE-TICK-02 | Métricas agregadas; percentis reais pendentes | Parcial |
| CORE-LIFE-01/CORE-SESSION-01 | close/reset das primitivas; integração pendente | Parcial |
| CONST-UI-01/CONST-COMP-01/ROLL-01 | Entrega aditiva sem mudança em arquivos existentes | Verificação Git; cliente pendente |
| UI-ITEM-01/COMBAT-01 | Implementações legadas preservadas | Homologação pendente |
| Demais requisitos | Fases 02–09 e bridge 01 | Pendente |

## Evidência de execução — 2026-12-10
- Commit de código: 6248a507456b27ef7f620ee0aae7550ea9030873.
- LuaTeX 1.18.0 (texlua), execução isolada a partir da raiz de diretório contendo os dois arquivos publicados, com relógio injetado. Comando: texlua tests/runtime_core_test.lua.
- Resultado: PASS: 45 runtime core assertions; saída zero. Blobs Git verificados: runtime ad1835c9dcb41949cb8425f9ec1623964cd73b3d, teste 54488a04992694082905681003a3b7518711ab5b.
- Não é suíte integral, benchmark, LuaJIT real ou homologação OTClient. Nenhum callback nativo foi registrado, nenhum loader foi alterado. Ainda não há bridge, geração de sessão, capability registry ou percentis reais. O aging reduz starvation em cenário testado, não garante deadlines sob carga arbitrária.
