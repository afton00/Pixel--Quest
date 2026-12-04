# Revisão da experiência do jogador

A revisão começa pela entrada, seleção de classe, prévia 3D e HUD em exploração. O ponto de partida foi o workspace do Prompt 22 sobre a revisão `3794eb1`. O código de câmera, transporte, combate e aprendizagem continua usando as cenas e sistemas do jogo.

## Entrada e navegação

A arte de abertura mostra a interpretação do Vale e do Arquivo em Pixel Art 3D. A primeira ação cria um personagem quando a lista está vazia e entra em solo com o perfil selecionado quando ele existe. **Meus personagens** permite trocar de perfil e recuperar uma cópia. **Jogar em sessão privada** dá acesso à conexão local ou por endereço, além das opções de recuperação.

A criação mantém a grade de dez classes, com retrato e foco visível. **Personalizar** e **Demonstrar ataque** ficam juntos após a grade de classes. Esc volta primeiro da personalização à lista de classes. A cena de prévia traz um arco de pedra chanfrado e iluminação de recorte azulada. O perfil Econômico reduz a resolução dessa prévia. A prévia é pausada enquanto a tela usa a ilustração de abertura.

## Interface em campo

Minimapa e objetivos compartilham uma coluna que se ajusta ao conteúdo, inclusive quando aparece a opção de reconectar. As ações frequentes ficam no rodapé. Esc abre o menu de campo assim que a exploração está livre. Também fecha painéis ou encerra a apresentação ativa quando essas interfaces estiverem abertas. O menu agrupa Diário, Mapa, Biblioteca, Bestiário, Oficina, Aparência, Talentos, Chat e Configurações. Continuam disponíveis os atalhos de teclado e as barras de combate. A interação contextual e os avisos aparecem em cartões somente quando há uma mensagem.

O pós-processamento mantém o pixelado e suaviza a transição cromática com sombras levemente frias e luz quente. A posição da amostra foi centralizada em cada célula. A HUD continua na camada nativa, com suas opções de escala e opacidade.

## Reprodução

```sh
godot --headless --path . --script tests/ui_04.gd
godot --path . --script tests/ui_04.gd -- --output=/tmp/nexoria-capturas
```

A trilha da interface usa um perfil temporário com aparência, bolsa, amuleto, conversa, Diário, Atlas, Biblioteca, oficina e retorno ao menu. Em janela, também verifica seis resoluções e os três perfis gráficos no Vale e na Cisterna.

## Capturas

[Entrada](capturas/revisao-experiencia/01-menu.png) · [Classes](capturas/revisao-experiencia/03-classes.png) · [Personalização](capturas/revisao-experiencia/04-personalizacao.png) · [Menu de campo](capturas/revisao-experiencia/06b-menu-de-campo.png) · [Biblioteca](capturas/revisao-experiencia/13-biblioteca.png)

| Região | Econômico | Equilibrado | Detalhado |
| --- | --- | --- | --- |
| Vale | [Captura](capturas/revisao-experiencia/18-vale-perfil-0.png) | [Captura](capturas/revisao-experiencia/18-vale-perfil-1.png) | [Captura](capturas/revisao-experiencia/18-vale-perfil-2.png) |
| Cisterna | [Captura](capturas/revisao-experiencia/19-cisterna-perfil-0.png) | [Captura](capturas/revisao-experiencia/19-cisterna-perfil-1.png) | [Captura](capturas/revisao-experiencia/19-cisterna-perfil-2.png) |

## Resultados

- **Interface** · 41/41 verificações sem janela e 95/95 em modo gráfico. A execução em janela verificou os layouts de 844 × 390 a 1920 × 1080 e ultrawide 1920 × 800. As capturas salvas usam 1280 × 720, Godot 4.7.2 em Linux, OpenGL Compatibility e Mesa llvmpipe. A execução gráfica apresentou o aviso de 25 objetos no encerramento já observado na versão anterior.
- **Jogabilidade e animação** · 25/25 na exploração em solo e 63/63 na regressão do laboratório e da demonstração.
- **Rede e restauração de aparência** · 14/14 e 13/13 com dois clientes ENet, mais 3/3 após reinício no teste `run_hero_03.sh`.
- **Rede cooperativa e persistência** · 38/38 verificações com dois clientes ENet. O teste passou após substituir a espera fixa de 3,2 s por um sinal do executor que mantém o primeiro cliente conectado até a tentativa duplicada terminar. A verificação de rejeição continua obrigatória.
