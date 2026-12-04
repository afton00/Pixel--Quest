# Estado do projeto

## Revisão da experiência do jogador

A entrada e a HUD foram reconstruídas em torno do primeiro acesso, da escolha de personagem e da exploração. A revisão inclui arte original para a abertura, prévia 3D revisada, menu de campo e ajustes na iluminação e na apresentação pixelada. [Implementação e validação](REVISAO_EXPERIENCIA.md)

## Prompt 22 · primeiro lote · 04/12/2026

A galeria de modelos e a revisão geométrica inicial estão na branch local baseada em `3794eb1`. Os três NPCs narrativos do Vale têm modelos articulados com retratos correspondentes. A regressão percorre todo o catálogo de criaturas. [Execução, capturas e pendências](PROMPT_22.md)

## Continuação do Prompt 23 · 04/12/2026

Passarelas, carroças, aperfeiçoamento, clima regional, alvos do laboratório e quatro planos finais foram acrescentados ao projeto. O relatório apresenta os resultados em solo, modo gráfico e dois clientes locais. [Ensaios](PROMPT_23_FECHAMENTO.md)

## Acabamento de apresentação do Prompt 23

O laboratório separa pose, expressão, variedade de corpo e área inicial das habilidades. A Academia ganhou instrumentos e estudantes nas 19 estações. A água da Etapa 08.1 foi incorporada seletivamente e a primeira forja registra receitas com feedback visual. [Implementação, ensaios e pendências](PROMPT_23_APRESENTACAO.md)

## Moradores, fauna e chefes · 04/12/2026

Falas e escolhas autorizadas dirigem gestos, expressões e retratos. As rotinas usam ferramentas por etapa, transporte e assentos. A fauna ambiente habita seis regiões, com apoio de patas e aproximação do Cedrilho. Os encontros têm capítulos replicados, formas por fase, condutores e avisos que se movem até a posição real de acerto. [Reprodução e limites](PROMPT_23_NPCS_FAUNA_CHEFES.md)

## Movimento, combate e supremas · 04/12/2026

As dez classes estão jogáveis com repousos particulares e corpos por perfil. Armas equipadas e técnicas ofensivas usam preparação, contato e recuperação determinados pelo servidor. As supremas têm silhuetas temporárias e reações locais de cenário. O laboratório permite rever as poses, escolas, recuo e desequilíbrio. [Controles, ensaios e limites](PROMPT_23_MOVIMENTO_COMBATE.md)

## Ensaios prioritários do Prompt 23 · 04/12/2026

Foram medidos os três perfis gráficos em software e o sinal digital de oito sons. Dois perfis de atraso e perda simulados passaram nas 27 verificações em ENet. A sincronização do relógio usa uma medida de ida e volta. A regressão local em WSS passou 63/63. A avaliação humana tem tarefas, gabarito e registro de sessão preparados. [Validação e pendências reais](PROMPT_23_PRIORIDADES.md)

## Animações e comparativos · 04/12/2026

A revisão acrescenta mecanismos nas sete famílias à distância, 20 clipes em cada um dos 112 rigs, 19 perfis anatômicos e objetos cinematográficos dos 20 capítulos. Foram gravados os 20 temas do comparativo, incluindo dois clientes autenticados e sincronizados em cada versão. [Verificação e limites](PROMPT_23_VALIDACAO.md)

## Revisão de animação, ambiente e aprendizagem · 04/12/2026

- Oficinas regionais, ambientação e iluminação das cidades seguem o mundo e o relógio de jogo.
- A Academia oferece onze experimentos adicionais com controles, leituras e diagramas interativos. A simulação pedagógica original continua integrada aos registros de aprendizagem.
- A apresentação deriva 171 planos de etapa a partir da campanha. A câmera segue o propósito, o local e o ator ou objeto da cena.
- Pouso, contato de pé com o piso, rastro de arma, pausa visual, quebra de guarda e condutores por fase estão em jogo.
- O Prompt 23 integral segue parcial. A matriz do PDF separa o que foi incorporado dos acabamentos e ensaios pendentes. [Relatório das 60 seções](PROMPT_23.md)

## Expansão dos repertórios · 04/12/2026

As sete classes adicionais, 18 famílias de armas, 13 ofícios com coleta complementar de madeira, 39 etapas de trabalho dos NPCs, nove novos animais de ambientação e 11 tipos de plano cinematográfico foram integrados ao jogo e à demonstração. As classes usam 42 habilidades, 21 talentos próprios e 14 especializações. A demonstração agora tem 15 destinos.

| Ensaio | Resultado |
| --- | --- |
| Expansão em solo, incluindo salvamento | 483/483 |
| Demonstração, rigs, projéteis e laboratório | 39/39 |
| Duas novas classes, produção, equipamento remoto e reinício | 20/20 em ENet e 20/20 em WSS |
| Expedições, dois clientes e reinício | 63/63 em cada transporte |
| Combate legado entre dois clientes | 21/21 |
| Execução gráfica das Galerias, Vale e Cisterna em três perfis | 12/12 em Mesa llvmpipe |

O modo de jogo e o diretório de trabalho continuam locais. [Controles, decisões e limites da expansão](REPERTORIES.md)

## Prompt Super Mestre 23 · Animações, combate e ambientação

Entrega parcial no ramo local `nexoria-prompt-23`, a partir de `3cff433` (Etapa 10). A campanha existente segue disponível pelo menu **Jogar**. No menu **Animações**, há uma demonstração com 13 destinos e progresso descartável, além do laboratório de poses e VFX. Este bloco registra a primeira rodada de implementação, anterior à expansão das classes e às revisões acima.

- Três classes jogáveis, 16 variações de habilidade, efeitos de impacto por superfície, câmera/áudio e revisão do apoio e dos acessórios.
- 112 criaturas com clipes e ramificações por rig, dois minibosses da Etapa 10 e três bosses na demonstração, incluindo o Guardião das Marés segmentado.
- 51 moradores com poses por família de profissão, olhos e boca articulados; vegetação, água, clima, válvulas, portões, cristais e experimentos com mudanças visíveis de estado.
- Compatibilidade preservada no formato dos saves. A revisão das 51 missões de moradores verificou cada identificador; o ensaio anterior que contava o catálogo inteiro falhava também na base por incluir novas missões da campanha. A verificação atual se baseia nos IDs dos quatro moradores legados.

| Verificação executada | Resultado |
| --- | --- |
| Ensaio do Prompt 23 | 37/37 |
| Criaturas e expedições solo | 595/595 e 91/91 |
| Rig, modelos, personalização e acentos de ataque | 68/68, 49/49, 34/34 e 32/32 |
| Campanha, Academia, moradores e clima | 769/769, 348/348, 238/238 e 22/22 |
| Combate, jogabilidade, fundação e interfaces | 81/81, 25/25, 44/44 e 32/32 |
| Instâncias, dois clientes e reinício em loopback | 63/63 em ENet e 63/63 em WSS |
| Combate e apresentação entre dois clientes ENet | 21/21 e 30/30 |
| Três perfis gráficos e cenários de regressão | 12/12 no renderizador Mesa llvmpipe |

[Relatório das 60 seções](PROMPT_23.md) · [Laboratório](ANIMATION_LABORATORY.md) · [Auditoria](ANIMATION_AUDIT.md) · [Benchmark](ANIMATION_BENCHMARK.md)

## Etapa 10/15 · Criaturas, masmorras e raid

- Implementada no ramo local **nexoria-etapa-10**, criado sobre a cópia de trabalho da Etapa 09. As entradas físicas foram verificadas junto aos postos da campanha.
- Catálogo com 112 criaturas e 15 categorias. Todas entram em combate pelo Campo de Observação. Onze grupos do mundo aberto somam 22 pontos de aparecimento em seis setores. Galerias e Arquivo Profundo têm elencos de entrada, túnel, antecâmara e chefe.
- Dois minibosses, dois chefes em três fases, uma raid em grupos de 2–4 e duas masmorras com estado isolado. A Cisterna original conserva Cartografia, válvulas, encontro, tesouro e Amuleto das Marés. O Arquivo Profundo acrescenta uma saída lateral após o tesouro.
- A autoridade resolve alcance, orientação, colisão, dano, ameaça, cura, acervo e aprendizagem. Os Resource IDs, o diário e a gravação do personagem continuam válidos. As novas conquistas e recompensas usam o repositório de personagem existente.
- Malhas facetadas, materiais, textura Calcita, esqueletos, animações e indicadores de ataque são recursos nativos. O shader de perigo desenha círculos, cones, linhas, anéis, retângulos e cruzes. O Bestiário visualiza os rigs conhecidos.

[Catálogo de criaturas](CREATURE_CATALOG.md) · [Design de chefes](BOSS_DESIGN.md) · [Sistema de masmorras](DUNGEON_SYSTEM.md)

### Verificação da Etapa 10/15

| Ensaio | Resultado |
| --- | --- |
| Criaturas | 595/595. Comparação das geometrias incluindo posição dos ossos, 12 clipes por rig, recompensas, inicialização de preparo de ataque e habitats registrados. |
| Expedições solo | 91/91. Combate e controle de estados, formas, terreno e portas, Galerias e Arquivo Profundo, duas montagens de forças, chefes e isoladores, tributo, equipamento, descoberta de campo, salvamento e 22 aparecimentos de mundo aberto. |
| Dois clientes ENet e WSS | 63/63 por transporte. Isolamento de dois grupos, rejeição de ataque cruzado, movimento real na raid, autoria dos dois postos, acervo por participante e reconexão após iniciar outro processo de servidor. |
| Cena e três perfis gráficos | 12/12. Galerias e anel do Arconte, mapas e regressão visual do Vale e da Cisterna. |
| Regressões | Etapa 01 44/44, Fase 5 60/60 com manifesto RPC, interfaces 32/32, jogabilidade 25/25, campanha 769/769 e encontro original da Cisterna 21/21 por WSS. |

A amostra de desempenho usou Godot 4.7.2 em Linux, OpenGL Compatibility 4.5, Mesa 25.0.7 e llvmpipe. Foram 16 quadros por perfil, numa janela de 1280 × 800 com renderização por software e áudio Dummy. A cena tinha dois inimigos e um aviso de ataque. A aferição em GPU física, grupos de quatro em rede e carga sustentada permanece para sessões posteriores.

| Perfil | FPS médio | p95 | Chamadas médias de desenho |
| --- | ---: | ---: | ---: |
| Econômico | 8,96 | 150,55 ms | 766 |
| Equilibrado | 6,73 | 220,05 ms | 764 |
| Detalhado | 7,48 | 179,73 ms | 764 |

[Galerias em execução](capturas/etapa-10/galeria-criaturas.jpg) · [Arconte e aviso em anel](capturas/etapa-10/arconte-anel.jpg)

```sh
godot --headless --path . --editor --import --quit
godot --headless --path . --script tests/creatures_10.gd
godot --headless --path . --script tests/dungeon_10.gd
bash tests/run_dungeon_10.sh
NEXORIA_TRANSPORT=wss bash tests/run_dungeon_10.sh
godot --path . --audio-driver Dummy --resolution 1280x800 --script tests/dungeon_view_10.gd -- --capturas=/tmp/nexoria-etapa-10
```

## Etapa 09/15 · Campanha, história e missões

- Implementada sobre `16a7348`, revisão da Etapa 08 no ramo `nexoria-etapas-06-08`. O ramo local de trabalho é `nexoria-etapa-09`.
- Vinte capítulos jogáveis encadeiam Vale do Despertar, Cisterna das Marés, doze destinos cívicos, duas fronteiras e a Academia. Vinte e quatro histórias opcionais incluem dois ensaios em dupla e três epílogos alternativos. Iara, Miro, Ayla e o Guardião das Marés participam pelos sistemas do prólogo e pelos novos registros.
- Sessenta evidências obrigatórias registram aplicação, transferência e revisão. O simulador da Academia calcula montagens de vazão, equilíbrio de viga, sombra solar e trajetória de autômato. O diário encaminha a estação seguinte, a Biblioteca conserva tentativas, e o ganho de XP ocorre ao concluir missões.
- Decisões individuais abrem missões, registram relações e reputação e alteram o destino de Miro ou Serafina. As respostas em rede são entregues ao proprietário. Comandos antigos de viagem e assinaturas RPC mantêm a compatibilidade. As escolhas são um campo opcional dos salvamentos existentes.
- As estações de missão usam o terreno e as cenas nativas. Câmeras ortográficas, luzes, poses, expressões e transições geradas no Godot acompanham testemunhos e decisões. A opção de movimento reduzido conserva as ações disponíveis.

[Bíblia da história](STORY_BIBLE.md) · [Campanha em vinte capítulos](CAMPAIGN_DESIGN.md) · [Catálogo de missões](QUEST_CATALOG.md)

### Verificação da Etapa 09/15

| Ensaio | Resultado |
| --- | --- |
| Primeiros capítulos isolados | 86/86 verificações. Irrigação, cartografia, rota do encontro da Cisterna, adaptação após erro, decisão de Iara, evidência, recompensa e restauração. |
| Campanha solo e geometria | 769/769. Progressão dos vinte capítulos, rotas alternativas, estados, navegação urbana, piso e espaço físico nos postos, recompensas e salvamento. |
| Outros dois epílogos | 559/559 por execução. As duas decisões sobre o depoimento de Iara, os dois caminhos de Miro e os três epílogos foram exercitados entre as execuções. |
| Cooperação e salvamento | 43/43 no ensaio da Academia em ENet e WSS e 43/43 na Cisterna em ENet. Dois clientes por sessão, validação de alcance e papel, prêmio único, decisão privada e reconexão dos dois perfis após reinício. |
| Cena e três perfis gráficos | 19/19 verificações e seis capturas do Vale e da Cisterna em 1280 × 800. A preferência de movimento reduzido preservou a interação. |
| Regressões | Etapa 01 44/44, Fase 5 60/60, jogabilidade 25/25, interface 32/32, Academia solo 348/348, Academia ENet 14/14 e Cisterna WSS 21/21. |

Os ensaios usaram Godot 4.7.2 em Linux. O teste gráfico usou OpenGL Compatibility 4.5, Mesa 25.0.7, adaptador llvmpipe e áudio Dummy. O ensaio solo usa posicionamento de teste para isolar ações e verifica a geometria dos pontos. O ensaio independente da Cisterna percorre o portal e combate com dois clientes por WSS. Uso em GPU física, carga sustentada e revisão pedagógica com estudantes seguem para validação futura.

```sh
godot --headless --path . --script tests/campaign_09.gd -- --primeiros
godot --headless --path . --script tests/campaign_09.gd
godot --headless --path . --script tests/campaign_09.gd -- --publicar --final=1 --sem-geometria
godot --headless --path . --script tests/campaign_09.gd -- --final=2 --sem-geometria
bash tests/run_campaign_09.sh
NEXORIA_TRANSPORT=wss bash tests/run_campaign_09.sh
NEXORIA_TEAM_SITE=cistern bash tests/run_campaign_09.sh
godot --path . --audio-driver Dummy --resolution 1280x800 --script tests/campaign_view_09.gd -- --capturas=/tmp/nexoria-etapa-09
```

## Etapa 08/15 · Aprendizagem e Academia

- Irrigação e cartografia foram ampliadas no Vale. Iara oferece ajuda adaptativa na comporta e uma bancada para três saídas. Miro preserva os três marcos e apresenta uma carta de campo que evolui para latitude e longitude.
- A Academia do Conhecimento liga-se à Estação Cívica do Bairro do Canal. Os pavilhões, jardins, observatório, salas, laboratórios e oficinas abrigam 19 disciplinas, com 76 situações jogáveis e uma ponte que dois exploradores podem construir juntos.
- Uma bancada produz resultado observável. Domínio requer três evidências, com aplicação, transferência e revisão. A prática adaptativa usa um quarto caso. A Biblioteca Pessoal registra dados e anotações locais sem mudar o progresso de combate.
- Implementação sobre a cópia local da Etapa 07. Os objetivos da Academia usam Resources do Godot e cálculos determinísticos em GDScript. Os links que constam no mapa curricular foram conferidos. Revisão por educadores e avaliação de aprendizagem com estudantes continuam pendentes.

[Desenho educacional](EDUCATIONAL_DESIGN.md) · [Mapa curricular](CURRICULUM_MAP.md) · [Sistema de aprendizagem](LEARNING_SYSTEM.md)

### Verificação da Etapa 08/15

| Ensaio | Resultado |
| --- | --- |
| Solo | 348/348 verificações. Campanha inicial, 19 disciplinas, 76 situações, três evidências, colisão nas salas e nas travessias, feedback, dificuldade, anotações locais e persistência. |
| ENet e WSS | 14/14 em cada transporte. Dois clientes, validação de distância, abertura e travessia da ponte, registros privados e reconexão após reiniciar o servidor. |
| Regressões | Etapa 01 44/44, Fase 5 60/60 com contrato de RPC, jogabilidade 25/25, interfaces 32/32, clima 22/22, Fronteiras 94/94, cidades 1.138/1.138 e moradores 238/238. |
| Execução gráfica | 15 capturas em 1280 × 720. As imagens incluem o campus, quatro bancadas, Biblioteca Pessoal, Atlas, ponte e regressões do Vale e da Cisterna. |

Godot 4.7.2, Linux, OpenGL Compatibility, Mesa 25.0.7 llvmpipe. Em 36 quadros, a praça da Academia registrou 8,04 FPS, p95 de 161,89 ms e 631 chamadas de desenho. A medição usa renderização por software. GPU física e carga sustentada seguem pendentes.

Execute os comandos abaixo na raiz do projeto para repetir os ensaios.

```sh
godot --headless --path . --script tests/academy_08.gd
bash tests/run_academy_08.sh
NEXORIA_TRANSPORT=wss bash tests/run_academy_08.sh
godot --path . --script tools/capture_academy_08.gd -- --output=/caminho/para/capturas
```

[Academia](capturas/etapa-08/01-academia.png) · [Nova Carta do Vale](capturas/etapa-08/06-nova-carta.png) · [Autômato](capturas/etapa-08/07-automato.png) · [Biblioteca Pessoal](capturas/etapa-08/09-biblioteca-pessoal.png)

## Etapa 07/15 · NPCs vivos

- O Vale recebe 27 moradores com rotinas próprias no Bairro do Canal. Doze assentamentos recebem dois moradores cada. A Patrulheira das Nascentes recebe retrato e conversa.
- A agenda usa o relógio e o clima da sessão. Os percursos usam NavigationAgent3D, NavigationRegion3D e cápsulas contra o cenário.
- O catálogo implementa 51 investigações, seis bancadas com duas medições, quatro recados de amizade e 52 retratos novos. Os cadernos dos educadores cobrem as doze áreas da etapa.
- O servidor preserva as assinaturas de RPC existentes e confirma etapas, observações, respostas e recompensas. Cada personagem salva confiança, reputação derivada, cadernos e evidências.
- Iara Vidal, Miro e Ayla mantêm a sequência da campanha e seus pontos de interação. As entregas das Etapas 06 e 07 estão na cópia local do projeto.

[Catálogo de NPCs](NPC_CATALOG.md) · [IA e rotinas](NPC_AI_SYSTEM.md) · [Diálogo](DIALOGUE_SYSTEM.md)

### Verificação da Etapa 07/15

| Ensaio | Resultado |
| --- | --- |
| Solo | 238/238 verificações. Catálogo, retratos, dez estados de agenda diurna, turno noturno, abrigo, colisões, movimento simultâneo, diálogo, relações, observações e salvamento. |
| ENet e WSS | 24/24 em cada transporte. Dois clientes, posição e rotina replicadas, cadernos e recompensas privadas, validação de alcance e restauração após reiniciar o servidor. |
| Regressões | Etapa 01 44/44, Fase 5 60/60 com contrato de RPC, jogabilidade 25/25, interfaces 32/32, clima 22/22, Fronteiras 94/94, personalização 34/34 e cidades 1.138/1.138. |
| Execução gráfica | 13 capturas em 1280 × 720, incluindo a praça, diálogo e histórico, ensaio de duas medições, turno noturno, Galeria Cristalina, Patrulheira, perfis do Vale e Cisterna. |

Godot 4.7.2 em Linux com OpenGL Compatibility e Mesa 25.0.7 llvmpipe. A amostra de 36 quadros na praça, com 16 moradores visíveis, registrou 4,73 FPS, p95 de 286,50 ms e 683 chamadas de desenho. A medição é de renderização por software. A validação de FPS em GPU física e a carga sustentada estão pendentes.

Execute os comandos abaixo na raiz do projeto para repetir a verificação.

```sh
godot --headless --path . --script tests/residents_07.gd
bash tests/run_residents_07.sh
NEXORIA_TRANSPORT=wss bash tests/run_residents_07.sh
godot --path . --script tools/capture_residents_07.gd -- --output=/caminho/para/capturas
```

[Praça habitada](capturas/etapa-07/01-vida-na-praca.png) · [Histórico](capturas/etapa-07/03-dialogo-historico.png) · [Ensaio concluído](capturas/etapa-07/05-ensaio-completo.png) · [Turno noturno](capturas/etapa-07/08-jonas-turno-da-noite.png)

## Etapa 06/15 · Cidades, vilas e civilizações

- O Bairro do Canal está ligado fisicamente ao Vale pelo portão leste. Os 16 lotes concentram moradia, comércio, formação e saúde. A Estação Cívica liga o Vale a doze assentamentos exploráveis.
- O catálogo urbano reúne 188 lotes, 176 interiores com colisão e 22 tipos construtivos. O Atlas exibe a planta de cada assentamento, a posição das entradas e a estação.
- A circulação usa a malha nativa do Godot. Os moradores de ambientação percorrem as ruas. Os lotes indicam ocupações e pontos de trabalho para a próxima etapa.
- Há 22 atividades com feedback e evidência persistente. As bancadas de comércio, fabricação, descanso e atendimento também alteram o estado do personagem pela sessão. A capacidade urbana é negociada no canal existente e cada sala é preparada antes da entrada.
- Implementação local sobre a revisão pública `30ed5206414ae2b878281235d9277495f1e703be`. A etapa usa Godot, GDScript e texturas do acervo do projeto.

[Desenho das cidades](CITY_DESIGN.md) · [Catálogo de construções](BUILDING_CATALOG.md) · [Direção de arte](ART_DIRECTION.md)

### Verificação da Etapa 06/15

| Ensaio | Resultado |
| --- | --- |
| Solo | 1.138/1.138 verificações. Entrada a pé pelo Vale, 188 percursos de navegação, 176 interiores, degraus, ponte, cais, serviços, respostas, colisões e persistência. |
| ENet e WSS | 31/31 em cada transporte, com dois clientes, ocupação simultânea de interiores, validação de alcance, evidência privada e restauração depois de reiniciar o servidor. |
| Regressões | Etapa 01 44/44, Fase 5 60/60 com assinaturas RPC, jogabilidade 25/25, Fronteiras 05 94/94, interfaces 32/32 e personalização 34/34. A regressão de exploração em rede da Etapa 05 passou 45/45 em ENet. |
| Execução gráfica | 26 capturas em 1280 × 720. Incluem as 13 cidades, a entrada pelo Vale, quatro interiores, dois fluxos de interação, a Estação Cívica, o Atlas e a regressão dos três perfis e da Cisterna. |

Godot 4.7.2 em Linux, OpenGL Compatibility, Mesa 25.0.7 llvmpipe. Em amostras de 36 quadros, a praça registrou 7,10 FPS, p95 de 171,95 ms e 564 chamadas de desenho. A Biblioteca registrou 10,86 FPS, p95 de 126,08 ms e 523 chamadas. As medições usam renderização por software. GPU física e carga sustentada estão pendentes. O driver informou que a configuração de V-Sync está indisponível.

Execute os comandos abaixo na raiz do projeto para repetir a verificação.

```sh
godot --headless --path . --script tests/cities_06.gd
bash tests/run_cities_06.sh
NEXORIA_TRANSPORT=wss bash tests/run_cities_06.sh
godot --path . --script tools/capture_cities_06.gd -- --output=/caminho/para/capturas
```

[Praça do Vale](capturas/etapa-06/01-vale_bairro.png) · [Biblioteca](capturas/etapa-06/interior-library.png) · [Troca no mercado](capturas/etapa-06/troca-no-mercado.png) · [Galeria Cristalina](capturas/etapa-06/09-galeria_cristalina.png) · [Estação Cívica](capturas/etapa-06/estacao-civica.png)

## Jogável

- Criação e seleção de personagem, dois kits visuais intercambiáveis, golpe, defesa, corrida, esquiva, selo e talento.
- Irrigação com Iara, cartografia com Miro, diário e coleta de folhas com Ayla. A irrigação salva tentativas, feedback e o domínio verificado nas duas calibrações.
- Vigília dos Dois Sinos em dupla e Cisterna das Marés em solo ou cooperativo, com guardiões, válvulas, chefe e tesouro.
- Bolsa por ID, slots, atributos de equipamento e compatibilidade com os saves da 0.5.0. O menu mantém a cópia e recuperação criptografadas.
- ENet em loopback e WSS/TLS privado com autoridade de servidor. O limite da sessão permanece em 12 clientes.
- Pixel Art 3D do Vale e da Cisterna, 24 famílias de textura, três perfis gráficos e HUD nativa com cenas reutilizáveis.
- Caminho dos Marcos no Vale, com travessia a pé para a Floresta Primordial, três descobertas, tesouro, montaria e viagem rápida descoberta em jogo.
- Cinco regiões continentais jogáveis, mais a Cisterna. O Vale ganhou a Várzea dos Moinhos e a Floresta ganhou o Bosque das Nascentes. Montanhas, Pântano e Desfiladeiro têm rotas de ida e volta e cadernos de expedição.
- Guardião, Explorador e Arcanista em voxel 3D, com aparência persistente, equipamento visível e 17 clipes de ação sobre repouso, marcha e corrida.

## Etapa 05/15 · Mundo aberto

A Várzea dos Moinhos abre pela ponte oeste do Vale. O Bosque das Nascentes abre pelo sul da Floresta Primordial. Portais ligam as Nascentes às Montanhas e ao Pântano. O Desfiladeiro abre pela estrada da serra. Após descobrir Montanhas e Pântano, o personagem pode viajar diretamente entre os marcos dos dois destinos.

Os cinco recortes novos ocupam 75.648 m² de área delimitada, incluindo terra, água e relevo. O runtime prepara geometrias e colisões em parcelas de 16 m, mantém as parcelas dos jogadores ativos e libera as vazias. O servidor preserva a validação de movimento, viagens, levantamento de campo e distribuição de itens. A descoberta territorial e as três evidências de cada circuito são registradas por personagem. O novo clima usa o relógio da sessão e o Atlas revela o traçado de campo após a visita.

Para instalar cada uma das quinze regiões restantes, o catálogo mantém a identidade, as ligações previstas e a proposta pedagógica. A ativação exige percurso jogável, atividade de campo e verificação local e em rede. A expansão atual preserva a campanha do Vale, a trilha original da Floresta e a Cisterna.

[Direção do mundo](WORLD_DESIGN.md) · [Catálogo](REGION_CATALOG.md) · [Mapa](WORLD_MAP.md)

### Verificação da Etapa 05/15

| Ensaio | Resultado |
| --- | --- |
| Fronteiras em solo | 94/94. Travessias físicas, rotas, parcelas, caminhos na malha de navegação, oito portais, clima por relevo, evidências, amostras e salvamento portátil. |
| ENet e WSS | 45/45 em cada transporte. Dois clientes, réplica da travessia, recusa de amostra fora do alcance, relatório privado e restauração depois de reiniciar o servidor. |
| Regressões | Etapa 01 44/44, jogabilidade 25/25, Fase 2 25/25, Fase 5 60/60, geometria original 29/29, clima 22/22, exploração anterior 34/34, interfaces locais 32/32, integração de combate 17/17 e Cisterna WSS 21/21. |
| Execução gráfica | Doze capturas em 1280 × 720. Incluem os cinco recortes, o Atlas, o caderno de campo, os três perfis gráficos no Vale e a Cisterna. |

Godot 4.7.2, OpenGL Compatibility, Mesa llvmpipe, Linux. A preparação medida para as cenas novas ficou entre 46,3 e 113,7 ms nos pontos de entrada amostrados. A amostra de renderização de 60 quadros nas Montanhas, com câmera parada, registrou 6,22 FPS, p95 de 223,77 ms e 538 chamadas de desenho. São números do adaptador de software e de uma cena de captura. GPU física, carga sustentada e rede fora do loopback seguem sem medição.

A revisão ajustou luz, contraste e copas, encurtou títulos no minimapa e elevou a câmera no Desfiladeiro onde o paredão cortava o enquadramento. O driver gráfico avisou que a troca de V-Sync estava indisponível. Na saída do processo de captura, o Godot reportou sete referências ainda abertas.

[Captura do moinho](capturas/etapa-05/02-roda-hidraulica.png) · [Bosque das Nascentes](capturas/etapa-05/03-bosque-das-nascentes.png) · [Montanhas](capturas/etapa-05/04-passo-das-sete-lajes.png) · [Pântano](capturas/etapa-05/05-vila-das-palafitas.png) · [Desfiladeiro](capturas/etapa-05/06-paredao-das-camadas.png) · [Atlas](capturas/etapa-05/09-atlas-das-rotas.png)

## Etapa 04/15 · Interfaces, menus e HUD

A entrada, apresentação 3D, personalização e HUD foram reformuladas. Diário, Biblioteca, Bestiário e Atlas leem os modelos de progressão e mundo. A autenticação disponível continua sendo a de perfis locais e sessões privadas. Os servidores conservam progressão própria e os dados pedagógicos são registrados à parte do XP.

[Detalhamento, testes e limites da Etapa 04](FASE_04.md)

## Etapa 03/14 · Personagens e animações

Guardião, Explorador e Arcanista têm modelos e armas originais em Blender. O `Skeleton3D` combina marcha por distância, postura de classe e curvas de ação em `AnimationPlayer`. O painel de aparência tem onze categorias, com três opções cada, e um retrato que usa o personagem da cena. As escolhas são cosméticas e são armazenadas por personagem. O Amuleto das Marés acompanha o estado equipado da bolsa e aparece no torso.

O kit usa um GLB com 104 malhas, um material e um atlas de 128 × 128. Os trajes-base montados têm 2.292 triângulos no Guardião, 2.508 no Explorador e 2.228 no Arcanista. As peças são agrupadas por encaixe. Os materiais compartilham o atlas e definem pele e olhos por instância. A folha gerada serviu como referência visual para modelagem. As sete classes futuras têm direções artísticas no desenho de arte.

As animações de combate acompanham a resolução autoritativa de ataques, defesas e deslocamentos. O servidor distribui aparência e poses pelas mensagens existentes. A Banca de Pigmentos fornece uma ação de fabricação e **Y** aciona o gesto social. A integração parte da Etapa 05 e mantém jogável o percurso do Vale à Floresta, assim como as campanhas e treinos anteriores.

[Direção artística](ART_DIRECTION.md) · [Sistema de animações](ANIMATION_SYSTEM.md) · [Origem dos recursos](ASSET_LICENSES.md)

### Verificação da Etapa 03

Godot 4.7.2 em Linux. As capturas foram gravadas no jogo a 1280 × 800 com OpenGL Compatibility e Mesa llvmpipe. O retrato do painel também foi conferido a 960 × 540. As capturas de combate fixam o quadro de contato de uma ação executada pela simulação.

| Ensaio | Resultado |
| --- | --- |
| Modelos, malhas e atlas | 49/49 verificações das três famílias e de suas alternativas |
| Rig e clipes | 66/66. Verifica apoio em linha reta, variantes, contatos, encaixes e montaria |
| Sinais do combate | 32/32. Carga, aparo, acerto, combo, disparo, reação e derrota |
| Painel de aparência | 21/21. Acesso, primeira edição, escolhas, enquadramento e reconciliação |
| Personalização em solo | 34/34. Primeira escolha, troca de classe, carga rejeitada, fabricação, gesto, arquivo e JSON |
| Arte em rede | 30/30 em ENet e 30/30 em WSS. Dois clientes viram classe, cabelo, armas, amuleto equipado e retirado, ataques e gesto do aliado. A aparência persistiu após reiniciar o servidor |
| Regressões locais | 95/95 de jogabilidade e Fases 2 a 4, 60/60 da Fase 05, 44/44 da Etapa 01, 81/81 de combate, 19/19 de treino, 17/17 de integração, 34/34 de exploração, 22/22 de clima e 29/29 de geometria. As 24 famílias legadas de textura passaram |
| Rede anterior | 37/37 em cada transporte, 21/21 na Cisterna por WSS, 21/21 no combate da Etapa 02 e 32/32 na travessia Vale–Floresta por ENet |
| Interoperabilidade com a 0.5.0 | 37/37 por ENet com cliente 0.5.0 e 37/37 com servidor 0.5.0, após corrigir o envio de poses novas |
| Capturas | Dez da etapa, incluindo os três equipamentos, as três poses de combate, os três retratos e a fabricação. Sete capturas de regressão, incluindo os três perfis, Vale e Cisterna |

A revisão encontrou o painel indisponível na primeira edição e uma pose nova enviada a clientes legados. O painel recebeu cobertura da primeira escolha e a sessão passou a negociar as poses novas. A liberação sem recurso também foi exercitada com a pose de carga ativa.

Em seis combinações de classe, marcha e corrida, o desvio de apoio medido foi de até 4 mm entre amostras no solo plano. A medição não cobre giros bruscos. A cena dedicada de modelos e a captura integrada usaram renderização por software. GPU física e desempenho sustentado de aglomerações permanecem sem medição.

## Etapa 05/14 · Primeira expansão do mundo

O Caminho dos Marcos prolonga o Vale ao sul e cruza fisicamente a fronteira com a Floresta. A estrada principal leva à Estação dos Rastros e à encosta. Os desvios levam ao lago, à clareira, às ruínas, ao córrego, à cachoeira e a um esconderijo na gruta. O portal do Arquivo mantém o acesso à Cisterna.

A Floresta carrega a cena quando alguém se aproxima pela estrada e libera seus nós quando a área e a faixa de aproximação ficam vazias. O terreno e a vegetação são agrupados em lotes de 16 m. Há copas em dois níveis de detalhe e descarregamento por distância da fauna. A geração de detalhe respeita as rotas, os marcos e os pontos de interesse desenhados à mão. O servidor dedicado constrói as colisões e usa os mesmos limites de travessia.

O relógio compartilhado dá o mesmo ciclo de dia e noite e os mesmos períodos de chuva, neblina e vento aos clientes. Rita, aves, cervo e lume-de-resina mudam de comportamento durante os eventos. Os marcos de viagem, a sela, o tesouro e o caderno de campo persistem por personagem. As descobertas de escoamento, sucessão ecológica e curvas de nível têm feedback e histórico de tentativas separado do XP.

Os arquivos desta entrega partem da Etapa 02 no histórico local. Das vinte regiões do continente, Vale e Floresta estão jogáveis. As dezoito restantes têm identidade e conexões descritas no catálogo e no mapa. A Cisterna é uma masmorra da campanha.

[Desenho do mundo](WORLD_DESIGN.md) · [Mapa e progressão continental](WORLD_MAP.md) · [Catálogo das vinte regiões](REGION_CATALOG.md)

### Verificação da primeira expansão

Godot 4.7.2 em Linux. Sessões de rede com servidor e clientes independentes em loopback.

| Ensaio | Resultado |
| --- | --- |
| Exploração e progresso em solo | 34/34. Travessia física, marcos, três descobertas, bolsa, montaria, descarregamento, gravação e compatibilidade de salvamentos. |
| Colisão e geometria da Floresta | 29/29. Estrada, bifurcações, pontes, gruta, margem, patamar e subida física da crista. |
| Ciclo regional | 22/22. Relógio, chuva, neblina, vento, troca de luz, comportamento dos atores e descarregamento. |
| Expansão com dois clientes e reinício | 32/32 em ENet e 32/32 em WSS. Travessia compartilhada, rejeição do tesouro à distância, montaria, viagem rápida e recuperação dos marcos e da sela. |
| Regressões locais anteriores | 95/95 em jogabilidade e Fases 2 a 4, 60/60 da Fase 05, 44/44 da Etapa 01, 81/81 de combate, 19/19 de treino, 17/17 de cena e 24 famílias de textura verificadas. |
| Rede anterior | 37/37 em ENet e WSS, 21/21 na Cisterna por WSS e 21/21 no combate cooperativo da Etapa 02. |
| Carga ENet no Vale | Os 12 clientes se conectaram nas duas rodadas. A primeira confirmou 70/72 amostras de movimento, e a repetição isolada confirmou 72/72, com convergência de 142 a 1.518 ms. |
| Execução gráfica | 13 capturas novas em 1280 × 800 e sete capturas de regressão, incluindo os três perfis gráficos, o Vale e a Cisterna. OpenGL Compatibility em Mesa llvmpipe. |

A primeira montagem gráfica da Floresta levou 193 ms no ensaio anterior à reutilização das amostras do terreno e 114 ms na captura posterior, no mesmo executor. As capturas fixam o relógio em horários reproduzíveis. Desempenho sustentado e GPU física seguem sem medição nesta etapa.

## Etapa 02/14 · Classes e combate

- Guardião, Explorador e Arcanista têm seis habilidades cada, árvores com duas trilhas e especializações. O livro de combate permite confirmar a classe e ver habilidades, talentos e treinos.
- Ataque primário de classe, combos, ataques carregados, projéteis, golpes em área, guarda direcional e aparo passam pela simulação autoritativa. Resistências, estados, cura e proteção cooperativa alteram o resultado do combate. Cura ou mitigação efetiva de aliados na Cisterna conta como contribuição ao encontro.
- O pátio mede velocidade, redução percentual do dano e janela de aparo. Os exercícios aceitam personagens legados e as três classes. As evidências de treino são gravadas no histórico educacional.
- Os modelos e o rig existentes foram reaproveitados. Arco e cajado provisórios e os efeitos desta etapa são de autoria do projeto. A reformulação artística completa segue para a etapa visual.

[Desenho das classes](CLASS_DESIGN.md) · [Catálogo de habilidades](ABILITY_CATALOG.md) · [Combate](COMBAT_DESIGN.md) · [Treino](COMBAT_TRAINING.md)

### Verificação da Etapa 02

Execução no Godot 4.7.2 em Linux, em 3 de dezembro de 2026.

| Ensaio | Resultado |
| --- | --- |
| Catálogo | Validação dos recursos das três classes e das árvores, sem falhas |
| Combate autoritativo | 81/81, incluindo as 18 habilidades executadas, custo, recarga, projéteis, aparo e suporte da Cisterna |
| Treino | 19/19 verificações de objetivos, tentativas e salvamento |
| Cena e sessão | 17/17 verificações, incluindo os comandos normais, renascimento e evidência pedagógica obtida no pátio |
| Dois clientes e reinício | 21/21, com Guardião e Arcanista no mesmo encontro e recuperação de classe e talento |
| Regressões locais das fases anteriores | 95/95 de jogabilidade, 60/60 da Fase 05 e 44/44 da Etapa 01 |
| Pixel Art 3D | 24 famílias de textura e zero falhas. Capturas das três classes, do Vale, da Cisterna e dos três perfis gráficos em 1280 × 800 com OpenGL Compatibility e Mesa llvmpipe |
| ENet e WSS | 37/37 verificações em cada transporte |
| Cisterna por WSS | 21/21 verificações com dois clientes |
| Interoperabilidade ENet com a 0.5.0 | 37/37 em cada direção, alternando a versão do servidor e dos clientes |
| Carga ENet | 12 clientes nas duas rodadas. Primeira execução com 70/72 amostras de movimento. Repetição isolada com 72/72 e convergência de 264 a 1.096 ms |

A revisão encontrou que o botão de ataque primário ainda usava uma ramificação legada e que o renascimento podia conservar uma carga. A rodada final inclui regressões para as duas correções. O teste de rede da etapa usou dois processos cliente e um servidor local. O Explorador e suas seis habilidades foram exercitados na simulação local. Na primeira rodada de carga, um cliente deixou de confirmar duas amostras de movimento, ocorrência intermitente já observada na 0.5.0.

## Etapa 01/14

- A base mantém o contrato legado de rede. A admissão valida o perfil antes de criar o ator. O cliente valida a estrutura de snapshots antes de aplicar as réplicas.
- Regiões do catálogo podem ser carregadas por viagem e descarregadas quando ficam vazias. O Vale e a Cisterna permanecem residentes. O cliente libera a região dinâmica ao encerrar a sessão.
- A auditoria testa o catálogo real e uma configuração sintética de vinte regiões. O jogo preserva os assets e o conteúdo já produzidos.
- O repositório de arquivos protege salvamentos inválidos. A pré-verificação local testa a conversão sem perda de CFG para JSONL para o futuro adaptador PostgreSQL.

## Verificação da Etapa 01

Execução no Godot 4.7.2 no executor Linux, em 3 de dezembro de 2026.

| Ensaio | Resultado |
| --- | --- |
| Importação e jogabilidade das Fases 1 a 4 | Importação sem erros e 95/95 verificações |
| Pixel Art 3D | 24 famílias de textura e zero falhas |
| Regressões da Fase 05 | 60/60 verificações |
| Regressões da Etapa 01 | 44/44 verificações |
| Pré-verificação e exportação JSONL | Um salvamento sintético legado convertido, zero problemas |
| ENet e WSS | 37/37 verificações em cada transporte |
| Cisterna por WSS | 21/21 verificações com dois clientes |
| Interoperabilidade ENet com a 0.5.0 | 37/37 em cada direção, alternando a versão do servidor e dos clientes |
| Carga ENet | 12 clientes e 72/72 amostras de movimento, convergência de 162 a 1.010 ms neste ensaio local |

Uma rodada intermediária detectou uma incompatibilidade entre inteiros e floats no validador de snapshots da Cisterna. A correção inclui uma regressão que valida o snapshot gerado pelo próprio encontro. A tabela registra a execução posterior à correção.

## Histórico da Fase 05

| Ensaio | Resultado |
| --- | --- |
| Jogabilidade e Fases 2, 3 e 4 | 95/95 verificações |
| Pixel Art 3D | 24 famílias, zero falhas |
| Regressões da Fase 05 | 60/60 verificações |
| Sessão ENet e sessão WSS | 37/37 verificações em cada transporte, incluindo reconexão e bloqueio de sessão duplicada |
| Cisterna por WSS | 21/21 verificações, com dois clientes |
| Carga ENet local | 12 clientes, 72/72 amostras de movimento, convergência entre 160 e 1.161 ms neste ensaio |
| Interoperabilidade ENet e WSS | 37/37 em cada uma das quatro combinações, alternando a 0.5.0 entre o servidor e os dois clientes |

Na Fase 05, o teste de carga da linha de base 0.5.0 teve uma execução com 70/72 amostras e saída 1. Um ensaio misto WSS com servidor 0.5.0 falhou na confirmação da vazão antes da rodada que passou. Os números da Fase 05 descrevem o ensaio executado com Godot 4.7.2 em loopback. As capturas dos três perfis, do Vale, da Cisterna e dos painéis de bolsa e irrigação foram geradas com Compatibility, Mesa llvmpipe, em 1280×800. A GPU física e conexões entre redes independentes ainda precisam ser medidas.

## Limites atuais

O catálogo de missões foi exercitado com 500 definições sintéticas. A replicação de jogadores por área de interesse e a distribuição por vários processos permanecem no planejamento. O jogo grava em arquivos. A proposta PostgreSQL inclui contrato, pré-verificação de arquivos, documento JSON portátil e DDL. A execução em PostgreSQL e a integração com um banco real permanecem pendentes.

[Detalhes da Etapa 01](ETAPA_01.md) · [Detalhes da Fase 05](FASE_5.md) · [Arquitetura](ARCHITECTURE.md) · [Roadmap](ROADMAP.md) · [Auditoria visual da 0.5.0](ART_AUDIT_PIXEL_STYLE.md)
