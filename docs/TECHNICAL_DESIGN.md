# Fundação jogável

O primeiro marco usa Godot 4.7, GDScript tipado, renderizador Compatibility e uma cena principal executável diretamente. Uma sessão sem argumentos permite explorar e testar o ciclo de aprendizagem. Os argumentos dedicados habilitam um servidor sem interface e clientes reais, usando ENet no loopback.

## Implementação e validação

1. Exercitar a cena pelo ponto de entrada normal e testar movimento, colisão, câmera e combate.
2. Modelar o reparo da irrigação como duas calibrações de vazão. Testar orçamento, distribuição desigual, conclusão e retorno após erro.
3. Replicar movimento a partir de entradas validadas pelo servidor. Testar dois clientes em processos independentes, sincronização e remoção de um desconectado.
4. Registrar controles, decisões e lacunas. Executar novamente os testes e verificar os arquivos entregues.

As posições são simuladas no servidor. O alvo de treino e a abertura da trilha são compartilhados. O servidor mantém progresso pedagógico individual por sessão, valida a distância até a comporta e confirma a vazão antes de liberar a trilha. O cenário usa geometria, materiais e sinalização originais.
