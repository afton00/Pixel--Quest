# Inventário de ferramentas

Auditoria de 2 de dezembro de 2026 no workspace selecionado. Ferramenta listada indica presença. Onde uma conexão de conta ou escopo não foi exercitada, o estado é **não verificado**. Nenhum serviço pago foi contratado.

| Ferramenta | Versão e acesso verificados | Função, limite e etapa |
| --- | --- | --- |
| Godot / Godot4 | 4.7.2 stable oficial | Cena 3D, GDScript, ENet e testes. Motor livre. Usado desde a fundação. [Godot](https://godotengine.org/download/) |
| Git | 2.56.1 | Repositório local independente. Uso local gratuito. [Git](https://git-scm.com/) |
| GitHub / `gh` | Plugin exposto, CLI 2.46.0. Conta e escrita não verificadas | Issues, revisão, Actions e distribuição em fase futura. Planos variam. [GitHub](https://github.com/) |
| Blender | 4.3.2 encontrado | Modelagem, rigging, animação, GLB. Livre. O primeiro personagem foi construído em Godot. [Blender](https://www.blender.org/download/) |
| VS Code / Blockbench | Comandos ausentes no PATH. Instalações não confirmadas | Editor e criação voxel opcionais. VS Code tem tarefas e launch local no projeto. Godot atende edição imediata. [VS Code](https://code.visualstudio.com/) [Blockbench](https://www.blockbench.net/) |
| Python / Node / ripgrep | 3.12.14 / 24.22.3 / disponível | Python e ripgrep usados em inventário e automação local. Node disponível para ferramentas futuras. [Python](https://www.python.org/) [Node](https://nodejs.org/) [ripgrep](https://github.com/BurntSushi/ripgrep) |
| Docker | CLI 29.9.2. Socket do daemon sem permissão | Empacotar infraestrutura em outra etapa. Godot headless atende o servidor local. [Docker](https://www.docker.com/) |
| Cloud Environment / shell | Ambiente respondeu. Projeto gravável em `/workspace`. Rede do shell controla sockets | Execução e verificação. Teste de loopback requer permissão de rede neste executor. [Godot Multiplayer](https://docs.godotengine.org/en/stable/tutorials/networking/high_level_multiplayer.html) |
| Xorg / Mesa / FFmpeg / ImageMagick | Binários e driver dummy presentes | Captura de jogo com renderização em software e inspeção de arquivos. Sem inferência de desempenho para hardware. |
| Superpowers | Plugin instalado e catálogo acessível | Orientação para planejamento, testes, diagnóstico e verificação nesta etapa. |
| Context7 | Plugin instalado. Consulta de leitura respondeu | Documentação de Godot, câmera, física e autoridade ENet. Tarifação da conta não inspecionada. [Context7](https://context7.com/) |
| Busca web / Plugin Management | Interfaces disponíveis e exercitadas | Fontes oficiais, inventário de plugins e alternativas. |
| Product Design / Figma / Canva / Adobe | Instalados ou expostos. Contas e escrita não verificadas | Fluxos, HUD, arte e acessibilidade em fases pertinentes. Alguns recursos podem exigir planos ou créditos. [Figma](https://www.figma.com/) [Canva](https://www.canva.com/) [Adobe](https://www.adobe.com/) |
| GPT Image Generator / fal / Runway | ImageGen exposto. Plugins fal e Runway expostos. Contas e créditos não medidos | Arte conceitual, ícones, áudio, 3D ou mídia conforme o modelo, em fases futuras. Protótipo usa arte procedimental. [fal](https://fal.ai/) [Runway](https://runwayml.com/) |
| HeyGen / Descript | Plugins expostos. Contas não verificadas | Narração, diálogos e materiais audiovisuais em outra fase. Podem exigir plano ou créditos. [HeyGen](https://www.heygen.com/) [Descript](https://www.descript.com/) |
| Supabase / Redis / Railway | Plugins encontrados e não instalados. `psql` e `redis-cli` ausentes no PATH | Dados, cache se medido e hospedagem a avaliar separadamente do tempo real. Preços e tráfego dependem do plano. [Supabase](https://supabase.com/) [PostgreSQL](https://www.postgresql.org/) [Redis](https://redis.io/) [Railway](https://railway.com/) |
| Linear / Firecrawl / OpenAI Developers | Encontrados no catálogo e não instalados | Backlog, pesquisa e ferramentas de IA em fases específicas. Markdown, busca web e documentação oficial atendem a fundação. [Linear](https://linear.app/) [Firecrawl](https://www.firecrawl.dev/) [OpenAI Developers](https://developers.openai.com/) |
| Datadog / PostHog / Neon / Higgsfield | Sugestões do catálogo, não instaladas | Alternativas futuras de monitoramento, dados ou mídia. Preços e permissões da conta não verificados. |

O catálogo consultado não exibiu integrações dedicadas de MCP para Godot, Blender, Blockbench ou rigging. A alternativa atual é Godot via CLI e Blender local. GUT e GdUnit4 foram considerados como dependências opcionais. Os testes headless atuais usam SceneTree e exigem apenas o motor. O profiler e as métricas de GPU entram quando existirem metas de conteúdo e um dispositivo representativo.

Inventários relacionados: [MCP](MCP_SERVERS.md), [Skills](SKILLS_REGISTRY.md), [uso](TOOLS_USAGE_LOG.md). [Diretório de plugins](https://chatgpt.com/plugins)
