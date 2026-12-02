# Arquitetura

`client/main.tscn` compõe o Vale, uma sessão de jogo e, nos clientes, a câmera, os controles e a HUD. Em `--server`, o mesmo ponto de entrada inicializa apenas colisão, ator autoritativo, alvo e sessão. Elementos visuais do cenário ficam fora da simulação do servidor.

| Camada | Responsável |
| --- | --- |
| Cena de composição | Entrada, câmera, HUD e adaptação entre sinais do jogo e interface. |
| Mundo | Geometria original, iluminação, limites, colisão e trilha do arquivo. |
| Sessão | Ativação local/servidor/cliente, chamadas remotas, movimento, alvo de treino e estado compartilhado do portão. |
| Atores | Colisão, pose, movimento vertical, esquiva e animação do explorador. |
| Educação | Regra de vazão, etapa, feedback e domínio da tarefa em memória. |
| Apresentação | Interface do jogador, instruções, alvo e controles do regulador. |

O servidor recebe intenções e fornece estado. A simulação de movimento usa `CharacterBody3D`; réplicas de cliente interpolam os estados recebidos. O material e a planta do Vale são produzidos localmente em todos os clientes. As entidades têm identidade de sessão por peer. Postgres entra quando o projeto tiver modelo persistente de contas e personagens.

## Entrada e fluxo na Fase 2

`client/entry.tscn` apresenta personagens locais e encaminha a seleção para `client/main.tscn`. A cena de gameplay preserva o nó de sessão e o caminho utilizado pelo protocolo ENet. Em modo dedicado, a entrada encaminha diretamente à simulação.

`characters/profiles.gd` valida dados locais e de rede. `characters/voxel_kit.gd` importa e compartilha as malhas. Equipamentos entram em encaixes dos braços e os movimentos usam juntas e curvas. O shader de contorno é um passe de malha invertida.

`quests/valley_quest.gd` decreta as transições permitidas para a missão. A sessão aplica a regra com a posição do ator, as calibrações validadas e a XP em memória. A HUD exibe estados da sessão. A cena usa MultiMesh para ladrilhos e agrupa pequenas malhas estáticas por material e setor.

## Fase 3

`characters/explorer_rig.gd` monta as peças rígidas do GLB sobre ossos. O ciclo calcula alvo do tornozelo e resolve duas articulações, mantendo a simulação física do explorador separada. `combat/stone_sentinel.gd` implementa a IA no corpo físico e a interpolação da réplica.

`quests/bell_vigil.gd` recebe posições autoritativas e devolve dois participantes após três segundos consecutivos de ocupação. `persistence/progress_store.gd` grava e lê o estado por personagem. Dados do solo e dados autoritativos do servidor usam diretórios distintos. Dados transitórios, como HP e posição, continuam na sessão.

## Fase 4

`items/bag.gd` concentra limites de itens, equipamentos e recompensas. A campanha construída em `world/cistern.gd` contém o anexo da vila e dois setores da Cisterna. `quests/expedition.gd` valida o percurso, atos de coleta e combate, cooperação no circuito e recompensa por pessoa. Dados visuais do encontro chegam em um vetor compacto, enquanto o inventário vai só ao dono em mensagens confiáveis. `persistence/recovery.gd` encapsula cópias com chave aleatória e conteúdo criptografado.
