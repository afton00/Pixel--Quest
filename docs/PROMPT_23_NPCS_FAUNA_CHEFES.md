# Moradores, fauna e chefes do Prompt 23

## Moradores e conversas

Os 51 moradores usam assentos e transições de sentar e levantar nas pausas previstas pelas rotinas. O transporte de ferramentas, mercadorias e peixe acompanha as rotas compatíveis. As oito famílias de ofício alternam ferramentas com as 39 etapas de trabalho. Materiais, acessórios de patrulha e cadência respondem à região.

Ao conversar com um morador, a fala e a escolha aceitas selecionam a expressão e o gesto. Saudação, explicação, preocupação, surpresa, aprovação e despedida têm poses próprias. O retrato 3D usa o mesmo modelo do morador, com sobrancelhas e boca animadas na cadência de revelação do texto. Ao fechar a conversa, o morador se despede antes de retomar sua rotina. As falas da campanha acompanham a duração dos gestos das testemunhas. O pacote antigo de posições dos moradores conserva o mesmo tamanho, e os gestos seguem como dados opcionais do roteiro na sessão.

## Fauna, montarias e criaturas

Além da Floresta Primordial, há fauna ambiente no Vale dos Moinhos, no Bosque Profundo, no Reino das Montanhas, no Pântano Ancestral e no Desfiladeiro dos Gigantes. Cada espécie usa um ciclo próprio. Planadores e besouros decolam e pousam, peixes e lontras usam a linha d’água, e roedores, equinos, caprinos e répteis reagem à aproximação com ritmos diferentes.

Pressione **M** em uma trilha habilitada, após obter a sela na Estação dos Rastros, para chamar o Cedrilho. Ele se aproxima de lado antes de encaixar o cavaleiro. Cascos e patas se apoiam conforme as sondas de piso. A animação inclina a sela em desníveis e curvas e acompanha o corpo ao desmontar. A colisão e a velocidade do personagem continuam definidas pela sessão.

As 112 criaturas do catálogo preservam seus 20 clipes e 19 anatomias. A busca após perder a visão usa a última posição conhecida dentro do território, com duração por comportamento. A ameaça pode trocar o alvo e as criaturas blindadas preservam a janela real de guarda. O apoio por pata entra somente em poses de locomoção e sustentação próximas da câmera.

## Minibosses, chefes e alertas

O Mestre Dente de Galena e o Vigia Salmoural ganham entrada, rugido, invocação de um auxiliar quando ficam feridos e derrota próprios. O auxiliar desaparece com o miniboss e segue a regra de invocação sem saque. A Sentinela de Musgo tem entrada, rugido e colapso enquanto mantém seu encontro original.

O Guardião das Marés usa correntes articuladas entre torso e pulsos, placas que se abrem e luz do núcleo durante a canalização. A ruptura do Arconte solta fragmentos dos cristais da arena e expõe novas peças. O Coro usa feixes aquáticos e minerais entre os condutores e o coletor, com cor e movimentação ligadas ao golpe e à fase. As fases alteram placas, núcleos, efeitos e cenários. No modo solo, planos de derrota breves acompanham a queda.

As geometrias dos avisos e a regra de acerto compartilham o centro e as dimensões da área. Setores vazados preservam uma faixa interna segura. O Arconte e o Coro usam áreas móveis com rastro direcional e uma pausa no ponto de impacto. As áreas se movem durante a preparação e resolvem uma vez na posição indicada ao final. O cliente interpola a apresentação e usa o mesmo formato de quadro da instância.

## Ensaios

O roteiro `godot --headless --path . --script tests/prompt23_moradores_fauna_chefes.gd` cobre falas e escolhas reais, pose e retrato, fauna regional, rampa, 22 criaturas em 11 habitats e capítulos dos encontros. Com janela gráfica, `-- --capturas=/diretorio` registra cinco imagens de diálogo, fauna e chefes. Os testes `run_residents_07.sh` e `run_dungeon_10.sh` exercitam consulta, apresentação e persistência com dois clientes em loopback. A opção `NEXORIA_TRANSPORT=wss` usa TLS. O roteiro `dungeon_view_10.gd` valida os três perfis no Vale, na Cisterna e nas Galerias.

| Ensaio | Resultado |
| --- | --- |
| Moradores, fauna, rampa, busca e encontros | 132/132 |
| Mesmo percurso com renderização e capturas | 138/138 |
| Três perfis gráficos no Vale, Cisterna e Galerias | 12/12 |
| Moradores e criaturas em solo | 238/238 e 595/595 |
| Moradores em dois clientes com retorno | 26/26 em ENet e 26/26 em WSS |
| Expedições em dois clientes com retorno | 67/67 em ENet e 67/67 em WSS |

As capturas usam Godot 4.7.2 em 1080 × 720, com o renderizador Compatibility e Mesa llvmpipe. As garras e cascos foram medidos na rampa de ensaio. A inspeção quadro a quadro de todas as combinações de criatura e terreno, a leitura dos avisos com jogadores em arenas cheias e a leitura do áudio em dispositivo físico continuam abertas. [Matriz do Prompt 23](PROMPT_23.md) · [Ensaios físicos e externos](PROMPT_23_PRIORIDADES.md)
