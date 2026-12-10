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

## Segundo incremento (port direto e adaptado)
- Copiados os marcadores de viagem, classificacao Sense, scan de efeitos, IDs de escadas e logica de party do ZIP autorizado pelo usuario. Sem importar layouts nem substituir funcoes globais.
- Auto Escadas por tecla/IDs da origem, com use opcional; follow entre pisos apenas quando evento confirma mudanca do alvo em tile conhecido. Desvio de efeito 2132 por passo adjacente seguro; ambos exigem Cave/Target desligados.
- Party por lider e lista de nomes separados por virgula, compartilhamento opcional; sem convites por mensagem arbitraria.
- Travel learn por NPC cadastrado, proximo, e mundo conhecido; catalogo separado, selecao manual.
- Sense manual com resultado textual recente, sem HUD grafico; Filtro Battle usa checkboxes nativos. schedulerMs limita apenas o tick NDBO (150–1000ms).
- Nenhum OTUI alterado. Novos recursos automaticos opt-in. Testes de helpers escritos, sem execucao integral ou validacao do cliente nesta rodada. Variantes, navegacao por jump/kunai, filtros especiais, UI grafica e auditoria completa Cave/Target continuam pendentes.

## Terceiro incremento — painel nativo, Sense e travessia
- Painel de configuracao separado com 17 paginas, checkboxes e editores nativos, validacao antes de salvar, descarte explicito e JSON avancado preservado. Novo OTUI isolado utiliza MainWindow e estilos Lb existentes. Nenhum OTUI anterior substituido.
- Sense: automacao opcional e label nativa no mapa com direcao/distancia/SQM confirmado na mensagem, expira em cinco segundos; sem textura externa, sem substituir onGeometryChange. Nao e replica grafica pixel a pixel do HUD da NDBO.
- Travessia: IDs 1948,595,1067,1080,386, item 1111, skip/jump up/jump down da origem follow.lua. Opt-in, tentativa somente apos transicao observada; exige Cave/Target desligados. O ID de item/magias deve ser confirmado no servidor. Sem alegar que todos os obstaculos sao suportados.
- CaveBot: revisao pontual de cavebot/follow.lua (duplicata OpenDoors, sem suporte a chave), buy_supplies.lua (sete slots legados; mantido Supplies.getItemsData nativo), travel.lua (mesmo fluxo, sem confirmacao). Nao substituir esses arquivos por versoes antigas. Auditoria dos demais arquivos segue pendente.
- Teste puro de aplicacao de secao adicionado. Sem homologacao do cliente ou execucao integral de testes.
