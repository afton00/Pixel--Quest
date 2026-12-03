# Combate de Nexoria

A Etapa 02 acrescenta três classes ao protótipo Pixel Art 3D. O repertório usa ataques comprometidos por alcance e tempo, avisos no chão e papéis que se complementam em PvE. A referência de leitura visual foi o PixShard. Os efeitos, as armas provisórias e as regras pertencem a Nexoria. [Referência pública](https://pixshard.com/?lang=pt)

## Comandos e leitura

| Controle | Resultado |
| --- | --- |
| P | Abre classes, talentos e atividades do pátio. Escolha a classe de um personagem legado perto do alvo de treino. |
| 1–6 | Ativa a habilidade da posição correspondente. A barra mostra a disponibilidade e a recarga. |
| J ou clique primário | Inicia a sequência básica. Guardião usa espada, Explorador dispara flecha e Arcanista conjura uma centelha. |
| G pressionado e solto | Prepara e libera um ataque carregado. A carga eleva dano e alcance e reduz a velocidade durante a preparação. |
| K ou clique secundário | Mantém guarda. A guarda avançada considera a direção de onde vem o ataque e consome energia. |
| H | Abre uma janela curta de aparo. Um aparo frontal bem-sucedido libera a resposta do próximo ataque básico. |
| Espaço | Esquiva básica. Salto Evasivo e Investida têm seus próprios deslocamentos. |
| X | Dispara o projétil do treino de física no pátio, disponível para todos os personagens. |

Os kits legados retêm os comandos anteriores. A seleção avançada acontece uma vez por personagem. A progressão salva a classe, os talentos e a especialização. [Classes](CLASS_DESIGN.md)

## Simulação

- As sequências básicas encadeiam três passos dentro da janela de combo. O terceiro garante crítico. Outros golpes podem critar com a probabilidade da classe, e talentos alteram parâmetros como dano, alcance e custo.
- Projéteis se deslocam ao longo do tempo. A varredura considera obstáculos e contatos em ordem de distância. Flecha Perfurante pode atingir múltiplos inimigos. Golpes corpo a corpo e áreas verificam alcance, direção ou área e linha de visão conforme a habilidade.
- A Sentinela é fraca contra fogo e resiste a dano físico. O Guardião das Marés é fraco contra eletricidade e resiste ao gelo. Queimadura causa dano periódico. Congelamento e atordoamento atrasam a ação do alvo. Lentidão reduz movimento ou ritmo do encontro. O chefe tem duração de controle reduzida.
- Impacto de Escudo e Contra-Ataque têm janelas reativas. Fortaleza Ancestral invoca um selo temporário que cura e protege aliados próximos. Barreira Arcana protege o grupo pela duração do efeito. A Sentinela acumula ameaça de dano e da ajuda do grupo. Cura efetiva ou proteção que reduz um golpe em outro jogador pode registrar contribuição ao encontro ativo da Cisterna.
- Avisos no chão antecedem ataques dos inimigos e o golpe pedagógico do boneco. Rastros, impactos, partículas, linhas elementais e números de dano usam a apresentação Pixel Art local. Jogadores PvE próximos recebem os mesmos eventos relevantes. [Habilidades](ABILITY_CATALOG.md) · [Treino](COMBAT_TRAINING.md)

## Autoridade

O cliente envia a intenção. O servidor confere peer admitido, classe, slot, recursos, recargas e condições. Colisões, dano, estados, contribuição à Cisterna e XP continuam decididos pela autoridade. A extensão reaproveita o RPC legado de ação e negocia os pacotes privados de HUD e efeitos pela mesma fronteira RPC. Clientes anteriores continuam jogando com o protocolo original. Os pacotes opcionais de classe, interface e efeitos são enviados aos clientes que anunciam suporte à extensão.

O treino separa a aprendizagem da progressão de combate. As evidências vêm do voo medido, da mitigação realizada e do aparo no tempo certo. A conclusão de um exercício não concede XP. [Desenho dos exercícios](COMBAT_TRAINING.md)
