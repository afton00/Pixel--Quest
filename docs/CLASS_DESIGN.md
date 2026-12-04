# Classes e progressão

O jogo oferece dez classes com seis habilidades ativas cada. A tabela abaixo reúne as três da Etapa 02. Pressione P perto do alvo no Vale para confirmar a classe de um personagem legado. A escolha é vinculada ao personagem. A classe define o estilo de arma, os atributos iniciais e a árvore de talentos. Equipar outra arma não troca a classe gravada no personagem.

| Classe | ID | Arma | Função | Vida | Mana | Energia |
| --- | --- | --- | --- | ---: | ---: | ---: |
| Guardião | `guardian` | Espada e escudo | Absorve pressão e controla a linha de frente em alcance curto. | 142 | 55 | 110 |
| Explorador | `explorer` | Arco longo | Mantém distância, busca ângulos de tiro e controla rotas com armadilhas. | 100 | 65 | 108 |
| Arcanista | `arcanist` | Cajado | Alterna controle de área, dano elemental e proteção arcana. | 84 | 115 | 95 |

O catálogo de classes em `characters/progression/catalog.tres` associa IDs estáveis a recursos tipados. Cada classe registra a ordem da barra em `active_abilities` e as ações comuns em `abilities`. Consulte os parâmetros de combate de cada ação no [catálogo de habilidades](ABILITY_CATALOG.md).

## Talentos e especializações

As duas raízes de cada classe podem ser aprendidas com 0 XP. Cada trilha exige sua raiz e 80 XP acumulados para liberar a especialização. O talento de 160 XP exige a trilha e a especialização ativa. Os limiares consultam o XP acumulado do personagem, que permanece disponível depois do aprendizado.

| Classe | Raiz · 0 XP | Trilha · 80 XP | Especialização e bônus | Talento da especialização · 160 XP |
| --- | --- | --- | --- | --- |
| Guardião | Aço Temperado · +5 de dano do Corte Ascendente | Guarda Firme · +0,2 s de Impacto de Escudo | Bastião · +14 de vida, +8 pontos percentuais de bloqueio | Muralha Viva · +1 s de Fortaleza Ancestral |
| Guardião | Passada Marcial · −3 de energia da Investida | Pressão de Frente · −0,6 s de recarga da Investida | Vanguarda · +0,35 m/s, +4 pontos percentuais de crítico | Linha Rompida · +8 de dano do Golpe Sísmico |
| Explorador | Pontaria · +2 m de Disparo Preciso | Mira Estável · +5 de dano da Flecha Perfurante | Atirador · +6 pontos percentuais de crítico, +0,12 no multiplicador de dano crítico | Flecha Certeira · +7 de dano do Disparo Preciso |
| Explorador | Trilha Oculta · −3 de energia da Armadilha Espinhosa | Laço Espinhoso · +0,6 m de raio da Armadilha Espinhosa | Rastreador · +0,35 m/s, +3 de energia por segundo | Rota Secreta · −0,8 s de recarga do Salto Evasivo |
| Arcanista | Catalisador · +5 de dano do Projétil Arcano | Fagulha · +0,5 m de raio da Explosão Flamejante | Elementalista · +14 de mana, +4 pontos percentuais de crítico | Olho da Tempestade · +1 pulso de Tempestade Elemental |
| Arcanista | Fluxo Caldeado · −3 de mana da Barreira Arcana | Trama Protetora · +0,5 s de Barreira Arcana | Tecelão Arcano · +10 de vida, +2 de mana por segundo | Barreira Refratada · +10 pontos percentuais de redução de dano da Barreira Arcana |

A interface permite fixar uma especialização por personagem após aprender o talento da trilha. O personagem conserva os talentos da classe base e pode aprender o talento final da especialização escolhida. Em um carregamento, `CharacterBuild` valida missão, XP e dependências dos talentos base, resolve a especialização e então valida os talentos dela. A gravação guarda IDs de classe, especialização e talentos.

Vigia da Cinza (`ash_warden`) e Batedor do Musgo (`moss_scout`) continuam registrados para personagens anteriores. Passo da Trilha permanece ligado à missão de irrigação. Os novos limiares de talentos consultam o XP de progressão, enquanto os resultados educacionais ficam no histórico de aprendizagem.

## Sete classes adicionadas no Prompt 23

Todas as classes abaixo são selecionáveis. As descrições a seguir registram o papel original, e as mecânicas em jogo estão no catálogo da expansão. [Repertório jogável](REPERTORIES.md)

A tabela conserva os papéis de referência usados no desenho das classes. As duas especializações de cada classe acrescentada pedem 60 ou 85 XP e um talento correspondente.

| Classe | Nicho | Critério de desenho |
| --- | --- | --- |
| Alquimista | Reações de reagentes e preparação de misturas aplicáveis ao grupo. | Preparar uma mistura que altere um efeito e consuma um reagente rastreável. |
| Duelista | Combate móvel de lâminas leves e foco em um alvo. | Conseguir punir uma abertura com posicionamento e tempo de reação. |
| Artífice | Ferramentas montadas no terreno e controle de corredores. | Posicionar um dispositivo interativo com limite de duração e alcance. |
| Druida | Redireciona inimigos e protege zonas com magia natural. | Favorecer a defesa de uma área enquanto o grupo se reposiciona. |
| Cronomante | Altera o ritmo do combate por janelas curtas de aceleração e atraso. | Criar uma janela previsível de movimento sem comprometer a simulação compartilhada. |
| Sentinela | Vigia uma rota e intercepta ameaças a aliados em movimento. | Defender um aliado que cruza a rota vigiada com posicionamento e uma janela de reação. |
| Tecelão Astral | Conecta aliados e pontos do cenário por vínculos de suporte. | Sustentar um efeito temporário enquanto o grupo mantém o vínculo dentro de alcance. |

Uma expansão registra um novo recurso de classe com atributos, seis referências de habilidades e suas árvores de talento. Acrescente o ID ao fim de `selectable_classes` para preservar os códigos de seleção existentes em rede. Se o papel exigir uma mecânica inédita, o catálogo fornece os parâmetros e o sistema de combate implementa a resolução autoritativa daquela mecânica.
