# Sistema de rig

Os heróis e as criaturas do catálogo têm `Skeleton3D` e malhas rígidas em `BoneAttachment3D`. A posição da arma vem do encaixe original da mão. Moradores, fauna ambiente e Guardião das Marés usam pivôs `Node3D` e o código de movimento existente. A galeria desenha as conexões entre ossos quando o ator inspecionado expõe um `Skeleton3D`.

A malha chanfrada unitária usa `SurfaceTool` e `ArrayMesh`. Os atores com peças separadas instanciam a mesma malha com transformações locais. Moradores continuam agrupando a geometria por segmento móvel, com cor e família de material por vértice. As peças rígidas deste lote usam seus pivôs existentes. `Skin` é apropriado quando uma futura malha contínua precisar deformar entre dois ossos e tiver pesos testados em todo o arco das juntas.

Preserve os nomes de ossos e a posição de repouso para reaproveitar as animações. Verifique volume base, pivô, mão no cabo, arma em repouso e trajetória em ataque. Confirme o apoio das patas ou pés e revise proximidade entre malhas durante curvas acentuadas. [Animação](ANIMATION_SYSTEM.md) · [Implementação da malha](../world/cities/mesh_builder.gd)
