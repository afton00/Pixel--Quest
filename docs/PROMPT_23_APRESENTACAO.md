# Acabamento de apresentação do Prompt 23

A revisão usa o PDF do Prompt Super Mestre 23 e a branch `nexoria-prompt-23` no commit inicial `9089cad`. A implementação cobre trechos das seções 1–4, 35–50, 54 e 58–60. O catálogo de combate, os rigs e o sistema de residências existentes continuam como pontos de integração. [Matriz completa](PROMPT_23.md)

| Área | Alteração no jogo |
| --- | --- |
| Mundo | A água da Etapa 08.1 acrescenta espuma de margem, sedimento, reflexos estilizados e variação de profundidade. Canais da Academia e das cidades passam o eixo transversal ao material. A água da Floresta incorpora a revisão de cristas e profundidade. As copas usam a textura e a variação 08.1 com as bases ancoradas. |
| Cidades e galerias | Fachadas têm placas articuladas, oficinas e ferrarias emitem fumaça e estábulos e mercados usam carroças estacionadas. As praças cívicas ganham tochas ao anoitecer. As três alas das galerias instanciadas têm tochas, estátuas e pedestais decorativos. Portão, cabeça da estátua e altura do pedestal reagem à etapa publicada pela instância. |
| Academia | As 19 bancadas têm instrumentos conforme a disciplina e um segundo morador que alterna estudo e conversa. Os modelos são montados ao aproximar e as demonstrações de avaliação continuam derivadas das variáveis submetidas. |
| Ofícios | Seis regiões usam materiais e abraçadeiras nas ferramentas existentes. A primeira forja válida de cada família registra a receita no progresso, atualiza a ficha da oficina e toca um efeito para o dono. A Couraça de Calcita recebe um acento próprio ao equipar. |
| Câmera e UI | Movimento reduzido evita tremor, antecipação, zoom automático e cortes de câmera. A região continua selecionando a altura e o jogador controla o zoom. Painéis cancelam o fade anterior ao fechar ou mudar as preferências. |
| Campanha | Os 24 episódios opcionais recebem motivos, paletas e orientação de câmera. Os três epílogos e o capítulo 20 recebem tempo adicional no plano final. |
| Arte e laboratório | O storyboard tem seis quadros. As oito células do atlas usam o Godot para animar escala, subida e dissolução. O laboratório oferece três larguras sobre o rig existente, quatro estados expressivos de moradores e visualização da forma inicial das habilidades de classe. |

## Revisão gráfica 08.1

A linha `5a258c3` diverge da versão que contém a campanha e as masmorras. A adoção foi seletiva. Os shaders de rio, água da Floresta e copa vieram dessa revisão. A função de materiais foi adaptada para receber o eixo do canal, mantendo as chamadas que usam o eixo original por padrão. Nos dois quadros abaixo, a posição, câmera, perfil e hora foram fixados e apenas o material do rio foi trocado. O relógio interno do shader avançou entre os quadros. A margem aparece mais clara e o centro conserva uma faixa de água mais escura na revisão adotada. [Antes](capturas/prompt-23-apresentacao/agua-antes.png) · [08.1](capturas/prompt-23-apresentacao/agua-08.1.png)

## Verificação

Execução com Godot 4.7.2, Linux, OpenGL Compatibility, Mesa llvmpipe, 1280 × 720. Os três perfis foram capturados no Vale. A Cisterna, a Balança do Pátio e os 11 painéis da Bancada de Fenômenos foram abertos em execução gráfica. A comparação visual é qualitativa. O script auxiliar de captura reportou sete objetos ainda vivos ao sair, depois de salvar os quatro quadros. [Balança](capturas/prompt-23-apresentacao/estacao-balanca.png) · [Laboratório](capturas/prompt-23-apresentacao/laboratorio-atlas.png) · [Cachoeira da Floresta](capturas/prompt-23-apresentacao/floresta-cachoeira.png)

- Laboratório e câmera com movimento reduzido em passagem simulada com companheiro, 43/43. `tests/animation_23.gd`
- Campanha, Academia e apresentação, 253/253 em modo headless e 265/265 com capturas. `tests/prompt23_final.gd` e `-- --capturas=/diretorio` em execução gráfica.
- Cidades, 1.138/1.138 verificações em 188 lotes. `tests/cities_06.gd`
- Interface, fundação e trilha jogável, 32/32, 44/44 e 25/25. `tests/ui_04.gd`, `tests/step_one.gd` e `tests/gameplay.gd`.
- Forja, receitas e persistência, 514/514 em solo, 11/11 por cliente e 2/2 por cliente após reiniciar em loopback. `tests/expanded_repertoires.gd`, `tests/run_repertoires_network.sh` e `tests/run_network.sh`.

## Pendências registradas nesta rodada

A rodada seguinte incorporou plataformas, carroças, insumos, aperfeiçoamento e parte dos ensaios artísticos. [Estado atual](PROMPT_23_FECHAMENTO.md)

- Obter o PDF do Prompt 22. A integração 08.1 desta revisão cobre água e copas da Floresta Primordial. Paleta, flora dos outros biomas, materiais e sinalização ainda precisam de avaliação e integração seletiva.
- Revisar todos os biomas ao anoitecer, tempestades e reflexos. Concluir carroças em rota, tochas fora das praças e plataformas navegáveis, além de revisões por tema das galerias.
- Produzir insumos exclusivos por bioma e completar o fluxo de aperfeiçoamento de equipamento. O registro atual corresponde à primeira fabricação concluída de uma receita disponível.
- Revisar os episódios quadro a quadro, as variações de instrumento e de movimento da Academia e o enquadramento em todos os portais com grupo real. Produzir as demais pranchas por família e as prévias de contato que dependem de alvos sucessivos.
- Novos esqueletos e mistura de animações por camada aguardam as próximas famílias. GPU física e sessões em redes independentes continuam fora dos ensaios desta revisão.
