# Medição e evidências gráficas do Prompt 23

A mesma rotina `tests/dungeon_view_10.gd` rodou na Etapa 10 (`3cff433`) e na cópia modificada. O teste usa dois inimigos e um aviso de ataque, câmera de jogo, 16 quadros por perfil e janela de 1280 × 800. Configuração Linux, Godot 4.7.2, OpenGL Compatibility 4.5, Mesa 25.0.7, llvmpipe e áudio Dummy.

| Perfil | Base · FPS / p95 (ms) / desenhos | Lote · FPS / p95 (ms) / desenhos |
| --- | --- | --- |
| Econômico | 13,42 / 89,79 / 766 | 14,77 / 78,31 / 766 |
| Equilibrado | 11,71 / 99,49 / 765 | 11,11 / 176,57 / 765 |
| Detalhado | 10,66 / 109,72 / 765 | 10,91 / 114,42 / 764 |

O ensaio passou em 12/12 verificações nos dois estados. Os valores são amostras curtas no renderizador de software. A rodada modificada teve outros processos de teste no executor e o perfil Equilibrado registrou maior p95. GPU física, áudio em dispositivo, quadros longos e carga sustentada requerem outras medições.

## Registros

O Godot gravou antes e depois da marcha, da corrida, do combo e da esquiva com a mesma rotina de câmera e ações. Cada gravação tem 61 quadros a 24 FPS. A demo estendida registra 375 quadros a 24 FPS. O executor também capturou classes, Galerias nos três perfis, chefes, NPCs, Floresta, Academia e laboratório. A matriz de cobertura distingue registros pareados e capturas do estado atual.

A revisão acrescentou nove pares ambientais, com câmera, posição e hora equivalentes. As cenas incluem a praça do Vale de dia e de noite, a Floresta em três condições, a lagoa, o Bairro do Canal em dois horários e a Academia. Os 11 experimentos da Bancada de fenômenos foram capturados no jogo. A campanha também passou na inspeção de enquadramento e retorno de câmera em três perfis.

```sh
godot --audio-driver Dummy --resolution 1280x800 --script tests/dungeon_view_10.gd -- --capturas=/tmp/frames
godot --write-movie /tmp/nexoria.avi --fixed-fps 24 --script tools/animation_validation/capture.gd -- --extended --output=/tmp/frames
godot --audio-driver Dummy --resolution 1280x800 --script tools/animation_validation/capture_ambient.gd -- --output=/tmp/ambiente
```

[Relatório de cobertura](PROMPT_23.md) · [Estado e ensaios de rede](PROJECT_STATUS.md)
