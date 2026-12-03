# Rotinas e inteligência dos NPCs · Etapa 07/15

Cada assentamento monta sua população quando entra no carregador de regiões. Os moradores usam a malha `NavigationRegion3D` das ruas da Etapa 06. Os destinos vêm de portas de lotes, da praça e de estações de trabalho associadas ao ofício. O `NavigationAgent3D` propõe os pontos do percurso. O `CharacterBody3D` desloca a cápsula contra a geometria estática.

## Agenda e decisões

| Período de referência | Intenção | Local ou comportamento |
| --- | --- | --- |
| 23h–6h | Dormir | Residência, com pose de repouso. |
| 6h–6h33 | Acordar | Casa e reação de despertar. |
| 6h33–8h06 | Sair de casa e caminhar | Trajeto até o lote de trabalho. |
| 8h06–11h30 | Trabalhar ou fazer vigília | Estação do ofício, ferramenta e animação correspondentes. |
| 11h30–14h21 | Mercado e conversa | Banca e pontos de reunião na praça. |
| 14h21–18h12 | Estudar e trabalhar | Biblioteca, escola ou área de ofício. |
| 18h12–21h06 | Descansar e encontrar aliados | Área cívica e pontos compartilhados entre moradores. |
| 21h06–23h | Voltar para casa | Percurso até a porta e entrada no interior. |

O dia equivale a doze minutos reais. O turno precoce adianta uma hora. O turno noturno desloca os compromissos em dez horas. Chuva intensa leva moradores acordados ao abrigo. O calendário continua na Galeria Cristalina, onde a iluminação e o clima são subterrâneos. Um alerta regional de combate prioriza corrida ao abrigo durante cinco segundos. Celina muda a agenda após reabrir o Arquivo. Moradores em conversa próxima voltam-se para o interlocutor e retomam o percurso ao fechar a conversa.

O agente caminha pelo exterior. A entrada em uma construção acontece junto à porta, com a mesma separação vertical usada pelos interiores da Etapa 06. Em salas, os moradores ocupam posições de atividade e ficam disponíveis à conversa. As cápsulas recebem colisão do cenário. Jogadores e outros moradores podem passar pelo mesmo corredor sem bloquear a entrada.

## Movimento e aparência

O rig tem quadril, tronco, cabeça, braços, pernas e ferramenta articulados. A passada avança pela distância realmente percorrida. A fase de apoio compensa o deslocamento do corpo e a fase de balanço levanta o pé. O repertório inclui repouso, caminhada, corrida, conversa, gesto, trabalho, leitura, escrita, fabricação, coleta, alimentação, reação, descanso, sono e pose de vigília. Vigias são personagens civis e reagem ao perigo pelo mesmo sistema de abrigo.

O servidor executa decisões, navegação e interações. A decisão recorre a cada 370 ms. O movimento para fora de 29 m no plano das ruas em relação a todos os jogadores. Clientes montam os modelos até 19 m do observador e liberam o rig acima de 26 m. O carregador remove população e navegação quando a cidade descarrega.

## Sessão

A capacidade urbana dos moradores usa o comando 195 de `receive_action`. O envio usa o RPC existente `apply_bag`. A cada 250 ms, o servidor pode enviar registros próximos em grupos de sete números por morador, com código, posição, orientação, estado e velocidade. Quadros idênticos são omitidos entre os reenviados periódicos. Clientes interpolam as posições e executam a animação local. A lógica de interesse considera o plano da cidade para reconhecer moradores de um interior antes de entrar nele.

Cada jogador conserva seu diálogo, diário, recompensas e confiança. As decisões sobre economia, missões e observações exigem proximidade e estágio válido. Os testes de dois clientes validam a travessia, os resultados de uma bancada, o recebimento privado do selo e a restauração após reinício.

[Catálogo de moradores](NPC_CATALOG.md) · [Contratos de diálogo](DIALOGUE_SYSTEM.md) · [Resultados de teste](PROJECT_STATUS.md)
