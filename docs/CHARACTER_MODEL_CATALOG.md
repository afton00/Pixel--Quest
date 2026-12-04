# Catálogo de modelos de personagens

| ID de classe | Montagem de apresentação | Leitura em movimento |
| --- | --- | --- |
| `guardian` | Kit modular, ombreira assimétrica, espada e escudo | Guarda e cortes em arco |
| `explorer` | Kit modular, camada de couro, aljava e arco | Preparo, mira e disparo |
| `arcanist` | Kit modular, estola e cajado | Conjuração e recuperação |
| `alchemist` | Frascos no traje e arma do catálogo | Postura e ações de classe existentes |
| `duelist` | Corpo estreito e faixa diagonal | Estocadas e deslocamento existentes |
| `artificer` | Corpo reforçado e encaixes de ferramentas | Ações de mecanismo existentes |
| `druid` | Folhas no tórax e estrutura de madeira | Poses de natureza existentes |
| `chronomancer` | Placas ciano e emblema radial | Poses temporais existentes |
| `sentinel` | Ombros largos e proteção de metal | Postura defensiva existente |
| `astral_weaver` | Corpo alongado e emblema cristalino | Poses astrais existentes |

As sete classes adicionais reaproveitam os corpos, as famílias de arma e as poses implantados no Prompt 23. As peças montadas por `class_body.gd` agora compartilham o chanfro. Retrabalhe cada silhueta separadamente após validar o encaixe de todos os equipamentos e as opções de corpo. [Definições das classes](../characters/progression/catalog.tres)

Os três atores narrativos do Vale usam os campos de apresentação de `campaign_people`. A galeria e o gerador de retratos leem esses mesmos campos. A lista de moradores por região continua no bloco `residents`, com o catálogo de rotinas e diálogos. [Catálogo de NPCs](NPC_CATALOG.md)

Para regenerar os três retratos em uma janela:

```sh
godot --path . --script tools/character_showcase/capture_portraits.gd -- --output=/tmp/nexoria-retratos
```

Confira o enquadramento e copie os PNGs aprovados para `assets/ui/chronicle/`.
