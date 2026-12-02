# Auditoria visual · Pixel Art 3D · 0.5.0

## Diagnóstico e comparação

A versão anterior da Cisterna tinha paredes lisas e um piso muito regular. Os canais apareciam como faixas de cor sólida. O chefe usava uma variação da criatura do Vale e os avisos dos ataques eram preenchimentos uniformes. No Vale, a leitura entre terra, pedra, vegetação e estruturas dependia mais da cor base do que da textura.

| Referência observada | Aplicação em Nexoria | Resultado visto no Godot |
| --- | --- | --- |
| Forja, com brilho seletivo nas fissuras e um golem de ombros e punhos grandes | Metais e pedra da Cisterna ganharam superfícies próprias. O Guardião recebeu armadura de cobre, placas largas, núcleo lilás e corpo original | Chefe distinto dos vigias e margem dos canais legível na cena escura |
| Estrada, com textura de lajota e contorno do equipamento | Malhas de cabelo, proteção de braços, placas, arma e escudo texturizadas. Lajota, terra, musgo, raiz e madeira têm máscaras próprias | Equipamento mantém volume durante a ação. Caminhos contrastam com a folhagem à altura da câmera |
| Casco-duro, com aviso visível sobre o piso, efeitos e hotbar compacta | Avisos com borda brilhante, grade e hachura. A HUD usa quatro habilidades com ícones PNG, barras, minimapa e diário | Os efeitos e os avisos foram vistos juntos na arena. A HUD mantém a nitidez nos três perfis |

A referência foi estudada pelo site oficial e pelas três imagens fornecidas. As áreas do jogo e a quantidade de ações disponíveis correspondem ao conteúdo jogável de Nexoria. A comparação usa capturas nos pontos de entrada e combate da mesma Cisterna, em estados diferentes de cada encontro. [PixShard](https://pixshard.com/?lang=pt) · [Notas da referência](PIXSHARD_REFERENCE.md) · [Comparativo real](capturas/pixel-3d/comparativo.jpg)

## Capturas reais

1. **Pátio.** Caminho e folhagem têm texturas e tons distintos. Os atalhos e os indicadores de combate ficam em um grupo inferior. Legendas no mundo perdem definição no perfil Econômico em zoom distante.
2. **Cisterna.** Os canais e as marcas de ataque têm borda luminosa. A hachura da borda e a área do aviso ajudam a distinguir o risco pela forma, além da cor. A legenda do Guardião foi elevada para liberar a sua silhueta.
3. **Aparência.** Os três perfis aparecem no mesmo painel. A HUD mantém a resolução enquanto a escala 3D muda. A leitura em telas pequenas e com diferentes condições de visão de cores requer testes específicos.

- Pátio e HUD no perfil Equilibrado. [Vale](capturas/pixel-3d/vale.png)
- Salão com dois vigias e canais, seguido do aviso de ataque do Guardião. [Cisterna](capturas/pixel-3d/cisterna.png) · [Guardião](capturas/pixel-3d/guardiao.png)
- Menu de perfis, amostras de resolução e catálogo de efeitos. [Painel](capturas/pixel-3d/hud.png) · [Econômico](capturas/pixel-3d/economico.png) · [Detalhado](capturas/pixel-3d/detalhado.png) · [Efeitos](capturas/pixel-3d/efeitos.png)

As capturas foram salvas pelo Godot em 1280 × 800. O script de captura posiciona o personagem nas cenas reais e aguarda a animação de ataque do Guardião. A prancha de efeitos usa o mesmo renderizador com as variantes disparadas juntas para inspeção. O único arquivo de conceito é o estudo de materiais usado na produção das máscaras. [Conceito](capturas/pixel-3d/conceito-materiais.png)

```sh
godot --path . --resolution 1280x800 --script tools/capture_pixel_art.gd -- --output=/tmp/nexoria-capturas
```

## Ferramentas e fontes

- Inventário do Codex, Plugin Management e catálogo Cloud foram consultados. A descoberta expôs ferramentas de arte, mídia, projeto, GitHub e documentação. Entre as disponíveis estavam GPT Image Generator, fal, Adobe, Figma, Product Design, Superpowers, GitHub e Context7.
- GPT Image Generator gerou um estudo de materiais original. Pillow reduziu e remapeou a luminância de doze recortes. O gerador local combinou esses dados com padrões desenhados em código. O artefato final inclui 24 máscaras, quatro ícones e uma moldura.
- Blender 4.3.2 em modo batch produziu e exportou o modelo GLB. Godot 4.7.2 importou o projeto, executou as cenas e registrou as capturas. Context7 e a documentação oficial foram consultados sobre escala 3D, filtros e leituras da tela. Superpowers orientou o teste inicial e a verificação. As diretrizes de auditoria do Product Design orientaram a revisão de contraste e leitura da HUD.
- Figma, Adobe e fal foram identificados. Os PNGs pequenos e os shaders couberam na geração local e no runtime do Godot. Git local foi usado para inventário, diff e pacote fonte. Firecrawl e Blockbench ficaram indisponíveis no ambiente.

## Mapa dos arquivos alterados

| Arquivos | Alteração |
| --- | --- |
| `art/`, `assets/textures/`, `shaders/` | Catálogo de superfícies, texturas originais, perfis, pós-processamento, cores, água, folhagem e FX |
| `tools/build_voxel_kit.py`, `assets/voxel/vale_kit.glb`, `characters/voxel_kit.gd` | Malhas e materiais de explorador, equipamento, Miro, Ayla e Guardião |
| `world/awakening_valley.gd`, `world/cistern.gd`, `world/geometry.gd` | Cenários, detalhes, instâncias, canais e separação visual de regiões |
| `combat/`, `client/main.gd`, `client/follow_camera.gd`, `ui/hud.gd` | Efeitos no combate, avisos, câmera, perfil gráfico e HUD |
| `tests/pixel_art.gd`, `tools/benchmark.gd`, `tools/capture_pixel_art.gd` | Registros e reprodução da validação |
| `AGENTS.md`, `CHANGELOG.md`, `README.md`, `docs/` | Orientação, origem dos recursos, decisões, estado e evidências |

A campanha anterior também está incluída no pacote. Ela acrescentou itens, salvamento, recuperação de personagens, conexões e testes de rede. [Campanha e integração](FASE_4.md)

## Testes e desempenho

A importação e a execução gráfica completaram sem erro de assets ou de shader. A sessão X11 informou que o driver virtual não permite alterar VSync. Os testes locais exercitaram movimento e combate, troca de equipamento, poses do esqueleto, seguimento de câmera, aceite e diário de missões, cartografia, inventário, chefe, persistência e recuperação. As verificações de renderização cobriram os perfis, 24 famílias de texturas e a troca de região com colisão preservada.

A medição usa 12 quadros de aquecimento e 90 amostras após desenho, em 1280 × 800, Compatibility, no mesmo pátio de entrada da Cisterna. O adaptador foi Mesa llvmpipe com quatro threads. Cada linha representa uma execução. O resultado inclui simulação e renderização por software.

| Versão e perfil | FPS médio | Quadro p95 | Chamadas de desenho no fim da amostra |
| --- | ---: | ---: | ---: |
| 0.4.0 antes da reformulação | 9,22 | 143,37 ms | 1.024 |
| 0.5.0 Econômico | 11,59 | 114,85 ms | 664 |
| 0.5.0 Equilibrado | 10,10 | 111,05 ms | 662 |
| 0.5.0 Detalhado | 9,00 | 148,21 ms | 664 |

O benchmark em GPU física e a meta de 60 FPS em hardware compatível seguem sem medição. A opção `--require-hardware` identificou llvmpipe e retornou 2. A validação usou o renderizador Compatibility. Forward+ e Mobile requerem ensaio em equipamento compatível. LOD, novos biomas e conjuntos para chefes futuros permanecem como expansão.
