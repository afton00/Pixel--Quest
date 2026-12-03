# Mapa do mundo

## Percurso da primeira expansão

O norte corresponde a Z negativo. As coordenadas abaixo são pares X e Z do mundo, em metros de jogo. O desenho indica conexões e o sentido da caminhada. As coordenadas dos marcos são a referência quando for preciso localizar um ponto com precisão.

```text
                              NORTE
                                ↑
                 Arquivo do Vale · portal da Cisterna
                                │
             hortas e ponte ── povoado ── pátio de treino
                                │
                     estrada sul · marco do Vale
                                │
                       transição terrestre Z 36
                                │
                           marco da Floresta
                                │
           ponte do córrego ─ estrada ─ clareira em regeneração
                  │             │                   │
             leito do córrego   │                 ruínas
                  │       Estação dos Rastros       │
      trilha oculta oeste       │              Mirante da Crista
                  │             ╰──────────── cascata e crista
           baú atrás do rochedo
```

| Ponto | X e Z | Acesso ou função |
| --- | --- | --- |
| Portal do Arquivo | 0 e −10,42 | Entrada na Cisterna com as condições da campanha do Vale. |
| Marco do Vale | 0 e 28 | Ative a viagem rápida no Caminho dos Marcos. |
| Transição terrestre | 0 e 36 | Caminhe pelo corredor central para cruzar entre as regiões. |
| Marco da Floresta | 0 e 43 | Sintonize os dois marcos por visita física para usar a viagem rápida. |
| Leito do Córrego | −11 e 61 | Descoberta sobre escoamento no lado oeste. A travessia da ponte fica perto de −19 e 62. |
| Clareira em Regeneração | 12 e 69 | Descoberta de sucessão ecológica em um desvio a leste. |
| Ruínas | 12 e 80 | Marco de pedra entre a clareira e a crista. |
| Estação dos Rastros | 0 e 83 | Ponto de encontro e acesso ao Cedrilho de Trilha. |
| Mirante da Crista | 17 e 92 | Descoberta sobre curvas de nível e declive. |
| Esconderijo | −25 e 91 | Baú fora da estrada principal. |
| Cachoeira | 27 e 102 | Referência no trecho alto oriental. |

Pressione **E** junto aos marcos para interagir. A travessia a pé serve como rota de ida e volta. Com a sela obtida na Estação dos Rastros, pressione **M** nos trechos externos para montar ou desmontar. [Desenho do mundo](WORLD_DESIGN.md)

## Percurso das fronteiras

A aba **Rotas** do Atlas liga áreas desenhadas em escala esquemática. As cartas regionais mostram estradas, desvios, água, portais e estações de campo do terreno. Ao visitar um novo setor, o servidor registra a descoberta e revela a carta do personagem.

| Origem | Saída | Destino |
| --- | --- | --- |
| Vale do Despertar | Ponte oeste, próxima a Z 4 | A Várzea fica além de X −16. A saída para o Vale é pelo mesmo caminho. |
| Floresta Primordial | Prolongamento da trilha da crista, próximo a X 0 | O Bosque das Nascentes começa além de Z 116. |
| Bosque das Nascentes | Passo, em X −4 e Z 203 | Reino das Montanhas. O retorno fica na entrada da estrada dos cargueiros. |
| Bosque das Nascentes | Rota das palafitas, em X 5 e Z 191 | Pântano Ancestral. O portal da primeira passarela retorna ao Bosque. |
| Reino das Montanhas | Estrada baixa, em X 351 e Z 134 | Desfiladeiro dos Gigantes. O arco da rota de carga retorna às Montanhas. |
| Refúgio das Sete Lajes e Vila das Palafitas | Marcos de viagem rápida | Viaje nos dois sentidos depois de descobrir Montanhas e Pântano. |

Nas cinco áreas de campo, **E** registra a estação ao alcance. Comece pelo morador, siga a baliza de medição e conclua no ponto de entrega. O diário e o mapa indicam a próxima parada. A Biblioteca exibe a evidência, a observação e a explicação da atividade. A sela da Floresta continua funcionando em solo firme dos novos recortes.

## Ligações planejadas

A implantação avança por circuitos com retorno à rota principal e atividades verificáveis. Cada seta indica uma ligação planejada com retorno pelo mesmo acesso ou pelo desvio descrito. Os números correspondem ao catálogo. [Identidade, história e conhecimento de cada região](REGION_CATALOG.md)

| Onda | Novas regiões | Entrada principal e alternativas previstas |
| --- | --- | --- |
| A · Bacia do Vale | 01 Vale do Despertar, 02 Floresta Primordial | Estrada terrestre entre 01 e 02. A Cisterna continua ligada ao Arquivo como masmorra. Os marcos complementam a rota. |
| B · Encostas e várzea · Jogável | 03 Reino das Montanhas, 13 Pântano Ancestral, 16 Desfiladeiro dos Gigantes | Da Floresta, o caminho alto sobe a 03 e a margem leva a 13. A rota de carga de 03 desce a 16, com trilha secundária para a base do paredão. |
| C · Rotas do interior | 04 Deserto das Civilizações, 05 Cidade dos Inventores, 06 Reino Vulcânico, 08 Cavernas Cristalinas | De 16, a estrada de carga entra em 04. De 04, o canal leva a 05 e uma via antiga a 06. De 03, uma pedreira dá acesso a 08. Uma galeria em 08 retorna a 06. |
| D · Costa e estuário | 07 Arquipélago Perdido, 14 Reino Submerso, 17 Fronteira Tecnológica | De 13, o cais liga a 07. Barcos de 07 alcançam 14 e 17. Uma eclusa retorna de 14 à estação de 17. |
| E · Alturas e bibliotecas | 09 Planícies Celestiais, 10 Capital da Sabedoria, 11 Bosque dos Elementos, 12 Terras Congeladas, 15 Ilhas Flutuantes | De 03, a estrada de altitude segue a 09 e o passo glacial leva a 12. De 09, a via dos observatórios chega a 10 e as torres de embarque levam a 15. Jardins da Capital ligam 10 a 11. Um caminho botânico de 11 retorna a 02. |
| F · Investigação final | 18 Ruínas do Tempo, 19 Terras Corrompidas, 20 Santuário do Conhecimento | De 10, o corredor do Arquivo leva a 18. Uma linha de transporte liga 18 a 19, com acesso alternativo por 11. O Santuário abre um percurso terrestre por 19 e um segundo acesso tardio por 15. |

O grafo das ondas C–F orienta a produção de ligações e marcos. Ele passa por prototipagem de rotas, teste de leitura a pé e revisão em partidas cooperativas antes de virar fronteira do mundo jogável.
