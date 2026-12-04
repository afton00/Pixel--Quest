# Movimento, combate e supremas do Prompt 23

A revisão cobre os itens solicitados nas seções 3, 5–18 e 34. Os controles existentes continuam disponíveis. Durante a guarda, os controles de movimento permitem recuar e andar de lado enquanto o personagem conserva a frente. As sondas dos pés ajustam o apoio e o contrapeso em pisos desnivelados. As dez classes têm repousos e cadências diferentes, com gestos alternativos distribuídos no tempo. Os sete novos trajes montam tronco, ombros, antebraços, coxas, joelhos e botas no esqueleto existente. A personalização dos rostos, cabelos e outras peças permanece disponível.

## Como experimentar

1. No Vale, segure **K** e ande na direção oposta à frente do personagem. Em um trecho inclinado, observe a altura dos apoios e o movimento do tronco. Use **J** durante uma queda para usar o golpe aéreo com uma arma de contato. Vale a gravidade e o desnível já suportados pelo jogo.
2. Na **Oficina**, fabrique e equipe o Espadão do Sol de Calcita, a Lança das Duas Marés ou o Arco dos Sete Astros. Cada variante tem receita, silhueta, acabamento e parâmetros de combate próprios. Emende três ataques básicos para ver a finalização das armas de contato ou as três cadências de disparo. A esquiva pode interromper a parte final da recuperação. A interrupção por dano pesado conserva os custos e a recarga.
3. No **Caderno de combate**, use os gestos da classe e a habilidade do sexto slot. As dez supremas têm preparação, soltura e recuperação, forma visual temporária e acentos de luz, ondas e partículas no cenário. As zonas de dano continuam regidas pela habilidade original. No menu **Animações → Laboratório**, as opções **recuo**, **desequilíbrio**, **golpe_aereo**, **finalizacao**, **suprema** e as escolas permitem rever cada fase.

## Autoridade e apresentação

O ataque básico com arma equipada passa por preparação, contato e recuperação. A tabela da arma controla o atraso, a recuperação mínima e o cone e a quantidade de alvos no contato. O servidor retém a direção aceita e valida se a arma continua equipada. A fila considera a recarga e o fim da recuperação antes de aceitar o comando. Ataques pesados que interrompem a ação, morte e mudança de cena descartam a preparação. A defesa distingue o lado do impacto e ajusta a recuperação conforme o equipamento. Os comandos de reação imediata e os ataques iniciais sem arma equipada mantêm suas regras anteriores.

As técnicas das classes usam 14 assinaturas de gesto. O atlas original de 16 símbolos e a geometria de partículas complementam os efeitos de fogo, gelo, eletricidade, água, terra, vento, arcano, astral, tempo, vida, natureza, proteção, invocação e controle de área. A dissolução reaproveita o canal de impacto. Criaturas instanciadas replicam as durações de congelamento, queimadura e lentidão, inclusive quando os três efeitos coexistem. Oponentes legados recebem os efeitos persistentes nos eventos de estado existentes. [Licenças e origem do atlas](ASSET_LICENSES.md)

## Verificação e limites

Use `godot --headless --path . --script tests/prompt23_motion_combat.gd` para reproduzir os testes de piso inclinado, recuo, queda, janelas de combate, combos, escolas, supremas e condições. Para conferir os perfis no Vale e na Cisterna, execute `godot --path . --script tests/dungeon_view_10.gd`. Os roteiros `tests/run_repertoires_network.sh` e `tests/run_stage_two.sh` verificam o jogo com processos separados. `NEXORIA_TRANSPORT=wss` aciona o transporte TLS no primeiro roteiro.

| Ensaio | Resultado |
| --- | --- |
| Movimento, armas, conjurações e condições | 118/118 |
| Mesmo ensaio com renderização e três capturas de supremas | 121/121 |
| Perfis gráficos no Vale, na Cisterna e na Galeria | 12/12 |
| Combate, treino e sinais de animação | 82/82, 19/19 e 35/35 |
| Repertórios, receitas e restauração | 492/492 |
| Repertórios e janelas entre dois clientes | 24/24 por transporte, em ENet e WSS |
| Integração de combate e retorno após reinício | 21/21 em ENet |

A prova de movimentação usa colisões do Godot em rampa e borda. A galeria gráfica usa renderização por software. Os ensaios multiplayer desta revisão usam loopback. O apoio de pés foi verificado nos desníveis do ensaio, e a inspeção artística de cada passagem do mapa continua aberta. As pendências anteriores de GPU física, áudio em dispositivo, redes independentes e avaliação com jogadores e turma continuam no relatório integral. [Matriz de cobertura](PROMPT_23.md) · [Ensaios anteriores](PROMPT_23_PRIORIDADES.md)
