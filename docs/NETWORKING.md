# Rede e simulação

O modo dedicado usa ENet na porta UDP 7450 e conecta apenas por 127.0.0.1. O limite configurado é oito clientes. A integração valida dois clientes. O argumento `--port=NNNN` permite escolher outra porta nos três processos.

| Fluxo | Política |
| --- | --- |
| Direção | Vetor finito e limitado a comprimento 1. Pacote sem retransmissão com ordenação. Entrada ausente por 300 ms deixa de ser aplicada. |
| Ações | Pedido confiável de ataque e esquiva. O servidor identifica o ator por remetente e aplica recargas e alcance. |
| Estado | Snapshots ordenados, aproximadamente 15 Hz, com posição, direção, atividade, recargas, vida do alvo e estado da trilha. |
| Irrigação | Pedido confiável, identificador obtido do remetente, verificação de proximidade, limite de frequência e etapas individuais em memória. A abertura resultante é compartilhada. |
| Saída | O servidor descarta o jogador e seus dados transitórios. Os clientes removem a réplica no estado seguinte. |

Predição, reconexão com recuperação de progresso, autenticação e implantação externa são etapas futuras. [API multiplayer do Godot](https://docs.godotengine.org/en/stable/tutorials/networking/high_level_multiplayer.html)

Na Fase 2, a entrada pelo menu transmite um apelido validado e um kit de uma lista fechada. O servidor aplica aceite e entrega junto a Iara, usando o resultado individual da atividade, e decide dano, defesa, energia, mana, XP e talento. Entradas de movimento carregam também corrida e guarda. Os estados da Sentinela e o portão integram o snapshot. O canal de chat aceita quatro identificadores de mensagens predefinidas.
