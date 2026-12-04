# Origem dos recursos

Os modelos procedurais, materiais, textura de solo, símbolo SVG, cenário e UI foram criados neste projeto. O texto da missão também é original. Godot fornece a fonte padrão da interface. Não há recursos de PixShard incluídos na distribuição do protótipo. As imagens fornecidas são referências consultadas fora do diretório do jogo.

[Licenças do motor e componentes distribuídos pelo Godot](https://godotengine.org/license/)

## Revisão da experiência

A ilustração `assets/ui/chronicle/vale-do-despertar.png` foi produzida para a abertura de Nexoria com GPT Image Generator. O terraço e os painéis em execução foram montados com os recursos e scripts locais. [Revisão e capturas](REVISAO_EXPERIENCIA.md)

## Fase 2

Os modelos do pátio são originais. `tools/build_voxel_kit.py` gera o GLB em Blender, com as coordenadas, materiais e peças-fonte registradas no projeto. Ícones e retratos foram desenhados para Nexoria. A folha conceitual foi gerada por GPT Image Generator e é usada como documentação visual. Capturas de execução feitas no próprio jogo estão em `docs/capturas/fase-2`.

## Pixel Art 3D · 0.5.0

Os PNGs de `assets/textures/` são gerados pelo código original em `tools/build_pixel_textures.py`. Doze máscaras combinam os padrões definidos no gerador com recortes filtrados em escala de cinza de um estudo original feito com GPT Image Generator. O estudo está identificado como conceito e as demais capturas em `docs/capturas/pixel-3d/` vieram da execução do Godot. [Conceito de materiais](capturas/pixel-3d/conceito-materiais.png)

O GLB mantém malhas originais produzidas em Blender pelo script do projeto. As peças de Miro, Ayla, Guardião e protagonista foram desenhadas por coordenadas e volumes. Shaders, ícones PNG, molduras, texturas e código são ativos produzidos para esta versão. Nenhuma textura, modelo ou captura do PixShard foi incluída nos recursos do jogo.

## Etapa 05/14 · Floresta Primordial

O kit de cinco malhas de vegetação e rochas foi produzido em Blender por `world/forest/build_meshes.py`. As duas máscaras de 16 × 16, os shaders de superfície e água, a geografia, a montaria e as criaturas são originais de Nexoria. `world/forest/build_patterns.py` reproduz as máscaras do bioma.

## Etapa 03/14 · Personagens

A folha conceitual das três classes foi gerada com GPT Image Generator como referência de produção. `tools/build_hero_kit.py` cria em Blender as 104 malhas modulares do GLB e gera o atlas pixelado de 128 × 128. As malhas, o atlas, os motivos, o shader, as armações e o amuleto são recursos originais de Nexoria. O material usa o atlas com filtragem por vizinho mais próximo e a cor de pele e dos olhos é passada por instância. Os PNGs de verificação gráfica registram quadros do jogo executado no Godot.

## Etapa 04 · Interfaces

As três pranchas foram produzidas para Nexoria Online com GPT Image Generator e convertidas em componentes nativos. Em `assets/ui/chronicle/` estão brasão, seis retratos, moldura, couro, carta conceitual, ilustrações do Vale e da Floresta e ícones de espada, folha e amuleto. `combat_atlas.png` contém 18 ícones de habilidades, três ícones de itens e três símbolos de criaturas. Um script local usou a classe Image do Godot para o recorte e a normalização nearest. Os modelos de prévia, o cenário e o código são do projeto. Material visual de PixShard permaneceu como referência externa.

## Etapa 05/15 · Materiais das fronteiras

A prancha de grama aluvial, granito, turfa e arenito foi criada para Nexoria Online com o GPT Image Generator. O recorte com `Image` do Godot produziu quatro texturas de 128 × 128 pixels em `assets/frontier/`. Os shaders amostram os materiais em superfícies tridimensionais. Copas, troncos, samambaias e componentes de pedra reaproveitam recursos originais do projeto. A geometria das regiões, as cenas, as animações e os percursos são autorais do projeto.


## Etapa 10/15 · Criaturas e expedições

A folha conceitual da família cristalina e a amostra Calcita foram geradas para Nexoria com GPT Image Generator. O Godot reduziu a amostra a 64 × 64 com amostragem pelo vizinho mais próximo. As criaturas, os esqueletos, as máscaras de perigo e a geometria das masmorras foram construídos no projeto. As imagens do Arconte e da Galeria são capturas da execução nativa. [Conceitos](capturas/etapa-10/conceitos-cristalinos.png) · [Textura](../assets/textures/equipment/calcite.png)

## Prompt Super Mestre 23

A prancha de poses, efeitos, biomas e mecanismos em `docs/referencias` foi produzida com GPT Image Generator para fins de direção artística. Nenhum recurso do PixShard integra as alterações. Os clipes procedurais, a geometria do novo Guardião das Marés, a síntese sonora e o laboratório foram implementados no projeto com recursos nativos. [Prancha autoral](referencias/estudo-de-poses-prompt-23.png)

## Retratos da expansão de repertórios

O atlas `assets/ui/chronicle/expanded_classes.png` contém sete retratos originais criados com GPT Image Generator para o menu, a seleção de classe e a HUD. O Godot exibe as regiões do atlas diretamente. Malhas modulares, acessórios, ferramentas, fauna e enquadramentos são recursos nativos do projeto.

## Símbolos de magia e combate

As 16 células em escala de cinza foram criadas com GPT Image Generator para Nexoria. O shader nativo aplica a cor de cada escola, amostra a célula com vizinho mais próximo e dissolve os pixels ao longo do efeito. [Atlas de combate](../assets/effects/school_glyphs.png)

## Acabamento de apresentação do Prompt 23

O storyboard de seis quadros e as oito células do atlas de ofícios foram gerados para Nexoria com GPT Image Generator. O storyboard documenta os planos. O atlas usa regiões de textura e animação nativa de escala, deslocamento e opacidade. [Storyboard](referencias/storyboard-academia-cisterna.png) · [Atlas](../assets/effects/oficios_atlas.png)

A prancha de mecanismos e insumos foi gerada pelo GPT Image Generator para Nexoria Online. Ela registra estudos de forma das carroças, passarelas, forja e seis insumos. [Prancha](referencias/prancha-mecanismos-insumos.png)
