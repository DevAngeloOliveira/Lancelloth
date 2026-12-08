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
