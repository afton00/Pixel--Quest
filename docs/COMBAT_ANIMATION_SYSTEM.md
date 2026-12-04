# Animação de combate

A sessão e `combat/advanced_combat.gd` resolvem intenção, recarga, custo, dano, guarda, aparo, projéteis e campos. O buffer guarda um acionamento básico próximo do fim da recarga (até 140 ms) e repassa a intenção pelo mesmo caminho de validação. O deslocamento e os atributos originais continuam sendo os da classe.

`actor_pose` conserva pose semântica, fase e combo. Um identificador opcional indica o par de poses da habilidade e clientes legados podem usar a pose semântica. Eventos de contato imediato buscam o acento no clipe, charge e avisos podem tocar desde o preparo. Dano leve adiciona recuo visual durante ataques ativos. Projéteis usam a orientação e a origem físicas validadas na simulação. O cliente inicia a trilha junto da mão e encerra seu efeito quando chega o evento `projectile_end` daquele disparo.

| Etapa | Runtime |
| --- | --- |
| Solicitação e validação | Sessão e simulador de combate |
| Preparação e acento | Pesos do `AnimationPlayer`, variantes da habilidade e rig |
| Área de perigo | Malha e teste de ponto consomem o padrão de ataque da criatura |
| Dano e bloqueio | Resultado autoritativo publica efeito e reação |
| Recuperação | Curvas dos rigs, baseada nos intervalos e estados já definidos |

[Poses de habilidade](../characters/animation/ability_poses.gd) · [Área autoritativa](../combat/creatures/telegraph.gd)
