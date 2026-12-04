# Animação dos personagens

O personagem continua usando o mesmo corpo físico e as mesmas regras de deslocamento, combate e progressão. O rig 3D tem quinze encaixes de apresentação em `BoneAttachment3D`. Cada encaixe recebe malhas do GLB local, incluindo mãos, ombros, cabeça, tecido e botas. As armas acompanham as mãos da classe. O amuleto equipado usa um encaixe no torso.

## Marcha e poses de classe

O `Skeleton3D` combina repouso, marcha, corrida, guarda e pose de ação. O ciclo é alimentado pela distância no plano observada entre quadros. Saltos de posição de mais de 0,72 m em um único quadro ficam fora da distância do passo. A marcha progride pela distância percorrida e usa cinemática inversa de duas articulações. Durante o apoio, a retração do pé compensa o avanço medido. Durante o balanço, a curva levanta e antecipa o próximo passo. As três classes têm comprimentos de ciclo, inclinações, postura de repouso e repertórios de braços próprios. A montaria conserva uma pose sentada.

O `AnimationPlayer` temporiza as curvas de peso e os acentos de ação. O rig combina esses pesos com a postura de classe, a guarda e a marcha. A combinação é calculada em GDScript porque depende do deslocamento observado e do encaixe da arma. A biblioteca `characters/animation/hero_motion.gd` concentra as poses, os tempos e as variantes de classe.

| Ação | Gatilho em jogo |
| --- | --- |
| Repouso, caminhada e corrida | Velocidade suavizada e distância realmente observada. |
| Golpes e combos | Três arcos de espada do Guardião, disparo do Explorador e conjuração do Arcanista. |
| Carga e liberação | Início de carga em **G** e liberação aceita pelo combate. A pose distingue espada, arco e cajado. |
| Bloqueio, aparo e contra-ataque | Guarda em **K**, janela de aparo em **H** e confirmação de defesa ou resposta. |
| Esquiva e dash | Passo legado, deslocamento avançado, Salto Evasivo e Investida. |
| Conjuração e disparo | Habilidade validada e liberação do efeito ou projétil. |
| Dano, atordoamento visual e derrota | Reação ao dano recebido, impacto pesado e perda total de PV. A reação pesada é de apresentação e a derrota conserva o renascimento existente. |
| Interação e coleta | Inspeção junto a NPCs e objetos, coleta de folhas, marcos e tesouros. |
| Fabricação | **E** na Banca de Pigmentos converte uma Folha de Bruma em Tinta de Bruma. |
| Gesto social | **Y** ou mensagem rápida da sessão. |

## Contato e multiplayer

A simulação aplica primeiro as regras de admissão, alcance, recurso, recarga e colisão. Um ataque aceito que resolve contato imediatamente também publica a pose no acento de contato do clipe. A preparação, o aparo inicial e o deslocamento começam no primeiro quadro da pose. A confirmação de um projétil futuro desenha o impacto no alvo e mantém o disparo no instante de liberação. Cada salva continua usando um único acionamento da pose do atirador.

O servidor distribui poses avançadas por proximidade aos clientes que anunciam suporte. O cliente interpola o jogador remoto e reproduz o acento recebido. O snapshot de vida continua cobrindo a reação de dano dos encontros legados. As mensagens existentes para poses, snapshots e bolsa conservam assinaturas e canais. Clientes anteriores continuam recebendo os nomes de pose da versão que suportam. A aparência propaga escolhas compactas de catálogo, com o estado equipado do amuleto. O espaço de posições, equipamentos, colisões e validação de combate continua sob autoridade do servidor.

O ensaio de apoio verifica marcha e corrida em linha reta sobre solo plano. Giros rápidos, terreno acidentado e sessão remota por redes independentes ficam fora dessa medição. Os resultados e o ambiente das capturas estão no estado do projeto. [Verificação executada](PROJECT_STATUS.md) · [Direção artística](ART_DIRECTION.md)

## Inspeção de personagens e criaturas no Prompt 22

Em **Animações → Character and Creature Showcase**, escolha um ator e uma vista. O controle de passo avança 1/60 s em pausa. O seletor de materiais mostra o shader e o pigmento quando disponíveis. Nas classes, é possível ocultar as armas para conferir as mãos e o corpo. A camada de ossos está disponível para heróis e criaturas do catálogo. Os nomes e a duração das poses vêm do mesmo laboratório e dos mesmos rigs usados pelo jogo. [Sistema de rig](RIGGING_SYSTEM.md)
