# Clash of Humans — Guia completo

Roguelike 2D com dois amigos jogáveis: Cavaleiro (corpo a corpo, mais vida) e Mago (projétil, mais rápido).

## Como abrir o projeto no Godot
1. Instale o **Godot 4.7** (godotengine.org).
2. No Godot, clique em **Importar** e escolha o arquivo `project.godot` desta pasta.
3. Aperte **F5** para rodar e **clique na área do jogo**.
4. Se as teclas não funcionarem, ligue o botão **Entrada** na barra de cima da janela do jogo.

## Controles
| Ação | Teclas |
|---|---|
| Começar | Enter ou clique |
| Mover | WASD ou setas |
| Atacar (mira no mouse, 360º; segure para atacar em sequência) | Clique esquerdo |
| Habilidade especial | Clique direito |
| Esquivar | Shift |
| Trocar personagem | Espaço |
| Poção de vida (cura quem tiver menos vida) | Q |
| Pergaminho (magia na tela toda) | F |
| Comprar poção (30 ouro) | R |
| Falar com a Mercadora (abrir a Loja) | E |
| Árvore de Habilidades | T (ou Tab) |
| Forma do herói: Berserk, Raio ou Oni (Cavaleiro); Dragão, Necromante ou Tempo (Mago) | C |
| Parry (Samurai Shogun) | Shift na hora do golpe |
| Pacto de Vínculo | V |
| Pausar (continuar, como jogar, bestiário, wiki, recomeçar, menu, sair) | Esc ou P |
| Recomeçar (após cair/vencer) | Enter |

## Como se joga
- São **25 salas**. Cada sala tem uma leva de inimigos; quando todos caem, aparece um **baú** e o **portal** no topo da sala abre.
- Salas **5, 10, 15, 20 e 25** têm chefe. Vencer a sala 25 = vitória.
- Inimigos ficam mais fortes a cada sala. Goblin (rápido), Slime (lento), Esqueleto (sala 2+), Orc (sala 3+, forte).
- Habilidades: Cavaleiro gira a espada e acerta todos em volta; Mago solta 10 bolas de fogo em círculo.
- Derrotar inimigos dá **XP** (sobe de nível: mais vida e dano) e **ouro** (compra poções). Às vezes cai poção.
- **Baú**: item com raridade Comum, Raro, Épico ou Lendário (Espada = dano, Armadura = vida, Botas = velocidade, Amuleto = recarga da habilidade, Poções). Baú de chefe tende a ser melhor.
- Se um amigo cair, o outro assume; o caído levanta com 25% de vida na sala seguinte.

## Itens (ícones em `assets/source/items_sheet.webp`, feitos pelo usuário)
| Item | Onde aparece | Efeito |
|---|---|---|
| Moeda | todo inimigo | +1 a +3 ouro |
| Monte de ouro | orc (15%), esqueleto (5%), chefe | +20 ouro |
| Saco de ouro | baú do chefe | +60 ouro |
| Poção de vida (vermelha) | 5% dos inimigos, loja (R) | guarda no inventário; Q cura 40% de quem tiver menos vida |
| Poção de mana (azul) | 6% | recarrega a habilidade especial na hora |
| Poção de vigor (verde) | 4% | 10 s: golpes envenenam e anda 30% mais rápido |
| Carne | 12% | cura 12% na hora |
| Pergaminho | 2%, baús | guarda; F fere e paralisa todos os inimigos por 2 s |
| Gema roxa | orc (5%), chefe | +2 de dano permanente para os dois |
| Chave dourada | chefe | abre o baú trancado da sala do chefe |
| Espada | baú | Cavaleiro: +dano e +alcance |
| Escudo | baú | menos dano recebido e chance de bloquear |
| Anel de Safira | baú | Mago ataca mais rápido; habilidade recarrega antes |
| Capuz Arcano | baú | Mago: +dano e bola de fogo explode em área |
| Grimório | baú (mais raro) | +20% de XP, giro maior e mais bolas de fogo na habilidade |

O ouro cresce 7% a cada sala (sala 10 dá cerca de 1,6x; sala 20, 2,3x), mas os preços da Loja e da poção não mudam: no fim do jogo sobra mais para comprar.

A força de cada equipamento depende da raridade (Comum 1x, Raro 1.6x, Épico 2.4x, Lendário 3.5x). O baú do chefe é sempre Épico ou melhor.

## Ato 2 — O Abismo (salas 11 a 20)
Depois da sala 10 o jogo continua com uma sala mais fria e 4 inimigos complexos (sprites em `assets/source/elite_sheet.webp`).
Cada um pede que você troque entre Cavaleiro e Mago:

| Inimigo | Como funciona | Como vencer |
|---|---|---|
| Espectro de Gelo | Fica longe e atira gelo: congela 1 s e deixa lento por 2 s. Tem escudo de gelo (barra azul). | Fogo do Mago derrete o escudo 8x mais rápido que a espada; depois o Cavaleiro termina. Esquive dos tiros. |
| Xamã Goblin | Fica na retaguarda, invoca goblins pequenos e cura os outros inimigos (anel verde). | Mago acerta de longe; ou Cavaleiro abre caminho. Mate ele primeiro. |
| Gárgula de Pedra | Voa e mergulha no jogador; às vezes pousa e vira estátua (imune, regenera). | No ar, a espada dá metade do dano: use o Mago. Estátua: só o Cavaleiro quebra (3 golpes, ou 1 giro) e ela fica vulnerável. |
| Cavaleiro Corrompido | Escudo de frente (arco cinza) bloqueia a espada; vira devagar. Às vezes ativa barreira roxa que reflete magia em dobro. | Mago ou ataque pelas costas contra o escudo; barreira roxa: troque para o Cavaleiro (3 golpes ou 1 giro quebram). |

Chefes: Orc Brutal nas salas 5, 10 e 15; **Rei Corrompido** (Cavaleiro Corrompido gigante) na sala 20.

## Ato 3 — Terras Congeladas (salas 21 a 25)
Depois do Rei Corrompido o jogo continua por mais 5 salas de neve, e a vitória agora é na **sala 25**.
Tudo que dá para ajustar fica em **`scripts/act3_data.gd`** (quantidade, intervalo, limite na tela, velocidade e
mistura de inimigos de cada sala; vida/dano/velocidade de cada inimigo; todos os números das IAs; neve).

- **Cenário**: ruínas congeladas vistas de cima (`assets/source/room3_gen.png` → `assets/sprites/room3.png`),
  com neve caindo e um leve tom frio por cima.
- **Progressão**: sala 21 = 22 inimigos (até 7 na tela) → sala 24 = 30 inimigos (até 9), nascendo mais rápido e
  andando até 15% mais rápido. Sala 25 = chefe + lobos.
- **Sprites**: gerados no estilo do orc (`assets/source/wolf_gen.png`, `golem_gen.png`, `queen_gen.png`) e recortados
  para `assets/sprites/enemies/<tipo>/` com `ONLY_ACT3=1` no script de recorte.

| Inimigo | Como funciona | Como vencer |
|---|---|---|
| Espectro de Gelo (volta) | Tiros que congelam e deixam lento; escudo de gelo | Fogo do Mago derrete o escudo |
| **Lobo de Gelo** | Muito rápido: rodeia pelos lados (cada lobo para um lado), se agacha piscando e dá um bote mirando onde você vai estar. Desvia de 35% das bolas de fogo | Espada (não erra); esquive no piscar |
| **Golem de Gelo** | Tanque lento; perto de você soca o chão: círculo azul enche em 1 s e quem estiver dentro leva dano e fica lento | Saia do círculo; fogo +40%, espada só 70% |
| **Rainha da Nevasca** (chefe, sala 25) | **3 barras de vida** (fases). Protegida por **Joias de Gelo**. Leque de gelo, chama 2 lobos, nevasca (círculos que congelam, o 1º em cima de você) — cada fase com mais tiros, mais círculos e mais rápida | Quebre as joias, ataque na janela, saia dos círculos |
| **Joia de Gelo** | Enquanto existir uma, a Rainha não leva NENHUM dano (raio de gelo liga as duas). Fica parada e atira lascas que deixam lento | Espada estilhaça; fogo só 60% |

### A luta final (sala 25)
1. A Rainha começa **imune**, com 3 joias em volta. Quebre todas.
2. Sem joias ela fica **vulnerável** por uma janela (16 s na barra 1, 13 s na 2, 10 s na 3). Quando acaba, **2–3 joias voltam**.
3. **Sem hit kill**: um golpe nunca passa de uma barra para a outra. Ao zerar uma barra ela troca de fase
   (2,5 s imune) e invoca **mais joias** (3 → 4 → 5).
4. A barra no topo mostra "Barra X/3", três losangos com as barras restantes e se ela está IMUNE ou VULNERÁVEL (com o tempo).

**Inimigos ELITE**: na sala 25, **40%** dos inimigos (não todos) nascem Elite — 2,2x vida, 1,4x dano, 20% mais rápidos,
maiores, com aura roxa e losango em cima; dão o dobro de XP e ouro. Chance por sala em `elite_chance` (act3_data.gd).
Sprite das joias: `assets/source/jewel_gen.png` (inteira e rachada — aparece rachada abaixo de metade da vida).

## Ilha Celestial e Loja da Mercadora (arte em `assets/source/shop_island.webp`, `merchant_sheet2.png` e `shop_sheet.png`)
Depois das salas **3, 5, 6, 9, 10, 12, 15 e 18** (a cada 3 salas e depois de cada chefe), o portal leva à **Ilha Celestial**:
uma sala de descanso sem inimigos (a ilha flutuante inteira). Ao chegar, os dois recuperam **30% da vida**.
A Mercadora fica atrás do balcão da ilha (poses animadas da linha 3 da folha). O santuário de pedra embaixo é o portal
para a próxima sala. Chegue perto da Mercadora e aperte **E**: o jogo pausa e abre a Loja com **3 ou 4 melhorias
sorteadas** entre as que você ainda não tem. Ao comprar aparece o selo "Upgrade Level Up" e o item é carimbado **SOLD OUT**.
O que for comprado fica ativo **até o fim da partida** (aparece em ícones pequenos no canto superior direito).
Preços e textos ficam em `scripts/game_data.gd`.

| Melhoria | Preço | Efeito |
|---|---|---|
| Onda de Choque (seta dupla) | 140 | Trocar de herói solta uma onda que empurra e fere quem está em volta (a cada 1,2 s) |
| Escudo Azul | 120 | Ao trocar para o Mago: 3 s invulnerável (recarrega em 8 s) |
| Espada Vampira (espada com sangue) | 160 | Cavaleiro em campo cura um pouco a cada inimigo derrotado |
| Espada de Luz | 190 | O giro do Cavaleiro (clique direito) também dispara um corte de energia que atravessa inimigos |
| Fogo Triplo (mão e fogo) | 190 | Ataque do Mago solta 3 bolas de fogo em leque |
| Mana do Aprendiz (mago azul) | 120 | Com o Cavaleiro em campo, a habilidade especial recarrega 2x mais rápido |
| Ímã de Moedas | 70 | Moedas e itens voam até você de qualquer lugar da sala |
| Amuleto de Asa | 220 | Segunda Chance: o herói que cair volta na hora com 50% da vida (1 uso, depois pode comprar de novo) |
| Armadura de Espinhos | 140 | Cavaleiro devolve 20% do dano corpo a corpo para quem bateu |
| Bota Rápida | 110 | Os dois andam 20% mais rápido |

### Melhorias pós-sala 10 (acumulam níveis)
Aparecem na Loja depois da sala 10 (até 2 por visita, junto com as outras). Cada uma pode ser comprada de novo
em visitas seguintes para subir de nível; o preço sobe a cada nível. O cartão mostra "Nível 2/3", e o ícone no
canto da tela mostra o número do nível. Tudo fica em `scripts/game_data.gd` (`values` = números **por nível**,
`max_level`, `price_step`, `min_room`): para balancear, basta mudar ali.

| Melhoria | Preço (nível 1) | Níveis | Efeito por nível |
|---|---|---|---|
| Projétil Ricochete (Mago) | 180 | 3 | Bola de fogo quica para outro inimigo perto (+1 salto; cada salto -20% de dano) |
| Orbe Orbital | 170 | 3 | +1 orbe girando no herói ativo: fere ao encostar e destrói tiros de gelo |
| Cadência Alta | 160 | 2 | Ataca/atira 35% mais rápido, com 10% menos dano por golpe |
| Saque e Juros | 150 | 3 | +25% de ouro nos drops; ao limpar a sala, rende 5% do ouro guardado (até 40) |
| Escudo que Regenera | 180 | 3 | Escudo de 15% da vida (anel ciano); recarrega após 4 s sem levar dano |
| Sinergia na Troca | 200 | 2 | Trocar para o Mago solta uma rajada de fogo; toda troca dá 3 s de +15% de velocidade e dano |

## Árvore de Habilidades (camada de RPG) — tecla T
Arte: ícones em `assets/source/skill_icons_gen.png` e fundo em `skill_tree_bg_gen.png` (gerados para o jogo),
recortados para `assets/sprites/skills/` pelo script de recorte (`ONLY_SKILLS=1`).

- **Pontos**: 1 ao começar e +1 a cada nível. A árvore é da partida (recomeça a cada run — base roguelike).
- **Rede conectada**: só dá para aprender um nó **ligado** a outro já aprendido (cada árvore tem sua raiz; ex.: "Juramento de Aço" e
  "Centelha Arcana"). As ligações são os pré-requisitos; o centro liga os dois ramos.
- **Dados modulares** em `scripts/skill_tree_data.gd`: cada nó tem `branch`, `kind` (minor/notable/keystone), `pos`,
  `icon`, `max` (ranks), `cost` e `effects` (bônus **por rank**). As ligações ficam em `EDGES`. O jogo soma os efeitos
  em `skill_stats` e lê com `_sk("chave")`.
- **Tela**: fundo estrelado (azul = Cavaleiro, fogo = Mago, dourado = centro); ligações acendem quando as duas pontas
  estão aprendidas, nós disponíveis pulsam, cartão com descrição ao passar o mouse, clique para aprender.

| Região | Nós | Destaque |
|---|---|---|
| Cavaleiro: Aço | Juramento de Aço, Lâmina Afiada, Pele de Ferro, Alcance Longo, Fúria Crescente, Postura Firme, Sede de Sangue | **Modo Berserk** (C): 8 s de +45% dano, +30% ataque, +15% velocidade, mas recebe +30% de dano. Liga sozinho abaixo de 35% de vida. Recarga 25 s |
| Mago: Fogo | Centelha Arcana, Chama Intensa, Barreira Arcana, Explosão Ampla, Mente Veloz, Rajada Arcana, Sopro Ardente | **Forma Dragão** (C): 8 s com bolas de fogo enormes, +45% de dano, explosão maior, asas de fogo; Sopro Ardente faz queimar. Recarga 25 s |
| Conexão e Sacrifício | Elo dos Amigos (quem está fora de campo se cura), Eco da Troca (trocar adianta a habilidade), Sacrifício de Sangue (-20% vida máx, +25% dano), Sacrifício Arcano (habilidade 40% mais lenta, +20% dano) | **Pacto de Vínculo** (V): o parceiro fora de campo sacrifica metade da vida atual e o herói ativo ganha 8 s de +70% dano, +30% velocidade e -35% de dano recebido. Recarga 40 s |

No canto inferior esquerdo aparecem as habilidades C e V liberadas, com a recarga, e o aviso de pontos para gastar.

### Árvores sorteadas por run
A cada run sai **uma árvore por herói** (9 combinações): Aço, Tempestade ou Samurai Shogun + Fogo, Necromante ou Cronomante. O centro é sempre o mesmo.

| Árvore nova | Nós | Destaque |
|---|---|---|
| Cavaleiro: Tempestade | Pacto da Tempestade, Passos de Relâmpago, Lâmina Voltaica, Pulso Veloz, Arco Elétrico, Sobrecarga, Trovão Encarnado | **Forma de Raio** (C): 8 s, +40% de velocidade, dano em quem encostar. Os nós trocam vida máxima por velocidade e choque |
| Mago: Necromante | Sussurro das Trevas, Magia Profana, Dreno Vital, Exército do Túmulo, Praga Sombria, Colheita de Almas, Senhor do Sepulcro | **Necromante das Trevas** (C): 12 s, dreno em dobro, recruta 1 a 3 monstros mortos por você nesta run (chefes e joias não) |

- **Juramento Cruzado** (centro, precisa das duas raízes): Aço dá defesa ao Mago; Tempestade dá arco elétrico à magia;
  Fogo faz a espada queimar; Necromante faz a espada drenar.
- **Reset**: 3 por run (devolve os pontos) + 1 "resetar e sortear" (devolve e muda a combinação). Só com a sala limpa,
  na Ilha ou antes do primeiro abate. As recargas continuam e a porcentagem de vida se mantém (reset não cura).
- Choque e aliados respeitam a imunidade da Rainha, a estátua e a barreira.
- Os aliados não têm barra de vida: lutam até o tempo acabar e somem na troca de sala.
- **Arte**: desenhada por código em `tools/draw_skill_sprites.gd` (nada baixado). Rodar esse script recria
  `assets/sprites/skills/storm`, `necro` e `alt`.

### Samurai Shogun e Cronomante
| Árvore | Nós | Destaque |
|---|---|---|
| Cavaleiro: Samurai Shogun | Caminho do Shogun, Fio da Katana, Mãos Rápidas, Troca Iaijutsu, Contra-ataque, Postura do Shogun, Ira do Oni | **Shogun Oni** (C): 7 s sem levar dano, devolve 100% dele; combo de corte largo, investida e pisão; especial com 3 ondas |
| Mago: Cronomante | Relógio Arcano, Areia Densa, Ponteiro Veloz, Troca Temporal, Estase Temporal, Ritmo Distorcido, Eco do Passado | **Passo Temporal** (C): 9 s; o ataque vira teleporte até o mouse, com dano no caminho e na chegada |

**Regra do Shift no Samurai** (recarga de 4 s):
1. Golpe, bote, tiro ou círculo chegando em até 0,35 s: Parry na hora (anula, interrompe, fere e atordoa).
2. Parado e com a Postura do Shogun: postura. No começo é Parry perfeito; depois reduz 70% do dano.
3. Senão: esquiva normal. Um golpe que pegar durante a esquiva também vira Parry.

**Tempo:** inimigo lento anda, prepara golpe e ataca em câmera lenta. Chefes recebem metade da lentidão e um terço da
estase. A Rainha nunca para, e a janela das joias corre em tempo real.

**Sinergias:** Juramento Cruzado (Shogun: Parry adianta as recargas do Mago; Tempo: espada +30% em quem está lento) e
**Instante Perfeito**, nó que só existe com Shogun + Cronomante (janela +50%, punição +60%, Parry para o tempo em volta,
reflexo do Oni paralisa).

**Arte:** desenhada por código em `tools/draw_time_shogun_sprites.gd` (`chrono`, `temporal`, `shogun`, `oni`).

## Menu de pausa: Como jogar, Bestiário e Wiki de itens
- **Como jogar**: objetivo, controles, heróis, dicas e a Loja.
- **Bestiário**: os 8 inimigos e os 2 chefes, com o que fazem e como vencer.
- **Wiki de itens**: os 16 itens e as 10 melhorias da Loja, com o efeito de cada um.
- O que você ainda não encontrou aparece como **???** com a silhueta. As descobertas ficam salvas no PC
  (`%APPDATA%\Godot\app_userdata\Clash of Humans\wiki.cfg`) e continuam de uma partida para outra.

## Estado atual (o que já funciona)
- Tela inicial com título (fonte Constantia do Windows), heróis e painel de controles; telas de derrota e vitória.
- Personagem sempre olha para o mouse; sprites alinhados pelos pés (não "pulam" ao virar).
- Monstros animados (parado, andando, atacando). Antes de golpear eles param e piscam: dá tempo de esquivar.
- Inimigos derrubam moedas, corações (curam 15%) e às vezes poções; os itens são puxados quando você chega perto e somem depois de 20 s (piscam antes).
- Barra de vida dos dois heróis no topo (arte feita pelo usuário em `assets/source/hud_bar.png`): cada lado esvazia em direção ao retrato, mostra a vida em números, o herói ativo tem anel dourado e o caído fica com um X.
- Barra de vida estilizada nos inimigos (aparece ao levar dano, com a parte "fantasma" do dano recente) e no chefe.
- Efeitos sonoros gerados por código (`scripts/sfx.gd`): golpe, fogo, acerto, moeda, cura, nível, baú, portal, esquiva, morte.
- Cavaleiro e mago com sprites (parado, andando, ataque, dano, caído) e habilidade especial.
- 4 tipos de inimigo com atributos próprios + chefe; números de dano na tela.
- Salas em sequência com portal, baús, itens de raridade, XP/nível, ouro e poções.
- Teste automático (`tools/smoke_test.gd`) joga as 25 salas sozinho e confirma que não há erros.

## Estrutura
- `project.godot`: configuração
- `scenes/main.tscn`: cena principal
- `scripts/game.gd`: toda a lógica (movimento, combate, inimigos, desenho, HUD)
- `scripts/game_data.gd`: preços e textos da Loja, da Wiki, do Bestiário e do "Como jogar"
- `scripts/skill_tree_data.gd`: dados das árvores; `scripts/skill_forms.gd`: Raio, Necromante e aliados; `scripts/tree_chrono.gd`: Cronomante; `scripts/tree_shogun.gd`: Samurai e Oni; `scripts/skill_tree_ui.gd`: tela da árvore
- `scripts/shop_ui.gd`: tela da Loja; `scripts/info_panel.gd`: páginas do menu de pausa
- `assets/source/`: imagens originais geradas (alta resolução, fundo magenta)
- `assets/sprites/`: sprites recortados que o jogo usa
- `tools/extract_generated.gd`: recorta `assets/source` para `assets/sprites`.
  Rodar: `godot --headless --path "<esta pasta>" --script res://tools/extract_generated.gd`

## Como a arte foi feita
Imagens geradas pela ferramenta de imagens (Canva) a partir das referências, exportadas em 2720 px,
com o fundo magenta removido pelo script de recorte.

- `tools/smoke_test.gd`: teste automático das 25 salas (`LOADOUT=shogun,chrono` força as árvores).
- `tools/time_shogun_test.gd`: Parry e Oni contra cada tipo de ataque, lentidão, estase e teleporte.
- `tools/skill_test.gd`: teste das árvores, do reset e das formas. Rodar igual ao de cima, trocando o nome do script.
  Rodar: `godot --headless --fixed-fps 60 --path "<esta pasta>" --script res://tools/smoke_test.gd`

## Ideias para depois
1. Música de fundo.
2. Fundos de sala variados (caverna, masmorra) e obstáculos.
3. Inimigos que atacam à distância (esqueleto arqueiro) e sprite próprio para o chefe.
4. Separar `Player`, `Enemy` e `Projectile` em cenas próprias (código mais organizado).

## Atenção
O cavaleiro lembra o personagem "Pekka" de outro jogo, e "Clash" é marca de outra empresa.
Para publicar, vale um design e um nome mais originais.
