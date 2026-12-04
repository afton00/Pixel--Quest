# Efeitos e áudio

`advanced_combat_fx.gd` toca efeitos de impacto, defesa, disparo, zona e cura com dados da sessão. A superfície física distingue madeira, pedra, metal e cristal. Disparos usam o encaixe da mão no instante da pose, com um identificador para remover o efeito após um contato terminal. Efeitos de combate opcionais e o perfil gráfico reduzem a densidade sem remover o aviso geométrico. Sons espaciais do combate são síntese PCM curta, com cache por evento e volume principal da interface.

Materiais e partículas seguem pixels amplos e silhuetas legíveis. Os 16 símbolos de combate são amostrados em shader com cor, duração e dissolução. As supremas combinam a marca de cenário com uma forma temporária, peças articuladas de energia e luz local. [Áudio](../art/combat_audio.gd) · [Biblioteca de combate](../art/advanced_combat_fx.gd) · [Licenças](ASSET_LICENSES.md)
