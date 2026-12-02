# Desenho técnico

Nexoria roda em Godot 4.7, com GDScript tipado e renderizador Compatibility. A composição de entrada seleciona solo, servidor dedicado ou cliente. Os transportes atuais são ENet em loopback e WSS com TLS para a sessão privada. O servidor simula movimento, combate, encontros e missões.

Catálogos de Resources indexam itens, classes, missões e regiões por identificadores estáveis. O objetivo de irrigação registra tentativas e domínio no progresso do personagem, com critérios independentes da experiência de combate.

O mundo usa as geometrias originais do Vale e da Cisterna, carregadas no início. A interface nativa usa cenas reutilizáveis e preserva os controles existentes. A fronteira de persistência permite substituir arquivos por outro repositório. A fase atual inclui o formato portátil e o esquema inicial para PostgreSQL.

[Arquitetura](ARCHITECTURE.md) · [Conteúdo](FASE_5.md) · [Persistência](PERSISTENCE.md)
