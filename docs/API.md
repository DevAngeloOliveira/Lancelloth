# Catálogo de APIs e Módulos — Lancelloth

## 1. Namespace `Lancelloth` e Persistência
- **`vBot/lancelloth_store.lua`**:
  - `Store.new(opts)` -> instância de persistência com `.bak` rotativo, validação `isValid` e conferência por releitura.
  - `Store:load()`, `Store:save(data)`, `Store:inspect()`, `Store:restoreBackup(confirmed)`.
- **`vBot/store_gresources.lua`**:
  - Adaptador de filesystem para `g_resources` (`readFileContents`, `writeFileContents`, `fileExists`, `makeDir`, etc.).
- **`vBot/configs.lua`**:
  - `Lancelloth.store`, `Lancelloth.openError`, `Lancelloth.restoreConfig(file, confirmed)`.
  - `vBotConfigSave(file)` (`"supply"`, `"heal"`, `"atk"`).
- **`vBot/supplies_config.lua`**:
  - Validação de `Supplies.json` (`isValidConfig`, `checkPair`, `newInvalidPairs` com `Min <= Max`).
- **`vBot/botconfig_status.lua` & `vBot/botconfig_save.lua`**:
  - Gerenciamento de status e backup isolado em `lancelloth_bak/` para perfis de CaveBot e TargetBot.
- **`vBot/curas_config.lua`**:
  - Validação e cópia de segurança para `storage.healbot` e `storage.healbot2`.

## 2. Biblioteca Principal (`vBot/vlib.lua`)
- `vBot.isUsing`: flag de controle de uso de item/ação.
- `cast(spell, delay)`, `canCast(spell, ignoreLocks, ignoreExhaust)`, `getSpellData(spell)`, `getSpellCoolDown(spell)`.

## 3. Motores Existentes (`cavebot/` e `targetbot/`)
- `CaveBot`: `setOn`, `setOff`, `gotoLabel`, `delay`, `allowCaveBot`, `isOn`, etc.
- `TargetBot`: `setOn`, `setOff`, `isOn`, `luring`, etc.

*(Este catálogo será expandido conforme as correções e o módulo puro de Recovery/Fuga forem implementados.)*


## 4. Recovery ativo (Cura/Fuga)

- `Lancelloth.Recovery.isEnabled(panelName)`, `enable(panelName)`, `disable(panelName)`: painel `healbot` (padrao) ou `healbot2` (Fuga). Configuracao bloqueada/invalida retorna false e nao e modificada.
- `Lancelloth.Recovery.getRules(panelName, kind)`: listas existentes; `kind` = `spells`/`items` (aliases `spellTable`/`itemTable`), omitido retorna ambas. As tabelas sao referencias ao storage; nao modificar diretamente sem validacao.
- `Lancelloth.Recovery.applyMysticPreset(panelName)`: opt-in; adiciona apenas magias ausentes (Kai MP <=30%, Defense HP <=70%), sem ligar o painel. Regras existentes sao preservadas. O overload com tabela opera sobre a tabela fornecida.
- `Lancelloth.Recovery.setRuleTiming(panelName, kind, index, cooldownMs, manaCost)`: atualiza uma regra existente por indice inteiro, valida antes de alterar e aciona o mecanismo de backup/feedback do painel. `nil` conserva campo anterior; cooldown 0 remove a restricao manual. Mana cost aplica-se a magias. Retorna true ou false, motivo.
- `Lancelloth.recoveryEngine.newAttemptTracker()`: estado apenas de sessao, separado por personagem/mundo quando a API estiver disponivel. `sync(session,time)`, `record(rule,time)`, `isCoolingDown(rule,time)`, `reset()`. Tempo em ms; cooldown manual e limite entre tentativas, nao confirmacao do servidor.
- Fuga tem precedencia sobre Cura dentro do mesmo recurso. Ciclos de 100ms (magia) e 500ms (item). Nao ha ainda arbitro global com Combo/TimeSpell/acoes manuais; cooldown desconhecido continua dependente da capacidade do cliente.
- HealBot/AttackBot legados continuam fora do bootstrap explicito. Seus setters aceitam indices inteiros 1–5 (ou texto numerico equivalente), rejeitam argumentos invalidos. Nao ativar simultaneamente para usar a API.

Exemplo de configuracao (valores de cooldown/custo devem vir de medicao real; sem valores padrao inventados):

```lua
local rules = Lancelloth.Recovery.applyMysticPreset("healbot")
-- Encontre o indice da magia desejada nas regras existentes.
-- Lancelloth.Recovery.setRuleTiming("healbot", "spells", indice, cooldownMedido, custoConhecido)
```


## 5. Navegacao e targeting (terceira rodada)

- `CaveBot.setRetryLimit(actionName, limit)`: define um limite de retries adicional, por nome de acao registrada, apenas na sessao atual. Inteiro positivo; zero remove o override e restaura o comportamento legado. Retorna true ou false, motivo. O limite e a quantidade de novas tentativas permitidas depois da tentativa inicial; ao exceder, pausa CaveBot e emite aviso. Nenhum limite e aplicado automaticamente. Nao confundir retries com segundos ou timeout.
- `TargetBot.Creature.buildRegex(name)`: nomes separados por virgula, case-insensitive via lower, `*` (qualquer sequencia) e `?` (zero ou um caractere, semantica legada). Escapa outros metacaracteres. Retorna regex ou nil. Regex explicita existente e preservada ate edicao do nome.
- `TargetBot.Looting.resetRuntime()`: limpa fila, esperas, marcadores de container e invalida callbacks agendados da sessao. Nao fecha containers. Chamado na troca de perfil e quando a sessao fica indisponivel.

## 6. Perfis nomeados de Recovery (opt-in)

O modulo `vBot/recovery_profiles.lua` conserva snapshots de Cura/Potion e Fuga por mundo/personagem dentro de `storage.lancellothRecoveryProfiles` (versao 1). Nao converte ou substitui os dados legados automaticamente. O framework continua responsavel por persistir storage; nenhum arquivo de perfil e regravado diretamente pelo modulo.

- `Lancelloth.Recovery.saveProfile(name, overwrite, worldName)`: copia as regras atuais, incluindo metadados e ordem. Sobrescrita exige `overwrite == true`. Feche os editores primeiro.
- `Lancelloth.Recovery.listProfiles(worldName)`: nomes ordenados, erro (nil em sucesso), ultimo nome carregado (se houver).
- `Lancelloth.Recovery.getActiveProfile(worldName)`: ultimo perfil nomeado carregado nesta catalogacao. Edicoes posteriores no painel nao atualizam automaticamente o snapshot salvo.
- `Lancelloth.Recovery.setActiveProfile(name, confirmed, worldName)`: exige confirmacao true, Cura/Potion/Fuga desligadas e editores fechados. Valida as regras, guarda snapshot anterior e aplica copia independente. Nunca liga automacoes. Retorna true ou false, motivo; se a UI falhar apos aplicar, retorna true com aviso de recarga.
- `Lancelloth.Recovery.restorePreviousProfile(confirmed, worldName)`: restaura a configuracao anterior, nas mesmas condicoes de seguranca; a troca e reversivel.
- Se `g_game.getWorldName()` nao estiver disponivel, informe explicitamente o mundo real em `worldName`; se estiver disponivel, um valor divergente e recusado. A API exige personagem online.
- Escopo: catalogo manual, API apenas. Nao ha troca automatica por personagem/contexto, seletor visual, combinacao de camadas ou autosave de perfil. O backup do painel existente continua sendo chamado depois da ativacao; o modulo nao garante flush do storage em disco.

Exemplo (depois de configurar as regras e fechar os editores):

```lua
local R = Lancelloth.Recovery
R.saveProfile("Farm")
-- Desligue Cura, Potion e Fuga antes de trocar.
R.setActiveProfile("Farm", true)
R.restorePreviousProfile(true)
```


## 8. Spell Registry, Combo Tester e Buff (quarta rodada)

`vBot/spell_registry.lua` contem o registro manual de magias e simulador puro. `vBot/vlib.lua` publica `Lancelloth.Spells` quando o modulo esta disponivel.

- `Spells.configure(spell, metadata)`: substitui os metadados de uma magia no catalogo do personagem/mundo atual; campos opcionais `manaCost`, `cooldownMs`, `group`, `groupCooldownMs`, `range`, `kind`. Valores numericos finitos e nao negativos. `groupCooldownMs` exige `group`. Campos desconhecidos sao recusados. Use apenas dados verificados no servidor; `range` e `kind` sao descritivos, nao aplicam validacao de distancia/tipo. Sem API de mundo, configuracao persistente e recusada; tentativas continuam com metadados desconhecidos.
- `Spells.get(spell)`: copia dos metadados, ou nil e motivo. Catalogo versionado em `storage.lancellothSpellRegistry`, persistido pelo framework, sem escrita direta em arquivo.
- `Spells.setSharedGap(ms)`: intervalo global de tentativa, opt-in, apenas na sessao; zero desativa. Por padrao zero. Uma janela positiva pode adiar a Cura/Fuga se outro consumidor tiver enviado uma tentativa primeiro; nao e um scheduler com prioridade global. Nao configurar valor sem medir o exhaust real.
- `Spells.canAttempt(spell)`: consulta gates locais de mana/cooldown/grupo. Nao substitui `canCast` e cooldowns do cliente.
- `Spells.tryCast(spell, source)`: tenta despachar say apos validacao local; true significa despacho, nao efeito confirmado. Falhas de despacho entram no historico.
- `Spells.stats()`: contadores de tentativas, ecos observados, falhas de despacho e ate 100 eventos recentes. Eco observado em onTalk e correlacao heuristica de ate 2000 ms; nao confirma dano, mana consumida ou sucesso. Estado local reinicializado quando a API detecta sessao diferente, offline ou relogio retrocedendo.
- `Lancelloth.Combo.plan({steps=8, intervalMs=1000, allowArea=true, monsters=3, mana=100})`: dry-run da lista atual, sem cast. Limite 1–64 passos; mana e quantidade de monstros sao entradas hipoteticas. Retorna lista de `{time, spell, mana}`. Nao simula dano, cooldowns desconhecidos, regeneracao ou feedback do servidor. `Spells.plan(entries, options)` permite lista explicita.
- Combo/UP, Cura/Fuga, Buff e controles de defesa citados usam o gate. Outros scripts legados, comandos manuais e itens ainda nao passam por ele. Nao habilitar AttackBot legado em paralelo.
- Buff preserva os tres campos e toggle originais; executor sem schedule, offsets legados 0/1200/1400 ms, novo ciclo a partir de 1000 ms apos a ultima tentativa. Verificacao de 100 ms enquanto o driver esta ativo. Se uma magia estiver bloqueada no seu passo, ela e ignorada ate outro ciclo. Mudancas detectadas de toggle/sessao/PZ/formula invalidam sequencia. Nao promete monitoramento individual de duracao real dos buffs.


## 9. Friend Healer, inventario e metricas locais (quinta rodada)

- `vBot/ally_recovery.lua`: seletor puro de uma unica acao por ciclo; usa amizade atual, nao inimigo, HP vivo abaixo ou igual ao limiar, mesmo piso, distancia Chebyshev e visibilidade informada pelo adaptador. Ordem: prioridade explicita (maior primeiro), HP menor, distancia menor e nome. `storage.advancedFriendHealer.priorities` e um mapa opcional de nomes em minusculas para numeros; ausente preserva prioridade neutra. Nao e ainda catalogo independente por personagem.
- O painel Curar Amigos existente usa o seletor a cada 200 ms, consulta `canShoot`, revalida o alvo antes do despacho, respeita switches de magia/item e tenta item autorizado se magia nao elegivel. MinMana vale para magia, nao impede item; aceita igualdade ao limiar. O gate de item respeita `vBot.isUsing`. Nao faz fallback apos tentativa despachada sem confirmacao. Se o motor faltar, a automacao de cura de amigos fica inativa e emite aviso. Os estados e a UI dos demais paineis nao sao alterados.
- `isFriend` e `isEnemy`: consulta listas e party atuais, sem reaproveitar cache permanente. Globais CachedFriends/CachedEnemies continuam definidos para compatibilidade, mas a classificacao nao depende deles. Mantidas as regras de marks, emblem e membros do BotServer ja existentes, sem iniciar rede.
- `Lancelloth.Spells.tryCast(spell, source, targetName)`: parametro opcional de alvo, usa formula base para gate e registra tentativa; compoe o formato de fala que o Friend Healer legado utilizava. Nome com aspas/caractere de controle e recusado. Eco de uma formula com alvo pode nao corresponder ao registro da formula base; nao e confirmacao de cura.
- `Lancelloth.InventoryGate.acquire(owner, operation, timeoutMs)`: reserva exclusiva em memoria para consumidores cooperativos, retorna token ou nil e motivo, respeita vBot.isUsing. `release(token, owner)` so libera a reserva correspondente; `status()` retorna copia da reserva ativa. Expira pelo relogio do cliente e limpa em troca de sessao detectada. Nao dispara open/move/use, nao garante cancelamento fisico e ainda nao foi integrado aos produtores legados. Nao ativar Containers/Equipper inteiros.
- `Lancelloth.HuntMetrics.start()`, `stop()`, `snapshot()`: coleta opt-in do XP observado via `exp()` (API usada pelo Analyzer legado), amostragem de 1000 ms enquanto ativo. Dados em memoria, reiniciados na troca de sessao detectada. `observeKill(eventId)` aceita somente identificador fornecido pelo chamador e deduplica; `observeValue("loot"|"expense", count, price)` aceita quantidades observadas e preco unitario explicito, nil indica desconhecido. Ainda nao ha ligacao automatica dos eventos de kill/loot/consumo do servidor. Balance conhecido e subtotal de itens precificados, nao lucro total. XP/h e kills/h usam tempo ativo observado; XP indisponivel permanece nil. Sem rede externa e sem dashboard novo.


## 10. Robustez e arbitragem cooperativa (sexta rodada)

- `Lancelloth.Recovery.hasEligibleSpell()`: consulta elegibilidade atual de Fuga/Cura usando o mesmo seletor do executor, sem registrar tentativa ou disparar magia. Pode sincronizar o tracker de sessao. Nao consulta efeito confirmado do servidor.
- `Lancelloth.Spells.canAttempt(spell, source)`: parametro opcional source. Com shared gap positivo, os produtores combo, combo_up, buff, friend_healer, anti_paralyze e manashield aguardam quando Fuga/Cura tem magia elegivel. O despacho revalida a prioridade; Combo nao avanca o cursor se a tentativa for adiada. Fuga/Cura continuam no executor original. Shared gap zero (padrao e reset de sessao) mantem o comportamento anterior. Nao preempta tentativa ja enviada, nao inclui todos os scripts legados nem itens, e nao e uma garantia de exhaust real.
- `CaveBot.clearReturnIntent()`, `CaveBot.syncReturnIntent()`: limpa apenas as quatro flags conhecidas de retorno; sincroniza mundo/personagem/perfil e estado online observado. Os botoes de retorno agora definem uma unica intencao por vez. Storage de tipo inesperado e preservado e a operacao recusada. Verificacao a cada 500 ms e antes de supply/depositor.
- `TargetBot.Creature.calculatePriority(creature, config, path)`: retorna score e booleano safetyVeto, sem cancelamento dentro da avaliacao. `calculateParams` propaga veto e pathLength. Um veto RP Safe de qualquer config correspondente impede selecionar o alvo; o loop principal pode cancelar o ataque corrente apos avaliar candidatos. Empates: alvo atual, caminho menor, HP menor, ID menor. Nao altera os limites de scan/path originais.
- Store: `save` pode retornar `info.backupAltered` e `info.backupRestored` quando falhar a rotacao do backup. `altered` continua descrevendo o principal. O backup anterior e relido antes da rotacao e restaurado quando possivel; se houver falha persistente, nao ha garantia de backup intacto. Nao alegar atomicidade. O adaptador VFS recusa fileExists sem booleano.
- Macros/hotkeys locais: compila fonte antes de persistir, recusa chunks binarios, preserva texto anterior se sintaxe falhar e isola erro de execucao entre os dois slots. CaveBot function continua codigo local confiavel com acesso ao ambiente do cliente; nao e sandbox nem validacao de seguranca de codigo de terceiros. Nao executar imports nao confiaveis.


## 11. Inventario cooperativo (setima rodada)

- `Lancelloth.InventoryGate.setEnabled(true|false)`: ativa ou desativa a coordenacao dos consumidores integrados, apenas na sessao observada. Padrao false. Troca de mundo/personagem, desconexao detectada e relogio retrocedendo desativam a coordenacao.
- `InventoryGate.isEnabled()`, `canDispatch()`: consultam estado e disponibilidade. Quando habilitado, respeita reserva existente e vBot.isUsing. Quando desabilitado, os consumidores existentes usam o fluxo legado. Nao ativa nenhum macro.
- `InventoryGate.dispatch(owner, operation, timeoutMs, fn, ...)`: executa callback local se elegivel; retorna true e resultado ou false e motivo. Em modo coordenado conserva a reserva ate timeout; erro ou retorno false do callback libera a reserva. Retorno nil de callback e considerado despacho, nao sucesso confirmado. Nao e ACK de servidor nem cancelamento de operacao fisica.
- Consumidores: TargetBot Looting (open/move/close/food), Open Next BP e Abrir Bag Principal, Juntar Itens e pickup, troca de ring/amulet/arma. Janelas de 300 ms para moves e 500 ms para opens sao limites locais de cooperacao, nao latencia medida. Cura/Fuga e item de emergencia nao dependem da reserva. A troca de equipamento pode aguardar uma reserva de loot se habilitada.
- Looting: aguarda a resposta de abertura por ate 2 s sem novo open do mesmo pedido; correlaciona entrada da fila por identidade, conserva a entrada mesmo quando reordenada, e exige parent correspondente para abertura aninhada. Correlacao inicial ainda depende de ID de item e janela de tempo; eventos manuais com mesmo ID podem ser ambiguos. Deferral por reserva nao consome tentativa de item; erro/rejeicao de despacho consome tentativa. Reset/capacidade insuficiente invalidam pendencias e marcas.
- Equipamento: valida disponibilidade do item e espaco no destino; nao deposita ring/amulet em container marcado como loot. Corrige o modo de chakra na restauracao de amuleto.
- Nao inclui ainda todos os consumidores (CaveBot depositor/refill, Dropper, scripts manuais, uso de itens em outros modulos). Nenhuma automacao destrutiva adicional foi habilitada.


## 12. Waypoints de inventario e retry timing (oitava rodada)

- Quando `InventoryGate.setEnabled(true)`, os waypoints existentes depositor, withdraw, inwithdraw, dpwithdraw, BuySupplies e SellAll reservam a janela cooperativa de 500 ms antes da execucao do callback. O lote sincrono legado e preservado; nao ha reserva por item ou ACK de servidor. Operacao adiada por busy/manual_busy nao consome retry nem avanca o waypoint. Operacoes assincronas que excedam a janela, bank, scripts customizados e chamadas diretas a helpers permanecem fora da garantia.
- `CaveBot.setRetryTiming(actionName, timeoutMs, backoffMs)`: define politica opcional, inteira e nao negativa em ms para nome de acao registrado. Zero desativa a respectiva restricao; ambos zero removem a politica. Timeout mede tempo decorrido desde o primeiro retry observado, inclusive espera por gate/combate/movimento apos esse retry. Verificacao ocorre ao retornar ao executor de waypoint, nao durante movimento em andamento. Ao exceder, pausa e avisa, sem tentar teleporte ou recuperar rota automaticamente. Backoff limita a frequencia de novas avaliacoes apos um retry. Estado e reiniciado ao trocar waypoint/perfil e se relogio retroceder. Nao substitui setRetryLimit nem detecta todo tipo de stuck.
- `CaveBot.ReachDepot` retorna false quando nao existe locker acessivel ou posicao valida; invalida alvo armazenado em mudanca de piso/distancia. `CaveBot.WithdrawItem` valida ID/quantidade, trata destino ausente ou cheio sem mover item. Sem alteracao de origem/rotas legadas.
- Dropper: IDs legados numericos e entradas com id aceitos no motor; seletor de capacidade continua com limite legado 150. Gate opt-in de 300 ms. Continua fora do bootstrap e nao e ativado pelo agente.


## 13. Interface Tools, composicao e TimeSpell incremental (nona rodada)

- A aba Tools recebe controles nativos UI.Label, UI.TextEdit, UI.Button e caixas displayInfoBox. Nenhum novo polling, estilo OTUI ou inicializacao automatica de automacoes. APIs sao resolvidas no clique, inclusive Recovery que pode carregar depois da aba Tools.
- Recovery: nome do perfil, mundo opcional quando API indisponivel, listagem, salvar sem sobrescrever, aplicar e restaurar anterior. Aplicacao/restauracao exigem dois cliques no mesmo controle em ate 10 s, mesma entrada e identidade de sessao observada. A API existente ainda exige toggles desligados e editores fechados. Reconnect de mesma identidade nao observado entre cliques nao pode ser detectado por esta UI.
- `Recovery.composeProfile(name, curaName, fugaName, overwrite, worldName)`: combina copia do painel healbot de curaName com copia do healbot2 de fugaName. Exige fontes validas do mesmo escopo. Valida snapshot, preserva ordem e deixa switches desligados na copia. Nao altera perfil em uso, nao liga macros e nao substitui fontes sem overwrite explicito; UI sempre usa false. Campo de composicao: `Novo | PerfilCura | PerfilFuga`. Selecionar contexto manualmente por nome; nao ha troca automatica nem composicao dinamica de N camadas.
- Combo Tester: campo `passos|intervalo ms|monstros|mana` (1-16 passos na UI; mana vazia = desconhecida). Usa Combo.plan com allowArea=true e exibe resultado estimado em caixa de informacao, sem disparo. API pura anterior aceita ate 64 passos. Nao e benchmark de dano.
- Spell Registry: campo `formula|mana|cooldown ms|grupo|cooldown grupo ms`, consulta e salvamento explicito. Campos vazios preservam metadado anterior; range/kind existentes tambem preservados. Valores desconhecidos nao preenchidos automaticamente; API continua responsavel pelo schema. UI nao apaga metadados nem importa dados externos.
- Hunt Analytics: controles explicitos iniciar/parar/consultar. Exibe XP observado, tempo, kills registrados e subtotal precificado; nao inventa eventos de loot, consumo ou kill.
- TimeSpell: cores e posicoes existentes preservadas, simbolo ~ distingue estimativa baseada em echo de chat e duracao configurada, inclusive verde. Cache local evita setText/setColor redundantes, e prazos e widgets sao limpos quando detectada mudanca de sessao/relogio. Toggle desligado remove widgets; eventos de chat ainda podem atualizar estimativas de sessao. Nenhuma nova escrita de disco por echo. Sem confirmacao efetiva de status/dano pelo servidor; nao alegar ganho de FPS.


## Combo Lab — interface integrada ao Combo

- `Lancelloth.Combo.entries()`: copia destacada das entradas de storage[combozPanelName].spellzTablez, unica fonte das tecnicas. `Lancelloth.Combo.compare(options, optimize)` usa o Spell Registry atual e o planejador puro, sem alterar a lista, enviar magia ou habilitar macro.
- A janela Combo recebe tres botoes nativos (Tester, Optimizer, Catalogo). Dialogos sao criados sob demanda, com campos separados; Tester/Optimizer compartilham o dialogo de cenario. Mana e contagem de monstros proximos iniciais sao lidas do cliente quando disponiveis; podem ser editadas. Modo Combo ou UP, 1–16 passos na UI, intervalo positivo ate 60000 ms. Sem regeneracao, sem modelo de dano de servidor.
- Optimizer compara ate 20 ordens candidatas (atual, inversa, rotacoes e ordenacao por custo/cooldown/dano quando conhecidos). Nao e busca exaustiva nem recomendacao de otimo global. Se faltam mana inicial, custo ou cooldown de alguma tecnica elegivel, nao recomenda uma vencedora. Se dano total por cast esta configurado para todas, compara dano estimado; caso contrario, quantidade de casts, com desempate por custo conhecido. Metadados desconhecidos podem superestimar casts. Chakra restante passa a ser desconhecido apos primeiro custo ausente.
- Spell Registry aceita `expectedDamage` opcional, numero finito nao negativo, dano total por cast informado/medido pelo usuario no cenario; nao altera o despacho de magias. Catalogo percorre as tecnicas ja cadastradas, deduplica nomes, preserva outros metadados e campos vazios, protege contra troca de identidade observada/remocao de tecnica. Persistencia por mundo/personagem exige mundo conhecido pela API. Custo/cooldown informados afetam os gates existentes; dano e descritivo para comparacao. Nenhuma ordem e aplicada automaticamente.
- Os controles antigos de Combo/Spell em Tools permanecem como fallback se o Combo Lab nao inicializar. Com o novo modulo carregado, eles nao sao duplicados. Nao foram enviados !jutsu/!tecnicas nem implementado parser para resposta ainda nao inspecionada.


## Combo Analyzer — aprendizado passivo e busca temporal

- `Lancelloth.ComboAnalyzer.start()`, `stop()`, `status()` e `get(spell)` disponibilizam aprendizado opt-in via painel Combo Analyzer. Nao ha cast extra, comando automatico, alteracao de ordem ou gate de combate.
- `tryCast` informa as tentativas ao coletor antes do envio; somente fontes combo e combo_up sao candidatas. Outros despachos, eco conflitante, uso de item ou sobreposicao de tentativas invalidam a janela quando observados. Correlacao de 400 ms, eco da formula e evento de cooldown individual; tres amostras consistentes, ate oito por metrica e 128 tecnicas por escopo. Mana observada e variacao liquida, nao custo bruto comprovado. Cooldown depende do protocolo efetivamente emitido. Grupo ausente ou multiplo nao e tratado como cooldown zero.
- `storage.lancellothLearnedSpells` separado dos metadados manuais, persistencia por mundo/personagem se a API do mundo estiver disponivel. Sem mundo, apenas sessao. Depois de reload iniciar aprendizado para carregar o catalogo persistido. Troca de identidade ou regressao de relogio para coleta e limpa a visao anterior.
- Tester/Optimizer mesclam estimativas aprendidas somente na simulacao; valores manuais prevalecem. Cooldown individual aprendido pode ser usado mesmo se grupo desconhecido, mas sem recomendar vencedora nessa situacao. Nenhuma promocao automatica de estimativas aos gates reais.
- Busca temporal opcional: 16 estados por passo, ate 16 tecnicas distintas e 16 passos, espera/repeticao permitidas, cooldowns individuais e de grupo, orcamento de chakra. Comparada com as ordens estaticas; objetivo de dano apenas se configurado para todas as tecnicas, senao quantidade de casts e custo. Nao garante otimo global nem estima regeneracao. Resultado temporal e sugestao, nao uma lista automaticamente aplicada ao Combo.
- Atribuicao automatica de dano, alcance e importacao !jutsu/!tecnicas ainda pendentes de amostras reais do servidor. Nao usa mana=1 do fallback legado como dado medido. O painel exibe disponibilidade dos callbacks e os valores aprendidos.

## Combat — custo percentual no runtime
- `spellRegistry.new(...).canAttempt(spell,time,mana,manaPercent)`: argumento adicional opcional para chamadas legadas sem custo percentual positivo. `manaCost` absoluto e `manaCostPercent` (pontos percentuais do máximo) são campos manuais independentes; quando ambos positivos, ambos precisam ser satisfeitos. Zero não exige leitura. `mana_percent` indica recurso insuficiente, `mana_percent_unknown` leitura ausente/inválida para um custo positivo configurado. O adaptador `Lancelloth.Spells.canAttempt` lê `manapercent()` sob pcall e repassa sem converter `mana()`.
- Observação/calibração de custo e cooldown continuam evidência para análise/simulação; não alteram gates automaticamente. A reserva do Combo Lab segue somente na simulação. Não atribuir drenagem externa ou escudo ao custo de cast.
- Desde a arbitragem Combat v2, fontes registradas deferidas consultam Recovery mesmo com shared gap zero quando a política está habilitada; `Spells.setPriorityEnabled(false)` retorna à política anterior. Não garante prioridade global sobre chamadas diretas a say nem confirmação de efeito.

## CreatureCache — piloto de spectators
- `Lancelloth.Creatures.get()` retorna uma cópia da lista nativa sem argumentos, no mesmo valor de `now`, identidade local e coordenadas XYZ; retorna nil/motivo quando desativado/indisponível. Consumidores devem usar fallback `getSpectators()`. Não aceita consultas por padrão, posição alternativa ou multifloor. Atributos das criaturas continuam vivos; não guardar referências retornadas para uso em outro ciclo.
- `status()` fornece hits/scans/invalidations/failures/retained; `invalidate()` descarta o snapshot; `setEnabled(false)` desativa reutilização na sessão, e true só funciona quando os três callbacks foram registrados. Uma lista acima de 1024 entradas é devolvida inteira sem retenção. Não há polling novo, storage, índice de atributos ou mudança nas regras de seleção.

## MovementCoordinator — primeiro gate auxiliar
- `Lancelloth.Movement.dispatch(owner,fn,...)` retorna true e o primeiro resultado da chamada nativa quando invocada sem erro; false e motivo quando negada/falha. Resultado nativo false/nil preservado, não constitui confirmação de movimento. Reserva uma tentativa por identidade/valor de now antes de chamar fn, incluindo erro ou rejeição. Não enfileira, não interrompe autowalk em andamento e não introduz gap global.
- Owners integrados: legacy_follow, legacy_follow_attack, ndbo_follow, ndbo_stairs (inclusive itens e spells de travessia), ndbo_dodge. NDBO requer CaveBot/TargetBot desligados e ausência de Follow nativo; ndbo_follow adicionalmente exige ambos os controles legados desativados. Follow Ataque não despacha enquanto Follow nativo ativo. Legacy Follow mantém comportamento anterior quanto aos bots. `status()` expõe attempts/denied/errors/lastOwner. `setEnabled(false)` faz os wrappers voltarem ao despacho legado; não é desativação das próprias automações. Nenhuma alteração persistente ou macro adicional.

## Attack Follow Total — primeiro incremento
- Checkbox `Attack Follow Total` no painel Scripts, `settings.attackFollowTotal` desligado por padrao. `Lancelloth.AttackFollow.active()` indica controle habilitado e sem falha isolada. Segue apenas alvo de `g_game.getAttackingCreature()`; nova tentativa de caminhada a cada 100 ms quando elegivel, distancia 1 SQM, trilha de transicao por ate 5 s. Perda de selecao limpa estado; nunca chama attack/cancelAttack. Nao cancela caminho ja enviado. Exige MovementCoordinator habilitado, CaveBot/TargetBot desligados, ambos Follow nominais desligados e ausencia de Follow nativo; pausa em PZ ou caminhada. Owner `attack_follow_total`; NDBO Follow/transition cedem quando ativo, escadas manuais permanecem. Sem reataque automatico ou travessia especial nova.

## CrossingPolicy
- `Lancelloth.crossingPolicy.plan(state)` retorna acao e argumento, ou nil/motivo; sem efeito colateral. `Lancelloth.Crossing.tryAttack(player,target,dest,toZ)` retorna true quando a travessia assumiu a tentativa ou aguarda seu intervalo de 500 ms, nao quando a mudanca de andar foi confirmada. Usa flags de travessia NDBO e alvo ainda selecionado. Nao expande IDs nem altera rotas CaveBot.

## Navigation obstacles
- `Lancelloth.navigationObstacles.adjacent(origin,known)` prefere origem ou candidato adjacente unico; retorna nil/ambiguous em conflito. `doorBetween` aceita apenas salto cardinal de 2 SQM no mesmo piso. `Crossing.tryDoor(player,target,dest)` exige crossing.doorIds explicitamente configurado e retorna true quando assume uma tentativa, nao quando a porta abriu. Nenhuma acao automatica de portas com lista vazia.

## Walk retry — Follow
- `Lancelloth.NamedFollow.walkStatus()` e `Lancelloth.AttackFollow.walkStatus()` retornam requests, deferred, streak (saturado em 5), due. Backoff local de 100/250/500/1000/2000 ms entre solicitacoes de autoWalk sem alteracao observada da posicao local, reiniciado por movimento, identidade, alvo, fase de precisao ou retrocesso de clock. Conta solicitacoes antes de despacho (inclusive negadas), nao movimento confirmado. Nao reseta apenas porque o alvo mudou de coordenadas. Sem nova macro, pathfinder, cancelamento de caminho ou storage. Nao atua nos despachos especiais de travessia/porta, que mantem gate proprio, nem nos executores CaveBot/TargetBot; nao resolve flag isWalking permanentemente ativa.
