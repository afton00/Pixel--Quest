# Arquitetura da Nexoria Online

`client/entry.tscn` abre a seleção de personagem. `client/main.tscn` compõe o mundo, o nó `Session` e, no cliente, a câmera, os controles e a HUD. O servidor dedicado usa a mesma cena com a geometria de colisão e as regras autoritativas.

| Responsabilidade | Implementação |
| --- | --- |
| Transporte e fronteira RPC | `networking/session.gd` mantém RPCs, modos e sinais públicos. `session_transport.gd` cria peers ENet e WSS/TLS. A fachada mantém o nó e o contrato RPC legado. |
| Identidade | `networking/session_identity.gd` deriva a credencial por endereço, controla vagas pendentes, valida perfis e permite uma sessão ativa por hash. `characters/profiles.gd` mantém os perfis locais. |
| Jogadores e replicação | `networking/player_roster.gd` indexa atores, recebe intenções finitas, simula movimentos e codifica e valida o snapshot legado de 16 campos. |
| Combate e animação | `combat/session_combat.gd` resolve golpes e selos. `characters/explorer.gd` aplica atributos e esquiva. Rig, malhas, poses e efeitos continuam nos módulos existentes. |
| Classes e equipamentos | `characters/progression/` modela classes, habilidades, talentos e especializações. `items/` registra definições por ID e mantém pilhas e slots. |
| Missões | `quests/catalog.tres` indexa definições. `mission_journal.gd` mantém estágios por personagem. `session_quests.gd` aplica regras do Vale e da Vigília. `expedition.gd` mantém o encontro da Cisterna. |
| Aprendizagem | `education/learning_record.gd` registra tentativas, feedback e evidências por objetivo. `irrigation.gd` avalia a atividade real. |
| Mundo | `world/regions/catalog.tres` registra geometrias, limites de região, pontos de chegada e portais. `world/region_runtime.gd` carrega geometrias e emite sinais de residência. Vale e Cisterna permanecem montados. |
| Persistência | `persistence/session_progress.gd` restaura e enfileira o progresso. `character_repository.gd` define o contrato. `progress_store.gd` grava arquivos locais e protege gravações existentes. `tools/export_progress.gd` prepara dados para importação futura. |
| Apresentação | `ui/hud.gd` coordena a composição. `ui/components/` contém o tema compartilhado e cenas de inventário e irrigação. `ui/valley_map.gd` desenha o mapa existente. |

A simulação executa em um único processo por mundo. O servidor decide movimento, dano, progresso e recompensas. O cliente interpola réplicas, renderiza o mesmo cenário localmente e recebe a bolsa do próprio personagem por RPC confiável. O contrato de rede e os componentes de apresentação permitem evoluir em ritmos diferentes. Para expansão de conteúdo e detalhes do armazenamento, consulte os guias. [Fase 05](FASE_5.md) · [Rede](NETWORKING.md) · [PostgreSQL](PERSISTENCE.md)


## Extensão do mundo

Cada região define limites XZ, prioridade, ponto de chegada e geometria. Um portal informa as regiões de origem e destino, pontos de entrada e saída, código estável e requisitos. O servidor decide a viagem e monta o destino antes de alterar a posição. O runtime retém regiões dos jogadores ativos no servidor e a área do personagem local no cliente. A geometria de regiões novas sai da árvore quando a área fica vazia. Cenas do Vale e da Cisterna são marcadas como residentes para manter os controladores existentes.

Mapa, diário e indicadores da campanha continuam ligados à apresentação do Vale e da Cisterna. Regiões futuras podem implementar seus próprios mapas e objetivos de interface. Cada região descarregável deve manter estado durável no domínio correspondente. O runtime carrega recursos de cena em segundo plano nas aproximações do cliente gráfico e instancia a geometria na árvore principal. A simulação prepara a colisão de chegada antes de aceitar uma viagem. A fronteira usa lotes de ativação, e as áreas vazias liberam as parcelas. Os novos clientes negociam a capacidade de travessia pelo canal de ações existente.

A auditoria de conteúdo verifica IDs, geometria, portas, referências de classes e alcançabilidade de missões. A Fase 05 documenta o fluxo de criação de cada tipo de Resource. [Etapa 01](ETAPA_01.md) · [Autoria de conteúdo](FASE_5.md)
