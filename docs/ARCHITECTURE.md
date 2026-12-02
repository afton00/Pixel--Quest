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
