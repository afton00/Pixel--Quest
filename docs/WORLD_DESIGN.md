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
