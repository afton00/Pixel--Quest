# Catálogo de habilidades da Etapa 02

A posição corresponde às teclas 1 a 6. Custo e recarga são valores base. Talentos podem alterar os parâmetros durante a execução. As distâncias usam metros e os tempos usam segundos. Vida e dano são valores absolutos antes de crítico e mitigação.

## Guardião · energia

| Tecla | Habilidade e ID | Custo | Recarga | Dano | Efeito base |
| ---: | --- | ---: | ---: | ---: | --- |
| 1 | Corte Ascendente (`guardian_corte`) | 9 | 1,2 | 28 | Golpe frontal a 2,5 m. |
| 2 | Impacto de Escudo (`guardian_impacto`) | 15 | 4,2 | 16 | Golpe a 2,2 m com atordoamento e proteção breve. |
| 3 | Investida (`guardian_investida`) | 17 | 5 | 26 | Avanço de até 5 m que atinge no percurso. |
| 4 | Contra-Ataque (`guardian_contra_ataque`) | 13 | 5,8 | 34 | Janela reativa de 1,3 s para responder a um golpe inimigo. |
| 5 | Golpe Sísmico (`guardian_sismico`) | 23 | 7 | 33 | Dano em raio de 3,8 m e lentidão por 1,8 s. |
| 6 | Fortaleza Ancestral (`guardian_fortaleza`) | 28 | 15 | 0 | Selo invocado por 4 s. Cura 7 PV ao conjurar e por pulso, a até 4,5 m. Cada pulso renova brevemente a proteção de 60%. |

## Explorador · energia

| Tecla | Habilidade e ID | Custo | Recarga | Dano | Efeito base |
| ---: | --- | ---: | ---: | ---: | --- |
| 1 | Disparo Preciso (`explorer_disparo`) | 8 | 1,1 | 22 | Flecha com alcance de 13 m. |
| 2 | Flecha Perfurante (`explorer_perfurante`) | 15 | 3,8 | 25 | Atravessa até três alvos em até 15 m. |
| 3 | Chuva de Flechas (`explorer_chuva`) | 25 | 7 | 14 | Três salvas em raio de 3,2 m, com mira a até 12 m. O dano é por salva. |
| 4 | Armadilha Espinhosa (`explorer_armadilha`) | 17 | 6 | 22 | Armadilha de até 8 s, colocada a até 5 m. Causa lentidão em raio de 2,2 m. |
| 5 | Salto Evasivo (`explorer_salto`) | 14 | 4 | 0 | Deslocamento rápido de até 3,8 m. |
| 6 | Disparo Elemental (`explorer_elemental`) | 19 | 5,5 | 28 | Flecha de até 14 m. Alterna fogo com queimadura, gelo com congelamento e eletricidade com atordoamento. |

## Arcanista · mana

| Tecla | Habilidade e ID | Custo | Recarga | Dano | Efeito base |
| ---: | --- | ---: | ---: | ---: | --- |
| 1 | Projétil Arcano (`arcanist_projetil`) | 8 | 1,15 | 23 | Projétil arcano de até 13,5 m. |
| 2 | Explosão Flamejante (`arcanist_explosao`) | 20 | 4,5 | 31 | Explosão de raio de 3,3 m, mirável a 10 m, com queimadura por 2,8 s. |
| 3 | Muralha de Gelo (`arcanist_muralha`) | 21 | 7,8 | 12 | Muralha de 4 s com congelamento, mirável a 8 m. |
| 4 | Corrente Elétrica (`arcanist_corrente`) | 21 | 5 | 26 | Atinge o primeiro alvo a até 10,5 m e salta entre até três alvos no total. |
| 5 | Barreira Arcana (`arcanist_barreira`) | 22 | 9 | 0 | Redução de dano de 50% por 3 s para aliados em até 5 m. |
| 6 | Tempestade Elemental (`arcanist_tempestade`) | 34 | 14 | 14 | Quatro pulsos elétricos em raio de 4,5 m, com mira a até 11 m. O dano é por pulso. |

## Dados dos recursos

`Ability` registra a mecânica de execução (`mechanic`), o elemento (`element`), o recurso consumido (`resource`) e os parâmetros numéricos de cada ação. O campo `healing` determina a cura por pulso no selo ancestral. `duration`, `radius`, `speed`, `status`, `strength` e `count` descrevem o efeito usado pela mecânica. Por exemplo, `strength` representa a fração de dano mitigada nas proteções e `count` representa o número de pulsos em Tempestade Elemental. Os efeitos de estado são queimadura (`burn`), congelamento (`freeze`), atordoamento (`stun`) e lentidão (`slow`).

Talentos declaram modificadores numéricos com chaves `id_da_habilidade_propriedade`, como `guardian_corte_damage`. `CharacterBuild.ability_value()` soma os modificadores aprendidos ao valor base, preservando o recurso compartilhado no catálogo. O ataque básico, a esquiva e o selo ficam fora da barra numerada. Explorador e Arcanista têm Resources específicos para o ataque básico e usam projéteis. O Guardião mantém ataque corpo a corpo.
