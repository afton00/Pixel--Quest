# Nexoria Online

**O Universo do Conhecimento** é um RPG de ação educacional 3D em desenvolvimento. Crie um explorador, escolha seu equipamento e conheça Iara Vidal no Vale do Despertar. A missão **Água para o Arquivo** ensina como distribuir a mesma vazão por canteiro em hortas de tamanhos diferentes.

[Menu](docs/capturas/fase-2/menu.png) · [Vale e HUD](docs/capturas/pixel-3d/vale.png) · [Cisterna](docs/capturas/pixel-3d/cisterna.png) · [Auditoria Pixel Art 3D](docs/ART_AUDIT_PIXEL_STYLE.md)

## Destaque · demonstração de animações

Abra `project.godot` com Godot 4.7.2 e pressione **F5** para abrir o menu. Entre em **Animações** para abrir a demonstração jogável ou o **Animation and VFX Laboratory**. Use **F8** na demonstração para escolher classe e encontro.

[Controles e uso](docs/ANIMATION_LABORATORY.md) · [Classes, armas e ofícios](docs/REPERTORIES.md) · [Relatório do Prompt 23](docs/PROMPT_23.md)

## Jogar no Godot

1. No Godot 4.7.2, importe `project.godot` e pressione **F5**.
2. Crie um personagem com um apelido de fantasia e escolha um kit inicial, que também define a classe inicial. Selecione um personagem salvo e clique em **Explorar o Vale**.
3. Procure **Iara Vidal** junto à banca do pátio e pressione **E**. Aceite a missão e consulte o diário para encontrar a próxima ação.

| Controle | Ação |
| --- | --- |
| WASD ou setas | Mover no plano da câmera |
| Shift | Correr |
| Clique esquerdo ou J | Atacar na direção do último movimento |
| Clique direito ou K | Segurar a defesa |
| Espaço | Esquivar com gasto de energia |
| F | Conjurar um selo em área com gasto de mana |
| E | Falar com Iara ou operar a comporta |
| L · B · I · T · C | Diário · bolsa · equipamento · talentos · mensagens rápidas |
| V | Perfil gráfico e dithering |
| Roda do mouse, + ou − | Zoom |
| Esc | Fechar a janela aberta |

O menu salva os personagens nesta instalação. Missões, calibração e histórico da irrigação, XP, talento, bolsa e equipamento ativo reaparecem quando você volta com o mesmo personagem ao mesmo modo ou servidor. Os registros solo e do servidor são separados. Reutilize o mesmo endereço e porta para recuperar a gravação da sessão privada.

Na sessão com dois jogadores, restaurem a irrigação para liberar **A Vigília dos Dois Sinos**. Cada explorador fica em uma placa junto à trilha do Arquivo. Quando os dois mantêm as placas por três segundos, ambos ganham 40 XP pela primeira conclusão.

## Registros da Fragmentação

Depois de registrar o reparo da irrigação com Iara, examine a **Mesa de Iara** no Pátio da Vigília com **E**. O diário (**L**) acompanha os vinte capítulos, as ações nos postos e os caminhos entre as regiões. Escolha **Biblioteca** no diário para consultar as evidências da campanha. As missões opcionais **Sinais sobre a pedra** e **O ensaio das duas margens** usam dois clientes na mesma sessão.

[Campanha](docs/CAMPAIGN_DESIGN.md) · [Catálogo de missões](docs/QUEST_CATALOG.md)

## Criaturas, masmorras e raid

No portão leste do Vale, use **E** no **Campo de Observação** para escolher uma criatura. Para enfrentar o Arconte, vá pela Estação Cívica à **Galeria Cristalina** e procure o marcador **Galerias de Ressonância** na rua leste. O **Concerto do Abismo** usa a mesma entrada em sessões de 2–4 pessoas. O **Arquivo Profundo** abre junto ao tesouro da Cisterna após derrotar o Guardião das Marés. [Entradas e regras de jogo](docs/DUNGEON_SYSTEM.md) · [Bestiário e habitats](docs/CREATURE_CATALOG.md)

## Classes e treino de combate

Pressione **P** perto do alvo de treino para escolher Guardião, Explorador ou Arcanista. Confirme a classe para o personagem e use **1–6** para as habilidades. Pressione e solte **G** para carregar o ataque, use **H** para aparar e **K** para manter a guarda. No mesmo livro, abra a aba Treino. **X** dispara o projétil usado no exercício de física. [Classes](docs/CLASS_DESIGN.md) · [Habilidades](docs/ABILITY_CATALOG.md)

## Caminho dos Marcos e Floresta Primordial

Siga a estrada para o sul do Vale. Visite os dois marcos e pressione **E** para sintonizá-los e liberar a viagem rápida. Use **E** também nas descobertas do córrego, da clareira e da crista. Passe pela Estação dos Rastros para obter a sela do Cedrilho e use **M** para montar nos trechos externos. [Mapa e coordenadas](docs/WORLD_MAP.md)

## Aparência dos personagens

Abra **Aparência** com **U** ou pelo painel de Equipamento. O retrato 3D gira com o botão **Girar vista**. Pressione **Y** para um gesto social. Na Banca de Pigmentos do Vale, **E** prepara Tinta de Bruma quando há uma Folha de Bruma na bolsa. [Arte e animações](docs/ART_DIRECTION.md)

## A Cisterna das Marés

Além de restaurar a irrigação, faça o percurso de cartografia com Miro. A carta libera a entrada da Cisterna junto ao Arquivo. Lá, os guardiões protegem duas válvulas. Em dupla, cada jogador abre uma e permanece perto dela até a outra ativar. Em solo, acione uma de cada vez. O chefe avisa os ataques no chão. Ao vencer, abra o tesouro, pressione **B** e equipe o amuleto.

## Cópia e recuperação do personagem

Selecione um personagem e clique em **Salvar cópia do personagem**. Guarde o arquivo e o código separadamente. Para restaurar, use **Recuperar personagem** no menu. A cópia carrega a identidade e o progresso solo. O progresso multiplayer é carregado no mesmo endereço do servidor que o gravou.

## Jogar com dois clientes na mesma máquina

Importe os recursos e inicie o servidor na raiz do projeto.

```sh
godot --headless --path . --editor --import --quit
godot --headless --path . -- --server
```

Abra duas instâncias gráficas com `godot --path .`. Em cada uma, escolha um personagem e clique em **Entrar no servidor local**. Use nomes diferentes para distinguir os exploradores.

O servidor usa UDP em `127.0.0.1:7450`. Para usar outra porta, acrescente `--port=7451` depois de `--` ao servidor e inicie os clientes com `godot --path . -- --port=7451`. O argumento `--join` continua disponível para entrar direto pelo terminal com um explorador padrão.

## Sessão privada com TLS

Para aceitar clientes em uma rede privada, execute o servidor em um endereço alcançável e use certificado apropriado para o domínio da sessão. Deixe a chave privada no servidor.

```sh
godot --headless --path . -- --server --port=7450 --bind=192.168.1.20 --tls-cert=/caminho/cadeia.pem --tls-key=/caminho/chave.pem
godot --path . -- --remote=wss://nexoria.exemplo:7450
```

Substitua o endereço de exemplo pelo endereço do servidor e o domínio pelo nome no certificado. A porta da sessão WSS usa TCP. Se a rede usa autoridade certificadora privada, acrescente `--tls-ca=/caminho/ca.pem` ao cliente. No menu, selecione seu personagem, clique em **Conectar por endereço** e digite a URL. Se abriu o cliente com `--remote`, também pode usar **Entrar na sessão privada**. O ensaio usou o adaptador privado da máquina. Para conectar de outra rede, o host precisa estar acessível por TCP, com o domínio do certificado resolvendo para ele. Mantenha `--save-dir=/caminho/do/progresso` em armazenamento persistente se o servidor rodar num ambiente temporário.

## VS Code

Abra a pasta `NEXORIA-ONLINE` com `godot` no PATH. No menu **Terminal → Executar tarefa**, use **Nexoria: jogar no Godot** ou **Nexoria: iniciar servidor local**, seguido duas vezes por **Nexoria: abrir menu do cliente local**.

## Testes

Rode primeiro o comando de importação acima. O teste de rede usa Bash, ripgrep e UDP loopback.

```sh
godot --headless --path . --script tests/gameplay.gd
godot --headless --path . --script tests/phase_two.gd
godot --headless --path . --script tests/phase_three.gd
godot --headless --path . --script tests/phase_four.gd
godot --headless --path . --script tests/pixel_art.gd
godot --headless --path . --script tests/phase_five.gd
godot --headless --path . --script tests/step_one.gd
godot --headless --path . --script tests/class_catalog_02.gd
godot --headless --path . --script tests/combat_runtime_02.gd
godot --headless --path . --script tests/combat_training_02.gd
godot --headless --path . --script tests/stage_two.gd
godot --headless --path . --script tests/hero_assets_03.gd
godot --headless --path . --script tests/hero_animation_03.gd
godot --headless --path . --script tests/attack_cues_03.gd
godot --headless --path . --script tests/appearance_panel_03.gd
godot --headless --path . --script tests/hero_customization_03.gd
bash tests/run_hero_03.sh
NEXORIA_TRANSPORT=wss bash tests/run_hero_03.sh
godot --headless --path . --script tests/world_exploration_05.gd
godot --headless --path . --script tests/regional_weather_05.gd
godot --headless --path . --fixed-fps 120 --script tests/forest_geometry_05.gd
bash tests/run_world_05.sh
NEXORIA_TRANSPORT=wss bash tests/run_world_05.sh
bash tests/run_stage_two.sh
bash tests/run_network.sh
NEXORIA_TRANSPORT=wss bash tests/run_network.sh
bash tests/run_load.sh
bash tests/run_cistern.sh
```

Os testes WSS usam OpenSSL para gerar certificados temporários. Para verificar interoperabilidade, importe os recursos de cada checkout e use `NEXORIA_TEST_SERVER_PROJECT` ou `NEXORIA_TEST_CLIENT_PROJECT` com o caminho absoluto da outra versão em `tests/run_network.sh`. O teste da Cisterna aceita `NEXORIA_TEST_HOST` para trocar o loopback por um endereço da máquina. Para medir fluidez em uma máquina com GPU física, rode o benchmark em uma janela.

Para reproduzir as imagens da expansão, abra o jogo com o script de captura e indique um diretório de saída.

```sh
godot --path . --resolution 1280x800 --script tools/capture_world_05.gd -- --output=/tmp/nexoria-capturas
godot --path . --resolution 1280x800 --script tools/capture_heroes_03.gd -- --output=/tmp/nexoria-personagens
```

```sh
godot --path . --resolution 1280x800 --script tools/benchmark.gd -- --cistern --profile=1 --require-hardware
```

[Etapa 01/14](docs/ETAPA_01.md) · [Fase 05](docs/FASE_5.md) · [Persistência](docs/PERSISTENCE.md) · [Fase 4](docs/FASE_4.md) · [Fase 3](docs/FASE_3.md) · [Estado de implementação](docs/PROJECT_STATUS.md) · [Arquitetura](docs/ARCHITECTURE.md) · [Roadmap](docs/ROADMAP.md)
