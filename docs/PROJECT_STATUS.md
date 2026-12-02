# Estado do projeto · 0.5.0

## Jogável

- Criação e seleção de personagem, dois kits intercambiáveis, combate, defesa, corrida, esquiva, selo e talento.
- Irrigação com Iara e cartografia com Miro, diário, 25 XP e Carta do Vale. Ayla orienta a coleta e o uso de folhas de cura.
- Vigília dos Dois Sinos em dupla e Cisterna das Marés em modo solo ou cooperativo. A masmorra contém duas válvulas, vigias, Guardião com avisos e tesouro de 80 XP e amuleto.
- Progresso, vazões, XP, talento, bolsa, coleção de folhas, amuleto e equipamento persistem por personagem e modo. Cópia criptografada do personagem e restauração por código disponíveis no menu.
- ENet local e WSS/TLS privado com autoridade de servidor. O menu aceita endereço WSS e a sessão permite 12 clientes.
- Pixel Art 3D no Vale e na Cisterna, 24 famílias de textura, malhas e materiais originais, três perfis, contornos, água e vegetação animadas, efeitos de combate e HUD em resolução nativa.

## Verificação

- 95 verificações de jogabilidade, progressão, animação, combate e campanha em quatro suítes locais. Teste visual separado para os perfis, as texturas e a visibilidade de região. [Auditoria e capturas](ART_AUDIT_PIXEL_STYLE.md)
- A Cisterna e a trilha cooperativa têm testes de rede com dois clientes. O teste de carga cobre 12 clientes. [Campanha e testes de integração](FASE_4.md)

## Pendências

- Implantação em host público, acesso testado entre redes independentes e recuperação por conta central. O jogo oferece sessão privada com WSS e recuperação por arquivo local.
- Benchmark e avaliação de 60 FPS em GPU física. O motor foi executado com Compatibility em Mesa llvmpipe.
- Novos biomas, chefes, habilidades e melhorias de animação onde o conteúdo futuro exigir. O Vale e a Cisterna são as regiões jogáveis desta entrega.

[Arquitetura](ARCHITECTURE.md) · [Direção de arte](ART_DIRECTION.md) · [Roadmap](ROADMAP.md)
