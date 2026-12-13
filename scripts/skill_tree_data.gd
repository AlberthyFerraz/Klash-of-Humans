extends RefCounted
## Árvore de Habilidades (camada de RPG) — só DADOS, para balancear sem mexer no jogo.
##
## Como funciona:
##  - Cada nível que a dupla sobe dá 1 ponto (e a partida começa com 1).
##  - Um nó só pode ser comprado se for uma RAIZ ou estiver LIGADO (em EDGES) a um nó já comprado.
##    Ou seja: as conexões são os pré-requisitos, como numa rede/constelação.
##  - Cada run sorteia UMA árvore por herói (TREES, no fim do arquivo). O centro é sempre o mesmo.
##  - "needs_both_roots" (opcional): só compra com as duas raízes da run aprendidas.
##  - Efeitos só da Tempestade: knight_speed, shock_dmg, arc_jumps, arc_dmg, storm_contact, storm_time.
##  - Efeitos só do Necromante: drain, ally_power, shadow_dot, soul_heal, recruit_min, necro_time.
##  - Efeitos só do Cronomante: slow_power, cdr, swap_stasis, stasis, tempo, echo, unlock_chrono.
##  - Efeitos só do Shogun: unlock_parry, parry_cd, iai, riposte, stance, oni_dmg, oni_time, unlock_oni.
##  - moment: Instante Perfeito (só Shogun + Cronomante).
##  - cross: Juramento Cruzado. unlock_storm / unlock_necro: formas da tecla C.
##  - "effects": bônus POR RANK. O jogo soma tudo em game.skill_stats[chave].
##  - A árvore é da partida (base roguelike): começa vazia a cada nova partida.
##
## Chaves de efeito que o game.gd entende:
##   knight_dmg, mage_dmg, all_dmg   -> +% de dano (0.08 = +8%)
##   knight_hp, mage_hp, max_hp      -> +% de vida máxima (negativo = sacrifício)
##   knight_aspd, mage_aspd          -> +% de velocidade de ataque
##   knight_armor                    -> % de dano a menos no Cavaleiro
##   knight_reach                    -> + pixels de alcance da espada
##   mage_splash                     -> + raio da explosão da bola de fogo
##   mage_volley                     -> + bolas de fogo na explosão especial do Mago
##   special_cd                      -> +% no tempo de recarga da habilidade (positivo = mais lenta)
##   bench_regen                     -> % da vida por segundo que o herói FORA de campo recupera
##   swap_refund                     -> segundos tirados da recarga da habilidade ao trocar
##   unlock_berserk / unlock_dragon / unlock_pact -> liberam as habilidades ativas (C e V)
##   berserk_heal                    -> vida que o Cavaleiro recupera por abate durante o Berserk
##   dragon_burn                     -> a bola de fogo da Forma Dragão queima (dano por segundo)

const START_POINTS := 1
const POINTS_PER_LEVEL := 1

# Ícones: assets/sprites/skills/icon_<n>.png (folha 4x3 gerada para o jogo)
#  0 espada  1 escudo  2 coração  3 berserk  4 bola de fogo  5 explosão
#  6 projéteis  7 dragão  8 vínculo  9 sangue  10 cristal rachado  11 pacto

# Regiões (para desenhar e para as cores)
const BRANCHES := {
	"knight": {"name": "CAVALEIRO", "color": Color(0.45, 0.7, 1.0)},
	"mage": {"name": "MAGO", "color": Color(1.0, 0.45, 0.25)},
	"storm": {"name": "CAVALEIRO", "color": Color(0.35, 0.95, 1.0)},
	"necro": {"name": "MAGO", "color": Color(0.72, 0.4, 1.0)},
	"shogun": {"name": "CAVALEIRO", "color": Color(1.0, 0.36, 0.36)},
	"chrono": {"name": "MAGO", "color": Color(0.35, 0.95, 0.85)},
	"core": {"name": "CONEXÃO E SACRIFÍCIO", "color": Color(1.0, 0.8, 0.35)},
}

# kind: "minor" (pequeno), "notable" (médio) ou "keystone" (grande, muda o jeito de jogar)
const NODES := {
	# ---------------- Ramo do Cavaleiro ----------------
	"k_root": {"name": "Juramento de Aço", "branch": "knight", "kind": "notable", "icon": 0,
		"pos": Vector2(330, 590), "max": 1, "cost": 1,
		"effects": {"knight_dmg": 0.10, "knight_hp": 0.05},
		"desc": "Início do ramo do Cavaleiro. +10% de dano e +5% de vida para o Cavaleiro."},
	"k_blade": {"name": "Lâmina Afiada", "branch": "knight", "kind": "minor", "icon": 0,
		"pos": Vector2(230, 485), "max": 3, "cost": 1,
		"effects": {"knight_dmg": 0.08},
		"desc": "+8% de dano do Cavaleiro por rank."},
	"k_iron": {"name": "Pele de Ferro", "branch": "knight", "kind": "minor", "icon": 2,
		"pos": Vector2(430, 485), "max": 3, "cost": 1,
		"effects": {"knight_hp": 0.10},
		"desc": "+10% de vida máxima do Cavaleiro por rank."},
	"k_reach": {"name": "Alcance Longo", "branch": "knight", "kind": "minor", "icon": 0,
		"pos": Vector2(130, 375), "max": 2, "cost": 1,
		"effects": {"knight_reach": 12.0},
		"desc": "Golpe da espada alcança mais longe (+12 por rank)."},
	"k_fury": {"name": "Fúria Crescente", "branch": "knight", "kind": "minor", "icon": 3,
		"pos": Vector2(290, 360), "max": 2, "cost": 1,
		"effects": {"knight_aspd": 0.10},
		"desc": "Cavaleiro ataca 10% mais rápido por rank."},
	"k_stance": {"name": "Postura Firme", "branch": "knight", "kind": "notable", "icon": 1,
		"pos": Vector2(455, 375), "max": 2, "cost": 1,
		"effects": {"knight_armor": 0.07},
		"desc": "Cavaleiro recebe 7% menos dano por rank."},
	"k_berserk": {"name": "Modo Berserk", "branch": "knight", "kind": "keystone", "icon": 3,
		"pos": Vector2(210, 235), "max": 1, "cost": 2,
		"effects": {"unlock_berserk": 1.0},
		"desc": "Aperte C com o Cavaleiro: 8 s de fúria (+45% de dano, +30% de ataque, +15% de velocidade), mas recebe +30% de dano. Também liga sozinho quando o Cavaleiro está abaixo de 35% de vida. Recarga 25 s."},
	"k_thirst": {"name": "Sede de Sangue", "branch": "knight", "kind": "notable", "icon": 9,
		"pos": Vector2(170, 125), "max": 2, "cost": 1,
		"effects": {"berserk_heal": 4.0},
		"desc": "Durante o Berserk, cada inimigo derrotado cura 4 de vida por rank."},

	# ---------------- Ramo do Mago ----------------
	"m_root": {"name": "Centelha Arcana", "branch": "mage", "kind": "notable", "icon": 4,
		"pos": Vector2(950, 590), "max": 1, "cost": 1,
		"effects": {"mage_dmg": 0.10, "mage_hp": 0.05},
		"desc": "Início do ramo do Mago. +10% de dano e +5% de vida para o Mago."},
	"m_flame": {"name": "Chama Intensa", "branch": "mage", "kind": "minor", "icon": 4,
		"pos": Vector2(1050, 485), "max": 3, "cost": 1,
		"effects": {"mage_dmg": 0.08},
		"desc": "+8% de dano do Mago por rank."},
	"m_ward": {"name": "Barreira Arcana", "branch": "mage", "kind": "minor", "icon": 2,
		"pos": Vector2(850, 485), "max": 2, "cost": 1,
		"effects": {"mage_hp": 0.12},
		"desc": "+12% de vida máxima do Mago por rank."},
	"m_blast": {"name": "Explosão Ampla", "branch": "mage", "kind": "notable", "icon": 5,
		"pos": Vector2(1150, 375), "max": 2, "cost": 1,
		"effects": {"mage_splash": 22.0},
		"desc": "A bola de fogo explode em área (+22 de raio por rank)."},
	"m_haste": {"name": "Mente Veloz", "branch": "mage", "kind": "minor", "icon": 6,
		"pos": Vector2(990, 360), "max": 2, "cost": 1,
		"effects": {"mage_aspd": 0.10},
		"desc": "Mago atira 10% mais rápido por rank."},
	"m_volley": {"name": "Rajada Arcana", "branch": "mage", "kind": "minor", "icon": 6,
		"pos": Vector2(825, 375), "max": 2, "cost": 1,
		"effects": {"mage_volley": 4.0},
		"desc": "A explosão especial do Mago solta +4 bolas de fogo por rank."},
	"m_dragon": {"name": "Forma Dragão", "branch": "mage", "kind": "keystone", "icon": 7,
		"pos": Vector2(1070, 235), "max": 1, "cost": 2,
		"effects": {"unlock_dragon": 1.0},
		"desc": "Aperte C com o Mago: 8 s em Forma Dragão — bolas de fogo enormes, +45% de dano e explosão maior, e ele anda 15% mais rápido. Recarga 25 s."},
	"m_breath": {"name": "Sopro Ardente", "branch": "mage", "kind": "notable", "icon": 7,
		"pos": Vector2(1110, 125), "max": 2, "cost": 1,
		"effects": {"dragon_burn": 6.0},
		"desc": "Na Forma Dragão, o fogo queima o inimigo por 3 s (6 de dano por segundo por rank)."},

	# ---------------- Centro: Conexão e Sacrifício ----------------
	"c_bond": {"name": "Elo dos Amigos", "branch": "core", "kind": "notable", "icon": 8,
		"pos": Vector2(640, 485), "max": 2, "cost": 1,
		"effects": {"bench_regen": 0.01},
		"desc": "Liga os dois ramos. O herói que está FORA de campo recupera 1% da vida por segundo por rank."},
	"c_echo": {"name": "Eco da Troca", "branch": "core", "kind": "minor", "icon": 8,
		"pos": Vector2(640, 375), "max": 2, "cost": 1,
		"effects": {"swap_refund": 0.8},
		"desc": "Cada troca de herói tira 0,8 s da recarga da habilidade especial por rank."},
	"c_blood": {"name": "Sacrifício de Sangue", "branch": "core", "kind": "notable", "icon": 9,
		"pos": Vector2(550, 270), "max": 1, "cost": 1,
		"effects": {"max_hp": -0.20, "all_dmg": 0.25},
		"desc": "SACRIFÍCIO: os dois perdem 20% da vida máxima, mas causam +25% de dano."},
	"c_mana": {"name": "Sacrifício Arcano", "branch": "core", "kind": "notable", "icon": 10,
		"pos": Vector2(730, 270), "max": 1, "cost": 1,
		"effects": {"special_cd": 0.40, "all_dmg": 0.20},
		"desc": "SACRIFÍCIO: a habilidade especial demora 40% mais para recarregar, mas tudo causa +20% de dano."},
	"c_pact": {"name": "Pacto de Vínculo", "branch": "core", "kind": "keystone", "icon": 11,
		"pos": Vector2(640, 160), "max": 1, "cost": 2,
		"effects": {"unlock_pact": 1.0},
		"desc": "Aperte V: o parceiro FORA de campo sacrifica metade da vida atual e o herói ativo ganha 8 s de buff massivo (+70% de dano, +30% de velocidade, -35% de dano recebido). Recarga 40 s."},

	# ---------------- Cavaleiro: Tempestade (árvore alternativa) ----------------
	"s_root": {"name": "Pacto da Tempestade", "branch": "storm", "kind": "notable", "icon": "s_root",
		"pos": Vector2(330, 590), "max": 1, "cost": 1,
		"effects": {"knight_speed": 0.10, "shock_dmg": 0.15, "knight_hp": -0.08},
		"desc": "Início da Tempestade. +10% de velocidade e a espada dá +15% do dano como choque. TROCA: -8% de vida máxima."},
	"s_step": {"name": "Passos de Relâmpago", "branch": "storm", "kind": "minor", "icon": "s_step",
		"pos": Vector2(230, 485), "max": 3, "cost": 1,
		"effects": {"knight_speed": 0.07, "knight_hp": -0.03},
		"desc": "+7% de velocidade do Cavaleiro por rank. TROCA: -3% de vida máxima por rank."},
	"s_volt": {"name": "Lâmina Voltaica", "branch": "storm", "kind": "minor", "icon": "s_volt",
		"pos": Vector2(430, 485), "max": 3, "cost": 1,
		"effects": {"shock_dmg": 0.12, "knight_hp": -0.03},
		"desc": "+12% do dano da espada como choque por rank. TROCA: -3% de vida máxima por rank."},
	"s_haste": {"name": "Pulso Veloz", "branch": "storm", "kind": "minor", "icon": "s_haste",
		"pos": Vector2(130, 375), "max": 2, "cost": 1,
		"effects": {"knight_aspd": 0.14, "knight_hp": -0.03},
		"desc": "Ataca 14% mais rápido por rank. TROCA: -3% de vida máxima por rank."},
	"s_arc": {"name": "Arco Elétrico", "branch": "storm", "kind": "notable", "icon": "s_arc",
		"pos": Vector2(290, 360), "max": 2, "cost": 1,
		"effects": {"arc_jumps": 2.0},
		"desc": "Golpes da espada soltam um raio que salta entre inimigos próximos (2 saltos por rank, 35% do dano)."},
	"s_over": {"name": "Sobrecarga", "branch": "storm", "kind": "notable", "icon": "s_over",
		"pos": Vector2(455, 375), "max": 2, "cost": 1,
		"effects": {"arc_dmg": 0.20, "shock_dmg": 0.05, "knight_hp": -0.04},
		"desc": "+20% de dano do arco elétrico e +5% de choque por rank. TROCA: -4% de vida máxima por rank."},
	"s_form": {"name": "Forma de Raio", "branch": "storm", "kind": "keystone", "icon": "s_form",
		"pos": Vector2(210, 235), "max": 1, "cost": 2,
		"effects": {"unlock_storm": 1.0},
		"desc": "Aperte C com o Cavaleiro: 8 s como Raio. Quem encostar em você leva choque várias vezes por segundo. +40% de velocidade. Recarga 25 s."},
	"s_thunder": {"name": "Trovão Encarnado", "branch": "storm", "kind": "notable", "icon": "s_thunder",
		"pos": Vector2(170, 125), "max": 2, "cost": 1,
		"effects": {"storm_contact": 0.25, "storm_time": 1.5},
		"desc": "Na Forma de Raio: +25% de dano de contato e +1,5 s de duração por rank."},

	# ---------------- Mago: Necromante das Trevas (árvore alternativa) ----------------
	"n_root": {"name": "Sussurro das Trevas", "branch": "necro", "kind": "notable", "icon": "n_root",
		"pos": Vector2(950, 590), "max": 1, "cost": 1,
		"effects": {"mage_dmg": 0.10, "drain": 0.03},
		"desc": "Início do Necromante. A magia vira sombria: +10% de dano e drena 3% do dano causado como vida."},
	"n_curse": {"name": "Magia Profana", "branch": "necro", "kind": "minor", "icon": "n_curse",
		"pos": Vector2(1050, 485), "max": 3, "cost": 1,
		"effects": {"mage_dmg": 0.11, "mage_hp": -0.03},
		"desc": "+11% de dano do Mago por rank. SACRIFÍCIO: -3% de vida máxima por rank."},
	"n_leech": {"name": "Dreno Vital", "branch": "necro", "kind": "minor", "icon": "n_leech",
		"pos": Vector2(850, 485), "max": 2, "cost": 1,
		"effects": {"drain": 0.03},
		"desc": "+3% de dreno por rank. O dreno cura no máximo 6% da vida máxima por segundo."},
	"n_grave": {"name": "Exército do Túmulo", "branch": "necro", "kind": "notable", "icon": "n_grave",
		"pos": Vector2(1150, 375), "max": 2, "cost": 1,
		"effects": {"ally_power": 0.25},
		"desc": "Os monstros recrutados causam +25% de dano por rank."},
	"n_rot": {"name": "Praga Sombria", "branch": "necro", "kind": "minor", "icon": "n_rot",
		"pos": Vector2(990, 360), "max": 2, "cost": 1,
		"effects": {"shadow_dot": 0.15},
		"desc": "A magia deixa uma praga por 3 s (15% do dano do tiro por segundo, por rank)."},
	"n_soul": {"name": "Colheita de Almas", "branch": "necro", "kind": "notable", "icon": "n_soul",
		"pos": Vector2(825, 375), "max": 2, "cost": 1,
		"effects": {"soul_heal": 2.0},
		"desc": "SINERGIA: cada inimigo derrotado cura 2 de vida do Cavaleiro e do Mago por rank."},
	"n_form": {"name": "Necromante das Trevas", "branch": "necro", "kind": "keystone", "icon": "n_form",
		"pos": Vector2(1070, 235), "max": 1, "cost": 2,
		"effects": {"unlock_necro": 1.0},
		"desc": "Aperte C com o Mago: 12 s como Necromante, com dreno em dobro. Recruta de 1 a 3 monstros sorteados entre os que você matou nesta run (chefes não). Recarga 25 s."},
	"n_lord": {"name": "Senhor do Sepulcro", "branch": "necro", "kind": "notable", "icon": "n_lord",
		"pos": Vector2(1110, 125), "max": 2, "cost": 1,
		"effects": {"recruit_min": 1.0, "necro_time": 2.0},
		"desc": "Por rank: +1 no mínimo de recrutados (o máximo continua 3) e +2 s de duração."},

	# ---------------- Sinergia entre as árvores sorteadas ----------------
	"c_cross": {"name": "Juramento Cruzado", "branch": "core", "kind": "notable", "icon": "c_cross",
		"pos": Vector2(640, 590), "max": 1, "cost": 1, "needs_both_roots": true,
		"effects": {"cross": 1.0},
		"desc": "SINERGIA (precisa das duas raízes):"},

	# ---------------- Mago: Cronomante (árvore do Tempo) ----------------
	"t_root": {"name": "Relógio Arcano", "branch": "chrono", "kind": "notable", "icon": "t_root",
		"pos": Vector2(950, 590), "max": 1, "cost": 1,
		"effects": {"mage_dmg": 0.08, "slow_power": 0.25},
		"desc": "Início do Cronomante. +8% de dano, e a magia deixa o inimigo 25% mais lento por 2,2 s: ele anda, prepara o golpe e ataca mais devagar."},
	"t_slow": {"name": "Areia Densa", "branch": "chrono", "kind": "minor", "icon": "t_slow",
		"pos": Vector2(1050, 485), "max": 3, "cost": 1,
		"effects": {"slow_power": 0.10},
		"desc": "+10% de lentidão por rank. Em chefes a lentidão vale metade."},
	"t_haste": {"name": "Ponteiro Veloz", "branch": "chrono", "kind": "minor", "icon": "t_haste",
		"pos": Vector2(850, 485), "max": 2, "cost": 1,
		"effects": {"cdr": 0.15},
		"desc": "Para os DOIS heróis: habilidade especial, formas (C) e Parry recarregam 15% mais rápido por rank."},
	"t_swap": {"name": "Troca Temporal", "branch": "chrono", "kind": "notable", "icon": "t_swap",
		"pos": Vector2(1150, 375), "max": 2, "cost": 1,
		"effects": {"swap_stasis": 0.5},
		"desc": "SINERGIA: trocar de herói solta um pulso que deixa lento e paralisa quem está perto (0,5 s por rank). Recarga 4 s."},
	"t_stasis": {"name": "Estase Temporal", "branch": "chrono", "kind": "notable", "icon": "t_stasis",
		"pos": Vector2(990, 360), "max": 2, "cost": 1,
		"effects": {"stasis": 0.8},
		"desc": "O 4º acerto de magia no mesmo inimigo para o tempo dele por 0,8 s por rank. Chefes: um terço. A Rainha só fica lenta."},
	"t_tempo": {"name": "Ritmo Distorcido", "branch": "chrono", "kind": "minor", "icon": "t_tempo",
		"pos": Vector2(825, 375), "max": 2, "cost": 1,
		"effects": {"tempo": 0.15},
		"desc": "Você dita o ritmo: tiros, nevascas e chegada de novos inimigos ficam 15% mais lentos por rank."},
	"t_form": {"name": "Passo Temporal", "branch": "chrono", "kind": "keystone", "icon": "t_form",
		"pos": Vector2(1070, 235), "max": 1, "cost": 2,
		"effects": {"unlock_chrono": 1.0},
		"desc": "Aperte C com o Mago: teleporta e, por 9 s, o ataque vira teleporte até o mouse. Fere quem estiver no caminho e explode ao chegar, deixando lento. Recarga 25 s."},
	"t_echo": {"name": "Eco do Passado", "branch": "chrono", "kind": "notable", "icon": "t_echo",
		"pos": Vector2(1110, 125), "max": 2, "cost": 1,
		"effects": {"echo": 0.5},
		"desc": "O lugar de onde você teleportou explode meio segundo depois (50% do dano do Mago por rank)."},

	# ---------------- Cavaleiro: Samurai Shogun (forma final Oni) ----------------
	"h_root": {"name": "Caminho do Shogun", "branch": "shogun", "kind": "notable", "icon": "h_root",
		"pos": Vector2(330, 590), "max": 1, "cost": 1,
		"effects": {"knight_dmg": 0.08, "unlock_parry": 1.0},
		"desc": "Início do Samurai. +8% de dano e PARRY no Shift: aperte quando o golpe estiver chegando para anular o dano e punir o inimigo. Recarga 4 s; sem ataque chegando, o Shift esquiva."},
	"h_blade": {"name": "Fio da Katana", "branch": "shogun", "kind": "minor", "icon": "h_blade",
		"pos": Vector2(230, 485), "max": 3, "cost": 1,
		"effects": {"knight_dmg": 0.07},
		"desc": "+7% de dano do Cavaleiro por rank."},
	"h_parry": {"name": "Mãos Rápidas", "branch": "shogun", "kind": "minor", "icon": "h_parry",
		"pos": Vector2(430, 485), "max": 2, "cost": 1,
		"effects": {"parry_cd": 0.8},
		"desc": "O Parry recarrega 0,8 s antes por rank."},
	"h_swap": {"name": "Troca Iaijutsu", "branch": "shogun", "kind": "notable", "icon": "h_swap",
		"pos": Vector2(130, 375), "max": 2, "cost": 1,
		"effects": {"iai": 0.5},
		"desc": "SINERGIA: trocar para o Cavaleiro adianta o Parry em 2 s e o próximo golpe sai 50% mais forte, por rank."},
	"h_riposte": {"name": "Contra-ataque", "branch": "shogun", "kind": "notable", "icon": "h_riposte",
		"pos": Vector2(290, 360), "max": 2, "cost": 1,
		"effects": {"riposte": 0.6},
		"desc": "O golpe de punição do Parry causa +60% por rank."},
	"h_stance": {"name": "Postura do Shogun", "branch": "shogun", "kind": "notable", "icon": "h_stance",
		"pos": Vector2(455, 375), "max": 2, "cost": 1,
		"effects": {"stance": 0.5},
		"desc": "Shift PARADO entra em postura por 1 s (+0,5 s no rank 2). Golpe no começo dela: Parry perfeito. Depois: o dano cai 70% e o inimigo é punido."},
	"h_form": {"name": "Shogun Oni", "branch": "shogun", "kind": "keystone", "icon": "h_form",
		"pos": Vector2(210, 235), "max": 1, "cost": 2,
		"effects": {"unlock_oni": 1.0},
		"desc": "Aperte C com o Cavaleiro: por 7 s não recebe dano e devolve 100% dele. O ataque vira combo (corte largo, investida, pisão) e o especial lança 3 ondas. Recarga 30 s."},
	"h_wrath": {"name": "Ira do Oni", "branch": "shogun", "kind": "notable", "icon": "h_wrath",
		"pos": Vector2(170, 125), "max": 2, "cost": 1,
		"effects": {"oni_dmg": 0.20, "oni_time": 1.0},
		"desc": "Na forma Oni: +20% de dano dos ataques e +1 s de duração por rank."},

	# Só existe quando saem Samurai Shogun + Cronomante (ver PAIR_NODES)
	"x_moment": {"name": "Instante Perfeito", "branch": "core", "kind": "notable", "icon": "x_moment",
		"pos": Vector2(640, 270), "max": 1, "cost": 1, "needs_both_roots": true,
		"effects": {"moment": 1.0},
		"desc": "Shogun + Tempo (exige as 2 raízes). Contra lento ou parado: janela do Parry +50% e punição +60%. O Parry para o tempo em volta. O Oni deixa lento e paralisa ao refletir."},
}

# Ligações (sem direção). Também são os pré-requisitos: precisa ter um vizinho comprado.
const EDGES := [
	# Cavaleiro
	["k_root", "k_blade"], ["k_root", "k_iron"], ["k_blade", "k_reach"], ["k_blade", "k_fury"],
	["k_iron", "k_stance"], ["k_reach", "k_berserk"], ["k_fury", "k_berserk"], ["k_berserk", "k_thirst"],
	# Mago
	["m_root", "m_flame"], ["m_root", "m_ward"], ["m_flame", "m_blast"], ["m_flame", "m_haste"],
	["m_ward", "m_volley"], ["m_blast", "m_dragon"], ["m_haste", "m_dragon"], ["m_dragon", "m_breath"],
	# Pontes entre os ramos e o centro
	["k_iron", "c_bond"], ["m_ward", "c_bond"], ["k_stance", "c_echo"], ["m_volley", "c_echo"],
	["c_bond", "c_echo"], ["c_echo", "c_blood"], ["c_echo", "c_mana"],
	["k_fury", "c_blood"], ["m_haste", "c_mana"],
	["c_blood", "c_pact"], ["c_mana", "c_pact"],
	# Tempestade (mesmo desenho do ramo de Aço)
	["s_root", "s_step"], ["s_root", "s_volt"], ["s_step", "s_haste"], ["s_step", "s_arc"],
	["s_volt", "s_over"], ["s_haste", "s_form"], ["s_arc", "s_form"], ["s_form", "s_thunder"],
	# Necromante (mesmo desenho do ramo de Fogo)
	["n_root", "n_curse"], ["n_root", "n_leech"], ["n_curse", "n_grave"], ["n_curse", "n_rot"],
	["n_leech", "n_soul"], ["n_grave", "n_form"], ["n_rot", "n_form"], ["n_form", "n_lord"],
	# Pontes das árvores alternativas com o centro
	["s_volt", "c_bond"], ["n_leech", "c_bond"], ["s_over", "c_echo"], ["n_soul", "c_echo"],
	["s_arc", "c_blood"], ["n_rot", "c_mana"],
	# Juramento Cruzado: liga as duas raízes sorteadas
	["k_root", "c_cross"], ["s_root", "c_cross"], ["m_root", "c_cross"], ["n_root", "c_cross"],
	["c_cross", "c_bond"],
	# Cronomante
	["t_root", "t_slow"], ["t_root", "t_haste"], ["t_slow", "t_swap"], ["t_slow", "t_stasis"],
	["t_haste", "t_tempo"], ["t_swap", "t_form"], ["t_stasis", "t_form"], ["t_form", "t_echo"],
	# Samurai Shogun
	["h_root", "h_blade"], ["h_root", "h_parry"], ["h_blade", "h_swap"], ["h_blade", "h_riposte"],
	["h_parry", "h_stance"], ["h_swap", "h_form"], ["h_riposte", "h_form"], ["h_form", "h_wrath"],
	# Pontes com o centro
	["h_parry", "c_bond"], ["t_haste", "c_bond"], ["h_stance", "c_echo"], ["t_tempo", "c_echo"],
	["h_riposte", "c_blood"], ["t_stasis", "c_mana"], ["h_root", "c_cross"], ["t_root", "c_cross"],
	["c_echo", "x_moment"], ["x_moment", "c_pact"],
]

# ---------------- Árvores sorteadas por run ----------------
# Para criar outra árvore: nós com um prefixo novo, as ligações em EDGES e uma linha aqui.
# cross: o que a árvore empresta ao OUTRO herói com o Juramento Cruzado.
const TREES := {
	"steel": {"hero": 0, "name": "Aço", "prefix": "k_", "root": "k_root", "branch": "knight",
		"cross": "Aço: o Mago recebe 12% menos dano."},
	"storm": {"hero": 0, "name": "Tempestade", "prefix": "s_", "root": "s_root", "branch": "storm",
		"cross": "Tempestade: a magia do Mago solta arco elétrico."},
	"fire": {"hero": 1, "name": "Fogo", "prefix": "m_", "root": "m_root", "branch": "mage",
		"cross": "Fogo: a espada do Cavaleiro queima."},
	"necro": {"hero": 1, "name": "Necromante", "prefix": "n_", "root": "n_root", "branch": "necro",
		"cross": "Necromante: a espada do Cavaleiro drena vida."},
	"shogun": {"hero": 0, "name": "Samurai Shogun", "prefix": "h_", "root": "h_root", "branch": "shogun",
		"cross": "Shogun: cada Parry adianta as recargas do Mago."},
	"chrono": {"hero": 1, "name": "Cronomante", "prefix": "t_", "root": "t_root", "branch": "chrono",
		"cross": "Tempo: a espada fere +30% quem está lento."},
}
# Nós que só aparecem com uma dupla exata de árvores
const PAIR_NODES := {"x_moment": ["shogun", "chrono"]}

# Cronomante
const SLOW_DURATION := 2.2
const SLOW_MAX := 0.6              # nunca mais lento que isso
const STASIS_HITS := 4
const STASIS_RESIST := 4.0         # segundos até poder parar o mesmo inimigo de novo
const STASIS_BOSS := 0.35          # chefes ficam parados só essa fração do tempo
const TIME_PULSE_RADIUS := 190.0
const TIME_PULSE_COOLDOWN := 4.0
const CHRONO_TIME := 9.0
const CHRONO_COOLDOWN := 25.0
const BLINK_RANGE := 260.0
const BLINK_COOLDOWN := 0.42
const BLINK_PATH_DMG := 1.2        # fração do dano do Mago em quem está no caminho
const BLINK_LAND_DMG := 1.5        # idem, em quem está onde ele chega
const BLINK_RADIUS := 115.0
const ECHO_DELAY := 0.5
const CROSS_SLOWED_DMG := 0.30

# Samurai Shogun
const PARRY_COOLDOWN := 4.0
const PARRY_WINDOW := 0.35         # o golpe precisa chegar dentro deste tempo
const PARRY_GUARD := 0.35          # proteção curta depois do Parry
const PARRY_DMG := 1.8             # punição (fração do dano do Cavaleiro)
const PARRY_STUN := 1.0
const STANCE_BASE := 0.5
const STANCE_PERFECT := 0.35       # começo da postura = Parry perfeito
const STANCE_REDUCTION := 0.7
const STANCE_MISS_COOLDOWN := 1.5
const IAI_TIME := 4.0
const IAI_PARRY_REFUND := 2.0
const CROSS_PARRY_FORM := 3.0      # segundos a menos na forma do Mago
const CROSS_PARRY_SPECIAL := 1.0
const ONI_TIME := 7.0
const ONI_COOLDOWN := 30.0
const ONI_SPEED := 0.15
const MOMENT_WINDOW := 0.5
const MOMENT_DMG := 0.6
const MOMENT_STASIS := 0.8
const MOMENT_RADIUS := 170.0

# Regra de reset da run (só com a sala limpa, na Ilha, ou antes do primeiro abate da run)
const RESETS_PER_RUN := 3          # devolve todos os pontos, mesmas árvores
const REROLLS_PER_RUN := 1         # devolve os pontos e sorteia outra combinação

# Forma de Raio
const STORM_TIME := 8.0
const STORM_COOLDOWN := 25.0
const STORM_SPEED := 0.40
const STORM_CONTACT := 0.6         # fração do dano do Cavaleiro por toque
const STORM_TICK := 0.35           # segundos entre dois choques no mesmo inimigo
const STORM_RADIUS := 42.0
const ARC_RANGE := 190.0
const ARC_DAMAGE := 0.35

# Necromante das Trevas
const NECRO_TIME := 12.0
const NECRO_COOLDOWN := 25.0
const RECRUIT_MAX := 3
const ALLY_DAMAGE := 0.6           # fração do dano do Mago
const ALLY_COOLDOWN := 0.9
const DRAIN_CAP := 0.06            # cura máxima por segundo (fração da vida máxima)

# Juramento Cruzado
const CROSS_ARMOR := 0.12
const CROSS_ARC_JUMPS := 1
const CROSS_BURN := 0.3            # fração do dano do Mago por segundo
const CROSS_DRAIN := 0.03


## Sorteia uma árvore por herói. Com `avoid`, a combinação sai diferente da atual.
static func roll(rng: RandomNumberGenerator, avoid: Array = []) -> Array:
	var combos := []
	for a in TREES:
		for b in TREES:
			if TREES[a].hero == 0 and TREES[b].hero == 1 and [a, b] != avoid:
				combos.append([a, b])
	return combos[rng.randi() % combos.size()]


## Monta os nós e as ligações de uma combinação (as duas árvores + o centro).
static func build(loadout: Array) -> Dictionary:
	var prefixes := ["c_", TREES[loadout[0]].prefix, TREES[loadout[1]].prefix]
	var nodes := {}
	for id in NODES:
		if prefixes.has(id.substr(0, 2)) or PAIR_NODES.get(id, []) == loadout:
			nodes[id] = NODES[id]
	var edges := []
	for e in EDGES:
		if nodes.has(e[0]) and nodes.has(e[1]):
			edges.append(e)
	return {"nodes": nodes, "edges": edges, "roots": [TREES[loadout[0]].root, TREES[loadout[1]].root]}

# Habilidades ativas liberadas pela árvore
const BERSERK_TIME := 8.0
const BERSERK_COOLDOWN := 25.0
const BERSERK_LOW_HP := 0.35       # liga sozinho abaixo disso
const BERSERK_DMG := 0.45
const BERSERK_ASPD := 0.30
const BERSERK_SPEED := 0.15
const BERSERK_TAKEN := 0.30        # trade-off: recebe mais dano
const DRAGON_TIME := 8.0
const DRAGON_COOLDOWN := 25.0
const DRAGON_DMG := 0.45
const DRAGON_SPLASH := 55.0
const DRAGON_SPEED := 0.15
const PACT_TIME := 8.0
const PACT_COOLDOWN := 40.0
const PACT_COST := 0.5             # metade da vida ATUAL do parceiro
const PACT_DMG := 0.70
const PACT_SPEED := 0.30
const PACT_TAKEN := -0.35
