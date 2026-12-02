# Estado do projeto · 0.2.0

## Validado

- Menu com criação, seleção e arquivo local de personagens. Dois clientes conectaram pelo menu e receberam os apelidos e kits escolhidos.
- Iara oferece a missão de irrigação. O servidor valida o aceite, o reparo e a entrega. O diário acompanha os objetivos. A recompensa é individual e a trilha é compartilhada.
- **25/25 verificações de regressão**, **25/25 verificações da Fase 2** e **20/20 verificações com dois clientes ENet**. O teste local inclui a defesa contra o golpe da Sentinela, o gasto de mana, o talento e a troca das malhas de equipamento.
- Câmera e HUD verificadas no executável do Godot. [Quadros e comparação visual](FASE_2.md)

## Implementado

- Protagonista modular, Iara e Sentinela em GLB original. Materiais pixelados, contorno de malha, água animada e animações articuladas.
- Nova câmera ortográfica, pátio melhorado, banda inferior com atributos, minimapa, retratos, diário, habilidades, equipamento, talento e mensagens rápidas.
- Ataque básico, defesa, corrida, esquiva e selo. O alvo de treino e a Sentinela coexistem. O aviso no chão precede o dano da criatura.
- Irrigação em duas calibrações, aceite e registro no Arquivo com feedback pedagógico.

## Parcial e futuro

- O servidor aceita conexões em loopback. Os testes cobrem dois clientes. Contas, hospedagem pública e testes de carga estão em fases futuras.
- O menu guarda apelidos e kits iniciais. Missão, XP, talento e troca de kit em jogo duram uma sessão. Uma bolsa geral de itens e a persistência de progresso ainda são futuras.
- A IA da única criatura é estacionária. Ficam planejados vizinhos e diálogos adicionais, IA de patrulha, equipamentos mais variados, animação esquelética, masmorra e missões que exijam cooperação.
- A plataforma verificada foi Linux em Godot. Desempenho em GPU física e demais plataformas permanece sem medição.

[Relatório da Fase 2](FASE_2.md) · [Arquitetura](ARCHITECTURE.md) · [Ferramentas](TOOLS_INVENTORY.md) · [Roadmap](ROADMAP.md)
