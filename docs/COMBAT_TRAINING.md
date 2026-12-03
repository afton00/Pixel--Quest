# Treino no Vale do Despertar

No pátio do Vale, abra o livro de combate com **P**, entre em **Treino** e inicie um exercício. Todas as classes podem usar o disparo de treino com **X**, defender com **K** ou clique direito e aparar com **H**. O boneco permite ensaiar ações úteis nas expedições, como escolher a distância de um disparo e reagir ao aviso de um ataque.

## Física do disparo

O objetivo é relacionar a distância percorrida, o tempo de voo e a velocidade média em linha reta. O exercício usa metros, segundos e divisão. O jogador prevê como o tempo de voo vai mudar e testa a previsão com o mesmo projétil em duas distâncias. Ele aponta para o boneco e dispara uma vez de perto, com até 3 m de trajeto, e outra de mais longe, com pelo menos 5 m. As medidas vão do lançamento até o impacto.

O servidor mede os disparos e o retorno mostra a divisão da distância pelo tempo em m/s. Um erro de mira sugere alinhar o personagem e liberar o trajeto. Um acerto na faixa intermediária orienta o jogador a ajustar a distância. Um acerto em cada faixa comprova a execução do exercício. O projétil do treino segue um modelo simplificado de velocidade constante e trajetória horizontal. Uma revisão futura pode pedir uma previsão numérica para uma nova distância e a comparação com a medida. [OpenStax, velocidade média](https://openstax.org/books/physics/pages/2-2-speed-and-velocity)

## Dano em porcentagem

O objetivo é calcular uma redução relativa ao valor inicial. O exercício usa subtração, divisão, multiplicação por 100 e a unidade de pontos de vida (PV). O jogador encara o boneco, segura a defesa e espera o golpe anunciado. O retorno compara o dano inteiro com o dano após a defesa e mostra quantos PV foram poupados. Se um golpe de 20 PV for reduzido a 6 PV, os 14 PV poupados correspondem a 70% do valor inicial. A porcentagem exibida é arredondada ao inteiro mais próximo.

Um golpe sem defesa orienta a encarar o boneco e manter a defesa durante o aviso. Um aparo orienta a repetir com defesa contínua para medir uma redução parcial. Um golpe com redução confirmada pelo servidor comprova a aplicação da defesa no exercício. Uma revisão futura pode comparar duas reduções com danos iniciais diferentes e pedir a justificativa do denominador. [OpenStax, redução percentual](https://openstax.org/books/prealgebra-2e/pages/6-2-solve-general-applications-of-percent)

## Tática do aparo

O objetivo é usar um sinal do ambiente para decidir quando agir. O jogador precisa localizar o boneco e reconhecer o aviso do ataque. De perto e de frente, ele acompanha o aviso e aciona o aparo perto do fim. O servidor confirma o aparo dentro da janela de reação e o retorno informa o dano evitado. Uma defesa contínua ou um golpe recebido orienta outra tentativa com atenção ao fim do aviso. Um aparo bem-sucedido comprova a resposta ao sinal naquele exercício. Uma revisão futura pode alterar o ritmo ou o sinal de aviso e pedir que o jogador adapte a reação.

## Registro

Os objetivos `combat_flight`, `combat_mitigation` e `combat_tactics` são registrados com a irrigação antes da leitura do progresso. Evidências, tentativas e feedback são gravados no registro pedagógico do personagem. Ao retomar o exercício de física, a distância que já consta no registro continua válida. As evidências descrevem o desempenho observado no pátio e a conclusão aparece no livro de combate. XP, talentos e nível de combate têm sua própria progressão.

O teste headless do registro pedagógico é `godot --headless --path . --script tests/combat_training_02.gd`.
