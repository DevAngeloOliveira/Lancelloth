# Lancelloth — instruções de engenharia

- Leia specs/CONSTITUTION.md, specs/ARCHITECTURE.md e specs/ROADMAP.md antes de modificar o runtime.
- Preserve UI, OTUI, widgets, hotkeys, perfis, rotas, storage e contratos legados. Não introduza central ou aba NDBO.
- Consulte APIs reais de OTCv8/vBot e o nExBot no SHA registrado em specs/BASELINE.md. Cite origem e licença de código copiado.
- Use Lua 5.1/LuaJIT. Prefira funções puras, eventos nativos comprovados e pequenas mudanças reversíveis.
- Não duplique executores; migração exige exclusão mútua entre produtor legado e novo. Não confunda despacho, eco e efeito confirmado.
- Preserve valores percentuais de chakra, metadados com proveniência e configurações inválidas sem sobrescrita automática.
- Execute tests/run_all.ps1 com Lua/Luac disponíveis (ou cada *_test.lua isoladamente). Testes simulados não são homologação no cliente. Documente resultados reais, falhas e limitações.
- Cada mudança referencia requisitos, critérios de aceite e rollback. Não declare ganho de desempenho sem baseline medido. Não reescreva histórico.
