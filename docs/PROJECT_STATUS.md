# Estado do projeto · Fase 05 sobre 0.5.0

## Jogável

- Criação e seleção de personagem, dois kits visuais intercambiáveis, golpe, defesa, corrida, esquiva, selo e talento.
- Irrigação com Iara, cartografia com Miro, diário e coleta de folhas com Ayla. A irrigação salva tentativas, feedback e o domínio verificado nas duas calibrações.
- Vigília dos Dois Sinos em dupla e Cisterna das Marés em solo ou cooperativo, com guardiões, válvulas, chefe e tesouro.
- Bolsa por ID, slots, atributos de equipamento e compatibilidade com os saves da 0.5.0. O menu mantém a cópia e recuperação criptografadas.
- ENet em loopback e WSS/TLS privado com autoridade de servidor. O limite da sessão permanece em 12 clientes.
- Pixel Art 3D do Vale e da Cisterna, 24 famílias de textura, três perfis gráficos e HUD nativa com cenas reutilizáveis.

## Execução verificada

| Ensaio | Resultado |
| --- | --- |
| Jogabilidade e Fases 2, 3 e 4 | 95/95 verificações |
| Pixel Art 3D | 24 famílias, zero falhas |
| Regressões da Fase 05 | 60/60 verificações |
| Sessão ENet e sessão WSS | 37/37 verificações em cada transporte, incluindo reconexão e bloqueio de sessão duplicada |
| Cisterna por WSS | 21/21 verificações, com dois clientes |
| Carga ENet local | 12 clientes, 72/72 amostras de movimento, convergência entre 160 e 1.161 ms neste ensaio |
| Interoperabilidade ENet e WSS | 37/37 em cada uma das quatro combinações, alternando a 0.5.0 entre o servidor e os dois clientes |

O teste de carga da linha de base 0.5.0 teve uma execução com 70/72 amostras e saída 1. Um ensaio misto WSS com servidor 0.5.0 falhou na confirmação da vazão antes da rodada que passou. Os números da Fase 05 descrevem o ensaio executado com Godot 4.7.2 em loopback. As capturas dos três perfis, do Vale, da Cisterna e dos painéis de bolsa e irrigação foram geradas com Compatibility, Mesa llvmpipe, em 1280×800. A GPU física e conexões entre redes independentes ainda precisam ser medidas.

## Limites atuais

O catálogo de missões foi exercitado com 500 definições sintéticas. As regiões jogáveis são o Vale e a Cisterna. A seleção de novas classes e especializações pelo cliente, a replicação por área de interesse e a distribuição por vários processos são evoluções posteriores. O jogo ainda grava em arquivos. A proposta PostgreSQL inclui contrato, documento JSON validado e DDL preparada, que ainda precisa ser executada em um banco.

[Detalhes da Fase 05](FASE_5.md) · [Arquitetura](ARCHITECTURE.md) · [Roadmap](ROADMAP.md) · [Auditoria visual da 0.5.0](ART_AUDIT_PIXEL_STYLE.md)
