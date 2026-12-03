# Masmorras e raids · Etapa 10

## Entradas e percurso

- **Galerias de Ressonância.** Na Galeria Cristalina, vá ao marcador da rua leste. A entrada está ligada ao Bairro do Canal pela Estação Cívica. Use **E** e abra uma expedição individual ou de até quatro participantes.
- **Cisterna das Marés · Arquivo Profundo.** Na câmara do Guardião das Marés, abra o tesouro original e examine o marcador lateral. O novo corredor tem canais, pilares de válvulas e alcova, com o Vigia Salmoural na antecâmara e o Coro no fim.
- **Concerto do Abismo.** Use o marcador das Galerias em sessão multiplayer. Uma pessoa cria o Concerto e outra abre a listagem da entrada para se juntar. O encontro começa com dois aventureiros e admite até quatro. O sistema valida autoria distinta para os apoios e para o aterramento. A entrada de apoio fica disponível enquanto o acervo estiver fechado.
- **Campo de Observação.** Use o marcador junto ao portão leste do Vale para pesquisar uma espécie pelo nome ou habitat e enfrentar um espécime por vez. O campo individual registra descoberta, vitória e material. A lâmina, a couraça e o condutor são recompensas dos encontros das expedições.

Na entrada, derrote as criaturas que mantêm a primeira grade. O túnel tem faixas de pulsos, placas de cristais e um desvio lateral que leva ao Fragmento da Margem Oculta. Na oficina, os apoios alternam entre 0 e 12 N em passos de 2 N. Ajuste a soma de forças e o momento indicado no visor. A antecâmara libera um miniboss. O último vão leva à arena de isoladores, invocações e chefe em três fases. Abra o acervo após a vitória. A interação de retorno fica no ponto de chegada. Se o personagem cair, retoma a partir do último trecho aberto.

**Percurso.** Entrada e guardas → túnel com pulsos e margem oculta → oficina dos apoios → antecâmara e miniboss → câmara de três fases → acervo individual.

## Aprender pelo mecanismo

O piso comunica o intervalo de preparação e a forma atingida. Contra linhas, cones e retângulos, a largura e a orientação informam uma rota lateral. Contra o anel, importa a distância ao centro. As galerias pedem um equilíbrio de viga idealizado. A reação direita precisa compensar o momento da carga em torno do apoio esquerdo, e a soma das reações iguala a carga. No Arquivo Profundo, a posição e a carga do mecanismo mudam os valores. As duas montagens são aplicações da mesma relação física. A Biblioteca mantém o registro de equilíbrio e aterramento, separado do XP. [Bancada de educação](../education/expedition_balance.gd)

Na raid, a defesa cria tempo para o grupo mover-se, o ataque abre fases e remove invocações, o suporte recupera ou protege aliados e a mobilidade alcança os isoladores. O visor confere autoria no servidor. Jogadores de apoio e responsáveis pelos mecanismos podem participar do acervo pelo que fizeram durante a expedição. Qualquer combinação de classes pode ocupar os dois postos.

## Autoridade, isolamento e recompensas

O diretor mantém até doze instâncias simultâneas e cria uma célula física distinta por grupo. Apenas membros autorizados recebem os estados das portas, mecanismos, perigos e criaturas. O movimento da sessão é compartilhado dentro do espaço da instância. O servidor recolhe a criatura em alcance, avalia linha de visão e direção e confirma dano e contribuição. Posição, identidade, associação ao grupo e estágio também condicionam entrada, saída, apoios, isoladores e tesouro. A última saída libera a célula. [Diretor](../world/dungeons/director.gd) · [Execução da instância](../world/dungeons/run.gd)

O servidor negocia a capacidade 198 pelo canal de ações existente. Os comandos 32–37 usam os RPCs de expedição e as réplicas são entregues pelo envelope de estado. O manifesto de RPC continua compatível. Os personagens guardam materiais, equipamentos, conquistas, Bestiário e evidência no próprio salvamento. Os estados transitórios de raid e masmorra pertencem à sessão. Dano, aprendizado e acervo têm verificações próprias, e a recompensa do acervo é concedida uma vez por participante naquela instância.

As aparições do mundo aberto usam coordenadas dos setores existentes. A sessão monta os grupos em aproximação, mantém os derrotados pelo intervalo de retorno e libera o grupo quando todos se afastam. Os encontros do Campo de Observação usam as mesmas malhas, animações, fraquezas e regras de combate das espécies, com escolha por catálogo e cenário individual.

[Resultados e comandos de teste](PROJECT_STATUS.md) · [Catálogo de criaturas](CREATURE_CATALOG.md) · [Design de chefes](BOSS_DESIGN.md)
