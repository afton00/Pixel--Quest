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
