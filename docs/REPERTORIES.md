# Classes, armas, ofícios, fauna e cinemáticas

A expansão foi implementada na base da Etapa 10 e nas animações do Prompt 23. O menu inicial **Jogar → Meus personagens** permite criar uma personagem de qualquer uma das dez classes. Em sessões de rede, uma nova personagem escolhe a classe no **Caderno de combate (P)** perto do alvo de treino e mantém o progresso desse servidor.

## Classes acrescentadas

| Classe | Arma inicial | Mecânicas em jogo |
| --- | --- | --- |
| Alquimista | Ampola | Compostos fictícios, névoa, tônico, gelo e transmutação. |
| Duelista | Florete | Estocada estreita, finta, contra-ataque e sequência de três impactos. |
| Artífice | Dispositivo tecnológico | Pino perfurante, torreta com mira, mola, reparo, bobina e autômato. |
| Druida | Cajado | Semente, raízes, cura, vento, broto guardião e santuário. |
| Cronomante | Catalisador | Projétil temporal, campos de lentidão, aceleração e evasão. |
| Sentinela | Lança | Estocada longa, barreira, carga, varredura territorial e estandarte. |
| Tecelão Astral | Catalisador | Fios perfurantes, corrente, véu, cura, estrela cadente e tempestade astral. |

Cada classe acrescentada possui seis habilidades acionáveis, talentos e duas especializações desbloqueáveis. A autoridade valida alcance, recurso, recarga, dano, cura e estados. Cada classe tem retrato próprio. Os sete novos corpos modulares usam o rig comum com geometria de tronco e membros, acessórios, paletas e repousos próprios.

## Casa dos Ofícios

No Vale, procure a bancada a sudeste do pátio ou escolha **Casa dos Ofícios** na demonstração. Use **E** para abrir as abas **Ofícios** e **Armas**. A bancada oferece os treze ofícios solicitados e coleta de madeira, que abastece a carpintaria e as receitas metálicas. Produzir equipa uma ferramenta 3D para o gesto correspondente. O servidor consome materiais e concede o produto após 1,6 s. Afastamento, dano, morte ou deslocamento especial cancelam o trabalho. As produções concluídas e o equipamento entram no salvamento.

As 18 famílias podem ser fabricadas e equipadas na bancada. Espada, espadão, adaga, florete, machado, martelo, lança, alabarda, escudo, lâminas duplas, relíquia, arco, besta, bumerangue, cajado, ampola, catalisador e dispositivo possuem perfis de ataque básico próprios. Esses perfis modificam alcance, cadência, força, tipo de golpe e velocidade de projétil quando aplicável. A bancada também fabrica o Espadão do Sol de Calcita, a Lança das Duas Marés e o Arco dos Sete Astros. Cada variante tem desenho, receita e janela de contato próprios. As seis habilidades ativas dependem da classe do personagem.

Os moradores das famílias agricultor, ferreiro, pescador, comerciante, professor, pesquisador, engenheiro e patrulheiro percorrem 39 etapas de animação ligadas ao estado de trabalho. O laboratório permite selecionar uma etapa para inspeção.

## Fauna

Nove novos modelos vivem na Floresta, incluindo cavalo, raposa, coelho, cabra, peixe, besouro, lagarto, lontra e planador fictício. O catálogo e a demonstração preservam cervo, aves e lume anteriores. Patas, cauda, asas e nadadeiras recebem curvas conforme a anatomia. Proximidade e abrigo alteram os estados ambientais. Os espécimes entram e saem da cena por distância. Cedrilho conserva a montaria original com transição visual de postura e altura entre chão e sela.

Escolha **Lagoa da Floresta** na demonstração ou **Fauna e montaria** no laboratório para inspecionar o repertório.

## Cinemáticas

A direção nativa tem onze tipos de plano. Abertura, travessia, cidade, encontro, revelação, apresentação de miniboss, apresentação de boss, transformação, conclusão de capítulo, descoberta e grandes eventos têm enquadramentos e cores próprios. Gatilhos de campanha, chegada, fases dos chefes e abertura do Arquivo fornecem ponto e título. Em solo os planos entram nas situações correspondentes. Em sessões cooperativas, as cenas de diálogo continuam personalizadas por cliente. **Esc** encerra a cena. A preferência de movimento reduz as cenas automáticas.

Abra **F8 → Revisitar uma cinemática** na demonstração para conferir qualquer um dos onze planos no cenário atual. As cenas reutilizam modelos, locais e diálogos da campanha.

## Cobertura e limites

Os repertórios estão disponíveis no jogo. Oficinas continuam agrupadas na bancada do Vale, as novas classes compartilham a base de construção de três corpos e os gatilhos cinematográficos usam planos reutilizáveis. Animações exclusivas para cada missão, todos os locais de trabalho e novos modelos corporais integralmente esculpidos seguem como acabamento artístico. A comparação de desempenho em GPU física e a sincronização gráfica de fauna decorativa entre redes externas permanecem pendentes.

[Implementação de profissões](../world/professions/workshop.gd) · [Catálogo de armas](../characters/equipment/weapon_families.gd) · [Teste integrado](../tests/expanded_repertoires.gd) · [Teste em rede](../tests/repertoires_network.gd)
