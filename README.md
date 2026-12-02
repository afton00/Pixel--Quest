# Nexoria Online

**O Universo do Conhecimento** é um RPG de ação educacional 3D em desenvolvimento. Crie um explorador, escolha seu equipamento e conheça Iara Vidal no Vale do Despertar. A missão **Água para o Arquivo** ensina como distribuir a mesma vazão por canteiro em hortas de tamanhos diferentes.

[Menu](docs/capturas/fase-2/menu.png) · [Vale e HUD](docs/capturas/fase-2/vale.png) · [Diálogo com Iara](docs/capturas/fase-2/iara.png) · [Relatório da Fase 2](docs/FASE_2.md)

## Jogar no Godot

1. No Godot 4.7.2, importe `project.godot` e pressione **F5**.
2. Crie um personagem com um apelido de fantasia e escolha um kit. Selecione um personagem salvo e clique em **Explorar o Vale**.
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
| L · I · T · C | Diário · equipamento · talentos · mensagens rápidas |
| Roda do mouse, + ou − | Zoom |
| Esc | Fechar a janela aberta |

O menu salva apelidos e kits iniciais nesta instalação. A missão, a XP e trocas de equipamento feitas durante a partida duram até o fim daquela sessão.

## Jogar com dois clientes na mesma máquina

Importe os recursos e inicie o servidor na raiz do projeto.

```sh
godot --headless --path . --editor --import --quit
godot --headless --path . -- --server
```

Abra duas instâncias gráficas com `godot --path .`. Em cada uma, escolha um personagem e clique em **Entrar no servidor local**. Use nomes diferentes para distinguir os exploradores.

O servidor usa UDP em `127.0.0.1:7450`. Para usar outra porta, acrescente `--port=7451` depois de `--` ao servidor e inicie os clientes com `godot --path . -- --port=7451`. O argumento `--join` continua disponível para entrar direto pelo terminal com um explorador padrão.

## VS Code

Abra a pasta `NEXORIA-ONLINE` com `godot` no PATH. No menu **Terminal → Executar tarefa**, use **Nexoria: jogar no Godot** ou **Nexoria: iniciar servidor local**, seguido duas vezes por **Nexoria: abrir menu do cliente local**.

## Testes

Rode primeiro o comando de importação acima. O teste de rede usa Bash, ripgrep e UDP loopback.

```sh
godot --headless --path . --script tests/gameplay.gd
godot --headless --path . --script tests/phase_two.gd
bash tests/run_network.sh
```

[Estado de implementação](docs/PROJECT_STATUS.md) · [Arquitetura](docs/ARCHITECTURE.md) · [Roadmap](docs/ROADMAP.md)
