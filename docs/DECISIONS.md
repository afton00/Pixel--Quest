# Decisões iniciais

## Apresentação do primeiro acesso e da exploração

A ilustração ocupa as telas de navegação. A prévia usa o rig em tempo real quando a seleção ou personalização exige retorno visual. O menu de campo agrupa os painéis existentes e compartilha o encaminhamento de comandos da HUD. [Revisão da experiência](REVISAO_EXPERIENCIA.md)

## Malhas e inspeção no Prompt 22

O chanfro usa a geometria unitária compartilhada do construtor existente. As peças continuam presas aos encaixes e pivôs de apresentação para que poses, alcance e gravação conservem seus contratos. O palco de inspeção reutiliza o laboratório e os catálogos normais do jogo. [Integração](PROMPT_22.md)

## Plataformas e aperfeiçoamento no Prompt 23

As passarelas usam o estágio já replicado, rampas estáticas e colisão nativa de corpo animável. O aperfeiçoamento usa a transação da oficina e uma marca por item no progresso do personagem. O material regional vem da especialidade da estação calculada na sessão. [Integração e verificação](PROMPT_23_FECHAMENTO.md)

## Apresentação regional e inspeção no Prompt 23

Placas, fumaça, estátuas e pedestais usam geometria de apresentação. Os pedestais seguem as fases publicadas pelas instâncias. O atlas recebe eventos de apresentação e o registro da receita pertence à conclusão autoritativa da forja. A integração gráfica 08.1 preserva os catálogos e adota os shaders de água. [Acabamento](PROMPT_23_APRESENTACAO.md)

## Conversas e encontros no Prompt 23

O servidor registra o gesto junto da fala aceita, preservando o estado de diálogo privado de cada jogador. Um quadro opcional replica apenas o gesto do morador e o transporte de objetos visível aos demais. O retrato usa uma vista do mesmo rig. Para encontros, o servidor publica capítulo e posição do aviso no quadro da criatura. O centro final calculado para o aviso é o que resolve o acerto. Patas, cascos, transformações e câmera pertencem à apresentação. [Moradores, fauna e chefes](PROMPT_23_NPCS_FAUNA_CHEFES.md)

## Movimento e contato no Prompt 23

O personagem pode recuar ou andar de lado durante a guarda, e a física de queda abre a janela de golpe aéreo. Os corpos das classes conservam encaixes e o esqueleto compartilhado. Na preparação de um golpe, o servidor registra a direção e o equipamento e resolve o contato com a posição vigente. Enviar o acento de contato e a velocidade de reprodução no evento existente permite que o cliente acompanhe a janela mesmo quando os quadros oscilam. As formas supremas alteram a silhueta e a luz local sem interferir nas colisões. [Movimento e combate](PROMPT_23_MOVIMENTO_COMBATE.md)

- **Godot Compatibility.** Ambiente e protótipo usam o mesmo renderizador. Avaliar exportações quando os templates e plataformas estiverem disponíveis.
- **Geometria original em GDScript.** O cenário e o personagem já sustentam testes jogáveis. Recursos artísticos em GLB podem substituir os elementos visuais sem mudar a simulação.
- **Um ponto de entrada com três modos.** A cena inicia em exploração local. Os argumentos explicitam servidor e cliente. Isso permite validar o jogo e a integração sem dependências externas.
- **Servidor ENet no loopback.** Autoridade de movimento, combate e mundo com dois clientes antes de projetar serviço público. WSS e reconexão foram acrescentados na Fase 3.
- **Irrigação com duas etapas.** Aplicar a proporção em dois orçamentos e tornar a primeira missão repetível após um erro.

## Pátio da Vigília

- **GLB modular com shader Godot.** O Blender gera malhas locais para partes e equipamentos. O importador do projeto liga os recursos a juntas existentes. A ação e os atributos continuam separados da aparência.
- **Arquivo local para seleção.** ConfigFile guarda apelido e kit inicial no dispositivo. O servidor ENet decide quais operações de missão, dano e progresso ocorrem na partida.
- **Mensagens rápidas.** A comunicação do protótipo vem de frases do jogo. O servidor aceita identificadores válidos e limita a frequência.

## A Cisterna das Marés

- **Persistência por personagem e servidor.** O arquivo criptografado permite recuperar o personagem e o progresso solo. O servidor retém seu próprio progresso e reconhece a identidade recuperada.
- **Válvulas cooperativas com modo solo.** No servidor, dois participantes operam pontos distintos e permanência perto das válvulas. A sessão individual aceita a sequência em um personagem.
- **Endereço de sessão privada.** WSS com validação TLS no menu. O ensaio privado mantém o estado autoritativo no servidor e envia informações de ação do jogador conforme o desenho de RPC existente.

## Pixel Art 3D

- **Escala 3D nativa e shader de tela.** Mantém a projeção compartilhada da câmera com os marcadores. Interface após a passagem 3D e preferências por dispositivo.
- **Texturas projetadas por face dominante.** A mesma biblioteca compartilha máscaras originais entre malhas. A projeção está em espaço local nas peças móveis e em espaço de mundo nos cenários combinados.
- **Visibilidade por região.** Vale e Cisterna são separados graficamente. Luz, colisão e estado de encontro ficam acessíveis durante a troca.
- **Golpes e efeitos em camadas separadas.** Área, tempo e dano seguem o servidor. O catálogo de efeitos cria apenas apresentação nos clientes, com limite de instâncias e liberação automática.


## Fase 05

- **Fronteira de RPC estável.** O nó e o formato 0.5.0 preservam a interoperabilidade. Transporte, identidade, jogadores, combate, missões e gravação executam em módulos compostos.
- **Resources para conteúdo.** Identificadores persistentes permitem evoluir o catálogo sem depender do índice de uma lista em disco. Os três índices de itens e os dois de kits ainda fazem parte da interface legada.
- **Evidência pedagógica independente.** A irrigação avalia duas situações. XP narrativo continua associado à conclusão da missão.
- **Persistência atrás de um contrato.** Os arquivos atuais migram ao gravar, com um formato JSON portátil para a implantação futura de um adaptador PostgreSQL.

## Etapa 05/15 · Fronteiras abertas

- O terreno dos recortes novos usa parcelas de 16 m. O servidor e o cliente calculam as alturas e os troncos sólidos com o mesmo Resource. O destino prepara a colisão de chegada antes da troca de posição.
- Os dois recortes ligados por caminhada preservam os IDs do Vale e da Floresta para a campanha original. A sessão negocia as fronteiras pelo canal de ações existente. Clientes legados mantêm a campanha e os portais anteriores.
- Observações de campo duram no diário do personagem. O tesouro só é liberado depois da estação inicial e da medição. O registro pedagógico usa as três evidências do circuito e segue independente do XP.

## Etapa 06/15 · Civilizações

- As cidades são definidas por plantas Resource no catálogo de regiões. Os interiores montam somente na presença de jogadores e retornam à rua pelo lote de origem.
- A estação usa os comandos existentes de interação da sessão. Alcance, sala e capacidade negociada são avaliados antes de alterar posição, bolsa ou aprendizagem.
- Cada malha urbana reúne peças por lote e preserva o acabamento Pixel Art em cor, camada de textura e emissão por vértice.

## Etapa 07/15 · Moradores

- Os moradores com identidade substituem os percursos anônimos das cidades. Cada cidadão reutiliza os lotes e a malha de ruas da Etapa 06. A posição começa na parada do turno corrente quando a cidade é carregada.
- A autoridade decide agenda e percorre ruas. O cliente interpola as réplicas e anima os modelos próximos. Missões, diálogos ativos e confiança são tratados por personagem.
- Os cadernos registram observação e interpretação como evidências distintas. Os seis ensaios interativos calculam ou reproduzem medições configuradas em GDScript.

## Etapa 08/15 · Academia

- A Academia é uma região montada pelo carregador existente. Bancadas da irrigação e da cartografia podem ser visitadas no Vale antes da viagem ao campus.
- Cada habilidade exige três desempenhos observados em situações distintas. O ensaio alternativo usa os mesmos conceitos com outros dados e preserva as evidências.
- O servidor aceita as montagens pelo canal de sessão existente. As contribuições cooperativas têm duração limitada e verificam a presença nos dois apoios. As anotações ficam no dispositivo.


## Etapa 09/15 · Campanha

- Os capítulos são Resources do catálogo de missões. Eles reutilizam diário, XP, inventário e transições persistidas da campanha original. O sistema de aprendizagem da Academia hospeda a evidência de campo e calcula os modelos de vazão, forças, sombra e programação.
- A mesma fronteira de sessão valida as intenções da campanha. A capacidade usa a ação 197, as operações 30 e 31 usam o canal de expedição e as respostas privadas seguem no canal de estado do proprietário. O manifesto de RPC é preservado.
- A decisão final altera a apresentação do Arquivo e abre um dos epílogos por personagem. Cooperação exige um comando de cada participante no posto atribuído. Câmera, efeitos e testemunhas de cena são locais.


## Etapa 10/15 · Criaturas e expedições

- O combate novo expõe alvos à mesma resolução de alcance, direção, colisão, dano elemental e apoio usada pelas classes. Um único parâmetro é usado para o aviso e o contato geométrico.
- O diretor possui a geometria, a população e os mecanismos de cada célula física do grupo. A negociação de capacidade e os comandos de expedição usam os canais de sessão. A camada de progresso guarda as conquistas por personagem.
- A construção dos modelos usa primitivas facetadas, rig nativo e texturas Pixel Art. A aparência combina anatomia, partes e movimentos específicos por silhueta. Primeiro foram testadas a família cristalina e a rota do Arconte. Depois foram integrados os arquétipos adicionais.

## Prompt Super Mestre 23

- A Etapa 10 é a base de conteúdo. A linha gráfica 08.1 diverge após a Academia e foi auditada em separado. O ramo local ficou sem publicação.
- O laboratório instancia os rigs do jogo e a demonstração usa a sessão solo com um repositório em memória. As duas cenas ficam disponíveis pelo menu.
- Adições de rede usam campos opcionais nas mensagens de apresentação já existentes. A trajetória autoritativa e os resultados de combate independem do renderizador.

## Expansão dos repertórios

- O catálogo acrescenta classes e equipamentos sem reordenar os códigos antigos de seleção. As famílias de armas alteram o ataque comum sem mudar a barra de habilidades de classe.
- A Casa dos Ofícios valida posição, recursos e capacidade pela sessão. O trabalho em andamento vive em memória; a bolsa e a maestria persistem após a conclusão.
- A fauna de observação é local à apresentação. A câmera cinematográfica coopera com o controle de movimento e com a preferência de acessibilidade.


## Atmosfera, aprendizagem e cenas por etapa

- A oficina regional resolve o ponto de trabalho e a especialidade pelo catálogo existente, na autoridade. Em uma especialidade há dois produtos por ordem concluída e uma unidade de maestria.
- A Bancada de fenômenos é uma exploração livre e local. As tarefas avaliadas, evidências e persistência permanecem no currículo autoritativo da Academia.
- A câmera, o rastro de arma, a pausa no rig e as reações do cenário usam informações já aceitas pelo jogo. A quebra de guarda usa a tentativa de defesa e a energia verificadas no combate autoritativo.
- A bancada do Vale foi deslocada para a borda sul do pátio depois que a validação encontrou interferência na rota para o Bairro do Canal.


## Armas, anatomias e gravações comparadas

- O ponto móvel de emissão é amostrado após o acento da pose. A simulação mantém o alcance, o dano, a colisão e o encerramento que já resolvia na autoridade.
- O preparo e a liberação à distância acompanham o ataque de dados da criatura. A réplica lê a mesma descrição de ataque que a autoridade.
- A camada cinematográfica usa objetos locais, gestos restauráveis e os pontos da campanha. Registros de progressão e a autoridade da missão continuam na sessão.
- As duas revisões do comparativo rodam o mesmo roteiro. O ensaio multiplayer abre processos distintos de servidor e clientes e preserva os logs de cada um.


## Relógio do mundo em sessões com atraso

O estado confiável de admissão pode chegar atrasado quando há retransmissão. O cliente mede ida e volta e ancora o relógio monotônico no horário da resposta. Amostras com tempo alto em relação à melhor leitura recente são descartadas. A autoridade limita pedidos por jogador. A capacidade é anunciada pelo estado do mundo e as assinaturas RPC permanecem estáveis.
