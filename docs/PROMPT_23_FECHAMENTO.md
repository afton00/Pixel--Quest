# Continuação do Prompt 23

A revisão parte da linha `nexoria-prompt-23` no commit `9089cad` e das alterações locais de apresentação. Os capítulos, os identificadores existentes de itens e a estrutura de salvamento foram preservados. [Matriz das 60 seções](PROMPT_23.md)

## Mundo e progressão

Uma carroça de entrega circula pela rua lateral de cada cidade com base no relógio compartilhado. As rodas giram pela distância percorrida, e a carga acompanha o movimento. A carroça é um elemento de ambientação, com posição de repouso quando o movimento de interface está desativado. As galerias principais têm três passarelas com rampas e colisão. Cada passarela desce quando a ala é liberada. A última foi afastada dos isoladores do Arconte depois de um ensaio cooperativo. [Carroça](capturas/prompt-23-fechamento/carroca-rota.png) · [Passarela](capturas/prompt-23-fechamento/passarela-alinhada.png)

A Etapa 08.1 fornece 14 texturas ambientais, o shader de solo, densidades por material, detalhes chanfrados de fachada, copas urbanas e referências de iluminação. A integração de `5a258c3` foi seletiva para conservar a estrutura das cidades, as portas animadas, as placas suspensas e o foco da câmera. O material de água da rodada anterior continua ativo. As fronteiras agora interpolam chuva, vento, névoa e abrigo na troca de condições meteorológicas. A orientação do sol percorre a meia-noite continuamente.

As seis especialidades da Floresta Primordial, Várzea, Bosque das Nascentes, Reino das Montanhas, Pântano e Desfiladeiro entregam insumos próprios e usam detalhes específicos na ferramenta. A Casa dos Ofícios permite aperfeiçoar uma vez cada arma da oficina e a Couraça de Calcita. O consumo de dois lingotes e um insumo regional ocorre na conclusão validada pelo servidor. O bônus é de dois pontos no ataque básico da arma equipada ou dois pontos adicionais de proteção da couraça nas expedições. O registro usa as marcas de exploração do personagem e acompanha os salvamentos. Registro de receita, aperfeiçoamento e equipar a couraça têm sons procedurais distintos. [Prancha conceitual](referencias/prancha-mecanismos-insumos.png)

## Academia, campanha e laboratório

Ao receber um resultado válido da própria bancada, o mentor demonstra e o estudante reage ao valor obtido. A reação segue a maquete do experimento e volta ao ciclo habitual após o gesto. O currículo tem 19 estações com os instrumentos introduzidos na revisão anterior.

O capítulo 20 e os três epílogos receberam planos finais diferentes depois da aproximação do objeto de cena. O ensaio gráfico capturou a aproximação e o plano final nos quatro casos. O laboratório agora permite mover um alvo de teste numa faixa que cruza o limite de alcance e inspecionar as áreas de salto das correntes e de impacto das habilidades direcionadas. A prévia usa os raios da habilidade em terreno livre. [Capítulo 20](capturas/prompt-23-fechamento/field_20-plano-final.png) · [Custódia](capturas/prompt-23-fechamento/field_epilogo_custodia-plano-final.png) · [Rede](capturas/prompt-23-fechamento/field_epilogo_rede-plano-final.png) · [Reparação](capturas/prompt-23-fechamento/field_epilogo_reparacao-plano-final.png)

## Verificação

Godot 4.7.2 em Linux. As capturas foram produzidas em OpenGL Compatibility a 1280 × 720 com Mesa llvmpipe. Vale e Cisterna foram abertos nos ensaios dos perfis gráficos. As sessões de rede usaram ENet e WSS em loopback. O ensaio gráfico da interface passou pelas seis resoluções do roteiro e reportou 25 objetos ainda vivos ao encerrar.

| Ensaio | Resultado |
| --- | --- |
| Fechamento do Prompt 23 em solo | 279/279 |
| Fechamento com capturas | 305/305 |
| Animações, laboratório e enquadramento nos 15 destinos da demo | 63/63 |
| Clima regional | 28/28 |
| Cidades, incluindo navegação em 188 lotes | 1.138/1.138 |
| Sinal digital no mixer Dummy | 22/22 |
| Repertórios ampliados | 514/514 |
| Trilha jogável, UI e fundação | 25/25, 32/32 e 44/44 |
| UI gráfica, incluindo seis resoluções | 63/63 |
| Campanha e expedições em solo | 769/769 e 91/91 |
| Aperfeiçoamento em dois clientes por ENet e WSS | 12/12 por cliente e 3/3 por cliente após reinício em cada transporte |
| Expedições em dois clientes após reposicionar a passarela | 32/32 e 29/29, mais 3/3 por cliente após reinício |

A opção `-- --capturas=/diretorio` no ensaio `tests/prompt23_final.gd` reproduz as imagens das plataformas, da carroça, da Academia e dos quatro encerramentos. Os demais ensaios usam os scripts em `tests/`.

## Condições para o fechamento integral

O PDF do Prompt 22 segue ausente dos anexos e das árvores revisadas do repositório. As próximas famílias de esqueletos são pré-requisito para ampliar a adaptação de rigs e a mistura de animações por camada. Continuam abertos os ensaios com GPU física, áudio em dispositivo, redes externas independentes e participantes. A matriz também registra a revisão artística exaustiva de todos os biomas, criaturas, combinações de equipamento e cenas, além dos componentes da 08.1 que ficaram fora da integração seletiva.
