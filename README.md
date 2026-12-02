# Nexoria Online

**O Universo do Conhecimento** é um RPG de ação educacional 3D em desenvolvimento. No primeiro protótipo, você explora o Vale do Despertar, treina espada e restaura a irrigação das hortas para liberar a trilha do Arquivo.

[Captura do Vale](docs/capturas/vale-do-despertar.png) · [Captura do regulador](docs/capturas/regulador-de-irrigacao.png)

## Jogar no Godot

1. Abra o Godot 4.7.2, escolha **Importar** e selecione `project.godot`.
2. Abra o projeto e pressione **F6** em `client/main.tscn` ou **F5** de qualquer cena.
3. Siga até o regulador marcado como **COMPORTA**, perto das hortas. Pressione **E** e use os botões +/− para ajustar a vazão.

| Controle | Ação |
| --- | --- |
| WASD ou setas | Mover no plano da câmera |
| Clique esquerdo ou J | Golpe de espada na direção do último movimento |
| Espaço | Esquiva |
| E | Interagir junto à comporta |
| Roda do mouse, + ou − | Zoom |
| Esc | Fechar o regulador |

## Servidor e dois clientes

Com Godot no PATH e este diretório como pasta atual, importe os recursos uma vez.

```sh
godot --headless --path . --editor --import --quit
```

Abra três terminais. Use o primeiro comando no servidor e execute o segundo comando uma vez nos outros dois terminais.

```sh
godot --headless --path . -- --server
godot --path . -- --join
```

Os clientes entram em 127.0.0.1:7450. Para outra porta, informe `--port=7451` após o separador `--` nos três processos. A sessão reinicia com um novo processo do servidor.

## VS Code

Abra a pasta `NEXORIA-ONLINE` e instale ou inclua o comando `godot` no PATH do terminal. Use **Terminal → Executar tarefa → Nexoria: jogar no Godot**. Para multiplayer, escolha **Nexoria: iniciar servidor local** e execute duas vezes **Nexoria: jogar como cliente local**. Os mesmos comandos funcionam no terminal integrado.

## Testes

Após importar os recursos, execute estes comandos na raiz do projeto. O segundo usa Bash, ripgrep e UDP loopback.

```sh
godot --headless --path . --script tests/gameplay.gd
bash tests/run_network.sh
```

[Estado de implementação e verificações](docs/PROJECT_STATUS.md) · [Arquitetura](docs/ARCHITECTURE.md) · [Roadmap](docs/ROADMAP.md)
