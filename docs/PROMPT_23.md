# Prompt Super Mestre 23 · prestação de contas

**Estado do Prompt 23 integral — parcial.** A entrega validada inclui as dez classes, 18 famílias de armas, oficinas regionais, nove animais adicionais, onze experimentos, 20 clipes em 112 criaturas, objetos de cena da campanha e os 20 comparativos. A validação em GPU física e em rede externa e os acabamentos individuais indicados na matriz seguem pendentes. [Validação e reprodução](PROMPT_23_VALIDACAO.md)

A demonstração em solo, o laboratório e as melhorias descritas nesta página executam no Godot 4.7.2. A cobertura dos 60 requisitos está abaixo. O documento de auditoria registra a base `3cff433`, os limites do histórico e a revisão gráfica divergente. [Auditoria inicial](ANIMATION_AUDIT.md)

| Seção | Implementado e verificado | Trabalho restante |
| --- | --- | --- |
| 1 · Ferramentas | Godot 4, GDScript tipado, shaders nativos, Git, scripts locais e GPT Image Generator para a prancha. Os modelos e animações são executados em 3D. | Produzir atlas novos de efeitos a partir das referências da prancha. |
| 2 · Auditoria | Quatro branches, três GLBs, rigs, catálogo, rotinas, encontros, clima, interfaces e fronteiras de rede analisados. Auditoria escrita antes da implementação. | Consultar o texto do Prompt 22 quando estiver disponível. Integrar e comparar a linha visual 08.1. |
| 3 · Princípios | Antecipação, contato, recuperação, arcos, aceleração, ações secundárias, postura de classe e passadas por distância. Chefes exibem mudanças de volume e silhueta. | Revisão artística quadro a quadro de expressividade, squash e encenação por anatomia. |
| 4 · Arquitetura | Biblioteca compartilhada por rig, estados visuais derivados da simulação, IK e pistas nativas, áudio, VFX e cenas independentes. | Registrar retargeting para esqueletos futuros e adicionar blending por camada se as próximas famílias o exigirem. |
| 5 · Movimento | Repouso, caminhada, corrida, sprint, esquiva, dash, apoio de pés por distância e altura de piso, pouso local após queda e inclinação por direção de deslocamento. | Validar em todos os desníveis e produzir os gestos específicos de desequilíbrio e recuo sustentado. |
| 6 · Secundárias | Cabelo, acessórios, capa e equipamentos nos encaixes móveis. Vento, aceleração e curva afetam o rig. | Correntes, vestes e armaduras com subpeças próprias. Cabelo, bolsas e aljavas personalizados por modelo. |
| 7 · Personalidade | Guardião, Explorador e Arcanista variam postura e inspeção em tempos diferentes. Moradores usam assinatura visual. | Mais repousos específicos de cada personagem importante e durante inatividade longa. |
| 8 · Combate | Ataques básicos, sequência, carga, defesa, aparo, riposta, evasão e poses de habilidades. | Golpes aéreos, finalizações estilizadas e preparação autoritativa para golpes cujo contato ainda é imediato. |
| 9 · Armas | 18 famílias fabricáveis e equipáveis, com um padrão de preparo, contato e recuperação por família. As sete de disparo e arremesso usam partes animadas e ponto de emissão na arma. | Acabamento individual para variantes lendárias. |
| 10 · Combos | Buffer de ataque básico na parte final da recarga. A execução continua pelas regras autoritativas e os três golpes de espada têm arcos distintos. | Repertórios dedicados de combos à distância, janelas por arma, cancelamentos autorizados e testes de interrupção por ação. |
| 11 · Impacto | Partículas, números, mistura de áudio procedural, pausa breve no rig local em acertos críticos e aparos e rastro amostrado nas armas brancas. | Aferir áudio e resposta percebida em dispositivo real e calibrar cada arma. |
| 12 · Defesa | Guarda, escudada, aparo, riposta, quebra por energia insuficiente, recuperação, reação traseira e acento de impacto. O servidor decide os resultados. | Ajustar tempo de recuperação por equipamento e reforçar variantes laterais específicas. |
| 13 · À distância | Corda, flexão, soltura e reposição no arco e na besta. Corrediça e bateria no dispositivo, entrega no arremesso e carga nos catalisadores e cajado. O efeito usa o ponto da arma e a autoridade informa o fim do projétil. | Revisão artística das variantes de disparo e aferição dos acentos com tráfego externo. |
| 14 · Magia | Orbe arcano, fogo, parede de gelo, corrente elétrica, tempestade e barreira com gestos próprios. | Categorias de água, terra, vento, astral, temporal, cura e invocação precisam de elenco de habilidades e poses adicionais. |
| 15 · Supremas | Fortaleza, Tempestade e Flecha Elemental receberam poses identificáveis. | Transformações temporárias, resposta ambiental específica e apresentação de supremas das classes futuras. |
| 16 · Classes | Dez classes selecionáveis no jogo e no laboratório. As sete acrescentadas têm 42 habilidades, talentos, 14 especializações e retratos originais. | Modelos corporais integrais e inspeção artística individual de todas as animações. |
| 17 · Reação a dano | Dano frontal e traseiro, leve, pesado, atordoamento, guarda quebrada, derrota e repouso após impacto. | Acrescentar poses sustentadas para congelamento, queimadura e lentidão em todos os rigs. |
| 18 · Hitboxes | As áreas de risco usam os dados autoritativos. Disparo e fim do projétil compartilham um ID. Gestos de contato imediato preservam o passo de resolução existente. | Revisar ativação/desativação de hitboxes por habilidade, janela ativa de golpes em movimento e tolerância com latência. |
| 19 · NPCs | Ocupação, locomoção, saudação, conversa, cabeça, olhos e boca apoiados em rotinas reais dos 51 moradores. | Sentar e levantar próprios, transportar, despedir e reações narrativas únicas de cada NPC. |
| 20 · Ofícios dos NPCs | Oito famílias de ocupação com 39 etapas animadas durante trabalho. Etapas disponíveis no laboratório. | Mais objetos e sequências sincronizadas a ambientes específicos por NPC. |
| 21 · Diálogo | Gestos, orientação pré-existente, piscar, boca e posturas durante estados de conversa. | Sincronização com texto e escolhas específicas, expressões emocionais e variantes de retrato. |
| 22 · Animais | Nove novos modelos nativos em habitats de Floresta, além de cervo, aves e lume existentes. Anatomias e estados de reação visíveis. | Validação de cada animal em mais regiões e transições especiais por espécie. |
| 23 · Montaria | Cedrilho usa passos, trote, galope e transição visual entre chão e sela. | Animação de aproximação por gesto autoral e testes de degraus e declives. |
| 24 · Monstros | 112 rigs com 20 clipes. Inclui respiração, rugido, mira e liberação à distância além dos estados que já existiam. Cada uma das 19 anatomias tem parâmetros próprios de peso, cadência e movimento. | Amostragem quadro a quadro de todas as combinações de clipe e espécie. |
| 25 · Anatomias | 19 anatomias com diferentes apoios, brocas, asas, cristais, órbitas e braços, mais mandíbulas, caudas e tentáculos articulados em cadeia nos rigs adequados. | Revisão de contato de todas as garras em terreno irregular. |
| 26 · IA | Observação, corrida, aviso, contato, guarda, fuga, atordoamento e recuperação seguem os estados já existentes. | Validar combinações de busca, defesa prolongada e mudança de alvo em cada habitat. |
| 27 · Minibosses | Mestre Dente de Galena e Vigia Salmoural recebem a biblioteca nova, com destaque para broca e escoras e os ataques reais de cada um. | Entradas, rugidos, invocações e derrotas cinematográficas específicas por miniboss, incluindo a Sentinela de Musgo. |
| 28 · Bosses | Três chefes têm silhuetas, ataques, efeitos e mudança de fase distinta. Câmera de entrada e fase em solo. Condutores das instâncias e luz reagem à proteção e à fase autoritativas. | Acabamento exclusivo de derrota por chefe e ajustes artísticos quadro a quadro. |
| 29 · Guardião das Marés | Despertar, corpo segmentado, pulsos, canalização, guarda, efeito de água, derrota e nova câmera de entrada e fase na Cisterna. | Correntes integradas ao corpo, escala de dano por golpe e mais transições específicas. |
| 30 · Arconte | Quatro braços, prisma, expansão e canalização seguem o estado. Cristais da arena respondem a fase e proteção. | Variações específicas por ruptura de cristal e cena autoral de derrota. |
| 31 · Coro | Colunas, âncoras e coletor com repertório próprio. Condutores aquáticos e luz da arena reagem à proteção e às fases. | Efeitos minerais e aquáticos específicos para cada canalização e cena autoral de derrota. |
| 32 · Transformação | Prismas, colunas, âncoras e condutores mudam com fases confirmadas pelo servidor. A iluminação da arena reage à fase, proteção e canalização. | Separação de armadura e formas adicionais por chefe. |
| 33 · Avisos | Círculo, cone, linha, anel, retângulo e cruz, preenchimento temporal e textura; armadilha de túnel ganhou indicação pulsante. | Setores/zonas móveis adicionais e testes com usuários de acessibilidade e arenas lotadas. |
| 34 · VFX | Impacto por superfície, rastro, guarda quebrada, chegada após teletransporte, itens por raridade, efeitos elementais, canalização, áudio e fim de projétil. | Atlas de texturas por elemento, dissolução autoral e acentos particulares de cada escola de magia. |
| 35 · Ambiente | Vegetação, partículas e relógio regional, água e objetos de cidade e masmorra com movimentos nativos. | Inspeção dos efeitos na totalidade dos acontecimentos da campanha. |
| 36 · Vegetação | Dez grupos de vegetação com base fixa e variação de inclinação, além do vento da vegetação que já estava no mundo. | Inspecionar cada grupo em todos os biomas e finalizar malhas específicas de cipós e árvores. |
| 37 · Partículas naturais | Quinze tipos de partículas por região e clima. Inclui areia, névoa, cinza, vapor, gotas, espuma e nuvens, com densidade por perfil. | Validar distribuição localizada, contrastes e frequência dos eventos raros em hardware físico. |
| 38 · Água | Fluxo pelo shader nativo, fontes animadas, água nos portos, ondas ao caminhar em margem rasa e maquete da Academia com vazão. | Comparar reflexos, cachoeiras e lagos de cada bioma. |
| 39 · Clima | Iluminação e partículas respondem ao relógio comum, com chuva, relâmpago opcional, névoa, nuvens, areia e neve por altitude. | Comparar graficamente tempestades de areia e neve em dois clientes simultâneos. |
| 40 · Dia/noite | Relógio compartilhado, luz ambiente e solar contínuas, lanternas e janelas nas cidades e partículas noturnas. | Inspecionar todas as transições noturnas em cada cidade e validar brilho em hardware físico. |
| 41 · Cidades | Portas de fachada respondem à aproximação, janelas e lanternas à hora. A região tem bandeiras, moinhos, rodas, fontes, barcos, cristais e mecanismos. | Completar animações de carroças, chaminés locais, placas suspensas e tochas de cada cidade. |
| 42 · Masmorras | Portões, válvulas, armadilhas, baú, cristais, condutores de arena, correntes e vapor. Estado da instância controla portões, baú e cena de chefe. | Completar estátuas e plataformas, e elaborar reações narrativas para todas as alas. |
| 43 · Academia | Professores, pavilhões e currículo preservados. A Bancada de fenômenos e as maquetes dos pavilhões respondem a variáveis ajustáveis. | Revisar a instrumentação e animações de estudantes em cada uma das 19 estações. |
| 44 · Educação | Onze simulações na Bancada de fenômenos. Força, energia, trajetória, pressão, circuitos, engrenagens, algoritmo, órbita, ecossistema, água, densidade e mudanças de estado. Montagens de água, força, pH, sombra e robô seguem nas avaliações. | Validação pedagógica com turma e aferição futura de acessibilidade. |
| 45 · Profissões do jogador | Treze ofícios e coleta de madeira em bancadas regionais com especialidades. Cada ordem verifica distância, materiais, capacidade da bolsa e concessão pela autoridade. | Produzir séries de ferramentas e insumos com malha e textura exclusivas por bioma. |
| 46 · Itens | Baú e acervo reagem à situação válida. Estado aceito da bolsa alimenta efeitos para aquisição, consumível e equipamento. Conquistas e nível têm acentos próprios. | Acentos individuais para cada armadura e transição audiovisual de aperfeiçoamento e descoberta de receita. |
| 47 · Interface | HUD nativa, menu com demonstração e laboratório, preferências de câmera e efeitos. Barras e painéis originais continuam funcionais. | Revisão de animações de todos os painéis solicitados e calibração de responsividade. |
| 48 · Câmera | Câmera ortográfica com antecipação opcional, tremor local, aproximação narrativa e retorno após cena. Espaços e fases usam enquadramentos próprios. | Inspecionar desníveis, todas as passagens regionais e movimento reduzido em cenas de grupo. |
| 49 · Cinemática | Onze categorias de plano e 171 etapas com enquadramento por tipo, local, testemunha ou instrumento. Os 20 capítulos têm objetos, luz e inclinação de câmera próprios. Testemunhas têm gestos e o pátio usa o modelo de Iara em cena. | Autoria quadro a quadro por episódio opcional e revisão artística de todos os encerramentos. |
| 50 · Referências GPT | Prancha original com poses, fauna, bosses, efeitos, clima, educação e mecanismos, usada como guia. | Produzir folhas maiores por categoria, storyboards finais e atlas recortado de efeitos. |
| 51 · Multiplayer | Páginas, projéteis, fase e aviso de criatura passam pela replicação existente. Dois clientes completaram o ensaio de instâncias e de recuperação por ENet e WSS. | Medir latência, perdas, entrada tardia e reconexão entre redes externas independentes. |
| 52 · Otimização | Bibliotecas compartilhadas, LOD visual de inimigos comuns e lotes climáticos. Ensaio gráfico de três perfis. | Análise longa com GPU física, carga sustentada e CPU por subsistema. |
| 53 · Perfis | Econômico, Equilibrado, Detalhado, densidade de partículas e secundárias escalonadas. Indicadores continuam ativos nos três. | Perfil por volume de sombras, atmosfera e efeitos de cada encontro conforme métricas de GPU física. |
| 54 · Laboratório | Todas as categorias existentes, velocidade, pausa, quadro, pose, transição, esqueleto quando disponível, aviso de ataque, efeito, clima, hora e perfil. | Edição independente do estado narrativo, das variantes de rig e das hitboxes de cada habilidade real. |
| 55 · Demonstração | Demonstração em 15 destinos, dez classes, ofícios, fauna, três bosses, Academia, clima e onze planos. Câmera real registrada nas três qualidades. | Avaliar a jogabilidade e qualidade artística com jogadores. |
| 56 · Testes | Suítes de combate, campanha, movimento, persistência e expedições. Verificação de 20 instrumentos, armas segmentadas, gesto restaurado ao pular, ataque à distância de criatura e três perfis gráficos. | Medição prolongada com GPU física e áudio em dispositivo. |
| 57 · Comparativos | Vinte comparativos entregues em captura e vídeo. A Etapa 10 e a revisão foram gravadas com o mesmo roteiro; o tema de multiplayer registra dois clientes reais na mesma sessão em cada versão. | Entregue. O comparativo multiplayer usa loopback. |
| 58 · Estrutura | Biblioteca e poses junto dos rigs, áudio e VFX junto da arte, laboratório e captura em ferramentas. | Expandir as árvores por responsabilidade à medida que o conteúdo pendente chegar. |
| 59 · Documentação | Auditoria, arquitetura, catálogos, benchmark, laboratório, direção de arte, status, licenças e histórico atualizados. | Revisar documentação sempre que os demais requisitos forem incorporados. |
| 60 · Relatório | Matriz de 60 seções, inventário, logs, vídeo, capturas e comandos para repetir a validação. | As pendências de escopo e validação estão registradas por seção. |

## Ondas de execução

A fundação e a demo foram realizadas na linha Etapa 10. As ondas de movimento, combate, personagens, NPCs, animais, criaturas, chefes, VFX e ambiente têm itens pendentes indicados na matriz. Os experimentos adicionais estão na Bancada de fenômenos, na praça entre a Biblioteca Central e os canais. Use **E** junto à placa e ajuste as variáveis com os controles. A demonstração abre a Academia pelo menu **Animações**. A Casa dos Ofícios começa na borda sul do pátio do Vale. [Estado](PROJECT_STATUS.md) · [Medição](ANIMATION_BENCHMARK.md)

## Validação da revisão

| Ensaio | Resultado |
| --- | --- |
| Fechamento, incluindo 171 etapas de missão | 253/253 verificações |
| Fechamento gráfico, com 11 capturas da Academia | 265/265 |
| Cidades e moradores | 1.138/1.138 e 238/238 |
| Clima, Academia e campanha | 23/23, 348/348 e 769/769 |
| Rig, acentos de ataque, interfaces e fundação | 68/68, 32/32, 32/32 e 44/44 |
| Demonstração e repertórios | 39/39 e 483/483 |
| Criaturas e expedições solo | 595/595 e 91/91 |
| Repertórios em dois clientes e reinício | 20/20 em ENet e 20/20 em WSS |
| Expedições em dois clientes e reinício | 63/63 em ENet e 63/63 em WSS |
| Campanha e expedições nos três perfis gráficos | 19/19 e 12/12 |
| Comparativos ambientais | Nove pares em Godot, com posição, hora e câmera iguais |

A rodada prioritária mediu os três perfis gráficos, oito sons e dois perfis de rede com atraso e perdas. Inclui um roteiro pronto para jogadores e turma. [Ensaios prioritários](PROMPT_23_PRIORIDADES.md)

Os testes gráficos usaram renderização por software. Os ensaios de multiplayer usaram loopback. GPU física, áudio em dispositivo, rede externa, perda de pacotes e inspeção artística exaustiva seguem por validar.

## Contagem da primeira rodada

- **Herói:** 17 clipes do `AnimationPlayer` preexistentes integrados a 16 variantes de habilidades novas com pares de poses. Corrente, barreira e tempestade são variantes distintas. Cada par de poses usa o tempo do clipe semântico, portanto as 16 variantes não são 16 novos arquivos de clipe. O repertório mantém as três classes jogáveis.
- **Criaturas:** 12 clipes reescritos e quatro nomes de clipe acrescentados por conjunto, totalizando 16 por rig. O catálogo fornece 112 espécimes, entre eles dois minibosses e dois bosses. Bibliotecas são reaproveitadas por anatomia, categoria e ordem de ossos. A multiplicação criatura × clipe representa disponibilidade em execução, não autoria manual individual.
- **Guardião das Marés:** cinco estados ativos de apresentação (despertar, guarda, pulso, canalização e derrota) e acentos da fase crítica. O estado dormente oculta o modelo.
- **Moradores e fauna:** os 51 moradores usam o rig revisado com oito movimentos genéricos de ofício; a fauna existente oferece três modelos no laboratório, além do Cedrilho.
- **VFX e câmera:** oito sons procedurais, ajustes dos efeitos existentes, encerramento visual de projéteis, indicadores da armadilha e breve enquadramento por encontro em solo. A simulação de combate não depende da câmera ou da animação.
- **Ambiente e educação:** transição visual de vento/chuva/neblina, propagação ao herói, animação de portas/cristais/baús de instância e maquetes de água, equilíbrio, pH, percurso e sombra.

[Laboratório e demonstração](ANIMATION_LABORATORY.md) · [Auditoria](ANIMATION_AUDIT.md)
