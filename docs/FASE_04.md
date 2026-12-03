# Etapa 04/15 · Interfaces, menus e HUD

A entrada inicia no Terraço do Arquivo, uma cena voxel renderizada em tempo real. Cada menu abre um painel nativo Godot. O personagem é apresentado com zoom, rotação, pose de ataque e equipamento. A seleção de classe lê o catálogo. A personalização inicial usa as onze variantes reais e integra a gravação do perfil local.

A HUD apresenta atributos, comandos, recargas, estado do encontro e acompanhamento de missão. O minimapa lê coordenadas das rotas, do terreno e dos portais. O Atlas reutiliza o mesmo desenho e indexa o Vale, a Floresta, a Cisterna e as dezoito regiões continentais planejadas. A mochila e o equipamento aceitam as operações do domínio. O Caderno de combate desenha as conexões declaradas nos talentos e confirma desbloqueios pela sessão.

A Biblioteca apresenta cinco objetivos já implementados e usa registros reais da irrigação, do treino e do caderno de campo. Em multiplayer, o estado de apresentação envia o registro ao dono do personagem pelo envelope existente. O Bestiário grava descobertas de proximidade na tabela de exploração. A oficina reaproveita a receita da bancada do Vale e a validação da sessão. A comunicação entre jogadores usa as frases rápidas existentes.

[Abrir o catálogo de interfaces](INTERFACE_CATALOG.md) · [Sistema visual](UI_DESIGN_SYSTEM.md) · [Diretrizes de UX](UI_UX_GUIDELINES.md) · [Créditos das artes](ASSET_LICENSES.md)

## Integração e compatibilidade

- `client/entry.gd`, `ui/main_menu/` e `ui/loading/` implementam as rotas de entrada, prévias e transições. Remover um perfil confirma sua retirada da lista local e preserva a possibilidade de recuperá-lo com a cópia.
- `characters/profiles.gd` e `persistence/recovery.gd` aceitam campos opcionais de classe e aparência. Perfis legados mantêm a escolha de kit. Um personagem novo começa com a origem escolhida na exploração solo. O servidor privado mantém o progresso próprio e a escolha inicial pela regra vigente do pátio.
- `client/main.gd`, `ui/hud.gd`, `ui/valley_map.gd`, `ui/components/`, `ui/journals/` e `ui/settings/` ligam as telas ao jogador e à sessão.
- `networking/session.gd` grava os encontros pelo repositório atual. `networking/stage_combat.gd` acrescenta informações opcionais ao estado do dono. O contrato RPC, as credenciais e os transportes mantêm seus formatos.
- `assets/ui/chronicle/` contém os recursos de interface gerados e recortados localmente. O projeto usa apenas as peças em controles e recursos nativos.

## Escopo disponível e dependências futuras

Cadastro central, senha, recuperação remota de conta, listagem pública de servidores, região de datacenter, latência e população pré-conexão dependem de serviços futuros. Continuam disponíveis o perfil local, a recuperação por cópia, ENet local e WSS privado. As sete classes ainda sem implementação aparecem como futuras. O tempo jogado e a última região por personagem não são persistidos.

As dezoito regiões continentais em planejamento têm índice no Atlas. Mapas usam uma projeção esquemática das rotas e dos pontos implementados. Marcas customizadas duram a sessão. As seis posições ativas seguem a ordem de classe. O sistema atual não expõe reordenação, remapeamento de tecla, moeda, capacidade global de mochila, anéis, armas secundárias independentes nem bolsa com limites por categoria.

O Bestiário mostra espécies fictícias descobertas, com os símbolos do atlas e modelos tridimensionais dos encontros disponíveis. O acervo de livros, anotações livres, gráficos pedagógicos, rotinas de revisão, resistência por ataque observado são extensões. As profissões completas, grupos, amigos, guildas, comércio, convites, denúncia e bloqueio dependem dos sistemas correspondentes. A oficina libera a receita real existente. O chat usa frases rápidas.

Tela cheia, resolução, perfil 3D, dithering, FPS, volume geral, zoom e rotação do minimapa, movimento, escala e opacidade da HUD e texto de diálogo são persistidos. O áudio por categoria, posicionamento individual da HUD, remapeamento e controles por gesto são extensões. Os botões nativos e a apresentação em formato horizontal foram verificados com o tamanho de janela indicado abaixo. Não houve teste em aparelho móvel físico.

## Verificação no Godot

Execução em Linux com Godot 4.7.2. A revisão usou OpenGL Compatibility e Mesa llvmpipe. O ensaio gráfico verificou os limites visíveis da prévia e dos atalhos da HUD em 1280 × 720, 1366 × 768, 1920 × 1080, 1920 × 800, 960 × 540 e 844 × 390. As capturas são PNGs da janela do jogo, feitas com dados de teste em 1280 × 720.

| Ensaio | Resultado |
| --- | --- |
| Interface e persistência local | 32/32 verificações |
| Execução gráfica e formatos de tela | 63/63 verificações, incluindo 19 capturas de entrada, três classes, HUD, painéis, Cisterna e Floresta |
| Jogabilidade e Fases 2 a 4 | 95/95 verificações |
| Fase 5 e Etapa 01 | 60/60 e 44/44 verificações |
| Combate, treino e integração da Etapa 02 | 81/81, 19/19 e 17/17 verificações |
| Aparência, personalização e rig da Etapa 03 | 21/21, 34/34 e 66/66 verificações |
| Expansão do mundo e auditoria visual | 34/34, 24 famílias de materiais Pixel 3D verificadas |
| Servidor com dois clientes conectados | ENet 37/37, WSS 37/37 em execução isolada, combate cooperativo 21/21 e Cisterna WSS 21/21. A suíte geral WSS apresentou falhas de temporização na rodada concorrente à captura gráfica. |

Uma execução de 90 quadros do perfil Equilibrado no pátio registrou 4,37 FPS, p95 de 363,37 ms e 1.481 chamadas de desenho no adaptador de software. A máquina executava ensaios em paralelo. GPU física, conexões entre redes independentes e dispositivos móveis permanecem sem medição.

Na revisão foram corrigidos o enquadramento dos atalhos, a separação de nome e classe na HUD, o caso de busca vazia na mochila e o recorte das ações da prévia. O ensaio headless usa troca direta de cena. A execução gráfica usa o carregador assíncrono e emitiu avisos de V-Sync e referências na saída do Godot.

### Capturas

- [Menu principal](capturas/etapa-04/01-menu.png)
- [Seleção de classe](capturas/etapa-04/03-classes.png)
- [Personalização](capturas/etapa-04/04-personalizacao.png)
- [HUD em combate](capturas/etapa-04/06-hud.png)
- [Equipamento](capturas/etapa-04/08-equipamento.png)
- [Talentos](capturas/etapa-04/09-talentos.png)
- [Diálogo de Iara](capturas/etapa-04/10-dialogo.png)
- [Mapa-múndi](capturas/etapa-04/12-mapa.png)
- [Biblioteca do Conhecimento](capturas/etapa-04/13-biblioteca.png)
- [Bestiário](capturas/etapa-04/14-bestiario.png)
- [Cisterna das Marés](capturas/etapa-04/16-cisterna.png)
- [Floresta Primordial](capturas/etapa-04/17-floresta.png)
