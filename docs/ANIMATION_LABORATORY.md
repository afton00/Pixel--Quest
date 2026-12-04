# Animation and VFX Laboratory

Abra **Animações** no menu inicial. **Abrir demonstração jogável** abre uma sessão local com acesso aos encontros. **Animation and VFX Laboratory** abre a bancada de inspeção.

## Demonstração

O painel **F8** escolhe a classe, o destino, o horário e a reprodução de uma das cinemáticas. Os atalhos levam ao pátio, à horta, à ferraria, à escola, à Floresta, aos campos de observação, à Cisterna, às arenas e à Academia. Os atalhos preparam a progressão inicial do encontro nessa sessão. A demonstração usa um repositório em memória. Para jogar a campanha ou entrar em rede, use **Jogar** no menu normal.

- **WASD** desloca, **Shift** corre e **Espaço** esquiva.
- **J** ataca, **G** carrega e solta, **K** guarda, **H** apara e **1–6** acionam a classe.
- **E** interage, **R** conversa com moradores e **Esc** fecha a interface aberta ou dispensa o enquadramento breve.

Também é possível abrir diretamente com `godot --path . -- --animation-demo`.

## Laboratório

Escolha uma das seis categorias e um espécime dos catálogos reais. **Repetir** volta ao primeiro quadro, **Pausa** congela a reprodução do espécime e **+ quadro** avança 1/60 s. Escolher outro movimento testa a transição. As linhas do esqueleto ficam disponíveis nos rigs esqueléticos. **Hitbox** desenha uma área de teste com o formato da habilidade catalogada. **Próximo ataque** alterna o ataque do espécime quando há mais de um e **Emitir efeito** executa o VFX sem simular dano. Clima, hora e perfil controlam a cena de inspeção. A variante de corpo muda as proporções do modelo sobre o rig existente. A expressão de moradores pode ser selecionada durante qualquer pose. Nas classes, selecione uma habilidade e ative **Hitbox** para conferir a forma inicial em terreno livre. A prévia usa o alcance e o raio da progressão inicial da classe. Dependências de alvo, colisão, corrente e reação exigem a simulação de combate. **Testar efeito do atlas** reproduz uma das oito células com escala, subida e dissolução por Tween.

Para iniciar direto, use `godot --path . res://tools/animation_laboratory/laboratory.tscn`. A verificação inclui seleção de categoria, pausa, avanço, hitbox e entrada nos destinos jogáveis. [Ensaio](../tests/animation_23.gd)

Ao selecionar Corrente, Chuva de flechas ou uma habilidade de impacto direcionado, ative **Hitbox** e ajuste a distância do alvo de teste. A corrente desenha o alcance de salto entre alvos. A área das habilidades direcionadas acompanha o alvo quando ele está dentro do alcance.
