# Diálogos, investigações e vínculos · Etapa 07/15

Use **R** junto a um morador. Se houver mais de um ao alcance, escolha a pessoa no painel. Em um ponto sem moradores próximos, **R** abre a lista local e permite marcar o destino no minimapa. **E** mantém a interação com portas, bancadas e personagens da campanha. Uma investigação em curso aparece no Diário e pode ser acompanhada pela HUD.

O painel mostra retrato de 184 px, nome, idade, profissão, relação, confiança e reputação. O texto é revelado gradualmente conforme a preferência de movimento da interface. O histórico mantém até 14 turnos da conversa corrente. **Esc** fecha a janela. As falas partem do Resource de cada pessoa e variam entre dia, noite, chuva, confiança e rivalidade.

## Um caderno em jogo

1. Encontre a pessoa e ouça a proposta. Aceite a investigação para abrir o caderno no Diário.
2. Visite a estação indicada. Use **E** para registrar o material. Quando há dois cadernos na mesma bancada, selecione uma ficha.
3. Em seis cadernos, opere os dois controles da bancada. Os protocolos usam vazão, pêndulo, indicador de pH, laço de programa, sombra e infiltração. Os resultados são simulados localmente com dados e cálculos escritos no projeto.
4. Procure o morador e justifique o resultado pela opção que corresponde aos dados. A Biblioteca registra observação e interpretação. A conclusão entrega um Selo da Comunidade e atualiza a relação.

A coleção inclui matemática, física, química, biologia, história, geografia, literatura, programação, engenharia, astronomia, agricultura e educação financeira. As missões do catálogo urbano também trabalham outras disciplinas e ofícios. O selo tem ID `community_seal` no inventário. As investigações registram domínio pedagógico independentemente da experiência de combate.

## Ramificação e consequências

`conversation_graph.tres` define as escolhas, condições e efeitos. `residents.tres` contém voz, biografia, tema, horários, alternativas e laços. O painel renderiza somente as escolhas autorizadas pela sessão. Abrir conversa, aceitar investigação, operar bancada e escolher uma resposta são intenções validadas na autoridade. O servidor verifica o diálogo ativo, prazo, distância tridimensional, cidade, estágio e condições antes de atualizar bolsa, diário ou Biblioteca.

A confiança começa em 2 e varia de 0 a 6. Uma escolha social tem efeito uma única vez. A investigação concluída acrescenta confiança e reputação. A amizade abre recados para Celina, Inês, Noemi e Dario. Se o jogador ganha confiança de um rival, o morador pede mais evidência de confiança para abrir seu recado. Cada entrega encerra uma vez e afeta os dois moradores. Os relacionamentos aparecem na biografia e influenciam os locais de encontro.

Os registros duráveis usam o Diário, a Biblioteca e as marcas de exploração do arquivo existente. O histórico da janela e a sessão de fala se encerram ao mudar de sala, sair do alcance ou atingir o prazo de 75 segundos. A idade fictícia e o estado de rotina pertencem ao mundo compartilhado. Progresso, escolhas e recompensas pertencem ao personagem.

[Catálogo de personagens](NPC_CATALOG.md) · [Histórico em execução](capturas/etapa-07/03-dialogo-historico.png) · [Bancada de Lívia](capturas/etapa-07/04-livia-ensaio.png)
