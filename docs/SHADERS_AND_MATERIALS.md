# Shaders e materiais · Pixel Art 3D

## Renderização

`art/pixel_render.gd` configura a escala da camada 3D do viewport principal. `shaders/post_processing/pixel_screen.gdshader` lê o quadro 3D por nearest e ajusta a amostragem à grade. A HUD desenha na camada 2 depois do shader de tela na camada 0. O viewport principal mantém o mapeamento entre posições 3D, câmera, cursor e marcadores. O SubViewport foi avaliado como alternativa técnica. A implementação usa a escala 3D nativa combinada à passagem de tela.

| Perfil em V | Escala 3D | Grade na tela | Faixas por canal |
| --- | ---: | ---: | ---: |
| Econômico | 65% | 3 pixels | 16 |
| Equilibrado | 82% | 2 pixels | 22 |
| Detalhado | 100% | 1 pixel | 32 |

A amostra usa o centro da célula de pixel. Um ajuste por luminância desloca as sombras para o azul e os realces para o âmbar. A posterização mistura 66% da cor arredondada com a cor após esse ajuste. A opção de dithering acrescenta uma matriz ordenada de 2 × 2 antes dessa mistura. O perfil Equilibrado e o dithering desligado são o padrão. A seleção é local e persiste em `user://aparencia.cfg`.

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
