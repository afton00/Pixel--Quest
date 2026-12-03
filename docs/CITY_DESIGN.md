# Cidades de Nexoria · Etapa 06/15

O Bairro do Canal amplia o Vale do Despertar pelo portão leste. Da área inicial, siga a placa e o caminho de lajotas. Vire para norte na muralha baixa e atravesse a abertura do bairro. A Estação Cívica fica na praça, diante da fonte. Pressione **E** para consultar destinos ou entrar em um estabelecimento identificado. As outras cidades têm embarque de volta para o Vale. **N** abre o Atlas. O botão **Biblioteca**, na HUD, mostra as evidências registradas.

## Territórios existentes

| Recorte examinado | Uso na Etapa 06 |
| --- | --- |
| Vale do Despertar | A casa, as barracas, a ponte, as hortas, o pátio da Vigília e o Arquivo formam o núcleo existente. A estrada leste leva a bairros novos de residências, comércio e educação. |
| Várzea dos Moinhos | As rodas d’água e a medição das vazões inspiram a cooperativa de grãos e os moinhos da Vila Alta. |
| Floresta Primordial e Bosque das Nascentes | O caminho dos guardas, a clareira em regeneração e a estação de trilha orientam a aldeia de viveiristas e artesãos da resina. |
| Reino das Montanhas | O passo, as pontes e as curvas de nível dão origem à Vila das Sete Lajes, com escola de cartografia e oficina de pontes. |
| Pântano Ancestral | As passarelas e os níveis de cheia oferecem referências para a circulação junto à água e a leitura de marés. |
| Desfiladeiro dos Gigantes | A passagem de cargas e suas camadas históricas dão origem ao entreposto e ao museu das caravanas. |
| Cisterna das Marés | Os circuitos hidráulicos e o Arquivo orientam a Biblioteca das Águas e a Galeria Cristalina. A Cisterna continua acessível pela campanha. |

As cidades remotas são recortes urbanos autônomos ligados à Estação Cívica. As travessias anteriores continuam representadas no Atlas continental. Uma planta urbana de uma região planejada representa seu núcleo habitado. A implantação de biomas extensos segue no catálogo regional. [Catálogo de regiões](REGION_CATALOG.md)

## Assentamentos exploráveis

| Cidade | Tipo | Cultura e arquitetura | Lotes |
| --- | --- | --- | ---: |
| Vale do Despertar · Bairro do Canal | Comunidade inicial | Cooperativa das águas, pedra quente, telhas ferrugem e pontes de madeira. | 16 |
| Capital da Sabedoria | Capital | Conselho público, arquivos rivais, pátios com colunatas, calcário creme e telhas cobalto. | 15 |
| Entreposto dos Gigantes | Cidade comercial | Balanças de referência, pátios de carga, barro vermelho e lonas turquesa. | 14 |
| Vila Alta dos Moinhos | Vila agrícola | Rodízio do moinho e das lavouras, casas ocre e hortas com lotes de cultivo. | 14 |
| Aldeia das Nascentes | Povoado florestal | Viveiros de recuperação, madeira, telhados verdes e resina âmbar. | 14 |
| Porto do Estuário | Cidade portuária | Práticos e estivadores, galpões de pedra, telha azul e dois cais caminháveis. | 15 |
| Cidade dos Inventores | Cidade tecnológica | Reuso de componentes, serrilhas de metal, cobre e vidro verde. | 15 |
| Vila das Sete Lajes | Comunidade montanhosa | Pedra marcada por equipes de pedreiros, granito frio e cobre. | 14 |
| Galeria Cristalina | Cidade subterrânea | Inspeção de goteiras, terraços de pedra violeta e veios luminosos. | 14 |
| Cidade das Duas Águas | Civilização antiga | Pátios de coleta de chuva, faiança azul, platibandas e arenito. | 14 |
| Ilha das Três Correntes | Assentamento insular | Calendário de marés, cais, velas índigo e recifes claros. | 14 |
| Santuário dos Quatro Solos | Cidade mágica | Guardiões dos hortos, torres ametista e cristais verdes. | 14 |
| Colégio das Planícies Celestiais | Centro acadêmico | Medições de sombra, cúpula de observação, pedra clara e latão. | 15 |
| **Total** | | **176 interiores e 12 espaços cívicos ao ar livre** | **188** |

## Escola, comércio e moradia

O bairro inicial reúne quatro residências, mercado, pousada, estábulo, horta, oficina, ferraria, enfermaria, escola, biblioteca, museu, laboratório e academia. Cada lote tem nome, categoria, ocupação prevista e ponto de trabalho. A Estação Cívica e as ruas ligam os quatro quarteirões. No lado sul, três pontes conectam as duas margens. O Pátio do Sino e a Academia ficam próximos pela rua das hortas.

Use **E** junto à bancada, ao balcão ou ao monumento para ler o problema local. O jogo registra a evidência na Biblioteca após a resposta correta, com feedback e histórico de tentativas. Mercados trocam Folhas de Bruma por tinta, oficinas fabricam a receita da campanha, pousadas recuperam os recursos do personagem e enfermarias recuperam vida. Os 22 exercícios cobrem matemática, geografia, sustentabilidade, história, arquitetura e organização urbana.

## Circulação e sessão

- As plantas em `world/cities/plans/` identificam lotes e paletas. A cena `world/cities/settlement.tscn` instancia a geometria no carregador de regiões. As ruas, obstáculos e acessos alimentam uma malha nativa de navegação.
- Os moradores de ambientação percorrem rotas entre os lotes e a praça. Os nomes e ofícios nos lotes dão pontos de partida à etapa seguinte de NPCs com fala, agendas e missões.
- As portas usam o alcance e a face de entrada para validar a transição. A sala usa a projeção ortográfica com paredes em corte, luz interna e saída junto à porta. A região mantém montadas as salas ocupadas e libera as vazias.
- Na sessão online, o servidor valida deslocamento, transações e respostas. O cliente recebe os resultados e o registro próprio. A negociação de capacidade usa o canal da sessão e preserva as assinaturas de RPC existentes.

[Catálogo de construções](BUILDING_CATALOG.md) · [Estado e testes](PROJECT_STATUS.md) · [Atlas capturado no jogo](capturas/etapa-06/atlas-urbano.png)
