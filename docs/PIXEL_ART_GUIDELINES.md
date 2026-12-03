# Diretrizes para recursos Pixel Art 3D

1. Comece pela silhueta sob a câmera do jogo. Diferencie a função do objeto por volumes, recortes e equipamentos. Mantenha a origem do personagem nos pés e a unidade do mundo próxima de um metro.
2. Use 16 × 16 em microdetalhes, 32 × 32 em materiais repetidos e ícones, e 64 × 64 em superfícies complexas e molduras. Reserve 128 × 128 para recursos com área de tela suficiente.
3. Modele sombras, ranhuras, juntas e desgaste com grupos de pixels. Trabalhe a luminância com duas a quatro faixas úteis. Use bordas escuras e alguns pixels de luz em blocos que indiquem o material.
4. Faça texturas repetidas sem emendas. Consulte as densidades por família em `art/surfaces.gd`. A maioria dos terrenos e revestimentos projeta de 0,35 a 0,85 repetição por unidade. Use máscaras maiores em pedras de grande superfície. Separe o relevo do ladrilho físico das marcas internas da textura. Compare materiais adjacentes com o perfil Equilibrado antes de mudar a escala.
5. Use nearest em texturas de interface. Ative mipmaps no conjunto de máscaras do mundo e filtre entre texels com nearest. O tamanho do pixel na tela depende do zoom e do perfil.
6. Em folhagem, agrupe formas por altura e tamanho. Concentre flores, pedras e folhagem longe dos corredores. Preserve o contraste entre rotas, limites navegáveis e avisos de combate.
7. Para o rig, verifique poses de repouso, corrida, defesa e ataque, apoio dos pés e alinhamento das armas. Preserve o pivô local e os nomes de peças usados por `VoxelKit`.
8. Rode a cena no Compatibility para verificar materiais, culling e sobreposição da HUD. Compare enquadramento e legibilidade com as capturas aprovadas do projeto.

Gere as máscaras e os PNGs de interface a partir da base original.

```sh
python tools/build_pixel_textures.py --reference docs/capturas/pixel-3d/conceito-materiais.png
blender -b --python tools/build_voxel_kit.py
godot --headless --editor --import --path . --quit
```

O gerador de texturas usa Pillow, uma semente fixa e remapeamento de luminância. O argumento de referência usa doze recortes do estudo original. Inspecione a máscara em tamanho real e no Godot depois de regenerá-la. Colisores e simulação são definidos separadamente do GLB.

Na Etapa 08.1, `tools/build_art_081.gd` gera 14 máscaras em 16, 32, 64 e 128 pixels. Desgaste, botões de folhas, sulcos e juntas usam matrizes de pixels aplicadas com semente fixa. As marcas continuam nas extremidades opostas de cada textura. Valide uma amostra repetida em superfícies maiores e veja o resultado em movimento na distância normal de jogo.

```sh
godot --headless --path . --script tools/build_art_081.gd
godot --headless --editor --path . --import
```
