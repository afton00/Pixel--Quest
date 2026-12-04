# Validação do Prompt 23

A revisão foi verificada no Godot 4.7.2 em Linux. O motor usou OpenGL Compatibility com Mesa llvmpipe. As capturas foram geradas pelo Godot. A base usada nos 20 comparativos foi a Etapa 10, commit `3cff433`.

| Ensaio | Resultado |
| --- | --- |
| Novas armas, clipes, objetos cinematográficos e gesto das testemunhas | 47/47 em headless e 61/61 com 14 capturas nativas |
| Criaturas | 595/595, com todos os 112 rigs e suas bibliotecas de clipe |
| Campanha, expedições e repertórios | 769/769, 91/91 e 483/483 |
| Campanha e expedições nos três perfis gráficos | 19/19 e 12/12 |
| Expedições em dois clientes e recuperação após reinício | 63/63 por transporte, ENet e WSS locais |
| Comparativos | 19 temas com roteiro e câmeras equivalentes, mais o tema 20 com duas sessões reais gravadas |

Os arquivos `antes.avi` e `depois.avi` contêm 380 quadros a 12 FPS em cada revisão. A duração é de 31,67 segundos. Os dois arquivos `*-dupla.avi` registram a sessão real com os mesmos perfis e posições iniciais, após a admissão. O arquivo MP4 reúne os temas lado a lado. Os quadros PNG são capturas do renderizador do Godot.

A rodada prioritária acrescentou áudio no mixer, medição em quatro cenas por perfil, rede com perda e atraso simulados e um roteiro para avaliação humana. [Ensaios prioritários](PROMPT_23_PRIORIDADES.md)

## Validações que exigem outro ambiente

O executor atual não tem dispositivo DRM nem GPU NVIDIA expostos ao processo. O renderizador informou Mesa llvmpipe. Use os três ensaios gráficos seguintes em uma máquina com GPU física e guarde os logs com o nome do adaptador, dados de quadro e resolução. Os logs em software ficam nas evidências desta entrega.

```sh
godot --path . --audio-driver Dummy --resolution 1280x800 --script tests/prompt23_animacoes_finais.gd -- --capturas=/tmp/nexoria-animacoes
godot --path . --audio-driver Dummy --resolution 1280x800 --script tests/campaign_view_09.gd -- --capturas=/tmp/nexoria-campanha
godot --path . --audio-driver Dummy --resolution 1280x800 --script tests/dungeon_view_10.gd -- --capturas=/tmp/nexoria-masmorras
```

O teste em rede externa precisa de um servidor de teste alcançável e de um cliente em outra rede. O ambiente atual ofereceu uma única máquina e nenhuma contraparte externa autorizada. O roteiro de gravação pode ser executado com o servidor, o observador e o cliente em máquinas independentes. O WSS valida o certificado do host da sessão. Use um diretório novo para a conta sintética do ensaio. [Configuração de sessão privada](../README.md#sessão-privada-com-tls)

```sh
godot --headless --path . --script tools/animation_validation/capture_duo.gd -- --server --bind=0.0.0.0 --port=7450 --tls-cert=/caminho/cadeia.pem --tls-key=/caminho/chave.pem --save-dir=/caminho/progresso-teste
godot --headless --path . --script tools/animation_validation/capture_duo.gd -- --join --remote=wss://nexoria.exemplo:7450
godot --path . --audio-driver Dummy --script tools/animation_validation/capture_duo.gd -- --join --observer --remote=wss://nexoria.exemplo:7450 --output=/tmp/nexoria-dupla.png
```

O observador registra dois avatares aceitos na mesma sessão e o deslocamento do companheiro recebido pela rede. As expedições locais testam, adicionalmente, o isolamento de instâncias, a autoria de ações e a recuperação de progresso. A classificação integral do prompt usa a matriz de requisitos e as pendências documentadas. [Matriz das 60 seções](PROMPT_23.md)
