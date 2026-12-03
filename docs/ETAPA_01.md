# Etapa 01/14 · Arquitetura, fundação e escalabilidade

A revisão tomou como base o Prompt Super Mestre V1, em especial as seções 7, 14, 17, 18, 19, 22, 24 e 25. A `main` oficial consultada estava em `a0913eb` (0.5.0). O trabalho continuou a partir de `349e597`, a Fase 05 local que já separava os domínios e criava os catálogos. A referência PixShard foi consultada para preservar a direção de arte e a apresentação do projeto. [Referência pública](https://pixshard.com/?lang=pt)

## Entrega

| Área | Mudança validada nesta etapa |
| --- | --- |
| Regiões | Gerenciador de residência e sinais de montagem e remoção. O servidor prepara o destino antes de aceitar a viagem. O cliente prepara a área do personagem local a partir do snapshot. Vale e Cisterna mantêm residência. |
| Catálogos | Auditoria dos dados reais de itens, classes, habilidades, talentos, missões, regiões e portais, com validação de IDs e referências cruzadas. |
| Rede | A conexão pendente reserva vaga. O servidor cria o personagem após validar a credencial e a configuração do perfil. Recepção dos snapshots valida tipo, tamanho e valores antes de aplicar estado. |
| Encontros | As fases da Cisterna têm nomes no código. Eventos de combate e cenas continuam a usar os valores esperados pelo protocolo. |
| Persistência | O adaptador de arquivos distingue ausência, corrupção e versão incompatível. Gravações preservam arquivos inválidos e restringem o acesso ao arquivo final em sistemas Unix. O exportador é local e tem modo de pré-verificação. |
| Aprendizagem | A regressão verifica que concluir as calibrações registra domínio sem conceder XP na operação educacional. A recompensa narrativa ocorre na etapa de missão correspondente. |

O teste de regiões registra vinte cenas sintéticas e verifica a montagem sob demanda, a ocupação simultânea, a viagem pela sessão e a descarga quando a área fica vazia. Vale e Cisterna são regiões jogáveis. Os vinte mapas de produção, a carga assíncrona, a distribuição por processos, replicação por interesse e persistência de entidades dos mapas são etapas posteriores. Em regiões descarregáveis, os dados duráveis devem pertencer ao domínio de progresso. A cena pode ser recriada ao voltar.

## Verificar

Execute o importador e os comandos de teste do README. `tests/step_one.gd` roda a auditoria de catálogos, valida a residência de regiões, exercita admissão e snapshots e cobre o exportador e o progresso pedagógico. O harness de rede também aceita diretórios separados para executar clientes e servidor de revisões diferentes.

[Arquitetura](ARCHITECTURE.md) · [Comandos](../README.md#testes) · [Resultados](PROJECT_STATUS.md) · [Migração](PERSISTENCE.md) · [Descoberta de ferramentas](TOOLS_INVENTORY.md)
