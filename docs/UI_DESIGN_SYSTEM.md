# Sistema visual de interface

A identidade de Nexoria usa pedra azul-ardósia, filetes de bronze, selos de turquesa e texto marfim. O brasão de cristal identifica a entrada e as telas de campanha. O terraço de pedra enquadra os personagens voxel. Ícones de Guardião, Explorador e Arcanista usam, respectivamente, bronze, verde e violeta. O desenho de cada ícone continua distinguível em escala reduzida.

| Elemento | Referência |
| --- | --- |
| Fundo de painéis | `#111a21`, ardósia escura |
| Texto primário | `#fff0d4`, marfim |
| Texto auxiliar | `#bdc6c4` |
| Seleção, foco e recompensa | `#ebbf80`, bronze claro |
| Estado favorável e marcos | `#93ddc8`, turquesa |
| Barras do personagem | PV vermelho, PM azul, EN ocre e XP verde, com abreviações e números |

`ui/components/hud_theme.gd` centraliza a paleta, os estados interativos, o tema nativo e as molduras em nove partes. A moldura bronzeada de jogo preserva as margens ao redimensionar. Títulos usam a fonte padrão do motor. O nome do jogo busca Georgia, DejaVu Serif ou Noto Serif no sistema e herda a fonte de reserva do Godot quando necessário.

`assets/ui/chronicle/` contém os retratos, o brasão, materiais, ícones e duas ilustrações de paisagem. O atlas de combate contém 24 peças de 64 × 64 pixels, indexadas por ID em `ui/components/icon_atlas.gd`. As texturas têm amostragem nearest, com regiões recortadas no atlas. Textos e componentes nativos continuam na camada CanvasItem acima do mundo.

## Entrada e exploração

A entrada, os painéis fixos da HUD e as barras de ação usam ardósia translúcida, borda fria e cantos suaves. As molduras de bronze continuam nos painéis de conteúdo. A ação primária usa preenchimento dourado e os atalhos de campo têm largura adequada ao texto. A arte da entrada tem espaço negativo à esquerda para os controles.

## Componentes

- `main_menu/stage.gd` monta o terraço em SubViewport próprio. A câmera ortográfica muda entre enquadramento geral e apresentação. A prévia usa o mesmo modelo, aparência e clipes do jogo.
- `settings/settings_panel.gd` compartilha controles entre entrada e jogo. `preferences.gd` aplica e grava os valores validados.
- `journals/` reúne Diário, Biblioteca, Bestiário e Atlas. `valley_map.gd` desenha as rotas e marcadores usados no Atlas e minimapa.
- `components/inventory_contents.tscn` contém a mochila. O painel de equipamento apresenta o modelo real, o kit e o amuleto equipado.
- `components/talent_paths.gd` posiciona os botões por profundidade dos pré-requisitos e desenha as conexões. O Caderno de combate confirma o comando com a sessão.
- `loading/scene_transfer.gd` apresenta a ilustração e a fração fornecida pelo carregador assíncrono do Godot.
