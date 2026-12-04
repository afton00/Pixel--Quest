# Roadmap

## Experiência do jogador

A entrada, a escolha de personagem e a exploração usam a nova navegação. As próximas revisões tratam da hierarquia das telas de sistemas durante sessões prolongadas e da consistência do acabamento entre regiões. [Revisão da experiência](REVISAO_EXPERIENCIA.md)

## Prompt 22 · produção artística

O lote inicial integra a galeria, os trajes revisados das classes iniciais, os três moradores narrativos, os volumes chanfrados compartilhados e o primeiro passe dos três chefes. A próxima rodada fecha as vistas e os materiais por família, testa encaixes em todos os clipes pertinentes, atualiza os retratos dos moradores restantes e mede renderização em GPU física. [Sequência e critérios](PROMPT_22.md)

| Marco | Estado |
| --- | --- |
| Fases 1–2 · Fundação e Vale do Despertar | Câmera oblíqua, exploração, personagem, combate, NPC e irrigação. |
| Fase 3 · Cooperação e sessão privada | Vigília em dupla, WSS/TLS, progresso por personagem e recuperação. |
| Fase 4 · Cisterna e Pixel Art 3D | Cartografia, inventário, primeira masmorra e três perfis gráficos. |
| Fase 05 · Fundação para expansão | Módulos de sessão, catálogos, diário configurável, domínio pedagógico e contrato de persistência. |
| Etapa 01/14 · Arquitetura, fundação e escalabilidade | Auditoria dos catálogos, residência por região, admissão autoritativa, pré-verificação de migração e regressões. |
| Etapa 02/14 · Classes, armas, habilidades e combate | Três classes, dezoito habilidades, especializações, treino e validação em rede. |
| Etapa 03/14 · Personagens e animação | Três modelos voxel, aparência modular persistente, poses por classe e contatos autoritativos. |
| Etapa 04/15 · Interfaces | Menu 3D, HUD, Atlas, Caderno de combate, mochila, Biblioteca e Bestiário. |
| Etapa 05/15 · Mundo aberto | Vale e Floresta ampliados. Reino das Montanhas, Pântano Ancestral e Desfiladeiro dos Gigantes completam o circuito jogável de encostas e várzea. |
| Etapa 06/15 · Civilizações | Bairro do Canal e doze destinos cívicos, com interiores, navegação, serviços e atividades persistentes. |
| Etapa 07/15 · NPCs vivos | 51 moradores com rotinas, diálogo, cadernos, reputação e replicação. |
| Etapa 08/15 · Academia do Conhecimento | Pavilhões e 19 disciplinas, aplicação, transferência, revisão, caderno pessoal e ponte cooperativa. |
| Etapa 09/15 · Campanha | Os Registros da Fragmentação, 20 capítulos, 24 missões opcionais, três epílogos e cooperação por personagem. |
| Etapa 10/15 · Criaturas e expedições | 112 criaturas, encontros no mundo aberto, duas masmorras instanciadas e raid para 2–4 aventureiros. |
| Prompt 23 · Movimento, combate e supremas | Dez classes jogáveis, três variantes lendárias, movimento em desníveis, janelas de combate autoritativas e formas supremas temporárias. [Verificação](PROMPT_23_MOVIMENTO_COMBATE.md) |
| Prompt 23 · Moradores, fauna e chefes | Conversas animadas, fauna ambiente em seis regiões, capítulo replicado de encontro e avisos alinhados ao acerto. [Verificação](PROMPT_23_NPCS_FAUNA_CHEFES.md) |
| Prompt 23 · Apresentação | Acabamento em cidades, galerias, 19 estações, câmera e laboratório. Integração parcial da água 08.1. [Verificação](PROMPT_23_APRESENTACAO.md) |
| Prompt 23 · Continuação de apresentação | Passarelas, carroças em rota, insumos, aperfeiçoamento e revisão de finais. [Ensaios](PROMPT_23_FECHAMENTO.md) |
| Demais etapas · Conteúdo e operação | Testar classes e atividades com jogadores, validar GPU física, medir capacidade e projetar implantação conforme os resultados. |

Os testes atuais cobrem um mundo por processo e até 12 clientes. O próximo marco de capacidade exige métricas de latência, rede e custo de simulação sob carga sustentada. Veja o estado por sistema e os resultados de verificação. [Estado atual](PROJECT_STATUS.md)

O mapa atualiza as ligações jogáveis e organiza as quinze regiões restantes nas ondas seguintes. [Entrega da Etapa 01](ETAPA_01.md) · [Mapa do continente](WORLD_MAP.md)

## Prompt Super Mestre 23

A rodada de testes priorizou os perfis gráficos, o som no mixer, a rede com atraso e perda e o roteiro de avaliação humana. As sessões em GPU física, redes independentes e com participantes continuam abertas. [Ensaios](PROMPT_23_PRIORIDADES.md)

A demonstração e o laboratório estão disponíveis. Os 20 comparativos estão disponíveis. As pendências incluem validação em GPU física e rede externa e revisão de acabamento por variante e episódio. As pendências por seção e as dependências conhecidas seguem na matriz de cobertura. [Prompt 23](PROMPT_23.md)

## Repertórios ampliados

As sete classes adicionais, armas, Casa dos Ofícios, fauna e planos cinematográficos estão jogáveis. As oficinas regionais, as simulações da Academia e os enquadramentos das missões estão integrados. O acabamento inclui variantes de malhas, autoria por cena e medição em GPU física. [Implementação](REPERTORIES.md)
