# Reformulação gráfica da Etapa 08.1

## Auditoria inicial

Referência congelada em `16a7348` da branch `nexoria-etapas-06-08`. A inspeção incluiu o histórico das Etapas 01 a 08 e as 107 imagens anteriores em `docs/capturas/`. A referência pública do PixShard foi usada para estudar leitura de silhuetas, câmera e indicadores de combate. [Referência documentada](PIXSHARD_REFERENCE.md)

| Área | Diagnóstico inicial |
| --- | --- |
| Renderização | `art/pixel_render.gd` reduz a escala 3D e depois quantiza o quadro. O bloco de dois pixels e as 22 bandas do perfil Equilibrado concorrem com as texturas finas. O dithering 2 × 2 afeta toda a imagem quando ativado. A HUD já usa o canvas separado. |
| Materiais | `art/surfaces.gd`, `carved` e `masonry` reutilizam a mesma projeção e resposta de contraste em madeira, pedra, tecido e telha. Os ladrilhos já modelados no Vale repetem o padrão interno, produzindo duas escalas de juntas. Texturas de folhagem e o solo ondulado deixam marcas com frequência semelhante. |
| Luz e clima | O Vale usa iluminação fixa. A Floresta chega a .84 de ambiente e .051 de densidade de fog. Fronteiras e cidades usam paletas regionais mas compartilham a curva de luz. Passo e cânion perdem separação de planos sob névoa. A Cisterna já tem luz fria e alertas legíveis, com predomínio de azul homogêneo entre piso, muros e boss. |
| Heróis e moradores | As três classes têm acessórios e animações próprias. Cabeças, mãos e peças têm planos largos, e os retratos do elenco da Etapa 07 sustentam a leitura melhor que os rostos pequenos em jogo. O atlas e os encaixes dos heróis devem entrar em qualquer migração. |
| Vegetação | O Vale repete uma receita de copa e troncos prismáticos. A Floresta já tem MultiMesh por setor, malha de copa simplificada à distância, vento e exclusão de trilhas. Mudam altura e pigmento, mas as copas têm a mesma estrutura. As fronteiras possuem vegetação e visibilidade por bioma, com cobertura visual reduzida nos trechos distantes da rota. |
| Construções | Bairro e Capital compartilham quatro ou mais volumes reconhecíveis e caminhos estruturados. Vãos, beirais e empenas partilham acabamentos entre lotes. Os recortes dos interiores facilitam a interação. A Academia tem escala e equipamentos próprios, com áreas de piso aberto e repetição de percursos pavimentados. |
| Água | O rio do Vale, o material da Floresta e os canais usam implementações separadas. O rio tem franjas e ondulação existentes. A Academia usa superfícies com faixa de beira repetida e pouco contraste entre leito e reflexo. |
| Combate e interface | `shaders/combat` já separa efeitos breves dos alertas persistentes. Hotbar de ações, habilidades, atalhos e instruções ocupam linhas distintas, deixando menos espaço abaixo do personagem. Marcadores Label3D passam pela pixelização do mundo. |

O primeiro trecho de implementação usa a praça, o posto do Arquivo e a margem do Vale. As capturas de comparação usam a mesma posição, zoom, horário e resolução. Os subsistemas de entrada, câmera, cidades, combate, atividades e persistência fornecem os caminhos de validação.

## Implementação

- Gramado e margem do Vale combinam manchas largas, pixels agrupados e uma faixa de sedimento. Quatro formas de árvore usam galhos, raízes e grupos de copa distintos. Os lotes de vegetação baixa e os detalhes do arco usam superfícies agrupadas.
- O canal da Academia cruza o pátio na direção leste–oeste. O material agora recebe o eixo transversal correto. A máscara distingue a corrente, a faixa rasa e os brilhos da superfície. Na Floresta, a cachoeira usa amostragem orientada para a face vertical.
- Arquitetura usa textura projetada com densidade por família. Fachadas cívicas recebem colunas e entablamentos. Casas e comércios recebem recortes, madeiramento, beirais, placas e jardineiras. A Academia ganha pórtico, molduras dos pavilhões, canteiros floridos e estrutura armilar no Observatório.
- A Cisterna ganha pilares chanfrados, aros de válvula, correntes, calcário frio, faixas de latão e depósitos minerais. A Sentinela e o Guardião ganham camadas de armadura, e o cervo ganha volumes chanfrados e galhadas. Avisos de ataque continuam ligados à simulação.
- As classes usam o rig e o atlas originais, contorno mais fino e peças de classe sobre o torso. A face e o vestuário dos moradores ganham perfil chanfrado. A HUD preserva os atalhos e agrupa os painéis secundários em **Mais**. Um losango indica o jogador se a câmera detectar uma obstrução no caminho até ele.
- O ensaio usa a renderização Compatibility. A água combina profundidade e reflexo por cor e sombreado estilizado. Árvores sazonais, transição de retratos para o novo acabamento e validação em GPU física ficam como próximas revisões.

[Pranchas](arte/etapa-08-1/) · [Direção artística](ART_DIRECTION.md) · [Materiais](SHADERS_AND_MATERIALS.md) · [Benchmark](GRAPHICS_BENCHMARK.md)

## Comparativos

A captura usa a mesma órbita da câmera e o mesmo ponto de observação. O zoom da captura é explícito. A coleção inclui os três perfis, a seleção de classe, personagens, moradores, os destinos prioritários, o interior da biblioteca, rio, combate, chefe e dois cenários noturnos. [23 pares do Godot](capturas/etapa-08-1/)
