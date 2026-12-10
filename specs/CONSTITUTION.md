# Constituição — Lancelloth Runtime v2

1. Lancelloth é autoridade funcional e visual; nExBot é referência de runtime; OTCv8/vBot são autoridade de APIs; NDBO fornece funcionalidades seletivas.
2. Preservar a identidade visual. Melhorias pontuais autorizadas, como BotItem para seleção de itens, preservam IDs e regras.
3. Eventos para notificações; APIs diretas para consultas e comandos síncronos. Não eliminar schedule/macro indiscriminadamente.
4. Migrar incrementalmente, com feature flags quando necessário, um produtor efetivo por recurso e rollback sem force push.
5. Evoluir Recovery Engine, Spell Registry, Inventory Gate, perfis e TargetBot existentes, não criar motores concorrentes.
6. Configuração persistente distinta de estado transitório. Isolar mundo/personagem quando identificáveis; preservar dados inválidos.
7. Medir performance e registrar evidências. Nenhum teste com relógio artificial comprova latência real.
8. Distribuir NDBO nos painéis existentes, sem identidade visual separada; remover adaptadores intermediários só após equivalência e migração.
9. Respeitar licenças e compatibilidade LuaJIT/5.1; não copiar arquivos com dependências não verificadas.
10. Testes e documentação acompanham cada incremento; homologação no cliente é independente.
