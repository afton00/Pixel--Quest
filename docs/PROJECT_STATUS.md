# Estado do projeto · 0.3.0

## Validado

- Personagens criados ou selecionados pelo menu, missão individual de Iara, diário, combate e equipamento intercambiável.
- A Vigília dos Dois Sinos exige dois personagens em placas distintas durante três segundos. O teste de rede confirma contagem interrompida ao sair da placa e recompensa individual dos participantes.
- Progresso, calibração das vazões, XP, kit e talento recuperados ao reabrir uma partida ou reiniciar o servidor. Personagens da versão 0.2 foram migrados mantendo seu apelido e kit.
- Skeleton3D do protagonista, pernas com poses articuladas e Sentinela móvel, com simulação de patrulha, perseguição e ataque no servidor.
- Regressões locais, integração ENet e TLS, oito clientes simulados e execução gráfica documentados. [Resultados da Fase 3](FASE_3.md)

## Em evolução

- A conexão remota privada por WSS valida certificados e foi testada em loopback. Implantação e ensaios pela internet ainda estão pendentes. As chaves locais identificam perfis. Contas com recuperação de acesso ficam para uma etapa seguinte.
- O modo solo e cada servidor mantêm registros independentes. Migração de progresso entre servidores e sincronização de conta entre dispositivos ficam para uma etapa seguinte.
- A avaliação gráfica ocorreu em Mesa llvmpipe. Uma GPU física compatível é necessária para medir a fluidez em hardware.
- Mais NPCs, classes, inventário de itens, primeira masmorra e expansão do mundo seguem no roadmap.

[Estado visual da Fase 2](FASE_2.md) · [Arquitetura](ARCHITECTURE.md) · [Roadmap](ROADMAP.md)
