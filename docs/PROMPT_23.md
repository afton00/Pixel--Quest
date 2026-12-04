# Prompt Super Mestre 23 · prestação de contas

**Estado do Prompt 23 integral — parcial.** A entrega inclui dez classes, 18 famílias de armas e três variantes lendárias, oficinas, fauna, Academia, criaturas, cinemáticas e comparativos. A matriz registra o trabalho de acabamento e os ensaios externos que continuam abertos. [Movimento, combate e supremas](PROMPT_23_MOVIMENTO_COMBATE.md) · [Validação geral](PROMPT_23_VALIDACAO.md) · [Moradores, fauna e chefes](PROMPT_23_NPCS_FAUNA_CHEFES.md)

A demonstração em solo, o laboratório e as melhorias descritas nesta página executam no Godot 4.7.2. A cobertura dos 60 requisitos está abaixo. O documento de auditoria registra a base `3cff433`, os limites do histórico e a revisão gráfica divergente. [Auditoria inicial](ANIMATION_AUDIT.md)

| Seção | Implementado e verificado | Trabalho restante |
| --- | --- | --- |
| 1 · Ferramentas | Godot 4, GDScript tipado, shaders nativos, Git, scripts locais e GPT Image Generator para a prancha. Os modelos e animações são executados em 3D. | Ampliar os estudos por categoria conforme forem produzidos novos rigs e efeitos. |
| 2 · Auditoria | Quatro branches, três GLBs, rigs, catálogo, rotinas, encontros, clima, interfaces e fronteiras de rede analisados. Auditoria escrita antes da implementação. | Consultar o documento do Prompt 22. Conferir o restante da linha 08.1 sobre os cenários atuais. |
| 3 · Princípios | Antecipação, contato, recuperação, contrapeso em desníveis, gestos secundários e dez personalidades de locomoção. | Revisão artística quadro a quadro das criaturas e dos chefes. |
| 4 · Arquitetura | Biblioteca compartilhada por rig, estados visuais derivados da simulação, IK e pistas nativas, áudio, VFX e cenas independentes. | Registrar retargeting para esqueletos futuros e adicionar blending por camada se as próximas famílias o exigirem. |
| 5 · Movimento | Oito direções, guarda com recuo sustentado, apoio dos pés, desequilíbrio em inclinação e pouso. Colisões verificadas em rampa e borda. | Inspeção artística de todas as passagens do mapa. |
| 6 · Secundárias | Cabelo, capa e vestes com respostas a vento e curva. Peças articuladas do traje, aljava, correntes e talismãs móveis. | Revisão artística de todas as combinações de personalização. |
| 7 · Personalidade | Dez repousos de classe com cadências, posturas e gestos alternativos. Moradores usam assinatura visual de estado e ofício. | Revisão dos repousos de cada personagem narrativo importante. |
| 8 · Combate | Ataques e habilidades em preparação, contato e recuperação. Ataque aéreo em queda real e finalizadores de terceiro golpe. | Revisão artística de variações por contexto de encontro. |
| 9 · Armas | 18 famílias fabricáveis e três lendárias com receitas, formas, cadências e perfis de contato próprios. | Inspeção artística de todas as combinações de arma e classe. |
| 10 · Combos | Três passos à distância, finalização corpo a corpo, buffer na recuperação e cancelamento permitido por esquiva ou interrupção real. | Aferir tolerância dos controles em rede externa. |
| 11 · Impacto | Rastros, faíscas, sons espaciais, números, ondas, materiais de impacto e pausa só visual. Ajustes acessíveis nas preferências. | Aferir áudio e resposta percebida em dispositivo físico. |
| 12 · Defesa | Reação frontal e lateral, guarda, aparo, riposta, quebra e recuperação conforme equipamento. | Aferir percepção das diferenças com jogadores. |
| 13 · À distância | Mecanismos animados, soltura na arma, três fases de combo e identificação do encerramento pelo servidor. | Aferir os acentos com tráfego externo. |
| 14 · Magia | 14 assinaturas com torso, braços, apoios, capa e soltura próprios. Efeitos de escola usam um atlas de 16 símbolos. | Inspeção artística de cada variante em diferentes arenas. |
| 15 · Supremas | Dez preparações e formas temporárias, luz próxima ao personagem, ondas e marcas ambientais próprias. Contato e recuperação do servidor. | Aferir legibilidade junto de outros efeitos em arenas cheias. |
| 16 · Classes | Dez classes selecionáveis. Os sete novos corpos modulares têm tronco e membros próprios, além de habilidades, especializações e retratos. | Inspeção artística de todas as combinações de aparência. |
| 17 · Reação a dano | Dano leve mantém ações em curso. Dano pesado interrompe, e a reação visual responde à direção. Congelamento, queimadura e lentidão persistem e são replicados. | Aferir leitura em arenas cheias. |
| 18 · Hitboxes | A autoridade controla contato e recuperação por arma, conjuração e suprema. Os projéteis têm emissão visual, colisão e término identificados. Comandos reativos mantêm janelas imediatas. | Validar tolerância com latência, perda e redes externas independentes. |
| 19 · NPCs | 51 moradores com sentar, levantar, transportar, se despedir e retomar rotas. Gestos e expressões respondem às interações. | Inspeção artística das rotinas completas de cada personagem. |
| 20 · Ofícios dos NPCs | Oito famílias com 39 etapas, ferramentas e cargas sincronizadas à atividade. A região ajusta a cadência e a apresentação. | Revisão de cada combinação de ofício e local de trabalho. |
| 21 · Diálogo | Retrato animado, gestos e expressão acompanham a fala e escolhas aceitas. Gestos de testemunhas da campanha acompanham o texto. | Avaliar legibilidade com pessoas e preferências de movimento. |
| 22 · Animais | Ciclos por espécie em seis regiões, com alimentação, abrigo, fuga, voo, pouso e natação conforme a anatomia. | Inspeção artística de todos os momentos de clima e habitat. |
| 23 · Montaria | Cedrilho se aproxima de lado, encaixa o cavaleiro e adapta cascos e sela em rampa. A desmontagem devolve a postura pedestre. | Aferir bordas e transições em toda a rede de trilhas. |
| 24 · Monstros | 112 criaturas, 20 clipes e 19 anatomias, com transições de busca e apoios em desnível nos rigs adequados. | Inspeção quadro a quadro de todas as variantes. |
| 25 · Anatomias | Rigs com asas, mandíbulas, garras, caudas, tentáculos e apêndices em cadeia. As patas usam sondas nos estados de apoio. | Inspeção em todos os tipos de piso, incluindo bordas de água. |
| 26 · IA | Busca por última posição conhecida, guarda, fuga e troca de alvo respeitam território e ameaça. 22 criaturas foram exercitadas em 11 habitats. | Aferição de comportamento sob carga e em sessões longas. |
| 27 · Minibosses | Mestre Dente e Vigia Salmoural com entrada, rugido, invocação e derrota. A Sentinela de Musgo tem entrada, rugido e colapso próprios. | Avaliação artística dos enquadramentos em partidas reais. |
| 28 · Bosses | Três identidades, entradas, rugidos ou canalizações, formas secundárias, respostas de arena e derrota. O modo solo enquadra a queda. | Revisão artística quadro a quadro e validação da leitura em grupo. |
| 29 · Guardião das Marés | Correntes articuladas seguem torso e pulsos. Placas se abrem na fase crítica e a derrota desarma a postura. | Validar contraste e áudio em dispositivo físico. |
| 30 · Arconte | Cristais se rompem e soltam fragmentos nas duas mudanças de fase. O prisma, os braços e os condutores reagem ao estado real. | Validar contraste em partidas com muitos efeitos. |
| 31 · Coro | Condutores convergem para o coletor. Luz e efeitos aquáticos ou minerais acompanham canalizações, invocações e derrota. | Validar contraste das canalizações em grupo. |
| 32 · Transformações | Placas se separam e núcleos aparecem conforme a fase e a proteção autoritativas. Condutores e iluminação acompanham a arena. | Inspeção artística prolongada das transições. |
| 33 · Avisos | Áreas móveis e setores vazados usam o mesmo cálculo do acerto. Há padrões geométricos, preenchimento, contorno e pausa antes do impacto. | Testes com usuários de acessibilidade e arenas lotadas. |
| 34 · VFX | Atlas original de 16 símbolos em shader pixelado, efeitos de escola, marcas ambientais de supremas e dissolução. Inclui os rastros, impactos, partículas, áudio e avisos já integrados. | Aferir carga e legibilidade em GPU física e jogo em grupo. |
| 35 · Ambiente | Vegetação, partículas e relógio regional, água e objetos de cidade e masmorra com movimentos nativos. | Inspeção dos efeitos na totalidade dos acontecimentos da campanha. |
| 36 · Vegetação | Dez grupos de vegetação com base fixa e variação de inclinação, além do vento da vegetação que já estava no mundo. | Inspecionar cada grupo em todos os biomas e finalizar malhas específicas de cipós e árvores. |
| 37 · Partículas naturais | Quinze tipos de partículas por região e clima. Inclui areia, névoa, cinza, vapor, gotas, espuma e nuvens, com densidade por perfil. | Validar distribuição localizada, contrastes e frequência dos eventos raros em hardware físico. |
| 38 · Água | Fluxo pelo shader nativo, fontes animadas, água nos portos, ondas ao caminhar em margem rasa e maquete da Academia com vazão. | Comparar cachoeiras e lagos de todos os biomas. O rio, a água da Floresta e os canais incorporam os shaders selecionados da 08.1. |
| 39 · Clima | Iluminação e partículas respondem ao relógio comum, com chuva, relâmpago opcional, névoa, nuvens, areia e neve por altitude. | A troca das intensidades de chuva, névoa, vento e abrigo foi testada nos cinco biomas de fronteira. Comparar graficamente areia e neve em dois clientes simultâneos. |
| 40 · Dia/noite | Relógio compartilhado, luz ambiente e solar contínuas, lanternas e janelas nas cidades e partículas noturnas. | A orientação do sol é contínua na meia-noite e as luzes da praça usam alcance revisado. Inspecionar todas as transições noturnas em hardware físico. |
| 41 · Cidades | Portas de fachada respondem à aproximação, janelas e lanternas à hora. A região tem bandeiras, moinhos, rodas, fontes, barcos, cristais e mecanismos. | Uma carroça por cidade percorre a rua lateral guiada pelo relógio. Revisar sinais, fumaça e tochas fora das praças em todos os lotes. |
| 42 · Masmorras | Portões, válvulas, armadilhas, baú, cristais, condutores de arena, correntes e vapor. Estado da instância controla portões, baú e cena de chefe. | As galerias ganharam passarelas navegáveis por ala, tochas, estátuas e pedestais. Verificar o acabamento por tema fora dos encontros exercitados. |
| 43 · Academia | Professores, pavilhões e currículo preservados. A Bancada de fenômenos e as maquetes dos pavilhões respondem a variáveis ajustáveis. | As 19 estações têm instrumentos, estudantes e reações ao resultado. Revisar o sincronismo quadro a quadro de todas as demonstrações. |
| 44 · Educação | Onze simulações na Bancada de fenômenos. Força, energia, trajetória, pressão, circuitos, engrenagens, algoritmo, órbita, ecossistema, água, densidade e mudanças de estado. Montagens de água, força, pH, sombra e robô seguem nas avaliações. | Validação pedagógica com turma e aferição futura de acessibilidade. |
| 45 · Profissões do jogador | Treze ofícios e coleta de madeira em bancadas regionais com especialidades. Cada ordem verifica distância, materiais, capacidade da bolsa e concessão pela autoridade. | Seis regiões têm insumos próprios e geometria particular nas ferramentas da especialidade. Revisar as outras combinações de ferramenta e região. |
| 46 · Itens | Baú e acervo reagem à situação válida. Estado aceito da bolsa alimenta efeitos para aquisição, consumível e equipamento. Conquistas e nível têm acentos próprios. | A primeira forja registra a receita. Armas da oficina e Couraça de Calcita têm aperfeiçoamento com bônus, feedback e custo validado pela sessão. |
| 47 · Interface | HUD nativa, menu com demonstração e laboratório, preferências de câmera e efeitos. Barras e painéis originais continuam funcionais. | A transição compartilhada mantém a opacidade ao alternar painéis ou desativar animações. Faltam ensaios de cada painel em mais resoluções. |
| 48 · Câmera | Câmera ortográfica com antecipação opcional, tremor local, aproximação narrativa e retorno após cena. Espaços e fases usam enquadramentos próprios. | Movimento reduzido desativa tremor, foco e zoom automáticos. Foi verificada uma passagem regional simulada com companheiro. Testar as rotas e cenas de grupo em execução gráfica. |
| 49 · Cinemática | Onze categorias de plano e 171 etapas com enquadramento por tipo, local, testemunha ou instrumento. Os 20 capítulos têm objetos, luz e inclinação de câmera próprios. Testemunhas têm gestos e o pátio usa o modelo de Iara em cena. | Os 24 episódios opcionais têm motivo, cor e ângulo. Os três epílogos e o capítulo 20 têm planos finais próprios verificados. Falta a revisão quadro a quadro dos demais episódios. |
| 50 · Referências GPT | Prancha original com poses, fauna, bosses, efeitos, clima, educação e mecanismos, usada como guia. | Há storyboard de Academia, Cisterna e vila, mais prancha de mecanismos e insumos. O atlas tem oito células exercitáveis no laboratório. Pranchas específicas das demais famílias permanecem em revisão. |
| 51 · Multiplayer | Páginas, projéteis, fase e aviso de criatura passam pela replicação existente. Dois clientes completaram o ensaio de instâncias e de recuperação por ENet e WSS. | Medir latência, perdas, entrada tardia e reconexão entre redes externas independentes. |
| 52 · Otimização | Bibliotecas compartilhadas, LOD visual de inimigos comuns e lotes climáticos. Ensaio gráfico de três perfis. | Análise longa com GPU física, carga sustentada e CPU por subsistema. |
| 53 · Perfis | Econômico, Equilibrado, Detalhado, densidade de partículas e secundárias escalonadas. Indicadores continuam ativos nos três. | Perfil por volume de sombras, atmosfera e efeitos de cada encontro conforme métricas de GPU física. |
| 54 · Laboratório | Todas as categorias existentes, velocidade, pausa, quadro, pose, transição, esqueleto quando disponível, aviso de ataque, efeito, clima, hora e perfil. | O laboratório separa expressão, variante de corpo e área da habilidade, incluindo distância de alvo e saltos de corrente. Novos esqueletos e combinação por camada dependem das próximas famílias. |
| 55 · Demonstração | Demonstração em 15 destinos, dez classes, ofícios, fauna, três bosses, Academia, clima e onze planos. Câmera real registrada nas três qualidades. | Avaliar a jogabilidade e qualidade artística com jogadores. |
| 56 · Testes | Suítes de combate, campanha, movimento, persistência e expedições. Verificação de 20 instrumentos, armas segmentadas, gesto restaurado ao pular, ataque à distância de criatura e três perfis gráficos. | Medição prolongada com GPU física e áudio em dispositivo. |
| 57 · Comparativos | Vinte comparativos entregues em captura e vídeo. A Etapa 10 e a revisão foram gravadas com o mesmo roteiro; o tema de multiplayer registra dois clientes reais na mesma sessão em cada versão. | Entregue. O comparativo multiplayer usa loopback. |
| 58 · Estrutura | Biblioteca e poses junto dos rigs, áudio e VFX junto da arte, laboratório e captura em ferramentas. | Expandir as árvores por responsabilidade à medida que o conteúdo pendente chegar. |
| 59 · Documentação | Auditoria, arquitetura, catálogos, benchmark, laboratório, direção de arte, status, licenças e histórico atualizados. | Revisar documentação sempre que os demais requisitos forem incorporados. |
| 60 · Relatório | Matriz de 60 seções, inventário, logs, vídeo, capturas e comandos para repetir a validação. | As pendências de escopo e validação estão registradas por seção. |

## Continuação

Foram entregues passarelas, carroças em rota, seis insumos, aperfeiçoamento, ajustes da Etapa 08.1, alvos ajustáveis no laboratório e quatro planos finais de campanha. [Implementação e ensaios atuais](PROMPT_23_FECHAMENTO.md)

## Acabamento de apresentação

Esta revisão partiu de `9089cad` na branch `nexoria-prompt-23`. O relatório descreve a integração parcial da Etapa 08.1, os recursos adicionados e as verificações refeitas. [Acabamento e validação](PROMPT_23_APRESENTACAO.md)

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

Os testes gráficos usaram renderização por software. Os ensaios de multiplayer usaram loopback, inclusive sob perda simulada. GPU física, áudio em dispositivo, redes externas independentes e inspeção artística exaustiva seguem por validar.

## Contagem da primeira rodada

- **Herói:** 17 clipes do `AnimationPlayer` preexistentes integrados a 16 variantes de habilidades novas com pares de poses. Corrente, barreira e tempestade são variantes distintas. Cada par de poses usa o tempo do clipe semântico, portanto as 16 variantes não são 16 novos arquivos de clipe. O repertório mantém as três classes jogáveis.
- **Criaturas:** 12 clipes reescritos e quatro nomes de clipe acrescentados por conjunto, totalizando 16 por rig. O catálogo fornece 112 espécimes, entre eles dois minibosses e dois bosses. Bibliotecas são reaproveitadas por anatomia, categoria e ordem de ossos. A multiplicação criatura × clipe representa disponibilidade em execução, não autoria manual individual.
- **Guardião das Marés:** cinco estados ativos de apresentação (despertar, guarda, pulso, canalização e derrota) e acentos da fase crítica. O estado dormente oculta o modelo.
- **Moradores e fauna:** os 51 moradores usam o rig revisado com oito movimentos genéricos de ofício; a fauna existente oferece três modelos no laboratório, além do Cedrilho.
- **VFX e câmera:** oito sons procedurais, ajustes dos efeitos existentes, encerramento visual de projéteis, indicadores da armadilha e breve enquadramento por encontro em solo. A simulação de combate não depende da câmera ou da animação.
- **Ambiente e educação:** transição visual de vento/chuva/neblina, propagação ao herói, animação de portas/cristais/baús de instância e maquetes de água, equilíbrio, pH, percurso e sombra.

[Laboratório e demonstração](ANIMATION_LABORATORY.md) · [Auditoria](ANIMATION_AUDIT.md)
