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

## Incremento bridge opt-in
- CORE-LIFE-01/CORE-SESSION-01: runtime_bridge.lua, tests/runtime_bridge_test.lua — ciclo start/stop idempotente, descarte de tarefas em troca de sessão/clock, callbacks inertes quando parado; cliente real pendente.
- CORE-CAP-01/CORE-EVT-01: presença de APIs, registro protegido e eventos HP/mana/posição; integração de engines pendente.
- CORE-TICK-01: driver anônimo de 50 ms somente por opt-in. Nenhum executor legado migrado.
- CORE-TICK-02: contadores e métricas agregadas disponíveis, percentis e baseline real pendentes.
- CONST-UI-01/CONST-COMP-01: sem mudanças OTUI/storage/hotkeys ou executores existentes; cavebot.lua recebeu apenas inicialização opcional protegida.
- ROLL-01: não chamar start; stop torna bridge inerte; revert seletivo deste commit elimina a instalação.
- Verificação local: texlua tests/runtime_core_test.lua (45 assertions) e texlua tests/runtime_bridge_test.lua (46 assertions). Blobs locais: core ad1835c9dcb41949cb8425f9ec1623964cd73b3d, teste core 54488a04992694082905681003a3b7518711ab5b, bridge d79969105ef914b805bfb7502704a0eca2d1ef4b, teste bridge c613f9f09491e5c05a7d5fba10d37a5325631b36. Verificar correspondência remota antes de atribuir resultados ao commit.
- Limites: sem checkout completo (DNS), sem LuaJIT/OTClient, nenhuma ação nativa testada. Testes com relógio e fronteiras de cliente injetados. Callback registrado não comprova entrega real. Sem garantia de performance.

## Recovery — piloto de eventos (Fase 02)
- Homologação do incremento anterior: usuário relatou inicialização normal, sem lag/crash perceptível, e mais rápida. É observação qualitativa da instalação passiva, não benchmark nem validação de callbacks ativos.
- REC-01/CORE-EVT-01/CORE-ACT-01: hp.lua mantém lbRunRecovery e regras existentes, Fuga antes de Cura. Eventos de HP/mana marcam trabalho para tarefa de 50 ms; macros de 100/500 ms permanecem fallback e compartilham gate de despacho. Intervalos mínimos de tentativa preservados por recurso; avaliação pode antecipar quando nenhum recurso foi tentado recentemente. Nenhuma ação diretamente em callback nativo.
- Recovery.setEventDriven(false) desativa tarefa e listeners do Recovery, mantendo fallback. Runtime compartilhado pode permanecer ativo; Runtime.stop() desliga a bridge. Nenhuma UI, schema, configuração de regra ou produtor NDBO alterado. Se API não estiver disponível, fallback permanece.
- tests/recovery_dispatch_test.lua: texlua, PASS: 33 recovery dispatch assertions, relógio e executor injetados. Blobs testados: recovery_dispatch.lua 77c463c6756fb7388ae0b7c1868e0d4f51626de4; teste 6cc53a57b7fcd253c548160c65c33656d04c2610. A integração hp.lua ainda necessita validação real; nenhum benchmark ou suíte integral.
- REC-PERF-01 e consolidação Regen Duplo/Mystic, arbitration entre domínios e feedback de servidor continuam pendentes. eventStatus expõe contadores de avaliações e tentativas, não casts confirmados nem percentis.

## Recovery — Regen Duplo
- Usuário informou que testou e validou o piloto de eventos f6af7b4 no seu OT; relato qualitativo, sem métricas.
- REC-01/NDBO-01: HP > Curas > Regen Duplo é o novo editor de uma única função (widgets nativos existentes). Recovery Dispatch Gate e lbRunRecovery são os responsáveis; Fuga tem prioridade, Regen Duplo preserva política anterior de pausa quando Cura convencional ligada.
- NDBO-02: origem observada no ZIP custom ndbo(2).zip, scripts/user.lua, sequência Big, Big, Resurrection, HP <=99 e eco. Preservados parâmetros e guardas da adaptação anterior (300 ms retry, 2 s janela de eco, 5 s estabilização, delays configuráveis). Eco não comprova efeito do servidor.
- Migração: lancellothRecoveryRegenV1 copia configuração válida e estado efetivo (master AND regen.enabled), preserva original. Edição futura independente do master; JSON legado não altera novo perfil. Em falha de instalação, executor legado não perde autoridade. O editor geral NDBO omite Regen quando a integração está instalada.
- Teste puro: texlua tests/recovery_regen_test.lua, PASS: 42 dual regen assertions. Blobs locais conferidos com a árvore antes de publicar; teste não cobre UI, cliente ou suíte integral. Mystic e coordenação cross-domain ainda pendentes.

## Hotfix — ambiente nativo de relógio
- Usuário reportou aviso Recovery event fallback: required API unavailable, hp.lua:2111. Diagnóstico: bridge exigia g_clock.realMillis, mas executor OTCv8 usa now e pode omitir g_clock; causa provável confirmada no código upstream e reproduzida no ambiente de teste sem g_clock, não inspecionada diretamente no cliente do usuário.
- CORE-CAP-01/CORE-TICK-01: fallback explícito para now em runtime_bridge.lua e diagnóstico separado por API. Mantido o clock nativo quando válido. REC-01: sem alteração de regras nem do fallback existente.
- Executado localmente com texlua tests/runtime_native_clock_test.lua: PASS: 35 native clock assertions. Fronteiras nativas injetadas, runtime_core e runtime_bridge reais. Blobs: core ad1835c9dcb41949cb8425f9ec1623964cd73b3d, bridge 84393de3cf433c808dacf2f12b0138936d2d993c, teste dc0bf3d0a51ac20df1899cc875445c6cd1cd101c. Cliente real e suíte integral ainda pendentes. Métricas temporais de handler podem ser imprecisas usando now.

## Auto Bless — consolidação de utilidades
- Usuário confirmou que o hotfix de relógio iniciou sem erro no OT; confirmação qualitativa, sem medição de latência.
- CORE-ACT-01/NDBO-01: removido despacho incondicional do Main; Auto Bless de Scripts > Utilidades é o único proprietário. Alteração deliberada: desligado significa nenhum !bless automático, inclusive na inicialização. Mantido settings.bless e checkbox nativo (default false).
- Controlador espera 2 s após início de sessão/ativação, exige duas leituras válidas de máscara zero separadas por >=500 ms; máscara positiva indica presença de alguma blessing, não prova conjunto completo. Estado desconhecido não autoriza compra. Uma tentativa pendente por vez, janela de confirmação 3 s; timeout/falha avisa uma vez e não reenvia até novo ciclo de ativação/sessão ou nova perda após máscara positiva. Resposta textual conhecida indica relato do servidor, não prova máscara. Sem estado persistente novo.
- tests/auto_bless_test.lua executado com texlua: PASS: 30 auto bless assertions; blobs locais 27e36a01eb53805219f94d16414b31887e0bcacd e 0aa5b925fd4ac4262eaca3222e88b3103748a091, conferidos na árvore publicada. Fronteiras simuladas; UI, resposta do servidor, máscara específica do OT e suíte integral não homologadas.
- Rollback: revert seletivo do commit; não há migração de storage. Se módulo não carregar, aviso explícito e nenhuma compra duplicada.

## Recovery — política Mystic integrada
- REC-01/CORE-ACT-01: Manashield full preserva switch/hotkey, quatro chaves existentes (vidaa/manaas/manaa/vidas) e regras de decisão. Publica política de leitura quando módulo e macro.isOn disponíveis. Recovery assume o despacho somente com gate, provider e Spell Registry disponíveis; caso contrário a macro original executa como antes. Nenhum OTUI ou schema alterado.
- Ordem no executor: Fuga, Cura convencional, Mystic (Defense/Kai), Regen Duplo quando Cura desligada. Mystic avalia HP/chakra percentual e estado booleano do escudo. Em baixa mana com escudo mantém tentativa de Defense antes de Kai; se a primeira não for elegível no Registry, a segunda pode ser escolhida. Um despacho por ciclo; sem segunda tentativa após despacho inconclusivo. Nenhuma semântica de toggle do servidor presumida.
- Fonte mystic_recovery não entra na lista de fontes deferidas da API Spells, evitando recursão da prévia. O hasEligibleSpell já inclui o provider, de modo que a proteção existente de prioridade sobre Combo/Buff etc. funciona quando sharedGap positivo; não se altera o default zero nem se habilita um gap arbitrário. Coordenação integral de outros produtores continua pendente.
- Verificação local efetiva: texlua tests/mystic_policy_test.lua (PASS: 29 Mystic policy assertions), blobs 2f945c214c0497c2a987b9b11c0ae906216df81c e 849195466480482bc5bb9e13fd888833eda8cda5. Teste puro, não cobre loader, UI, dispatch nativo ou suite integral; homologar as quatro condições em cliente real, com Cura/Fuga e Combo simultâneos. Rollback: revert seletivo deste commit; nenhuma migração de configuração.

## Combat — primeiro incremento de arbitragem
- CORE-ACT-01/03, REC-01: Spell Registry continua autoridade de dispatch. Política session-local por valor de now, bloqueia nova tentativa da mesma fórmula normalizada no mesmo ciclo e fontes deferidas (combo, combo_up, buff, friend_healer, anti_paralyze, manashield) quando Recovery pode avaliar e tem ação elegível, ou já reservou uma tentativa nesse ciclo. Sem gap global novo; magias diferentes não são bloqueadas apenas por pertencerem ao mesmo ciclo. Reserva local antes do envio, não confirmação de servidor.
- Recovery.hasDispatchableSpell usa janela do gate para evitar bloquear Combo durante o intervalo de espera do Recovery. A prévia ainda usa lbRunRecovery; não faz cast. API.setPriorityEnabled(false) retorna ao caminho anterior (incluindo sharedGap opcional); rollback seletivo sem storage.
- Buffs adiam um passo por até 2 s diante de motivos transitórios da arbitragem, sem avanço prematuro; reancoram offsets após adiamento para evitar rajadas. Depois do limite, preservam política de avançar. Configuração/rotinas Combo e Combo UP, inclusive três outros jogadores ou condição de monstros, permanecem intactas. Não foram migradas fontes diretas fora do Registry.
- Teste executado: texlua tests/spell_arbitration_test.lua, PASS: 30 spell arbitration assertions. Blobs locais verificados na árvore: módulo 4d03f50f4e652fb827f2aeb070ac1f5b427b1369, teste bcfc4e487272db5c87b1aae1b86ef63febc6224f. Cobertura pura, sem homologação do wiring hp/vlib, gate modificado, sequência real de Buffs, servidor ou suíte integral; nenhuma melhoria de latência garantida.

## Combat — integração de Especiais (primeiro recorte)
- NDBO-01/02, CORE-ACT-01/03: botão Especiais no painel Combo, editor nativo de uma função. Migra o adaptador existente (uma fórmula, HP alvo, alcance, cooldown), não todo o sistema de múltiplas regras/perfis de scripts/home.lua do ZIP. Preserva estado efetivo master AND special.enabled e configuração antiga; novas configurações desligadas. Novo storage independente lancellothCombatSpecialV1.
- Executor de 150 ms independente dos toggles de Combo/UP, verifica sessão, PZ, alvo, piso e alcance; cooldown local reservado somente quando elegível e antes do despacho. Fonte ndbo_special deferida pelo Spell Registry e avaliação de Recovery, sem alteração de rotação/intervalo do Combo. Não presume sucesso do servidor. O adaptador anterior perde autoridade e seção do editor quando ComboSpecial instalado. Não há migração de lista de especiais do ZIP nem garantia de precedência sobre Combo. Novas regras de prioridade e mudança de config exigem homologação.
- Teste executado: texlua tests/combat_special_test.lua: PASS: 38 combat special assertions. Blobs Git locais combat_special.lua c5a3f7176e702c17858ed7cfcc34a1f0cabd0403, teste f52109bf7d22f25717bb555f26a1adcf50566149; conferidos na árvore antes de atualizar a ref. Teste puro com fronteiras injetadas. Wiring, layout do Combo, arbitragem modificada, suíte integral e servidor ainda pendentes. Checkout direto indisponível por DNS.
- Rollback: revert seletivo e configuração antiga preservada; ajustes posteriores no novo editor não são sincronizados de volta automaticamente. Metadados aprendidos continuam diagnóstico/simulação; live gating por evidência e lista de especiais ainda pendentes.

## Combat — custos manuais de chakra percentual
- SPELL-META-01/02, CORE-ACT-03: correção do contrato do Registry. O campo manaCostPercent já salvo no Combo Lab não participava da elegibilidade real. Agora, com custo positivo, compara manapercent válido (0–100) e bloqueia se desconhecido/insuficiente. Custo absoluto legado permanece independente; ambos configurados exigem ambos. Sem escrita nova, schema, cooldown, regra de rotação ou UI alterados. Metadados aprendidos não alimentam live gating. Rollback seletivo deste commit.
- Execução local real em texlua: 54 assertions do gate percentual e 22 do adapter. Por DNS indisponível, executados trechos exatos do Registry (helpers/validator e M.new; simulador M.resolve/M.plan omitidos por não serem alterados) e de API.canAttempt (sem carregar toda vlib). Conferência dos trechos ASCII FNV-1a 32-bit: Registry 6087 bytes/2071238957, adapter 1433 bytes/3719553475; testes com hashes de blobs c923a4d921095c5ab4bf41c7faaec1011924d194 e 91f5220131f421dcebedfbd141407068796ee5c0. Fronteiras do cliente simuladas; não suíte integral nem homologação real.

## Especiais — unidade de cooldown no editor
- Campo `Cooldown (s)` somente na seção Especiais (editor integrado e fallback NDBO). Aceita segundos inteiros e decimais com ponto ou vírgula, até três casas, dentro dos limites existentes 0,15–3600 s. Conversão na apresentação e entrada; `cooldownMs`, JSON legado, storage e executor permanecem em ms, sem migração. Dirty check usa a mesma conversão; outras seções preservadas.
- Executado `texlua tests/special_seconds_test.lua`: 32 assertions aprovadas, com módulo de configuração real e widgets simulados. Blobs verificados: UI e85fab5c6cfe7f696e89984720278bff52162a2a, teste 160da6a822e505cdf883735319a95bdbdec4f16e, motor c5a3f7176e702c17858ed7cfcc34a1f0cabd0403. Homologação visual no cliente real pendente.

## Travel System V2 — Tools
- Código de Travel System V2 fornecido pelo usuário (origem indicada no cabeçalho original: Guzma Scripts; licença não informada), incorporado conforme solicitação. Título visível `Travel System -{LANCELLOTH}-`, aba Tools e publicação de ownership após instalação. Preservados layout, múltiplos NPCs, Auto Learn, storage.travelSystemV2, sequência hi/cidade/yes e temporizações do arquivo fornecido.
- Loader protegido antes da NDBO; com instalação bem-sucedida, ocultados seção Travel e botões Viajar/Destinos antigos e suspensos seu aprendizado/diálogo. Dados antigos NDBO preservados, sem migração automática entre schemas. CaveBot.Extensions.Travel e ações de rota intocados; não há coordenação nova entre diálogo manual e rotas automáticas.
- Validação local: texlua loadfile, sintaxe de travel_system.lua aprovada; blob esperado 2f0be8569e2a226235158437b0802f1f5d6cf86f conferido antes do push. Não houve homologação de UI, diálogo, callbacks ou suíte integral. Rollback: revert seletivo do commit.

## Combat — Especiais V2 por perfil
- Referência funcional: home.lua da NDBO fornecido pelo usuário, funções refreshSpecialList/getReadySpecialAttempt e perfil de 10 slots. Implementação própria sobre Combo da Lancelloth; não copia dispatcher nem CATCH ativo. COMBAT-01/NDBO-01/02: até 32 regras distintas por slot de Combo, ativação individual, edição/remoção/reordenação, seleção jogador/monstro/ambos, HP/range/cooldown em segundos na UI, rotação de uma tentativa por avaliação. Sem segundo seletor ou mudança na rotação Combo/UP. Perfis de Recovery continuam separados.
- Novo catálogo lancellothCombatSpecialV2: migração única da configuração V1 efetiva para slot ativo, preservando V1 e NDBO. Outros slots vazios; deadlines por fórmula normalizada não persistem e não são zerados por troca/edição de perfil. Proteção de sessão 5 s. A mesma fórmula não pode se repetir no mesmo slot. O botão e executor V1 são fallback de instalação; ownership V2 impede a execução NDBO. Escopo de persistência segue os perfis Combo existentes, sem novo isolamento por mundo/personagem. A prioridade existente de Recovery e Spell Registry é respeitada; cooldown reservado na tentativa, não na confirmação do servidor. Não há catch, eco alternativo ou flood por regra neste incremento.
- Teste local real: texlua tests/combat_special_list_test.lua, PASS: 44 special list assertions. Blobs verificados: b960e23d84212fc8bceb9dac580b3a4e4ce5cf8d e 82a6c39bb464a99aeab4da090dd011dbc62502e0. UI e wiring não executados; DNS impede checkout integral. Homologar modal, perfil, cooldown e alvo no cliente. Rollback seletivo preserva V1; mudanças novas não retropropagam.
