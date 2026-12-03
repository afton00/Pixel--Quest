# Benchmark gráfico · Etapa 08.1

Comparação entre `16a7348` e a Etapa 08.1. Godot 4.7.2, Linux, OpenGL Compatibility, Mesa 25.0.7 llvmpipe LLVM 19.1.7, resolução 1280 × 720 e dithering desligado. O roteiro registra 24 intervalos reais entre quadros apresentados por configuração. A coluna de memória estática é do monitor do Godot, e a memória de textura é a estimativa do renderizador. A Cisterna usa o perfil Equilibrado.

| Cena | FPS antes → depois | p95 antes → depois | Chamadas antes → depois | RAM estática antes → depois | Texturas antes → depois |
| --- | ---: | ---: | ---: | ---: | ---: |
| Vale · Econômico | 7,42 → 6,52 | 166,33 → 201,53 ms | 1.685 → 1.166 | 81,9 → 80,4 MiB | 23,0 → 24,5 MiB |
| Vale · Equilibrado | 7,18 → 6,18 | 171,38 → 212,04 ms | 1.694 → 1.166 | 81,9 → 80,4 MiB | 24,8 → 26,2 MiB |
| Vale · Detalhado | 6,48 → 7,72 | 173,49 → 150,48 ms | 1.694 → 1.166 | 81,9 → 80,4 MiB | 20,1 → 21,5 MiB |
| Cisterna · Equilibrado | 10,32 → 11,49 | 117,18 → 106,15 ms | 736 → 552 | 82,1 → 80,5 MiB | 25,0 → 26,5 MiB |

Há cerca de 31% menos chamadas no Vale e 25% menos na Cisterna na amostra. O agrupamento de vegetação, superfícies estáticas e duas cascatas de sombra reduzem chamadas. O array de materiais aumenta a memória de texturas em cerca de 1,4–1,5 MiB. Os perfis Econômico e Equilibrado ficaram mais lentos no Vale neste ensaio. FPS e p95 sofrem influência da carga da máquina e do compilador de shaders. Os dados vêm de CPU com renderização por software.

O roteiro de captura também cronometra `prepare_position` em cada mudança de região. A medida cobre preparação síncrona do trecho, das malhas e dos recursos residentes daquele quadro. Não mede tempo de inicialização ou o restante do carregamento em trânsito. No percurso de captura, o preparo da Floresta passou de 100,3 para 101,5 ms, o da Capital de 27,2 para 36,2 ms e o primeiro acesso à Academia de 16,6 para 28,9 ms. O Vale e a Cisterna, já montados, registraram 0,0–0,2 ms no ensaio dedicado. GPU física, séries prolongadas e carga com muitos clientes seguem pendentes.

```sh
godot --path . --script tools/capture_graphics_081.gd --disable-vsync -- --benchmark --output=/tmp/nexoria-08-1
godot --path . --script tools/capture_graphics_081.gd --disable-vsync -- --output=/tmp/nexoria-08-1
```

[Capturas pareadas](capturas/etapa-08-1/)
