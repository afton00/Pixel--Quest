# Catálogo de criaturas · Etapa 10

O catálogo registra 112 espécies em 15 categorias. Cada espécie declara habitat, silhueta, partes e textura, vida, movimento, percepção, território, ataques, fraqueza, resistência, XP e material próprio. O **Campo de Observação**, junto ao portão leste do Vale, permite escolher e enfrentar qualquer uma das 112. Onze grupos de dois espécimes também ocupam áreas da Várzea, Floresta Primordial, Bosque das Nascentes, Reino das Montanhas, Pântano Ancestral e Desfiladeiro dos Gigantes. A Galeria Cristalina e o Arquivo Profundo têm elenco próprio. As regiões planejadas já têm espécies jogáveis no Campo de Observação. [Catálogo de jogo](../combat/creatures/catalog.tres) · [Implantação de fauna](../world/dungeons/wildlife_catalog.tres)

A arte usa malhas de cubos, prismas, cilindros facetados e cristais montados em ossos do Godot. Garras, presas, asas, brocas, espinhos, antenas, braços, placas e núcleos mudam a geometria e a leitura da postura. As variantes de locomoção mudam a posição e o movimento das articulações. Cada rig contém repouso, caminhada, corrida, patrulha, ataque, especial, preparo, defesa, dano, atordoamento, fuga e derrota. O contorno e a projeção de textura seguem a biblioteca do jogo. A folha original e o material Calcita vieram do GPT Image Generator. O material foi reduzido para 64 × 64 com amostragem pelo mais próximo no Godot. [Conceitos originais](capturas/etapa-10/conceitos-cristalinos.png) · [Textura de calcita](../assets/textures/equipment/calcite.png) · [Referência visual](PIXSHARD_REFERENCE.md)

A IA usa estados locais em GDScript. Ameaça soma dano, apoio e alertas de criaturas de grupo. A percepção considera alcance, altura e paredes. As espécies podem perseguir, recuar, emboscar, reforçar vizinhos, defender-se ou retornar ao território. A fraqueza multiplica dano elemental por 1,42 e a resistência por 0,64. O Bestiário guarda observações e vitórias do personagem. A tabela registra os padrões de alerta dos ataques. O catálogo em execução apresenta detalhes e descrição de cada espécie.

## Criaturas cristalinas

| Espécie | Habitat de referência | Padrões | Fraqueza / resistência | Material |
| --- | --- | --- | --- | --- |
| Caranguejo de Calcita | Galeria Cristalina | cone, linha | eletricidade / gelo | Placa de calcita |
| Louva-de-Lâmina | Galeria Cristalina | linha, retângulo | fogo / físico | Fio de aragonita |
| Ampola de Gipsita | Cavernas Cristalinas | linha, círculo | eletricidade / gelo | Ampola de gipsita |
| Corte de Dolomita | Cavernas Cristalinas | cone, retângulo | eletricidade / gelo | Lâmina dolomítica |
| Nó de Quartzo | Cavernas Cristalinas | anel, cruz | eletricidade / gelo | Trava de quartzo |
| Vidraça Percussora | Cavernas Cristalinas | círculo, cone | eletricidade / gelo | Lâmina percussora |
| Drusa dos Meandros | Cavernas Cristalinas | retângulo, linha | eletricidade / gelo | Segmento de drusa |
| Morsa de Ametista | Cavernas Cristalinas | linha, anel | eletricidade / gelo | Ametista de broca |
| Vulto da Cavidade Rosa | Cavernas Cristalinas | cruz, círculo | eletricidade / gelo | Reflexo da cavidade |

## Criaturas subterrâneas

| Espécie | Habitat de referência | Padrões | Fraqueza / resistência | Material |
| --- | --- | --- | --- | --- |
| Toupeira de Galena | Galeria Cristalina | linha, círculo | arcano / físico | Dente de galena |
| Mestre Dente de Galena | Galeria Cristalina | linha, anel, cone | gelo / físico | Cunha de galena |
| Atravessa-Veios | Desfiladeiro dos Gigantes | linha, cone | natureza / gelo | Placa de veio |
| Lagarto de Cornija | Desfiladeiro dos Gigantes | retângulo, linha | natureza / gelo | Escama da cornija |
| Saca-Argila | Desfiladeiro dos Gigantes | linha, círculo | natureza / gelo | Talhador de argila |
| Dedos de Arenito | Desfiladeiro dos Gigantes | cruz, cone | natureza / gelo | Dedo de arenito |
| Ferrão da Escavação | Desfiladeiro dos Gigantes | linha, anel | natureza / gelo | Ferrão de calco |
| Parede de Três Cotas | Desfiladeiro dos Gigantes | retângulo, anel | natureza / gelo | Escora de três cotas |
| Erosor de Bolsão | Desfiladeiro dos Gigantes | círculo, cruz | natureza / gelo | Garra de bolsão |

## Criaturas aquáticas

| Espécie | Habitat de referência | Padrões | Fraqueza / resistência | Material |
| --- | --- | --- | --- | --- |
| Vigia Salmoural | Cisterna das Marés | linha, círculo, retângulo | eletricidade / gelo | Escama do salmoural |
| Raia do Farol | Arquipélago Perdido | linha, retângulo | eletricidade / físico | Vela da raia |
| Carangola de Maré | Arquipélago Perdido | cone, anel | eletricidade / físico | Pinça de búzios |
| Branquial de Sal | Arquipélago Perdido | cruz, cone | eletricidade / físico | Grelha branquial |
| Lula da Corrente Morta | Arquipélago Perdido | círculo, retângulo | eletricidade / físico | Bico da corrente morta |
| Ouriço de Navegação | Arquipélago Perdido | anel, círculo | eletricidade / físico | Espinho direcional |
| Peixe-Flauta do Estuário | Arquipélago Perdido | linha, cone | eletricidade / físico | Escama da flauta |
| Escafandro Abissal | Arquipélago Perdido | retângulo, cruz | eletricidade / físico | Válvula abissal |

## Guardiões ancestrais

| Espécie | Habitat de referência | Padrões | Fraqueza / resistência | Material |
| --- | --- | --- | --- | --- |
| Arconte da Ressonância | Galeria Cristalina | cone, anel, cruz, círculo | eletricidade / arcano | Faceta do Arconte |
| Coro da Salmoura | Cisterna das Marés | retângulo, anel, linha, círculo | fogo / gelo | Registro de salmoura |
| Porteiro do Calendário | Ruínas do Tempo | linha, retângulo | eletricidade / arcano | Palheta de calendário |
| Herdeiro das Balizas | Ruínas do Tempo | retângulo, anel | eletricidade / arcano | Encaixe de baliza |
| Serrador do Dia Intercalar | Ruínas do Tempo | linha, cruz | eletricidade / arcano | Dente intercalar |
| Canto do Oco | Ruínas do Tempo | anel, cone | eletricidade / arcano | Roseta do oco |
| Báculo de Bronze Verde | Ruínas do Tempo | cruz, círculo | eletricidade / arcano | Bucha de bronze |
| Travessa de Idades | Ruínas do Tempo | cone, retângulo | eletricidade / arcano | Placa de idade antiga |
| Fuso Branco de Pedra | Ruínas do Tempo | círculo, anel | eletricidade / arcano | Fuso branco |

## Animais selvagens

| Espécie | Habitat de referência | Padrões | Fraqueza / resistência | Material |
| --- | --- | --- | --- | --- |
| Cervo do Brejo | Vale do Despertar | cone, linha | gelo / natureza | Ponta de galhada do brejo |
| Queixo-de-Jacarandá | Vale do Despertar | linha, retângulo | gelo / natureza | Lasca da mandíbula de jacarandá |
| Raposa do Ocre | Vale do Despertar | cone, círculo | gelo / natureza | Mecha de raposa ocre |
| Falcão das Hortas | Vale do Despertar | linha, círculo | gelo / natureza | Pena de falcão ribeirinho |
| Quebra-Casca de Várzea | Vale do Despertar | retângulo, cone | gelo / natureza | Guarda de casca |
| Ratel da Rabeta | Vale do Despertar | cruz, linha | gelo / natureza | Esporão da rabeta |
| Lontra de Vidro | Vale do Despertar | círculo, retângulo | gelo / natureza | Seixo da lontra |

## Criaturas florestais

| Espécie | Habitat de referência | Padrões | Fraqueza / resistência | Material |
| --- | --- | --- | --- | --- |
| Bramo da Serapilheira | Floresta Primordial | cone, círculo | fogo / físico | Nó de serapilheira |
| Lesto dos Cedros | Floresta Primordial | linha, cone | fogo / físico | Lâmina de cedro oco |
| Aurímetro do Dossel | Floresta Primordial | linha, anel | fogo / físico | Antena do dossel |
| Bagre de Raiz | Floresta Primordial | retângulo, cone | fogo / físico | Barbatana de raiz |
| Guarda-Fungo de Pólen | Floresta Primordial | anel, cruz | fogo / físico | Disco de pólen |
| Mariposa dos Vaus | Floresta Primordial | círculo, linha | fogo / físico | Membrana da mariposa |
| Vigília dos Brotos | Floresta Primordial | cruz, anel | fogo / físico | Selo de germinação |

## Golems

| Espécie | Habitat de referência | Padrões | Fraqueza / resistência | Material |
| --- | --- | --- | --- | --- |
| Aferidor das Lajes | Reino das Montanhas | retângulo, linha | arcano / gelo | Peso das Sete Lajes |
| Arco-de-Mica | Reino das Montanhas | cone, anel | arcano / gelo | Chapa de mica arqueada |
| Gárgula Penteada | Reino das Montanhas | linha, cone | arcano / gelo | Dente da cornija |
| Marmoreiro das Fendas | Reino das Montanhas | linha, cruz | arcano / gelo | Cinzel das fendas |
| Batedor de Morainas | Reino das Montanhas | círculo, cone | arcano / gelo | Testemunho de moreia |
| Pilão das Encostas | Reino das Montanhas | anel, retângulo | arcano / gelo | Base de pilão |
| Ombreira de Tálus | Reino das Montanhas | cruz, linha | arcano / gelo | Ombreira de tálus |

## Elementais

| Espécie | Habitat de referência | Padrões | Fraqueza / resistência | Material |
| --- | --- | --- | --- | --- |
| Fornalha de Orvalho | Bosque dos Elementos | círculo, linha | fogo / eletricidade | Núcleo de orvalho |
| Anel de Alúvio | Bosque dos Elementos | anel, retângulo | fogo / eletricidade | Anel de alúvio |
| Fole de Turfa | Bosque dos Elementos | cone, anel | fogo / eletricidade | Poro de turfa |
| Talis de Argila | Bosque dos Elementos | retângulo, círculo | fogo / eletricidade | Disco de argila |
| Ligno da Tempestade | Bosque dos Elementos | cruz, linha | fogo / eletricidade | Ramo fulgurado |
| Vento dos Quatro Solos | Bosque dos Elementos | linha, cruz | fogo / eletricidade | Fita dos quatro solos |
| Limo em Vigília | Bosque dos Elementos | círculo, cone | fogo / eletricidade | Escudo de limo |

## Monstros vulcânicos

| Espécie | Habitat de referência | Padrões | Fraqueza / resistência | Material |
| --- | --- | --- | --- | --- |
| Lava-de-Lombo | Reino Vulcânico | anel, cone | gelo / físico | Crosta de lava |
| Salamandra de Obsidiana | Reino Vulcânico | linha, retângulo | gelo / físico | Lâmina obsidiana |
| Forjador da Caldeira | Reino Vulcânico | retângulo, cruz | gelo / físico | Ombreira da caldeira |
| Martelo de Enxofre | Reino Vulcânico | linha, círculo | gelo / físico | Broca sulfúrea |
| Cinzel da Cratera | Reino Vulcânico | linha, cone | gelo / físico | Haste de cratera |
| Bilha de Cinzas | Reino Vulcânico | círculo, anel | gelo / físico | Casco de cinzas |
| Falcão Piroclástico | Reino Vulcânico | cruz, linha | gelo / físico | Escama piroclástica |

## Criaturas congeladas

| Espécie | Habitat de referência | Padrões | Fraqueza / resistência | Material |
| --- | --- | --- | --- | --- |
| Urso de Friso | Terras Congeladas | cone, anel | fogo / natureza | Placa de friso |
| Fio de Geada | Terras Congeladas | linha, círculo | fogo / natureza | Segmento de geada |
| Morse de Crista | Terras Congeladas | linha, cone | fogo / natureza | Presa da banquisa |
| Lanterneira Boreal | Terras Congeladas | círculo, cruz | fogo / natureza | Globo boreal |
| Lince de Neve Velha | Terras Congeladas | retângulo, linha | fogo / natureza | Pelame de neve velha |
| Corvo da Máscara Branca | Terras Congeladas | cone, retângulo | fogo / natureza | Crista do corvo branco |
| Batente do Degelo | Terras Congeladas | cruz, anel | fogo / natureza | Pino de degelo |

## Autômatos

| Espécie | Habitat de referência | Padrões | Fraqueza / resistência | Material |
| --- | --- | --- | --- | --- |
| Contador de Dentes | Cidade dos Inventores | linha, retângulo | arcano / físico | Relé de engrenagem |
| Bastidor de Cobre | Cidade dos Inventores | cone, cruz | arcano / físico | Blindagem de cobre |
| Sinaleiro de Pinhão | Cidade dos Inventores | círculo, linha | arcano / físico | Pinhão luminoso |
| Puntão de Cartógrafo | Cidade dos Inventores | linha, cone | arcano / físico | Junção de compasso |
| Pórtico dos Calibradores | Cidade dos Inventores | retângulo, anel | arcano / físico | Pino de aferição |
| Varredor de Fios | Cidade dos Inventores | cruz, linha | arcano / físico | Bobina de varredor |
| Curto da Oficina Surda | Cidade dos Inventores | anel, círculo | arcano / físico | Relé carbonizado |

## Dragões

| Espécie | Habitat de referência | Padrões | Fraqueza / resistência | Material |
| --- | --- | --- | --- | --- |
| Nácar da Corrente Alta | Ilhas Flutuantes | linha, círculo | eletricidade / gelo | Membrana de nácar |
| Cascavel das Âncoras | Ilhas Flutuantes | linha, retângulo | eletricidade / gelo | Cascalho de âncora |
| Draco dos Três Diques | Ilhas Flutuantes | cone, anel | eletricidade / gelo | Chifre dos diques |
| Lâmina de Vela Parda | Ilhas Flutuantes | cruz, linha | eletricidade / gelo | Nervura de vela parda |
| Garça de Brasa Mansa | Ilhas Flutuantes | círculo, cone | eletricidade / gelo | Pluma de brasa |
| Serpe do Lastro | Ilhas Flutuantes | retângulo, cruz | eletricidade / gelo | Placa de lastro |
| Ovo Andante das Copas | Ilhas Flutuantes | anel, linha | eletricidade / gelo | Casca dos ares |

## Entidades mágicas

| Espécie | Habitat de referência | Padrões | Fraqueza / resistência | Material |
| --- | --- | --- | --- | --- |
| Lume do Manuscrito | Capital da Sabedoria | linha, círculo | físico / natureza | Selo de manuscrito |
| Copista dos Ecos | Capital da Sabedoria | cruz, anel | físico / natureza | Prisma de eco |
| Véu das Prensas | Capital da Sabedoria | círculo, retângulo | físico / natureza | Filamento de véu |
| Jardim de Tinta | Capital da Sabedoria | cone, cruz | físico / natureza | Carga de tinta viva |
| Grifo de Marfim Velado | Capital da Sabedoria | retângulo, cone | físico / natureza | Placa de marfim fictício |
| Bruxa dos Esquemas | Capital da Sabedoria | linha, anel | físico / natureza | Ficha de esquema |
| Acrostal de Papel | Capital da Sabedoria | círculo, linha | físico / natureza | Canto de acrostal |

## Criaturas corrompidas

| Espécie | Habitat de referência | Padrões | Fraqueza / resistência | Material |
| --- | --- | --- | --- | --- |
| Rato do Lodo Luminoso | Terras Corrompidas | cone, linha | fogo / físico | Placa de lodo |
| Fenda de Carvão Violeta | Terras Corrompidas | linha, anel | fogo / físico | Nó violeta de carvão |
| Andarilho Pós-Cheia | Terras Corrompidas | retângulo, cruz | fogo / físico | Lâmina pós-cheia |
| Pata de Vala | Terras Corrompidas | linha, círculo | fogo / físico | Broca de vala |
| Túnica dos Meios-Fios | Terras Corrompidas | cruz, linha | fogo / físico | Sensor semicorrompido |
| Catarrocha de Ocre Negro | Terras Corrompidas | círculo, cone | fogo / físico | Ângulo de ocre negro |
| Dardo do Limiar Roxo | Terras Corrompidas | linha, retângulo | fogo / físico | Placa do limiar |

## Entidades astrais

| Espécie | Habitat de referência | Padrões | Fraqueza / resistência | Material |
| --- | --- | --- | --- | --- |
| Polidor de Zênite | Planícies Celestiais | linha, cruz | gelo / arcano | Haste de zênite |
| Ocaso de Sete Pontos | Planícies Celestiais | anel, cone | gelo / arcano | Fragmento do ocaso |
| Estrela Reversa | Planícies Celestiais | cruz, círculo | gelo / arcano | Roseta reversa |
| Mirante de Órbita Dupla | Planícies Celestiais | retângulo, anel | gelo / arcano | Pináculo de órbita |
| Lagarta das Sombras | Planícies Celestiais | linha, círculo | gelo / arcano | Cápsula de sombra |
| Asa do Equinócio | Planícies Celestiais | cone, linha | gelo / arcano | Vértebra do equinócio |
| Monge dos Astros Baixos | Planícies Celestiais | círculo, cruz | gelo / arcano | Extremo astral |
