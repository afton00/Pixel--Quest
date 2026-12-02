# Fase 3 · A Vigília dos Dois Sinos

## Cooperação

Depois que um explorador resolve a irrigação, os sinos do Oeste e do Leste aparecem junto à trilha do Arquivo. É preciso manter dois personagens vivos em placas diferentes por três segundos. A contagem volta a zero se alguém sair da sua placa antes do fim. Cada participante que ainda não concluiu o desafio recebe 40 XP. O diário e as placas exibem o estado observado pelo servidor. A primeira missão mantém a calibração e a recompensa individuais.

## Salvamento

O menu migra os personagens da versão 0.2 com apelido e kit intactos. Cada perfil recebe uma chave aleatória. O cliente deriva uma credencial própria para o endereço da sessão. A chave principal identifica o registro local e permanece no dispositivo. Um personagem com o mesmo apelido e outra chave tem progresso próprio.

O progresso guarda a missão e as vazões parciais da irrigação, a conclusão dos sinos, o talento e o equipamento ativo. A XP é reconstituída das recompensas gravadas. As gravações usam arquivo temporário e renomeação. O jogo grava alterações em até dois segundos de simulação e ao sair normalmente. O servidor também grava ao detectar a saída do cliente. Os registros solo e do servidor são independentes. O servidor bloqueia o uso simultâneo da mesma chave em dois clientes.

A chave fica no dispositivo. Preserve o arquivo de perfis ao migrar o jogo de máquina. Recuperação de conta e login entre dispositivos continuam fora desta versão.

## Animação e criatura

O explorador ganhou um Skeleton3D com coluna e juntas separadas para ombros, cotovelos, joelhos e tornozelos. As peças rígidas do Blender mantêm o estilo de armadura modular. O ciclo de caminhada e corrida usa distância percorrida, alternância entre apoio e balanço e solução de dois ossos para a perna. Golpe, selo, defesa, esquiva e dano misturam poses com a locomoção.

A Sentinela patrulha uma rota, percebe o jogador próximo, persegue dentro de um raio limitado e retorna à área de patrulha. A colisão faz parte da simulação e o ataque telegrafado exige linha de visão. Clientes recebem posição e fase da criatura.

## Validação

| Fluxo | Resultado |
| --- | --- |
| Jogabilidade da fundação | 25/25 |
| Regressão da Fase 2 | 25/25 |
| Fase 3 local | 12/12 |
| ENet com dois clientes | 37/37, incluindo cooperação, cancelamento ao sair da placa restauração após reinício e rejeição de perfil duplicado |
| WSS/TLS com dois clientes | 37/37 no loopback, usando validação de certificado |
| Carga ENet simulada | Oito clientes simultâneos, 47/48 amostras de movimento. Estado convergiu em 190–798 ms, medidos desde o início de cada cliente |
| Renderização em software | 90 quadros em 1280 × 800, 7,76 FPS, p95 de 163,83 ms, 1.048 chamadas de desenho em uma amostra |

A carga inicial excedeu o tamanho desejado dos pacotes de estado. O protocolo passou a enviar números compactos no snapshot e apelidos em mensagens confiáveis separadas. Após reduzir os pacotes, o teste de oito clientes passou a sincronizar o início e o fim das janelas de medição, mantendo os oito conectados durante as amostras. O ensaio final não registrou aviso de MTU. Os ensaios medem processos nessa máquina e em loopback.

O ambiente expôs Mesa llvmpipe e nenhum dispositivo gráfico físico. O benchmark permite exigir GPU física e recusou o renderizador de software nesse modo. A conexão WSS permite configurar um servidor privado, mas nenhum serviço público foi aberto. [Captura real do pátio](capturas/fase-3/patio.png) · [Como executar](../README.md)
