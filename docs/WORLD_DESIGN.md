# Mundo e exploração de Nexoria

## Continente dos arquivos fragmentados

Uma fragmentação dispersou tecnologias, práticas e memórias. As comunidades preservaram técnicas distintas conforme os recursos e riscos do lugar onde vivem. No Vale do Despertar, Iara Vidal ajuda a restaurar os canais que sustentam hortas e arquivos. Miro registra marcos da ponte, da colina e da trilha norte. A Carta do Vale e a irrigação restaurada abrem o acesso à Cisterna das Marés, uma masmorra da campanha que fica fora da contagem das vinte regiões continentais.

A primeira expansão segue pelo sul. As antigas guardas da Floresta Primordial mantinham postos e marcos para medir a água que abastecia o Vale. Hoje o caminho passa por pontes, ruínas e vestígios de cheias. O jogador compara o que vê com mapas e anotações do posto florestal. Em regiões futuras, documentos contraditórios retornam ao Arquivo como evidências da investigação conduzida por Iara.

## Primeira expansão

| Área | Leitura de percurso | Descoberta |
| --- | --- | --- |
| Vale do Despertar | O Caminho dos Marcos prolonga o eixo ao sul do pátio. Os marcos sinalizam a transição da vila para o corredor florestal. | Irrigação e cartografia da campanha, com saída a pé em direção à Floresta. |
| Floresta Primordial | Uma trilha principal liga a entrada à Estação dos Rastros, com desvios que reencontram a rota. Água, altura e silhuetas das árvores ajudam a orientar o retorno. | Três pontos de aprendizagem e um esconderijo atrás do rochedo guardam registros e Âmbar do Dossel. |
| Cisterna das Marés | O portal no Arquivo continua sendo o acesso à masmorra, com seus próprios pontos de chegada e saída. | A campanha mantém válvulas, guardiões, chefe e tesouro. |

O percurso indica a rota principal antes de oferecer desvios. Troncos, rochas e muros ajudam a identificar passagens entre copas. Os dois marcos de viagem rápida exigem visita física para sintonização. A Estação dos Rastros libera o Cedrilho de Trilha por personagem para deslocamento pela estrada sul e pela Floresta. O circuito principal pode ser concluído a pé. [Mapa do mundo](WORLD_MAP.md)

## Etapa 05/15 · Várzea, Nascentes e fronteiras

A expansão segue duas passagens a pé. A ponte oeste do Vale prolonga o caminho até a Várzea dos Moinhos. O fim da estrada da Floresta abre pelo sul para o Bosque das Nascentes. A partir do Bosque, portais levam ao Reino das Montanhas e ao Pântano Ancestral. Uma estrada no alto das Montanhas leva ao Desfiladeiro dos Gigantes.

| Área | Percurso e identidade | Atividade e recompensa |
| --- | --- | --- |
| Várzea dos Moinhos | Canal entre o pomar, a Vila dos Moinhos e o Lago das Mós. Uma roda animada identifica a tomada a jusante. Há um segundo caminho pela colina e outro pelas ruínas. | Nilo pede duas leituras de cota e um registro da roda. O armazém entrega uma amostra de grãos. |
| Bosque das Nascentes | Trilha principal entre cedros, desvio pelas raízes, ruínas de coletores, lago e gruta do depósito. A mata reaproveita copas em dois níveis de detalhe. | Compare a cobertura do solo e observe a serapilheira. O depósito guarda uma cápsula de sementes. |
| Reino das Montanhas | Vilarejo de pedra, curvas de subida, balizas, galeria de mica e refúgio junto à neve. Uma trilha leva à estrada do Desfiladeiro. | Lina orienta a leitura de duas cotas do terreno e da distância horizontal para estimar a inclinação. O refúgio guarda uma lâmina de mica. |
| Pântano Ancestral | Lagos baixos, caniços, passarela, ruínas inundáveis e casas sobre estacas. A chuva pode elevar a lâmina d'água. | Yuna compara a cota das palafitas com o fundo da bacia. O cesto guarda fibra entrelaçada. |
| Desfiladeiro dos Gigantes | Estrada de carga entre recortes de arenito, ponte clara, rochedo de três faixas e uma gruta perto da cornija. | Ravi acompanha o registro da sequência estratigráfica. Um baú guarda arenito. |

Os cinco recortes novos somam 75.648 m² de área delimitada em planta. A medida descreve a extensão dos recortes do catálogo, incluindo terra, água e relevo. As cenas conservam os limites, rotas, obstáculos e entradas da campanha anterior. A Cisterna permanece acessível pelo Arquivo do Vale.

## Simulação e apresentação

As cenas guardam trilhas, terrenos, construções e pontos de campo em Resources. Cada parcela de 16 m usa a mesma altura para a colisão e a renderização. O runtime aquece cenas no cliente com o carregador assíncrono do Godot. As parcelas próximas ao jogador são montadas antes da entrada e as periféricas entram em lotes. A residência segue a união das posições dos personagens e libera as parcelas vazias. Navegação nativa usa triângulos de relevo adequados à caminhada. A fauna de apresentação usa trajetórias locais e relógio compartilhado. As copas e os detalhes usam MultiMesh, faixas de visibilidade, níveis de detalhe e sombras seletivas. O Desfiladeiro tem ocultação para a face sólida do paredão.

Nos recortes novos, o relógio controla a chuva, neblina, vento, poeira e neve em altitude. Tempestades puxam a fauna para perto de abrigos. O Pântano mostra a subida visual da água sem alterar a rota física. O movimento da roda e dos animais deriva do mesmo relógio de sessão. O servidor decide movimento, viagens, descoberta e evidências. [Arquitetura](ARCHITECTURE.md) · [Mapa](WORLD_MAP.md)

## Direção visual

A câmera ortográfica oblíqua e o acabamento Pixel Art 3D continuam sendo a base. O Vale usa pedra acinzentada, folhagem oliva e água turquesa. A Floresta aprofunda os verdes, aumenta as silhuetas das copas e reserva tons quentes para marcos e sinais. A iluminação muda o clima visual da floresta e mantém contraste entre o personagem, o terreno percorrível e as margens da água. A referência pública de PixShard informa o enquadramento elevado e a leitura de rotas. Nexoria usa geometria, vegetação, materiais e sinalização próprios. [Referência visual](PIXSHARD_REFERENCE.md) · [Diretrizes Pixel Art 3D](PIXEL_ART_GUIDELINES.md)

## Ciclo regional

Um dia na Floresta dura 12 minutos reais. O relógio da sessão orienta luz, chuva, neblina e vento. Quando chove, Rita, o cervo e as aves procuram abrigo. Nos Arcos da Memória, o lume-de-resina também se recolhe e brilha mais ao anoitecer. A apresentação local deriva esses movimentos do relógio compartilhado. A iluminação própria do Vale e da Cisterna permanece associada às áreas de origem.

## Educação pela exploração

Uma descoberta começa com uma evidência visível. As questões têm feedback e permitem novas tentativas. O domínio depende dos critérios pedagógicos de cada atividade e permanece separado do nível de combate. O baú registra a recompensa uma vez por personagem e concede Âmbar do Dossel sem XP. [Desenho educacional](EDUCATIONAL_DESIGN.md) · [Catálogo de regiões](REGION_CATALOG.md)

| Descoberta | Conceito real aplicado |
| --- | --- |
| Leito do Córrego | Sob a ação da gravidade, a água que escoa pela superfície segue das cotas mais altas às mais baixas. Parte da precipitação também pode infiltrar no solo. [USGS · Escoamento no ciclo da água](https://www.usgs.gov/water-science-school/science/streamflow-and-water-cycle) |
| Clareira em Regeneração | Se uma perturbação altera a vegetação e o solo permanece, a recuperação ilustra a sucessão secundária. As espécies e o tempo de recuperação dependem das condições locais. [National Park Service · Sucessão vegetal](https://www.nps.gov/kefj/learn/nature/plant-succession.htm) |
| Mirante da Crista | No mesmo mapa, considerando um intervalo de altitude fixo, curvas de nível mais próximas indicam declive maior. A crista permite comparar a leitura do relevo com o terreno. [USGS · Orientação com mapa e bússola](https://pubs.usgs.gov/publication/fs03501) |

## Montagem e entrega

- Planeje manualmente terreno navegável, bifurcações, pontos de chegada, fronteiras, encontros e descobertas. Use distribuição determinística para preencher camadas secundárias de vegetação e detalhes entre esses marcos.
- Declare cenas, limites, adjacências e portais em recursos de região. Mantenha posição observada, progresso persistente e regras de viagem sob autoridade do servidor. A apresentação local pode derivar mudanças de luz e clima do relógio compartilhado.
- Meça carregamento, liberação e custo de renderização por área. Distribua instâncias repetidas em lotes espaciais e use níveis de detalhe e distâncias de atividade adequados a cada lote. Faça a validação de colisão e de rota a pé junto da validação visual.
- Publique uma região no catálogo jogável quando ela tiver rota de entrada e saída, identidade visual, circuito de exploração, conteúdo pedagógico e verificação local e cooperativa. A ordem das próximas entregas está no mapa. As medidas e os resultados executados ficam no estado do projeto. [Mapa do mundo](WORLD_MAP.md) · [Estado do projeto](PROJECT_STATUS.md)
