extends RefCounted
## Textos e tabelas do jogo: upgrades da Loja, Wiki de itens, Bestiário e "Como jogar".
## Fica separado do game.gd para ser fácil de editar (preços, descrições...).

# ---------------- Loja da Mercadora Celestial ----------------
# Ícones em assets/sprites/shop/icons/<id>.png. Upgrades comprados duram até o fim da partida.
#
# Campos de cada upgrade (todos opcionais, menos name/price/hero/desc):
#   min_room   — só aparece na Loja depois desta sala (padrão 0 = desde o começo)
#   max_level  — quantas vezes dá para comprar (stacking entre fases). Padrão 1.
#   price_step — quanto o preço sobe a cada nível já comprado (0.6 = +60% por nível)
#   values     — números do efeito, POR NÍVEL. O jogo lê com game._upv(id, "chave"),
#                que já multiplica pelo nível comprado. Mexa aqui para balancear.
const UPGRADE_ORDER := ["up_shock", "up_shield", "up_vamp", "up_slash", "up_triple",
	"up_mana", "up_magnet", "up_wing", "up_thorns", "up_boots",
	# Pós-sala 10 (Ato 2): acumulam níveis
	"up_ricochet", "up_orbit", "up_cadence", "up_interest", "up_regen", "up_synergy"]
const LATE_GAME_ROOM := 10
const UPGRADES := {
	# ---------- Pós-sala 10 (podem ser compradas mais de uma vez) ----------
	"up_ricochet": {"name": "Projétil Ricochete", "price": 180, "hero": "Mago",
		"min_room": LATE_GAME_ROOM, "max_level": 3, "price_step": 0.6,
		"values": {"bounces": 1, "range": 260.0},
		"desc": "A bola de fogo do Mago quica para outro inimigo perto (+1 salto por nível)."},
	"up_orbit": {"name": "Orbe Orbital", "price": 170, "hero": "Dupla",
		"min_room": LATE_GAME_ROOM, "max_level": 3, "price_step": 0.6,
		"values": {"orbs": 1, "damage_mult": 0.35},
		"desc": "Orbe gira em volta do herói: fere quem encosta e destrói tiros de gelo (+1 por nível)."},
	"up_cadence": {"name": "Cadência Alta", "price": 160, "hero": "Dupla",
		"min_room": LATE_GAME_ROOM, "max_level": 2, "price_step": 0.7,
		"values": {"speed": 0.35, "damage_cut": 0.10},
		"desc": "Ataca e atira 35% mais rápido, com 10% menos dano por golpe."},
	"up_interest": {"name": "Saque e Juros", "price": 150, "hero": "Dupla",
		"min_room": LATE_GAME_ROOM, "max_level": 3, "price_step": 0.5,
		"values": {"gold": 0.25, "interest": 0.05, "interest_cap": 40},
		"desc": "+25% de ouro nos drops e juros de 5% do ouro guardado ao limpar a sala."},
	"up_regen": {"name": "Escudo que Regenera", "price": 180, "hero": "Dupla",
		"min_room": LATE_GAME_ROOM, "max_level": 3, "price_step": 0.6,
		"values": {"capacity": 0.15},
		"desc": "Escudo de 15% da vida por nível. Recarrega após 4 s sem levar dano."},
	"up_synergy": {"name": "Sinergia na Troca", "price": 200, "hero": "Dupla",
		"min_room": LATE_GAME_ROOM, "max_level": 2, "price_step": 0.7,
		"values": {"volley": 4, "buff": 0.15},
		"desc": "Trocar para o Mago solta uma rajada de fogo. Cada troca: 3 s de +15% de velocidade e dano."},
	# ---------- Desde o começo (compra única) ----------
	"up_shock": {"name": "Onda de Choque", "price": 140, "hero": "Dupla",
		"desc": "Ao trocar de herói (Espaço), solta uma onda que empurra e fere os inimigos em volta."},
	"up_shield": {"name": "Escudo Azul", "price": 120, "hero": "Mago",
		"desc": "Ao trocar para o Mago, ele fica 3 s invulnerável (recarrega em 8 s)."},
	"up_vamp": {"name": "Espada Vampira", "price": 160, "hero": "Cavaleiro",
		"desc": "Cada inimigo derrotado com o Cavaleiro em campo cura um pouco da vida dele."},
	"up_slash": {"name": "Espada de Luz", "price": 190, "hero": "Cavaleiro",
		"desc": "O giro do Cavaleiro (clique direito) também dispara um corte de energia na direção do mouse."},
	"up_triple": {"name": "Fogo Triplo", "price": 190, "hero": "Mago",
		"desc": "O ataque do Mago solta 3 bolas de fogo em leque."},
	"up_mana": {"name": "Mana do Aprendiz", "price": 120, "hero": "Mago",
		"desc": "Enquanto o Cavaleiro está em campo, a habilidade especial recarrega 2x mais rápido."},
	"up_magnet": {"name": "Ímã de Moedas", "price": 70, "hero": "Dupla",
		"desc": "Moedas e itens no chão voam até você de qualquer lugar da sala."},
	"up_wing": {"name": "Amuleto de Asa", "price": 220, "hero": "Dupla",
		"desc": "Segunda Chance: se um herói cair, ele volta na hora com 50% da vida (1 uso)."},
	"up_thorns": {"name": "Armadura de Espinhos", "price": 140, "hero": "Cavaleiro",
		"desc": "O Cavaleiro devolve 20% do dano corpo a corpo que recebe para quem bateu."},
	"up_boots": {"name": "Bota Rápida", "price": 110, "hero": "Dupla",
		"desc": "Os dois heróis andam 20% mais rápido."},
}

const MERCHANT_LINES := [
	"Bem-vindos, viajantes! Moedas brilhantes, poderes celestiais!",
	"Escolham com sabedoria... o Abismo não perdoa.",
	"Hmm, sinto cheiro de ouro nessas bolsas!",
	"Cada asa minha guarda um segredo. Querem comprar um?",
]
const MERCHANT_THANKS := ["Ótima escolha!", "Que a luz guie seus golpes!", "Negócio fechado!", "Vocês vão longe!"]
const MERCHANT_POOR := "Ah... falta ouro, querido. Volte com a bolsa cheia!"

# ---------------- Wiki de itens ----------------
const ITEM_INFO := {
	"potion_red": ["Poção de Vida", "Vai para o inventário. Aperte Q para curar 40% da vida de quem estiver mais ferido. R compra uma por 30 de ouro."],
	"potion_blue": ["Poção de Mana", "Recarrega a habilidade especial (clique direito) na hora."],
	"potion_green": ["Poção de Vigor", "Por 10 s: seus golpes envenenam e você anda 30% mais rápido (aura verde)."],
	"meat": ["Carne", "Cura 12% da vida do herói que está em campo."],
	"coin": ["Moeda", "Vale de 1 a 3 de ouro (mais nas salas avançadas). Cai de todo inimigo."],
	"gold_pile": ["Pilha de Ouro", "+20 de ouro (mais nas salas avançadas). Cai de orcs, esqueletos e chefes."],
	"gold_sack": ["Saco de Ouro", "+60 de ouro (mais nas salas avançadas). Vem no baú do chefe."],
	"gem": ["Gema Roxa", "+2 de dano para os dois heróis até o fim da partida. Cai de chefes e, às vezes, de orcs."],
	"key": ["Chave do Chefe", "Cai do chefe. Abre o baú trancado da sala dele (sempre Épico ou melhor)."],
	"chest": ["Baú", "Aparece quando a sala fica limpa. Dá um equipamento com raridade e espalha ouro."],
	"scroll": ["Pergaminho", "Aperte F: chuva de meteoros na tela toda — dano puro em todos e paralisa por 2 s."],
	"sword": ["Espada", "Equipamento. Cavaleiro: mais dano e golpe mais longo. Raridade maior = mais forte."],
	"shield": ["Escudo", "Equipamento. Menos dano recebido e chance de bloquear golpes."],
	"ring": ["Anel de Safira", "Equipamento. Mago ataca mais rápido e a habilidade recarrega antes."],
	"hood": ["Capuz Arcano", "Equipamento. Mago: mais dano e a bola de fogo explode em área."],
	"grimoire": ["Grimório", "Equipamento. Mais XP e habilidades especiais mais fortes."],
}
const ITEM_WIKI_ORDER := ["coin", "gold_pile", "gold_sack", "potion_red", "potion_blue", "potion_green",
	"meat", "scroll", "gem", "key", "chest", "sword", "shield", "ring", "hood", "grimoire"]

# ---------------- Bestiário ----------------
# [nome, o que faz, como vencer]
const ENEMY_INFO := {
	"goblin": ["Goblin", "Pequeno e rápido, ataca em bando.", "Qualquer herói resolve. Cuidado para não ser cercado."],
	"slime": ["Slime", "Lento, mas aguenta bastante.", "Ataque e se afaste; o Mago vence sem levar dano."],
	"skeleton": ["Esqueleto", "Golpe forte e vida média. Pode deixar pilha de ouro.", "Espere ele piscar (preparando o golpe) e esquive com Shift."],
	"orc": ["Orc", "Muito forte e resistente. Às vezes deixa gema.", "Use o giro do Cavaleiro e esquive dos golpes."],
	"wraith": ["Espectro de Gelo", "Atira gelo: congela 1 s e deixa lento 2 s. Tem escudo de gelo (barra azul).", "O fogo do Mago derrete o escudo 8x mais rápido. Depois o Cavaleiro termina."],
	"shaman": ["Xamã Goblin", "Fica atrás, invoca goblins e cura os outros inimigos (anel verde).", "Mate ele primeiro! O Mago alcança de longe."],
	"gargoyle": ["Gárgula de Pedra", "Voa e mergulha em você. Ao pousar vira estátua: imune e se cura.", "Só a espada trinca a estátua (3 golpes ou 1 giro); depois ela fica vulnerável."],
	"void": ["Cavaleiro Corrompido", "Escudo bloqueia golpes de frente. A barreira roxa devolve magia em dobro.", "Ataque pelas costas ou com magia; barreira ligada = troque para o Cavaleiro e quebre."],
	"boss_orc": ["Orc Brutal (chefe)", "Chefe das salas 5, 10 e 15. Gigante e chama goblins.", "Mantenha distância com o Mago e use o giro quando ele estiver preparando o golpe."],
	"boss_void": ["Rei Corrompido (chefe)", "Sala 20. Um Cavaleiro Corrompido gigante, com escudo e barreira.", "Alterne os heróis: Cavaleiro quebra a barreira, Mago queima pelas costas."],
	"wolf": ["Lobo de Gelo", "Ato 3. Muito rápido: rodeia você pelos lados, se agacha piscando e dá um bote. Desvia de bolas de fogo.", "Use a espada (não erra). Esquive (Shift) quando ele piscar."],
	"golem": ["Golem de Gelo", "Ato 3. Lento e muito resistente. Perto de você, soca o chão: um círculo azul mostra onde vai bater e deixa lento.", "Saia do círculo antes de encher. O fogo do Mago causa +40%; a espada só 70%."],
	"jewel": ["Joia de Gelo", "Sala 25. Protege a Rainha: enquanto houver uma joia, ela não leva dano (raio de gelo liga as duas). Atira lascas que deixam lento.", "A espada estilhaça; o fogo só causa 60%. Quebre todas para abrir a janela de ataque."],
	"boss_queen": ["Rainha da Nevasca (chefe final)", "Sala 25. TRÊS barras de vida: um golpe nunca passa de uma barra para a outra. Protegida por Joias de Gelo, que voltam a cada fase e quando a janela de ataque acaba. Leque de gelo, lobos e nevasca que congela, mais fortes a cada fase.", "Quebre as joias (Cavaleiro), depois ataque com tudo antes que voltem. Saia dos círculos azuis."],
}
const BESTIARY_ORDER := ["goblin", "slime", "skeleton", "orc", "wraith", "shaman", "gargoyle", "void", "wolf", "golem", "jewel", "boss_orc", "boss_void", "boss_queen"]

# ---------------- Como jogar ----------------
const HOW_TO_PLAY := """OBJETIVO
Atravessem as 25 salas com o Cavaleiro e o Mago. Limpe cada sala, abra o baú e entre no portal no topo. As salas 5, 10, 15, 20 e 25 têm chefes.

CONTROLES
WASD — mover    •    Clique esquerdo — atacar (mira no mouse)    •    Clique direito — habilidade especial
Shift — esquivar (Samurai: Parry)    •    Espaço — trocar de herói    •    Q — poção    •    R — comprar poção    •    F — pergaminho
E — falar com a Mercadora    •    T — Árvore de Habilidades    •    C — forma do herói    •    V — Pacto de Vínculo    •    Esc — pausar

OS HERÓIS
Cavaleiro: muita vida, espada em arco. Especial: giro que acerta todos em volta (golpe forte).
Mago: menos vida, bolas de fogo de longe. Especial: explosão de fogo em círculo.
Se um cair, o outro assume. Quem caiu levanta na próxima sala com 25% da vida.

DICAS
• Inimigos piscam antes de bater: é a hora de esquivar.
• No Ato 2 (sala 11+) cada inimigo pede um herói diferente — veja o Bestiário.
• No Ato 3 (sala 21+, neve) fique de olho nos círculos azuis no chão: quando enchem, batem.
• Itens caídos somem depois de um tempo, exceto chave e gema.

ÁRVORE DE HABILIDADES (T)
Cada nível dá 1 ponto. A cada run o jogo sorteia uma árvore por herói:
• Cavaleiro de Aço (resistência, Berserk), da Tempestade (velocidade e choque em troca de vida, Forma de Raio) ou Samurai Shogun (Parry, forma Oni que reflete 100% do dano).
  Parry: aperte Shift quando o golpe estiver chegando (o inimigo pisca, o círculo enche, o tiro chega perto). Recarga de 4 s. Com a Postura, Shift parado defende.
• Mago do Fogo (área, Forma Dragão), Necromante (dreno, recruta de 1 a 3 monstros que você matou) ou Cronomante (lentidão, estase, teleporte com dano).
  Samurai + Cronomante libera o nó Instante Perfeito: Parry mais fácil e mais forte contra quem está lento ou parado.
O centro liga os dois lados com sacrifícios, o Pacto de Vínculo e o Juramento Cruzado. Só dá para aprender um nó ligado a outro que você já tem.
Reset: 3 vezes por run devolve os pontos, e 1 vez devolve e sorteia outras árvores. Só com a sala limpa, na Ilha ou antes do primeiro abate.

A LOJA
Depois de algumas salas, a Mercadora Celestial aparece com sua barraca. Chegue perto e aperte E. Ela oferece 3 ou 4 melhorias por visita; o que você comprar fica ativo até o fim da partida."""
