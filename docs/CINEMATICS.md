# Cinemáticas nativas

A campanha continua usando sua própria `Camera3D`, figurina, luz e `Tween` ao abrir as páginas cinemáticas. Fechar a página devolve a câmera e interrompe o efeito. Em solo, a aproximação de miniboss ou boss da Etapa 10 pode enquadrar brevemente jogador e alvo sem bloquear movimento. **Esc** encerra o enquadramento. As preferências de movimento controlam essa abertura e os tremores.

O catálogo da expansão tem 11 tipos de plano e gatilhos de abertura, região, cidade, campanha, descoberta e mudança de fase. Os 20 capítulos têm instrumentos e objetos de cena próprios. Os gestos de conversa, escolha, escolta, resgate e conclusão usam animação nativa, retornam ao repouso ao pular e usam as testemunhas existentes. O primeiro encontro usa a própria Iara do Vale. [Expansão](REPERTORIES.md) [Campanha](../world/campaign/cinematic.gd) · [Câmera de jogo](../client/follow_camera.gd)

O capítulo 20 e os três epílogos têm uma aproximação do objeto de cena, seguida de aberturas próprias com cor, tempo, enquadramento e legenda. [Capturas e verificação](PROMPT_23_FECHAMENTO.md)
