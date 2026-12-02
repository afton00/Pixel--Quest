# Decisões iniciais

- **Godot Compatibility.** Ambiente e protótipo usam o mesmo renderizador. Avaliar exportações quando os templates e plataformas estiverem disponíveis.
- **Geometria original em GDScript.** O cenário e o personagem já sustentam testes jogáveis. Recursos artísticos em GLB podem substituir os elementos visuais sem mudar a simulação.
- **Um ponto de entrada com três modos.** A cena inicia em exploração local. Os argumentos explicitam servidor e cliente. Isso permite validar o jogo e a integração sem dependências externas.
- **Servidor ENet no loopback.** Autoridade de movimento, combate e mundo com dois clientes antes de projetar serviço público. Transporte web e reconexão são decisões futuras.
- **Irrigação com duas etapas.** Aplicar a proporção em dois orçamentos e tornar a primeira missão repetível após um erro.

## Pátio da Vigília

- **GLB modular com shader Godot.** O Blender gera malhas locais para partes e equipamentos. O importador do projeto liga os recursos a juntas existentes. A ação e os atributos continuam separados da aparência.
- **Arquivo local para seleção.** ConfigFile guarda apelido e kit inicial no dispositivo. O servidor ENet decide quais operações de missão, dano e progresso ocorrem na partida.
- **Mensagens rápidas.** A comunicação do protótipo vem de frases do jogo. O servidor aceita identificadores válidos e limita a frequência.
