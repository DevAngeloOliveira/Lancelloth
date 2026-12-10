# Silver Keep — primeira integração visual na Lancelloth atual

Origem: [Figma / Lancelloth II](https://www.figma.com/design/FFnDjLdN68IOJJYvo11bDL).
Os nove PNGs em vBot/silver_keep/ são exportações dos nós originais do Figma, não screenshots da interface completa.
O banner, header e sidebar foram exportados em 0,5x por limite de transporte; demais em 1x. O atlas de ícones é 528×48, células de 48×48.

## Uso
- Main > Silver Keep | Previa visual. A janela é criada somente ao clicar. Combate, Recuperacao, Time Spell e Scripts abrem os widgets originais; CaveBot e TargetBot selecionam as tabs nativas. A janela não substitui nem duplica as automações.
- Vida/chakra são valores percentuais obtidos de hppercent/manapercent, não valores absolutos; atualizados por uma macro de apresentação de 500ms somente enquanto visível. Estados de Cave/Target usam isOn. Nenhum despacho de gameplay.
- Aplicar fundos troca apenas imagens dos painéis cujo estilo é hpPanel, cPanel ou tsPanel e cuja textura original existe. Restaurar fundos repõe as fontes originais para os painéis efetivamente alterados. Não aplica automaticamente nem persiste a escolha; recarregar a custom restaura o original.
- O tema mantém a geometria original dos painéis e usa fonte verdana-11px-rounded. Não substitui globalmente MainWindow, Button ou TabBar. A interface de 11 páginas do Figma não está integralmente portada; esta é uma primeira navegação funcional para os módulos existentes.

## Evidências / limites
APIs upstream verificadas: OTCv8 modules/game_bot/functions/ui.lua, ui_legacy.lua, ui_elements.lua, executor.lua, modules/corelib/ui/uitabbar.lua e src/framework/luafunctions.cpp. Os arquivos binários foram exportados pela API Figma e têm assinatura PNG verificada antes de gravar blobs. Cliente real não disponível neste ambiente: validar criação/fechamento, renderização PNG, hover, recorte, leitura de HP/chakra, tabs, aplicação e restauração de fundos em OTCv8 antes de tornar o tema padrão.
Rollback: remover o bloco opcional em cavebot.lua ou reverter o commit de UI. Nenhuma alteração de storage, rotas, hotkeys ou engines.

Validação realizada antes da publicação: análise estática da OTUI encontrou 38 widgets e 86 dependências de ancoragem, sem ciclos ou referências não resolvidas; os nove assets referenciados estão presentes. Foram executadas 55 asserções em LuaTeX com a lógica do módulo, fronteiras nativas simuladas e template mínimo substituindo somente a string OTUI (corpo conferido por tamanho e checksum). Cobertura: validação de caminhos, limites percentuais, ausência de assets, instalação idempotente, criação sob demanda, atualização de barras e estados, navegação, aplicação/restauração dos fundos e ausência de leituras enquanto fechado. Não é teste do parser OTUI, do renderer ou dos widgets reais. Checkout integral indisponível por DNS. O diff preserva todos os arquivos de gameplay e somente insere o bloco opcional no loader.
