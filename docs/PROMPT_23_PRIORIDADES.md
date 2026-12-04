# Prompt 23 · três validações prioritárias

## Desempenho, perfis gráficos e áudio

O benchmark executa quatro cenas durante 15 segundos por perfil no modo de demonstração. São três minutos de amostragem, além das transições. Inclui Vale à noite, Floresta com chuva, Cisterna e uma arena com doze avisos sobrepostos. O JSON contém FPS, p50, p95, p99, maior intervalo de quadro, chamadas de desenho e memória monitorada pelo Godot. Os quadros foram capturados em 1280 × 800 com OpenGL Compatibility e Mesa llvmpipe. O comparativo em software ajuda a localizar os cenários mais pesados. A calibração dos perfis e a medição prolongada em GPU física seguem abertas.

Os oito sons de combate passaram nas 16 verificações de duração, presença de sinal e ausência de saturação no mixer digital. Os picos ficaram aproximadamente entre −18 e −16 dBFS. O ambiente usa a saída de áudio Dummy e não expõe uma saída física para teste de audição.

Para repetir em uma máquina de teste com GPU e áudio, registre o modelo do adaptador e da saída usada. A opção `--exigir-hardware` recusa os renderizadores de software conhecidos e o áudio Dummy. O log do driver, a captura digital e a audição física são evidências complementares.

```sh
godot --path . --resolution 1280x800 --script tests/prompt23_performance.gd -- --exigir-hardware --segundos=300 --output=/tmp/nexoria-gpu
godot --path . --script tests/prompt23_audio_mixer.gd -- --output=/tmp/nexoria-audio
```

## Rede

O ensaio usa servidor, cliente principal, observador tardio e uma nova sessão do observador após a saída. Cada cliente usa o protocolo ENet do jogo e recebe o disparo e o anel autoritativos. O retransmissor aplica atraso, jitter e perda de datagramas em ambos os sentidos na mesma máquina.

| Perfil solicitado | Desvio de relógio entre clientes após a correção | Verificações |
| --- | --- | --- |
| 90 ms por sentido, jitter de ±15 ms e 4% de probabilidade de perda | 3 ms, com RTT medido de 186 e 173 ms | 27/27 |
| 150 ms por sentido, jitter de ±30 ms e 6% de probabilidade de perda | 27 ms, com RTT medido de 373 e 301 ms | 27/27 |

Nos dois perfis passaram a entrada tardia, a reconexão na mesma arena, o lançamento e contato do projétil, a área do anel e o clima observado de neblina. A primeira execução, antes do ajuste, distinguiu um relógio defasado na chegada de um observador. O cliente e o servidor agora medem o tempo de ida e volta para ancorar o relógio do mundo. As assinaturas RPC continuam as mesmas e a extensão é anunciada no estado do mundo.

O teste de duas expedições em WSS local passou 63/63 verificações. A validação em redes independentes exige um servidor de teste alcançável e um cliente em outra rede. A conexão externa pode seguir o roteiro com WSS do relatório. [Roteiro de rede externa](PROMPT_23_VALIDACAO.md)

```sh
python3 tests/run_prompt23_network.py --output /tmp/nexoria-rede --server-port 18431 --port 18432
python3 tests/run_prompt23_network.py --output /tmp/nexoria-rede-intensa --server-port 18433 --port 18434 --ms 150 --jitter 30 --loss .06 --seed 31
```

## Participantes

A bancada, a demonstração e a interface passaram nas suítes automáticas da Academia (348/348), do Prompt 23 (253/253 e 39/39) e da interface (32/32). Há uma captura técnica com os doze avisos sobrepostos em cada perfil e com movimento reduzido. O roteiro com jogadores e turma registra execução sem ajuda, leitura de áreas de perigo, previsão científica e transferência para outro problema. Ele está pronto para uma sessão com participantes. [Roteiro para jogadores e turma](PROMPT_23_ENSAIO_PARTICIPANTES.md)
