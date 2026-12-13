extends RefCounted
## ATO 3 — Terras Congeladas (salas 21 a 25). Tudo que dá para ajustar fica AQUI.
## O game.gd lê estes números; para testar/balancear basta mudar e rodar de novo.
##
## Sprites dos inimigos novos: assets/sprites/enemies/<tipo>/<pose>.png
## (gerados de assets/source/<tipo>_gen.png pelo tools/extract_generated.gd, com ONLY_ACT3=1).
## Cenário: assets/sprites/room3.png (de assets/source/room3_gen.png).

const START := 21
const FINAL_ROOM := 25

# ---------------- Progressão das salas ----------------
# count: inimigos na sala  •  interval: segundos entre um e outro  •  max_on_screen: limite ao mesmo tempo
# speed: multiplicador de velocidade dos inimigos  •  pool: chance (peso) de cada tipo aparecer
# boss: chefe da sala (só a 25)
const ROOMS := {
	21: {"count": 22, "interval": 1.05, "max_on_screen": 7, "speed": 1.00,
		"pool": {"wolf": 4, "wraith": 3, "golem": 1, "skeleton": 2}},
	22: {"count": 24, "interval": 0.95, "max_on_screen": 7, "speed": 1.05,
		"pool": {"wolf": 4, "wraith": 3, "golem": 2, "void": 1}},
	23: {"count": 27, "interval": 0.90, "max_on_screen": 8, "speed": 1.10,
		"pool": {"wolf": 5, "wraith": 3, "golem": 2, "gargoyle": 1}},
	24: {"count": 30, "interval": 0.80, "max_on_screen": 9, "speed": 1.15,
		"pool": {"wolf": 5, "wraith": 4, "golem": 3, "void": 1}},
	# elite_chance: chance de um inimigo nascer ELITE (mais forte). Só a última sala tem.
	25: {"count": 14, "interval": 2.20, "max_on_screen": 6, "speed": 1.15,
		"pool": {"wolf": 3, "wraith": 2, "golem": 1}, "boss": "queen", "elite_chance": 0.4},
}

# ---------------- Inimigos novos ----------------
# Mesmo formato do ENEMY_TYPES do game.gd (o jogo junta os dois ao iniciar).
const ENEMIES := {
	"wolf": {"name": "Lobo de Gelo", "hp": 45.0, "speed": 175.0, "damage": 11, "cd": 2.2,
		"height": 84.0, "xp": 18, "gold": 5, "ai": "wolf"},
	"golem": {"name": "Golem de Gelo", "hp": 170.0, "speed": 48.0, "damage": 24, "cd": 3.2,
		"height": 138.0, "xp": 35, "gold": 10, "ai": "golem"},
	"queen": {"name": "Rainha da Nevasca", "hp": 160.0, "speed": 85.0, "damage": 16, "cd": 2.0,
		"height": 128.0, "xp": 60, "gold": 25, "ai": "queen", "boss_mult": 6.0},
	# Joia de Gelo: enquanto existir, a Rainha não leva dano. Fica parada e atira lascas que deixam lento.
	"jewel": {"name": "Joia de Gelo", "hp": 55.0, "speed": 0.0, "damage": 8, "cd": 4.5,
		"height": 78.0, "xp": 4, "gold": 0, "ai": "jewel"},
}
# Poses de cada um (arquivos em assets/sprites/enemies/<tipo>/)
const FRAMES := {
	"wolf": ["idle", "walk1", "walk2", "attack"],
	"golem": ["idle", "walk1", "walk2", "attack"],
	"queen": ["idle", "walk1", "walk2", "attack", "death"],
	"jewel": ["idle", "cracked"],
}

# ---------------- Lobo de Gelo: rápido, cerca e dá o bote ----------------
const WOLF_CIRCLE_DIST := 170.0     # fica rodeando a essa distância
const WOLF_WINDUP := 0.35           # se agacha (pisca) antes do bote
const WOLF_LUNGE_SPEED := 560.0
const WOLF_LUNGE_TIME := 0.35
const WOLF_LEAD := 0.25             # mira um pouco à frente de onde você está indo
const WOLF_MAGIC_DODGE := 0.35      # chance de desviar da bola de fogo (use a espada!)

# ---------------- Golem de Gelo: tanque com soco em área ----------------
const GOLEM_TRIGGER := 150.0        # distância em que ele prepara o soco no chão
const GOLEM_WINDUP := 1.0           # tempo do aviso (círculo no chão) — dá para esquivar
const GOLEM_RADIUS := 135.0
const GOLEM_SLOW := 2.0             # lentidão de quem for atingido
const GOLEM_FIRE_WEAK := 1.4        # fogo do Mago derrete: +40% de dano
const GOLEM_SWORD_RESIST := 0.7     # espada: só 70% do dano

# ---------------- Rainha da Nevasca (chefe da sala 25) ----------------
const QUEEN_NEAR := 220.0           # mantém distância
const QUEEN_FAR := 380.0
const QUEEN_FAN_SHOTS := 5          # leque de gelo (congela)
const QUEEN_FAN_SPREAD := 0.6
const QUEEN_SUMMON_CD := 9.0        # chama 2 lobos
const QUEEN_SUMMON_COUNT := 2
const QUEEN_BLIZZARD_CD := 7.0      # nevasca: círculos que congelam
const QUEEN_BLIZZARD_COUNT := 3
const QUEEN_BLIZZARD_RADIUS := 85.0
const QUEEN_BLIZZARD_WARN := 1.1
# --- 3 barras de vida (fases). Um golpe nunca passa de uma barra para a outra (sem "hit kill"). ---
const QUEEN_PHASES := 3
const QUEEN_PHASE_PAUSE := 2.5      # troca de fase: ela fica imune, grita e as joias voltam
const QUEEN_PHASE_FAN := [5, 6, 7]          # tiros no leque em cada fase
const QUEEN_PHASE_BLIZZARD := [3, 4, 5]     # círculos da nevasca em cada fase
const QUEEN_PHASE_HASTE := [1.0, 1.2, 1.5]  # quão rápido ela age em cada fase

# --- Joias de Gelo ---
const JEWELS_PER_PHASE := [3, 4, 5]         # joias que aparecem no começo de cada fase
const JEWEL_RETURN := [16.0, 13.0, 10.0]    # segundos de "janela" para bater nela até as joias voltarem
const JEWELS_RETURNING := [2, 2, 3]         # quantas voltam quando a janela acaba
const JEWEL_RING := Vector2(330.0, 165.0)   # elipse (largura, altura) onde as joias ficam
const JEWEL_MAGIC_RESIST := 0.6             # fogo só causa 60%: o Cavaleiro quebra melhor

# ---------------- Inimigos ELITE (só onde a sala tem elite_chance) ----------------
const ELITE_HP := 2.2
const ELITE_DAMAGE := 1.4
const ELITE_SPEED := 1.2
const ELITE_SIZE := 1.15
const ELITE_REWARD := 2.0           # XP e ouro em dobro

# ---------------- Clima ----------------
const SNOW_FLAKES := 110            # flocos de neve caindo na tela
const COLD_TINT := Color(0.75, 0.88, 1.0, 0.06)
