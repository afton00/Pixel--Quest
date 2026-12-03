# Shaders e materiais · Pixel Art 3D

## Renderização

`art/pixel_render.gd` configura a escala da camada 3D do viewport principal. `shaders/post_processing/pixel_screen.gdshader` lê o quadro 3D por nearest e ajusta a amostragem à grade. A HUD desenha na camada 2 depois do shader de tela na camada 0. O viewport principal mantém o mapeamento entre posições 3D, câmera, cursor e marcadores. O SubViewport foi avaliado como alternativa técnica. A implementação usa a escala 3D nativa combinada à passagem de tela.

| Perfil em V | Escala 3D | Grade na tela | Faixas de luminância |
| --- | ---: | ---: | ---: |
| Econômico | 65% | 3 pixels | 28 |
| Equilibrado | 82% | 2 pixels | 42 |
| Detalhado | 100% | 1 pixel | 54 |

A posterização aplica 48% da diferença entre a luminância amostrada e a faixa escolhida. O dithering opcional usa matriz ordenada 2 × 2 atenuada nas áreas escuras. O perfil Equilibrado e o dithering desligado são o padrão. A seleção é local e persiste em `user://aparencia.cfg`.

## Biblioteca

| Recurso | Uso |
| --- | --- |
| `shaders/carved.gdshader` | Texturas projetadas conforme a face, proximidade nearest com mipmaps, luz em faixas e emissão por material |
| `shaders/ink.gdshader` | Casca invertida aplicada ao explorador, kit, NPCs e criaturas do pacote voxel |
| `shaders/vegetation/ground.gdshader` | Mistura desenhada de musgo, terra e solo úmido |
| `shaders/vegetation/wind.gdshader` | Cor e deslocamento animado nas massas de folhas e nos detalhes baixos |
| `shaders/river.gdshader` | Onda em grade com degraus temporais, margem rasa, espuma e reflexos estilizados |
| `shaders/combat/pixel_effect.gdshader` | Marcas, impacto, corte, rastro, elementos, cura e escudo, com paletas e formatos por ação |
| `shaders/combat/telegraph.gdshader` | Aviso padronizado no terreno e limites do ataque do Guardião |

`art/surfaces.gd` mapeia 24 famílias de textura e compartilha materiais equivalentes. As máscaras abrangem solo, grama, areia, lama, estrada, calçada, penhasco, tijolo, reboco, telha, madeira, casca, folhas, pétalas, água, minério, cristal, aço, tecido, couro, pele, cabelo, escamas e efeitos. Madeira serve também para ponte, cerca, barris e caixas. Peles, tecidos, metais e minérios combinam com as malhas do GLB para roupas, armaduras, armas, NPCs e criaturas.

`art/combat_fx.gd` limita a 22 efeitos simultâneos. Ataque básico, esquiva, selo, defesa, ferimentos, cura e ações do Guardião consomem o catálogo. Os demais estilos reutilizáveis receberam execução gráfica em cena de validação.

Pisos repetidos usam MultiMesh. Decoração estática do Vale com material compatível é agrupada por região, material e regra de sombra. A biblioteca usa PNGs individuais pequenos. LOD e occlusion culling dedicados seguem sem implementação nesta versão.

## Revisão da Etapa 08.1

| Superfície | Implementação |
| --- | --- |
| Pedra e arquitetura | Projeção por face, contraste e densidade por família. A malha agrupada usa um array de 24 máscaras em 128 × 128 e mipmaps. O metal isolado recebe brilho discreto. |
| Heróis e contorno | Atlas UV original com nearest. Rugosidade menor somente nos pigmentos forjados. Casca escura de .0085 nas peças selecionadas. |
| Solo e copa | Manchas de cobertura, solo úmido na beira do canal e copa com variação de forma baseada na posição. O vento da Floresta e os limites de LOD seguem por setor. |
| Água | `river` usa eixo transversal e largura por canal, brilho fragmentado, faixa rasa e espuma discreta. `primordial_water` diferencia projeção horizontal e vertical. |
| Efeitos e alertas | O golpe de espada usa lâmina, rastro e faíscas de luminâncias distintas. `telegraph` mantém os limites e a duração vindos do combate. |
| Fundo da entrada | `entry_backdrop` segue independente do shader de tela. A prévia de classes usa o material real dos heróis. |

O relógio regional combina altura solar, chuva e densidade de neblina, com preenchimento ajustado para Vale, Floresta, Academia e cavernas. As duas luminárias de praça são luzes locais condicionadas à noite ou à galeria. O efeito visual de água usa superfícies opacas e transição de cor, com custo previsível no Compatibility.
