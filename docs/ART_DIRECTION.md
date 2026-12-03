# Direção de arte · Pixel Art 3D

Nexoria combina silhuetas voxel chanfradas, texturas desenhadas em baixa resolução, luz em faixas e câmera ortográfica oblíqua. As formas e a escala são determinadas no espaço 3D, incluindo armas, escudos, pontes, água e vegetação. A identidade do mundo vem das obras hidráulicas, mapas e ferramentas usadas nas missões.

| Região | Paleta | Elementos de leitura |
| --- | --- | --- |
| Vale do Despertar | Musgo profundo, pedra quente, ferrugem, latão e turquesa | Caminhos em lajota, folhas e raízes em volta das rotas, barracas listradas e brilho da comporta |
| Cisterna das Marés | Pedra azul-violeta, cobre, minerais lilases e água fria | Canaletas claras nas bordas, válvulas articuladas com indicador luminoso e marcas do circuito |
| Floresta Primordial | Copas verdes, trilhas ocres e água fria | Troncos altos, marcos de âmbar e ruínas que emergem das clareiras |

O explorador mantém o rig segmentado e recebe cabelo em volumes, placas sobrepostas, punhos, tiras, caneleiras, metais e insígnia. Armas, capas e defesa modular acompanham os encaixes durante as ações. Miro leva volumes de cartógrafo e Ayla usa chapéu e equipamentos de hortelã. O Guardião das Marés tem ombros largos, lâminas de pedra e núcleo luminoso. A HUD agrupa retrato, recursos, progresso, ações e recargas na base da tela e mantém minimapa, objetivos e legendas legíveis.

## Três classes iniciais

Os personagens usam volumes voxel montados no espaço 3D. Contornos escuros se concentram na cabeça, nos ombros, no torso, na capa e nas armas. Roupa e placas sobrepostas geram divisões de luz na escala da câmera do jogo. Metais usam brilho contido e bordas contrastantes. A folha conceitual criada com GPT Image Generator guiou a leitura das três silhuetas. O kit autoral foi modelado em Blender. [Origem dos recursos](ASSET_LICENSES.md)

| Classe | Silhueta e materiais | Arma e acessórios |
| --- | --- | --- |
| Guardião | Ombros largos, placas azul-ardósia e rebites de cobre sobre o traje curto. | Espada reta e escudo alto com reforços em bronze. |
| Explorador | Perfil mais estreito, couro e tecido verde-azulado com gola ocre e aljava nas costas. | Arco longo curvo de madeira e corda clara. |
| Arcanista | Capa em camadas, mantos ametista e gola angulosa. | Cajado com armação metálica e cristal ciano. |

Abra **Aparência** com **U** para alterar rosto, cabelo, pele, olhos, corpo, roupa, armadura, capacete, botas, luvas ou acessório. As onze categorias têm três alternativas cada. O retrato usa a malha ativa do personagem. Os dois kits anteriores continuam disponíveis. Um personagem legado conserva seu kit visual até a primeira personalização e mantém o tipo de armamento de seu kit. As classes avançadas usam diretamente os modelos novos. A aparência é cosmética. A bolsa controla o equipamento do Amuleto das Marés, que aparece no torso quando vestido.

## Padrão para as próximas classes

Cada classe precisa ser reconhecível pela silhueta, pelo acessório dominante e pela arma em repouso. Aplique a mesma escala do rig, reserve espaço para o giro do braço e teste cabeça e arma tanto no retrato quanto na câmera oblíqua. Use volumes, motivos e contrastes próprios de Nexoria.

| Classe planejada | Direção a prototipar |
| --- | --- |
| Alquimista | Avental assimétrico, frascos arredondados em blocos e vidro esverdeado. |
| Duelista | Linha esguia, faixa lateral e florete de guarda curva. |
| Artífice | Mochila de ferramentas, braçadeira mecânica e malho de bancada. |
| Druida | Capuz orgânico, fibras e talismã de madeira que se lê de perfil. |
| Cronomante | Casaco geométrico com discos e mostrador de cobre. |
| Sentinela | Proteção vertical, lanterna de vigília e arma de haste. |
| Tecelão Astral | Manto de abas leves, motivos de constelações e foco luminoso compacto. |

A câmera inicia em tamanho ortográfico 9,15 e mantém zoom e seguimento suave. As marcas de perigo no chão usam o alcance da simulação e uma paleta independente da água e das pedras. Durante exploração, pontos de interação usam tons quentes. Em combate, púrpura, laranja e ciano distinguem avisos, golpes e magia.

[Diretrizes de produção](PIXEL_ART_GUIDELINES.md) · [Biblioteca de shaders](SHADERS_AND_MATERIALS.md) · [Referência visual](PIXSHARD_REFERENCE.md)

## Interfaces da Etapa 04

O bronze acompanha âncoras, cantos e ações confirmadas. A pedra azul-ardósia e a turquesa ligam a interface ao Arquivo. A prancheta de retratos privilegia silhueta de classe, cor e equipamento. No Atlas, a carta ilustrada representa o acervo visual e as regiões em planejamento. O traçado interativo lê o desenho jogável. O estudo de PixShard usou a [referência pública](PIXSHARD_REFERENCE.md) para organizar leitura de combate e proporções da HUD. O [sistema visual](UI_DESIGN_SYSTEM.md) registra os componentes de Nexoria.

## Arquitetura da Etapa 06

O Bairro do Canal usa pedra quente, telha ferrugem e ferragens turquesa. A Capital combina platibandas de cobalto com pórticos de calcário. Na Aldeia das Nascentes, a madeira e os verdes das copas dominam fachadas baixas. O Porto e a Ilha contrastam os cais de madeira com o leito azul e tecidos em índigo. A Galeria Cristalina usa piso escuro, rocha violeta e veios luminosos.

As construções usam malhas originais no Godot e as máscaras Pixel Art já presentes no projeto. A malha agrupa as peças de um lote em uma superfície indexada. Cada vértice indica cor, camada de textura e emissão. O shader usa projeção por face dominante, amostragem nearest e iluminação em faixas. Telhados inclinados, colunatas, chaminés, cúpulas, terraços e serrilhas mudam a silhueta antes da aplicação de textura.

Nos interiores, as paredes do fundo e da esquerda permanecem altas. As paredes do primeiro plano aparecem em corte para a câmera oblíqua, com limites físicos. Luminárias locais assinalam bancada e saída. A referência pública de PixShard forneceu contexto de leitura em vista oblíqua para o gênero. As plantas, geometrias e ocupações do novo bairro foram desenhadas para Nexoria. [Referência](https://pixshard.com/?lang=pt) · [Bairro do Canal em execução](capturas/etapa-06/01-vale_bairro.png)

## Etapa 08.1 · Pedra, água e vegetação

O Vale usa oliveira e musgo com calcário, barro e luz de mel. Os caminhos principais têm menos variação cromática que as margens. O Bairro do Canal combina madeira escura, telhas queimadas, tecido claro e lanternas de cobre. A Capital usa colunas claras, pano azul e latão nas entradas públicas. Na Academia, as pedras têm tons quentes, o canal usa verde mineral e azul profundo, e o Observatório usa metal fosco e anéis de latão. A Cisterna trabalha com ardósia fria e pátina verde para separar mecanismo, água e cristais.

A câmera permanece ortográfica. O tamanho e os encaixes dos personagens seguem as proporções da Etapa 03. Insígnias e ferragens chanfradas mudam a leitura dos volumes sem exigir outro rig. Os moradores mantêm os retratos originais enquanto os modelos ganham mandíbula, peito e mangas em camadas. [Pranchas técnicas originais](arte/etapa-08-1/)
