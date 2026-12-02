# Decisões iniciais

- **Godot Compatibility.** Ambiente e protótipo usam o mesmo renderizador. Avaliar exportações quando os templates e plataformas estiverem disponíveis.
- **Geometria original em GDScript.** O cenário e o personagem já sustentam testes jogáveis. Recursos artísticos em GLB podem substituir os elementos visuais sem mudar a simulação.
- **Um ponto de entrada com três modos.** A cena inicia em exploração local. Os argumentos explicitam servidor e cliente. Isso permite validar o jogo e a integração sem dependências externas.
- **Servidor ENet no loopback.** Autoridade de movimento, combate e mundo com dois clientes antes de projetar serviço público. Transporte web e reconexão são decisões futuras.
- **Irrigação com duas etapas.** Aplicar a proporção em dois orçamentos e tornar a primeira missão repetível após um erro.
