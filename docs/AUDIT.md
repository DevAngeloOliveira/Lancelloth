# Auditoria Técnica — Lancelloth (`Lancelloth-teste`)

> **Ambiente de validação:** Windows (`Lua 5.4.6` / `luac.exe`). `luajit`, `busted` e cliente `OTClientV8` não estão disponíveis neste ambiente; portanto, a compilação estática foi validada em Lua 5.4.6, e testes de runtime no cliente permanecem marcados como **não validado em runtime**.

## 1. Inventário do Repositório
- **Arquivos `.lua`:** 84 (84/84 compilam com `luac -p` sem erros).
- **Arquivos `.otui`:** 24 (142 estilos definidos, 4 nomes duplicados).
- **Compatibilidade Lua 5.1/LuaJIT:** 0 ocorrências de sintaxe incompatível (`//`, `goto`, bitwise `& | << >> ~`, `utf8.`, `table.move`, `table.pack`, `bit32.`, `_ENV`).
- **Controle de versão:** Diretório atual não possui `.git`.

### Scripts Carregados no Boot
1. **Raiz (`game_bot`):** `cavebot.lua`, `hp.lua`, `tools.lua`, `1_alarms.lua`, `bem vindo.lua`, `smktargethud.lua`.
2. **Via `cavebot.lua` (`/Vbot/*.lua`):** `main`, `items`, `vlib`, `new_cavebot_lib`, `configs`, `cavebot`, `ingame_editor`, `tools`, `spy_level`, `supplies`, `cavebot_control_panel`.
3. **Sob demanda (`dofile`):** `vBot/lancelloth_store.lua`, `vBot/store_gresources.lua`, `vBot/supplies_config.lua`, `vBot/botconfig_status.lua`, `vBot/botconfig_save.lua`, `vBot/curas_config.lua`.
4. **Acervo inativo em `vBot/`:** `HealBot.lua`, `AttackBot.lua`, `extras.lua`, `analyzer.lua`, `BotServer.lua`, `new_healer.lua`, `conditions.lua`, `equipper.lua`, `pushmax.lua`, `sio.lua`, `combo.lua`, `hold_target.lua`, `exeta.lua`, `quiver_manager.lua`, `depositer_config.lua`, `npc_talk.lua`, `playerlist.lua`, `alarms.lua`, `eat_food.lua`, `depot_withdraw.lua`.
   - *Atenção:* Todos os `.otui` em `vBot/` são importados no boot por `cavebot.lua:4-10`, inclusive os de módulos inativos.

## 2. Matriz de Achados e Status

| ID / Área | Descrição | Evidência / Localização | Status Inicial |
|---|---|---|---|
| **P0-01** | `tonumberentry.value` (global nulo) em `hp.lua` | `hp.lua:1068` (já corrigido com `F1 A03`) | **Corrigido** |
| **P0-02** | `tonumberentry.value` (global nulo) em `vBot/HealBot.lua` | `vBot/HealBot.lua:654` | **Confirmado** (módulo inativo) |
| **P0-03** | `ComboPanelName` (case mismatch) em `ingame_editor.lua` | `vBot/ingame_editor.lua:741` (já corrigido `F1 A18`) | **Corrigido** |
| **P0-04** | Leitura de `modules.client_feedback.G.account` | Varredura global = 0 ocorrências | **Corrigido / Ausente** |
| **P0-05** | `storage.isUsing` vs `vBot.isUsing` | `hp.lua:1048` vs `vBot/vlib.lua:9,386-403` | **Confirmado** |
| **P0-06** | Duplicação de estilos OTUI (`AlarmsWindow`, `NexButton`, `PreButton`, `SettingCheckBox`) | `alarms.otui`, `vBot/alarms.otui`, `AttackBot.otui`, `equipper.otui`, `00_lancelloth_base.otui`, `playerlist.otui` | **Confirmado** |
| **P0-07** | Globais `healWindow` e `healWindow2` expostas em `hp.lua` | `hp.lua:778, 1612` | **Confirmado** |
| **P0-08** | Mismatch de caixa `/Vbot` vs diretório físico `vBot/` | `cavebot.lua:4,13`, `vBot/configs.lua:13-15,39,44`, `hp.lua:495-497` | **Confirmado** |
| **P1-01** | Edição por duplo clique nas listas de itens em `hp.lua` (Recovery/Fuga) | `hp.lua:818-840`, `hp.lua:1652-1672` | **Confirmado** |
| **P1-02** | Branches duplicados `HP%`/`HP`/`MP%`/`MP` (`=`, `>`, `<`) e ausência de executor de item na Fuga | `hp.lua:995-1100`, `hp.lua:1830-1874` | **Confirmado** |
| **P1-03** | Caso Mystic Defense (`HP <= 70%`) + Mystic Kai (`MP <= 30%`) com arbitragem e cooldown real | `hp.lua` / `vBot/ingame_editor.lua:2197` | **Em planejamento** |
| **P1-04** | Animações em `vBot/main.lua` (`macro(500)` agendando `schedule` até `1400ms`) | `vBot/main.lua:1-69` | **Confirmado** |
| **P1-05** | `TimeSpellConfig` gravando em disco a cada `onTalk` sem `lancelloth_store` | `vBot/ingame_editor.lua:1645,1686,1975-1985` | **Confirmado** |
| **P1-06** | `vBotConfigSave` para `"heal"` e `"atk"` usando escrita direta sem `lancelloth_store` | `vBot/configs.lua:213` | **Confirmado** |
| **P1-07** | 6 ocorrências de `macro(1, ...)` sem debounce/limitação | `vBot/main.lua:261,517,570,616`, `vBot/ingame_editor.lua:2122,2143` | **Confirmado** |
