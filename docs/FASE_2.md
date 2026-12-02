# Fase 2 · Pátio da Vigília

## Experiência jogável

O menu abre com uma prévia do explorador 3D. Cada instalação pode guardar seis personagens com apelido e kit inicial. Um personagem selecionado entra na exploração ou no servidor ENet local. O servidor replica apelido e equipamento para os demais clientes.

Iara Vidal oferece **Água para o Arquivo** junto à banca. O diário orienta o aceite, as duas calibrações, a volta a Iara e a entrega. A missão concede 70 XP uma vez por personagem na partida. O desbloqueio físico da trilha continua compartilhado. Aprendizado, entrega e XP são individuais.

O equipamento oferece espada e escudo ou malho e broquel. Defesa, esquiva e selo usam recursos reais. O talento **Passo de Trilha** reduz o custo da esquiva após a entrega. O chat da sessão oferece quatro mensagens predefinidas. A Sentinela de Musgo avisa o ataque no chão, causa dano ou recebe golpes. O alvo de treino permanece disponível.

## Direção e comparação visual

- As capturas de PixShard foram estudadas pelo enquadramento, contornos, silhuetas de equipamento e leitura de avisos no combate. O site oficial foi consultado novamente. [PixShard](https://pixshard.com/?lang=pt)
- A altura ortográfica inicial passou de 15,6 para 9,8 unidades. No quadro de 1280 × 800 do pátio, o explorador ocupa aproximadamente um quinto da altura. Zoom manual e seguimento suave permanecem.
- O novo GLB foi produzido no Blender. Ombros, botas e capa são volumes separados. Rosto, olhos, sobrancelhas, cabelo, armadura, armas e escudos receberam geometria própria. A paleta usa ferro azul, cobre, carvão e roxo. Contornos e granulação pixelada são aplicados no Godot com shaders.
- As cenas usam luz quente, sombras frias, partículas junto à banca, água animada e letreiros de interação. Pátio, vegetação, rio, ponte e casa foram revistos. A HUD mostra minimapa, retrato, recursos, atributos junto aos pés, habilidades, recargas e diário.
- Caminhada e corrida usam pose procedural suavizada. Golpe, esquiva, selo, dano e gesto usam curvas do AnimationPlayer. O escudo responde suavemente quando a defesa é mantida. A Sentinela se comprime antes do impacto. A qualidade dessas animações e a ausência de deslizamento em todas as condições precisam de revisão adicional.

A [folha conceitual](capturas/fase-2/conceito.png) é uma referência de arte gerada. Os quadros a seguir foram renderizados pelo jogo em Godot 4.7.2.

[Seleção](capturas/fase-2/menu.png) · [Vale](capturas/fase-2/vale.png) · [Diálogo](capturas/fase-2/iara.png) · [Diário](capturas/fase-2/diario.png) · [Sentinela](capturas/fase-2/sentinela.png)

## Verificação

| Fluxo | Resultado |
| --- | --- |
| Regressão de gameplay | 25/25 verificações |
| Fase 2 local | 25/25 verificações |
| ENet com dois clientes | 20/20 verificações, 12 para o operador e 8 para o observador |
| Execução gráfica | Menu, gameplay, diálogo, diário e ataque telegrafado capturados em 1280 × 800 com Mesa llvmpipe |

A medição no pátio, em 1280 × 800, usou 45 quadros por amostra no renderizador de software. Agrupar ladrilhos com MultiMesh, juntar malhas estáticas por material e setor e desligar MSAA reduziram as chamadas de desenho de 1.769 para 986. A taxa passou de 3,8 para 7,1 FPS nessa máquina virtual. A amostra não representa desempenho em uma GPU física.

## Escopo de continuidade

A vila atual contém o pátio, a banca, a casa, as hortas, a ponte e o acesso ao Arquivo. Há uma NPC com diálogo e uma criatura com um ataque em área. O inventário atual gerencia os dois kits iniciais. Permanecem a expansão da vila, novos NPCs, animação esquelética e validação de pés, IA móvel, bolsas e itens coletáveis, missões com dependência entre jogadores, persistência completa de progresso e ensaios em hardware real.
