# Nexoria Online

Nexoria é um MMORPG educacional 3D original em desenvolvimento. O jogo integra aprendizagem verificável à exploração e à resolução de problemas. A primeira língua é português brasileiro. Domínio de conhecimento e progressão de combate são métricas distintas.

## Desenvolvimento

- Use Godot 4 e GDScript tipado. Mantenha scripts, cenas e recursos agrupados por responsabilidade. Reutilize sistemas funcionais e registre a justificativa antes de substituí-los.
- Use `client/` para entrada e câmera, `world/` para geometrias e regiões, `characters/` e `combat/` para atores, `education/` para modelos de aprendizagem, `networking/` para transporte e autoridade, `ui/` para apresentação. Consulte [arquitetura](docs/ARCHITECTURE.md).
- Preserve voxel estilizado em 3D, materiais pixelizados, câmera ortográfica oblíqua e silhuetas próprias. As referências públicas, as três capturas fornecidas e seus limites estão em [referência visual](docs/PIXSHARD_REFERENCE.md).
- Use [as diretrizes Pixel Art 3D](docs/PIXEL_ART_GUIDELINES.md) para importar texturas e malhas. Preserve a camada nativa da HUD ao alterar escala 3D, câmera ou pós-processamento. [Shaders e materiais](docs/SHADERS_AND_MATERIALS.md)
- Ao alterar recursos visuais, valide os três perfis, o Vale e a Cisterna em execução gráfica. Registre resolução, adaptador, renderizador e medições ao fazer afirmações sobre desempenho. [Auditoria visual](docs/ART_AUDIT_PIXEL_STYLE.md)
- Rode a trilha jogável e o teste de servidor com dois clientes ao alterar cena, física, RPCs ou progresso. Documente resultados de execução, plataformas e limites observados. [Estado atual](docs/PROJECT_STATUS.md)
- Valide entradas e regras compartilhadas no servidor. Trate contas, comunicação, autenticação, dados de menores, moderação e publicação como mudanças de escopo com revisão de segurança específica. Evite coleta de dados pessoais e segredos no cliente.
- Consulte o [inventário](docs/TOOLS_INVENTORY.md), [interfaces MCP](docs/MCP_SERVERS.md) e [catálogo de Skills](docs/SKILLS_REGISTRY.md) conforme a etapa. Execute ferramentas de conta somente quando relevantes e autorizadas.
- Mantenha o [roadmap](docs/ROADMAP.md), as [decisões](docs/DECISIONS.md), o [changelog](CHANGELOG.md) e o estado coerentes com código e testes. Funcionalidades planejadas precisam de critérios verificáveis antes de serem declaradas completas.


## Alterações de arquitetura e conteúdo

- Registre conteúdo nos Resources dos respectivos catálogos. Preserve os IDs de itens, classes, habilidades, talentos, missões e regiões usados em arquivos de progresso. Preserve os códigos de viagem usados pelo cliente.
- Mantenha a composição em `client/main.gd` e a fronteira RPC no nó `Session`. Trate conexões pendentes como transporte até validar a identidade. Valide intenções no servidor antes de alterar o mundo ou o personagem. Mudanças de protocolo exigem uma estratégia de compatibilidade e verificação com cliente e servidor.
- Mantenha as geometrias das novas regiões em cenas. Use o catálogo para limites, prioridade, ponto de chegada e portais. O gerenciador de regiões controla a residência. Estado que precisa sobreviver à descarga deve ficar fora da instância de cena.
- Avalie respostas e evidências na camada `education/`. XP e recompensas são decisões do domínio de progressão ou missão. Preserve o histórico pedagógico independente ao gravar.
- Acesse dados de personagens pelo contrato de repositório. Valide arquivos legados com fixtures. Use a pré-verificação local para migração e preserve arquivos inválidos ou de versão desconhecida.
- Execute `tests/step_one.gd` para alterações em catálogos, região, admissão, replicação, persistência e aprendizagem. Registre a revisão e o resultado real em `docs/PROJECT_STATUS.md`. Use [a Etapa 01](docs/ETAPA_01.md) como base para as etapas seguintes.

## Interfaces da Etapa 04

- Use o [sistema visual](docs/UI_DESIGN_SYSTEM.md), as [diretrizes de UX](docs/UI_UX_GUIDELINES.md) e o [catálogo de interfaces](docs/INTERFACE_CATALOG.md). Valide a entrada por perfil legado e novo, a HUD e a navegação antes de alterar as cenas.
- Execute `tests/ui_04.gd` em solo e use `-- --output=/diretorio` em execução gráfica para registrar os painéis da [Etapa 04](docs/FASE_04.md). As artes desta etapa usam o GPT Image Generator, Godot e recorte local.

## Animações do Prompt 23

- Mantenha geometria, dano e recompensas sob autoridade da sessão. As poses usam nomes semânticos estáveis. Identificadores adicionais e reprodução de VFX pertencem à apresentação.
- Abra a demo pelo menu **Animações**. Ela usa progresso temporário em memória. Use o laboratório para reproduzir o mesmo rig e `tests/animation_23.gd` para conferir os destinos, poses e controles da bancada.
- Registre resultados e dependências de acabamento em [Prompt 23](docs/PROMPT_23.md). Vincule as capturas reais aos ensaios de execução gráfica.
