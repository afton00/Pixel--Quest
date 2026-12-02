# Fase 4 · A Cisterna das Marés

## Campanha jogável

1. Fale com Iara e restaure a irrigação para abrir o portão do Arquivo.
2. Procure Miro perto da trilha norte. Use a carta e o minimapa para registrar a ponte oeste, a colina leste e o marco norte. Ao voltar, receba a Carta do Vale e 25 XP.
3. Colha Folhas de Bruma perto das barracas. Ayla explica seu uso. Na bolsa, cada folha recupera 20 PV.
4. Use a entrada da Cisterna depois do portão. Derrote os guardiões e abra as válvulas. Em dupla, cada pessoa opera uma válvula e permanece perto dela até a outra ativar. Em solo, acione uma de cada vez.
5. Observe o chão. O chefe alterna aviso circular e corredores em cruz. Quem participa pode abrir o tesouro e receber 80 XP e o Amuleto das Marés uma vez. O amuleto pode ser equipado pela bolsa.

A Sala do Guardião abre com o circuito e reinicia depois que a Cisterna fica vazia. O servidor decide a proximidade de interação, o dano, a fase do encontro e os prêmios de cada jogador. A bolsa, os marcos e o amuleto fazem parte do salvamento. Personagens da versão 0.3 mantêm o que já tinham e começam a expansão no primeiro objetivo.

## Perfis recuperáveis

No menu, selecione um personagem e escolha **Salvar cópia do personagem**. O arquivo criptografado inclui a chave do personagem e o progresso solo existente. O jogo gera um código aleatório. Guarde arquivo e código separados. Em outro computador, use **Recuperar personagem**, selecione o arquivo e informe o código.

O menu preserva salvamentos locais que já existem e mescla a identidade sem duplicar uma vaga. Para recuperar o progresso de rede, use o mesmo endereço do servidor original. O servidor mantém a sua própria gravação. Códigos e cópias ficam sob controle do jogador. Essa forma de recuperação funciona com os dois arquivos sob sua guarda. Recuperação central ou por e-mail fica fora deste marco.

## Conexão e implantação

O menu aceita endereços `wss://` e valida o certificado. O servidor padrão continua local. A versão aceita até 12 conexões por sessão. A configuração da sessão privada está no [README](../README.md).

O ensaio de TLS pelo adaptador privado elimina a dependência de loopback, dentro do mesmo ambiente. Validar duas redes independentes exige um servidor alcançável de ambas e dois clientes fora deste ambiente. O Cloud atual oferece uma porta HTTP protegida para prévias, sem endereço público de jogo configurado.

## Renderização e testes

O ambiente oferece Mesa llvmpipe. A opção `--require-hardware` do benchmark identificou a ausência de GPU física. As capturas foram produzidas no motor com renderização por software.

| Teste | Resultado na versão 0.5.0 |
| --- | --- |
| `tests/phase_four.gd` | 33/33 verificações de cartografia, bolsa, cura, masmorra, prêmio e restauração |
| `tests/run_network.sh` | ENet e WSS em loopback, 37/37 verificações em cada transporte, incluindo retorno e duplicata |
| `tests/run_cistern.sh` pelo adaptador privado | 10/10 no lado oeste e 11/11 no lado leste, com WSS/TLS e dois clientes |
| `tests/run_load.sh` | Duas rodadas com 12 clientes e 72/72 movimentos confirmados pelo servidor em cada rodada |

A primeira repetição de carga oscilou com o percurso diagonal do pátio e amostragem em um único instante. A validação final usa um trecho desimpedido e mede o deslocamento no eixo pedido com os snapshots autoritativos. Os 12 clientes se viram e cada um confirmou as seis mudanças de posição nas duas rodadas finais.

[Vale e Cisterna renovados](ART_AUDIT_PIXEL_STYLE.md) · [Estado de implementação](PROJECT_STATUS.md)
