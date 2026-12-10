# Integracao NDBO — lote inicial

Base: 7271a74124e0df94a81d42be16a672e782e6a549. Origem: custom ndbo(1).zip (1t.lua, 2travelui.lua, Apetesummun.lua, follow.lua, ATK_FOLLOW_INSTANTANEO_ESCADA(3).lua, scripts/home.lua, scripts/user.lua e scripts/htks.lua). Reimplementacao seletiva, sem copiar OTUI, assets, scripts de backup ou configuracoes de servidor.

## Uso
Tools > NDBO | Configurar: edite o JSON nativo, habilite enabled global e individual, informe magias, nomes exatos e IDs adequados ao servidor. Nenhum recurso inicia habilitado. NDBO | Viajar exige NPC configurado no alcance de dois SQMs, destino e CaveBot/TargetBot desligados. Dialogo hi/destino/yes e tentativa, nao confirmacao de viagem.

## Cobertura
- Regen duplo Big/Big/Resurrection com echo proprio dentro da janela de tentativa; suspenso se Cura nativa estiver ativa. Echo nao comprova efeito.
- Especial por HP e distancia do alvo atual, Super Speed por flags nativas haste/paralyze, treino por mana percentual.
- Pet por item e tres summons por nome/quantidade; ausencia visivel nao comprova ausencia real. Sem identificacao de ownership no servidor.
- Pocao de EXP por item e intervalo configurado; timer estimado apos tentativa, nao confirmacao do bonus.
- Follow de personagem/alvo no mesmo piso, somente com CaveBot e TargetBot desligados.
- Travel manual para NPC/destino configurado. Sem auto aprendizado ou garantia de chegada.
- Prioridade Recovery, Spell Registry e InventoryGate existentes. Storage novo; sem substituir perfis, arquivos de layout ou dados preexistentes.
- Macros e eventos adicionais sao limitados a um tick de 150 ms e um observador de echo; nenhum loop de 1 ms importado.

## Limites
Nao portados: travessia automatica de escadas/andares, evasao de boss, speed-drop heuristico, filtro Battle, auto party, sense avancado, delay macros, revidar, aprendizado de destinos, UI especifica dos novos recursos, variantes Bleach e diferencas completas de CaveBot/TargetBot. Mystic, buffs, Combo, stamina e bless ja possuem recursos nativos, mas equivalencia funcional com NDBO ainda exige auditoria. Nenhum servidor ou cliente foi executado nesta entrega. APIs conferidas nos repositorios Vithrax/vBot (main), OTCv8/otcv8-dev (master, inclusive default_configs/vBot_4.7) e na Lancelloth. Forks podem divergir. Licenca de redistribuicao do ZIP nao confirmada, portanto nenhuma copia literal do acervo foi incorporada.

## Validacao
Testes isolados em tests/ndbo_extensions_test.lua. Smoke test necessario no cliente autorizado: reload, UI Tools, todos os toggles desativados, cada recurso isolado, desconexao/troca de personagem, falhas de NPC/item, conflitos Recovery e Cave/Target. Nao declarar equivalencia integral.
