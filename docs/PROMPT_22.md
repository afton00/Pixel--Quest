# Prompt 22 · primeiro lote de personagens e criaturas

A branch local `nexoria-prompt-22` parte da revisão `3794eb1`, ponta de `origin/nexoria-prompt-23`. O checkout estava limpo. A Etapa 08.1 é uma linha divergente e não foi mesclada.

## Demonstração

Abra **Animações → Character and Creature Showcase**, ou execute:

```sh
godot --path . res://tools/character_showcase/showcase.tscn
```

A bancada reutiliza o catálogo e os controles do laboratório. Há quatro enquadramentos ortográficos, seletor de materiais, controle de visibilidade das armas, sobreposição dos esqueletos disponíveis e reprodução com avanço quadro a quadro. O palco de inspeção tem piso e fundo próprios.

- **Classes** — [Guardião](capturas/prompt-22/01-guardiao.png), [Explorador](capturas/prompt-22/01-explorer.png) e [Arcanista](capturas/prompt-22/01-arcanist.png).
- **NPCs e fauna** — [Iara](capturas/prompt-22/02-iara.png) e [raposa](capturas/prompt-22/02-raposa.png). Os retratos renderizados de [Iara](../assets/ui/chronicle/iara.png), [Miro](../assets/ui/chronicle/miro.png) e [Ayla](../assets/ui/chronicle/ayla.png) já estão no jogo.
- **Chefes** — [Guardião das Marés](capturas/prompt-22/03-guardiao-das-mares.png), [Arconte](capturas/prompt-22/04-arconte_ressonancia.png) e [Coro](capturas/prompt-22/04-coro_das_cisternas.png).
- **Pranchas do GPT Image Generator** — [Guardião](referencias/prompt-22/01-guardiao.png), [Explorador](referencias/prompt-22/02-explorador.png) e [Arcanista](referencias/prompt-22/03-arcanista.png). Os três conceitos informaram volumes dos trajes implementados no Godot. A referência PixShard foi consultada pelo registro visual do repositório.

## Verificação

Godot 4.7.2 em Linux. Os testes de rede usaram ENet em loopback, dados temporários, dois clientes e reinício do servidor para verificar reconexão e persistência.

| Teste | Verificações |
| --- | --- |
| `step_one.gd` e `gameplay.gd` | 44/44 e 25/25 |
| `hero_assets_03.gd`, `hero_animation_03.gd` e `hero_customization_03.gd` | 49/49, 68/68 e 34/34 |
| `animation_23.gd`, `prompt23_animacoes_finais.gd` e `prompt23_moradores_fauna_chefes.gd` | 63/63, 47/47 e 132/132 |
| `dungeon_10.gd` e `residents_07.gd` | 91/91 e 238/238 |
| `run_hero_03.sh` | 14/14, 13/13 e 3/3 após reinício |
| `run_campaign_09.sh` | 19/19 e 18/18, mais 3/3 por cliente após reinício |
| `run_dungeon_10.sh` | 32/32 e 29/29, mais 3/3 por cliente após reinício |
| `run_cistern.sh` | WSS local, 10/10 e 11/11 com dois clientes |
| `character_showcase_22.gd` | 250/250 sem janela e 258/258 em modo gráfico, incluindo oito capturas |

A repetição de personalização encontrou dados da execução anterior no diretório temporário compartilhado. Com um diretório de dados novo, o teste passou 34/34. Para repetir esse cenário legado, use um `XDG_DATA_HOME` temporário por execução.

```sh
godot --headless --path . --script tests/character_showcase_22.gd
godot --resolution 1280x720 --path . --script tests/character_showcase_22.gd -- --output=docs/capturas/prompt-22
```

## Desempenho observado

Execução gráfica local a 1280 × 720, renderizador Compatibility, OpenGL 4.5, Mesa 25.0.7 e llvmpipe com LLVM 19.1.7. O script `tools/benchmark.gd` coletou 90 quadros por cenário. Os números caracterizam o renderizador por software nesse ambiente. A amostra de chamadas de desenho corresponde ao quadro consultado ao fim da coleta.

| Local | Perfil | FPS médio | p95 do quadro | Chamadas de desenho |
| --- | --- | ---: | ---: | ---: |
| Pátio do Vale | Econômico | 7,48 | 214,29 ms | 1372 |
| Pátio do Vale | Equilibrado | 8,25 | 152,35 ms | 1383 |
| Pátio do Vale | Detalhado | 7,29 | 172,04 ms | 1390 |
| Cisterna | Econômico | 22,08 | 52,43 ms | 367 |
| Cisterna | Equilibrado | 10,11 | 122,00 ms | 805 |
| Cisterna | Detalhado | 4,98 | 404,11 ms | 803 |

## Continuação

1. Conferir as três pranchas com vistas da galeria e refazer rostos, cabelos, mãos, armas e roupas ampliadas por classe. Começar pela ombreira do Guardião, aljava do Explorador e estola do Arcanista, que já têm pontos de encaixe validados.
2. Produzir as 47 pranchas restantes. O checkout de referência descreve as famílias e os repertórios. A lista nominal das 50 pranchas do Super Mestre 22 não foi localizada no repositório. Organizar as próximas entregas em personalização, NPCs e retratos, fauna, famílias de criaturas e chefes.
3. Atualizar os modelos e retratos dos moradores restantes por profissão, começando com um exemplar de professor, pesquisador e comerciante. Comparar no jogo a fala, a ferramenta de ofício e o retrato correspondente.
4. Percorrer as famílias do `CREATURE_CATALOG.md` em lotes. Por família, ajustar anatomia, textura e movimento a partir das vistas da galeria e conferir o contato com o chão, as armas e o alcance visual do aviso. A regressão do catálogo prova disponibilidade dos rigs e clipes, enquanto a aprovação exige inspeção dos quadros.
5. Fechar os minibosses e os chefes legados e revisar cada fase dos três chefes deste lote. Rodar os ensaios de dois clientes e o benchmark de Vale e Cisterna a cada lote que alterar os encontros. Repetir o benchmark em GPU física.
