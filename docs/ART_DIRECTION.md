# Direção de arte

A paleta inicial usa oliva e pedra clara no chão, verde-ardósia em volume e acentos turquesa para água e progresso. O ambiente tem luz neutra quente, neblina suave e sombras orientadas. A leitura visual parte de uma câmera ortográfica inclinada, com zoom. A HUD usa placas verde-escuras, texto claro e detalhes de latão.

## Padrões

- Uma unidade de mundo equivale aproximadamente a um metro. O explorador mede 1,8 unidade e usa volumes separados para cabeça, tronco, braços, pernas, equipamento e capa.
- Meta inicial para recursos pintados: blocos de 16–32 pixels, itens pequenos de 32–64 pixels e atlas de 256–512 pixels conforme o conjunto. O solo atual usa textura procedural de 32 × 32 e amostragem nearest.
- Contraste escuro no encontro de volumes, superfícies de aço/tecido e acentos claros nos pontos de uso. O protótipo usa placas e juntas escuras integradas à malha. Um contorno dedicado ainda será avaliado.
- Equipamento deve ler em silhueta. O personagem inicial tem juntas em GDScript para caminhada, ataque e balanço da capa. Um rig GLB é uma evolução prevista.
- Para GLB, usar escala em metros e exportar animações com nomes consistentes, origem aos pés e materiais agrupados. Validar a importação de `idle`, `walk`, `attack` e `dodge` antes de conectar um novo modelo ao personagem.

## Pátio da Vigília

Paleta de carvão azul, couro ferrugem, bronze, musgo e violeta. As malhas do Blender têm chanfros de uma face, placas sobrepostas, armas encaixadas e materiais de cor. Uma amostragem pixelizada no shader cria variação local nas superfícies. A luz tem faixas tonais e as malhas importantes recebem contorno. O pátio tem vegetação baixa variada, luz de lanterna e tons mais escuros no piso. [Comparação e capturas](FASE_2.md)

## Vigília dos Dois Sinos

A trajetória do passo passa por apoio, balanço e contato. A perna usa dois ossos e tornozelo independente. Equipamentos seguem os ossos da mão no rig das peças rígidas. A silhueta da Sentinela muda ao caminhar e o círculo de aviso permanece no chão. [Captura](capturas/fase-3/patio.png)
