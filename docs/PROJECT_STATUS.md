# Estado da primeira execução · 0.1.0

## Validado

- **25/25 verificações locais passaram.** Godot 4.7.2 executou o fluxo local com os controles da cena principal. Verificações cobrem câmera, zoom, movimento, esquiva, colisão, combate, reaparecimento do alvo e regulador.
- **11/11 verificações de rede passaram.** Um servidor dedicado ENet e dois clientes em processos independentes passaram pela entrada, replicação de movimento, validação de proximidade, duas calibrações, atualização compartilhada da trilha e remoção na saída de um cliente.
- Renderização gráfica local com Xorg dummy e Mesa llvmpipe. As capturas são quadros reais do jogo em 1280 × 800. [Vale do Despertar](capturas/vale-do-despertar.png) · [Regulador](capturas/regulador-de-irrigacao.png) O renderizador de software emitiu aviso sobre V-Sync indisponível.

## Implementado

- Novo projeto Git independente e cena em Godot. Vale 3D, explorador articulado por GDScript, espada, escudo, caminhada e ataque animado, câmera ortográfica, zoom, colisões e HUD em português.
- Ataque básico, esquiva e boneco de treino estacionário. Vida do personagem aparece na HUD. A trilha já tem um marco próprio depois do portão.
- Irrigação em duas etapas, feedback e transformação visível das hortas. O servidor mantém aprendizagem individual e libera a passagem compartilhada durante a sessão.

## Parcial

- Multiplayer com servidor autoritativo restrito ao loopback. O limite está configurado em oito. A verificação foi feita com dois, sem ensaio de carga, latência ou reconexão.
- Referência analisada por fontes públicas e três anexos. O jogo de navegador e a ficha da App Store ficaram sem confirmação interativa.
- O cenário é uma região de teste, com câmera em inclinação fixa e arte procedural. Avaliação de câmera para interiores e hardware representativo fica para a expansão.

## Planejado

- NPC com diálogo, diário de missões e objetivo cooperativo que exija ações de mais de um jogador. Inimigo com IA e ataques avisados.
- Seleção de personagem, conta, persistência, inventário, classes, primeira masmorra e educação expandida.
- Exportações, hospedagem, desempenho, revisão de segurança e recursos sociais moderados. [Roadmap](ROADMAP.md)

## Problemas encontrados e correções

O sandbox padrão bloqueou sockets UDP e a porta de controle do editor Godot. A validação de rede foi repetida com acesso a socket e bind local em 127.0.0.1. Na primeira integração, a trilha ainda ficava fechada em multiplayer. A calibração passou para o servidor e a abertura entrou no estado compartilhado. A primeira captura também revelou instruções cortadas na base da HUD. A barra inferior passou a crescer para cima com margem em relação à borda.

Inventário de arquivos, ferramentas, plugins, MCP e Skills em [README](../README.md), [inventário](TOOLS_INVENTORY.md), [interfaces MCP](MCP_SERVERS.md), [Skills](SKILLS_REGISTRY.md) e [registro de uso](TOOLS_USAGE_LOG.md).

## Arquivos desta execução

- Fundação em `project.godot`, `client/main.tscn` e `client/`. Jogo em `world/`, `characters/`, `combat/`, `education/`, `networking/` e `ui/`.
- Execução no VS Code em `.vscode/tasks.json` e testes em `tests/`.
- Documentos, inventários e capturas em `docs/`. Orientações e histórico na raiz.
- Todos os arquivos versionados pertencem ao novo projeto. O inventário individual pode ser consultado com `git ls-files` na raiz.

## Próximo marco

Introduzir Iara Vidal no Arquivo, com diálogo que conecta a irrigação à investigação da fragmentação. Evoluir a missão para uma ação que dependa de dois exploradores, com testes para progresso de cada participante e desconexão durante a atividade.
