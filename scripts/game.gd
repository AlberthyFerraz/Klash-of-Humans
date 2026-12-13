extends Node2D
## Clash of Humans — roguelike de salas.
## Cavaleiro e Mago (troca com Espaço), ataque mirado com o mouse, esquiva e habilidade especial.
## 10 salas em sequência com chefes nas salas 5 e 10, XP e nível, ouro, itens no chão,
## equipamentos com raridade (comum, raro, épico, lendário), gemas, chave do chefe e baú trancado.

# ---------------- Arena e salas ----------------
const ARENA := Rect2(-480, -190, 960, 460)        # área de grama livre
const ROOM_RECT := Rect2(-640, -360, 1280, 720)   # o fundo cobre a janela inteira
const PORTAL_POS := Vector2(0, -185)              # entrada do portal (topo da sala)
const PLAYER_START := Vector2(0, 230)
const CHEST_POS := Vector2(0, 50)
const FINAL_ROOM := 25       # Ato 3 (salas 21–25) em act3_data.gd
const ACT2_START := 11      # a partir daqui aparecem os inimigos complexos
const BOSS_EVERY := 5

# ---------------- Jogador ----------------
const DODGE_TIME := 0.22
const DODGE_SPEED := 600.0
const DODGE_COOLDOWN := 0.75
const SLASH_TIME := 0.18
const SLASH_ARC := 1.25          # metade do arco do golpe, em radianos (~72º)
const KNOCKBACK := 34.0
const SPIN_TIME := 0.35
const SPECIAL_COOLDOWN := 5.0
const POTION_HEAL := 0.4
const POTION_PRICE := 30         # economia ajustada: tudo custa mais
const START_POTIONS := 2
const START_SCROLLS := 1

const KNIGHT := {"name": "Cavaleiro", "hp": 120, "speed": 215.0, "damage": 18, "cooldown": 0.38, "reach": 112.0}
const MAGE := {"name": "Mago", "hp": 75, "speed": 260.0, "damage": 13, "cooldown": 0.32, "reach": 0.0}
const HERO_SCALE := [0.75, 0.6]           # o mago é desenhado menor que o cavaleiro
const HERO_BODY_Y := [-60.0, -48.0]       # altura do centro do corpo em relação aos pés

# ---------------- Inimigos ----------------
const ENEMY_TYPES := {
	"goblin": {"name": "Goblin", "hp": 25.0, "speed": 95.0, "damage": 6, "cd": 0.9, "height": 82.0, "xp": 5, "gold": 2},
	"slime": {"name": "Slime", "hp": 35.0, "speed": 50.0, "damage": 5, "cd": 0.8, "height": 70.0, "xp": 6, "gold": 2},
	"skeleton": {"name": "Esqueleto", "hp": 40.0, "speed": 80.0, "damage": 9, "cd": 1.0, "height": 110.0, "xp": 9, "gold": 3},
	"orc": {"name": "Orc", "hp": 60.0, "speed": 65.0, "damage": 14, "cd": 1.3, "height": 118.0, "xp": 12, "gold": 4},
	# --- Ato 2: inimigos complexos (cada um pede uma troca de herói) ---
	"wraith": {"name": "Espectro de Gelo", "hp": 70.0, "speed": 70.0, "damage": 10, "cd": 2.4, "height": 115.0, "xp": 20, "gold": 6, "ai": "wraith"},
	"shaman": {"name": "Xamã Goblin", "hp": 55.0, "speed": 80.0, "damage": 6, "cd": 7.0, "height": 100.0, "xp": 22, "gold": 6, "ai": "shaman"},
	"gargoyle": {"name": "Gárgula de Pedra", "hp": 90.0, "speed": 150.0, "damage": 14, "cd": 2.2, "height": 120.0, "xp": 25, "gold": 7, "ai": "gargoyle"},
	"void": {"name": "Cavaleiro Corrompido", "hp": 140.0, "speed": 75.0, "damage": 18, "cd": 1.6, "height": 125.0, "xp": 30, "gold": 8, "ai": "void"},
}
const ENEMY_FRAMES := ["idle", "walk1", "walk2", "attack"]
const ENEMY_FRAME_SETS := {
	"orc": ["idle", "walk1", "walk2", "attack", "death"],  # folha nova do usuário (orc_sheet.png)
	"wraith": ["idle", "walk1", "walk2", "attack", "hurt", "death"],
	"shaman": ["idle", "walk1", "walk2", "attack", "hurt", "death"],
	"gargoyle": ["idle", "walk1", "walk2", "attack", "hurt", "statue", "death"],
	"void": ["idle", "walk1", "walk2", "attack", "hurt", "barrier", "death"],
}
const ICE_SHOT_SPEED := 330.0
const FREEZE_TIME := 1.0        # congelado (não anda nem ataca)
const SLOW_TIME := 2.0          # depois fica lento
const STATUE_HITS := 3          # golpes do Cavaleiro para quebrar a estátua
const BARRIER_HITS := 3         # golpes do Cavaleiro para quebrar a barreira
const VOID_FRONT_ARC := 1.2     # ~70º: golpes de frente batem no escudo
# Poses que foram desenhadas olhando para a ESQUERDA (o resto olha para a direita)
const ART_FACES_LEFT := {
	"skeleton": ["idle", "walk1", "walk2"],
	"slime": ["attack"],
}
const ENEMY_WINDUP := 0.3      # tempo de preparo antes do golpe (dá para esquivar)
const BOSS_SIZE := 1.7
const SPAWN_SAFE_DISTANCE := 280.0
const MAX_ON_SCREEN := 6
const SPAWN_INTERVAL := 1.2
const BOSS_SUMMON_EVERY := 6.0

# ---------------- Itens no chão ----------------
const PICKUP_MAGNET := 130.0
const PICKUP_LIFE := 20.0
# Chance de cada item cair de um inimigo comum
const DROP_CHANCES := {
	"meat": 0.12, "potion_red": 0.05, "potion_blue": 0.06, "potion_green": 0.04, "scroll": 0.02,
}
const GOLD_PILE_CHANCE := {"orc": 0.15, "skeleton": 0.05}
const GOLD_PILE_VALUE := 20
const GOLD_SACK_VALUE := 60
const GOLD_GROWTH := 0.07        # ouro cresce 7% a cada sala
const GEM_CHANCE := {"orc": 0.05}
const ICON_SIZE := {
	"coin": 22.0, "gold_pile": 30.0, "gold_sack": 34.0, "potion_red": 30.0, "potion_blue": 30.0,
	"potion_green": 30.0, "meat": 30.0, "scroll": 30.0, "gem": 28.0, "key": 30.0,
}
const MEAT_HEAL := 0.12
const VIGOR_TIME := 10.0
const SCROLL_STUN := 2.0

# ---------------- Equipamentos (baús) ----------------
const RARITIES := [
	{"name": "Comum", "weight": 60, "mult": 1.0, "color": Color(0.85, 0.85, 0.85)},
	{"name": "Raro", "weight": 25, "mult": 1.6, "color": Color(0.35, 0.65, 1.0)},
	{"name": "Épico", "weight": 11, "mult": 2.4, "color": Color(0.78, 0.45, 1.0)},
	{"name": "Lendário", "weight": 4, "mult": 3.5, "color": Color(1.0, 0.65, 0.15)},
]
const EQUIPMENT := [
	{"id": "sword", "name": "Espada", "weight": 25, "desc": "Cavaleiro: mais dano e alcance"},
	{"id": "shield", "name": "Escudo", "weight": 25, "desc": "menos dano e chance de bloquear"},
	{"id": "ring", "name": "Anel de Safira", "weight": 20, "desc": "Mago ataca mais rápido, habilidade recarrega antes"},
	{"id": "hood", "name": "Capuz Arcano", "weight": 20, "desc": "Mago: mais dano e explosão maior"},
	{"id": "grimoire", "name": "Grimório", "weight": 10, "desc": "+XP e habilidades especiais mais fortes"},
]
const EQUIP_ORDER := ["sword", "shield", "ring", "hood", "grimoire"]

# ---------------- Sprites ----------------
# Heróis e monstros: canvas 360x220, pés em y=210 e centro dos pés em x=180
# (ver tools/extract_generated.gd). A pose parada tem 170 px de altura no canvas.
const FEET_Y := 210.0
const ART_HEIGHT := 170.0
const FRAME_NAMES := ["idle", "walk1", "walk2", "attack", "hurt", "death"]
const ITEM_ICONS := ["potion_red", "potion_blue", "gold_pile", "coin", "sword", "shield", "ring", "hood",
	"grimoire", "gem", "chest", "key", "potion_green", "meat", "gold_sack", "scroll"]

# ---------------- Barra de vida dos heróis (imagem do usuário, 1024x254) ----------------
const PARTY_BAR_SCALE := 0.55
const PARTY_BAR_POS := Vector2(-281.6, -377.0)        # canto da imagem na tela (mundo)
const PORTRAITS := [Vector2(95, 128), Vector2(930, 128)]  # centros dos retratos na imagem
const PORTRAIT_RADIUS := 60.0
const HEART_CENTER := Vector2(512, 128)

# ---------------- Loja da Mercadora Celestial ----------------
const Data := preload("res://scripts/game_data.gd")
const Act3 := preload("res://scripts/act3_data.gd")
const SkillData := preload("res://scripts/skill_tree_data.gd")
const SkillForms := preload("res://scripts/skill_forms.gd")
# Ilha Celestial: sala de descanso entre as salas, com a loja (imagem do usuário, de perto).
# Posições em coordenadas do mundo (tela - (640, 360)).
const REST_MERCHANT := Vector2(272, 36)     # em cima do balcão desenhado na ilha
const REST_START := Vector2(-450, 50)       # chega pela trilha da esquerda
const REST_PORTAL := Vector2(-110, 195)     # porta do santuário de pedra (saída)
const REST_AREAS := [                       # onde dá para andar (grama e trilha)
	Rect2(-510, 0, 1010, 105),              # faixa principal: trilha até a loja
	Rect2(-160, 90, 110, 120),              # descida até o santuário
]
const REST_HEAL := 0.3                      # descanso: recupera 30% da vida
const MERCHANT_SCALE := 1.55                # balcão do sprite do tamanho do balcão da ilha
const MERCHANT_TALK_DIST := 120.0
const SHOCK_RADIUS := 190.0                 # Onda de Choque (troca de herói)
const SHOCK_COOLDOWN := 1.2
const MAGE_SHIELD_TIME := 3.0               # Escudo Azul
const MAGE_SHIELD_COOLDOWN := 8.0
const LIGHT_SLASH_SPEED := 560.0            # Espada de Luz
const WIKI_SAVE := "user://wiki.cfg"        # o que já foi descoberto (Bestiário e Wiki)

# ---------------- Cores ----------------
const GOLD := Color(1.0, 0.82, 0.35)
const PURPLE := Color(0.85, 0.6, 1.0)
const POISON := Color(0.45, 1.0, 0.35)

# ---------------- Estado ----------------
var state := "menu"  # menu, playing, dead, victory
var stats_list := [KNIGHT, MAGE]
var current := 0
var hp := [0, 0]
var hp_shown := [0.0, 0.0]    # vida "fantasma" (dano recente) de cada herói
var pos := PLAYER_START
var aim := Vector2.RIGHT      # direção do mouse a partir do corpo
var look_left := false        # para onde o sprite olha
var aim_dist := 999.0         # distância do mouse (o teleporte do Cronomante para nele)
var move_dir := Vector2.ZERO
var moving := false
var attack_timer := 0.0
var dodge_timer := 0.0
var dodge_dir := Vector2.RIGHT
var dodge_cd := 0.0
var special_cd := 0.0
var flash := 0.0
var vigor_timer := 0.0        # poção verde: ataques envenenam e anda mais rápido
var freeze_timer := 0.0       # gelo do Espectro: parado
var slow_timer := 0.0         # gelo do Espectro: lento
var enemy_shots := []         # projéteis de gelo dos inimigos
var hazards := []             # perigos no chão (soco do Golem, nevasca da Rainha)
var pending_spawns := []      # [tipo, posição] para nascer depois do loop dos inimigos
var snowflakes := []          # neve caindo no Ato 3
var enemy_types := {}         # ENEMY_TYPES + inimigos do Ato 3 (act3_data.gd)
var enemy_frame_sets := {}
var corpses := []             # animação de morte dos inimigos do Ato 2
var screen_flash := 0.0       # clarão do pergaminho

var level := 1
var xp := 0
var gold := 0
var potions := START_POTIONS
var scrolls := START_SCROLLS
var gems := 0
var has_key := false
var kills := 0
var equip := {}        # soma das raridades de cada equipamento (força)
var equip_count := {}  # quantos de cada equipamento foram achados
var items := []        # {"label", "color"} de tudo que saiu dos baús

var room := 1
var to_spawn := 0
var spawn_timer := 0.0
var room_cleared := false
var chest := {}  # {"pos", "opened", "locked"}

var enemies := []
var projectiles := []
var effects := []
var texts := []    # números de dano e avisos flutuantes
var pickups := []  # itens no chão

var message := ""
var message_color := Color.WHITE
var message_timer := 0.0

var rng := RandomNumberGenerator.new()
var textures := {}
var enemy_textures := {}  # {"goblin": {"idle": Texture2D, ...}}
var icons := {}           # ícones dos itens
var room_tex: Texture2D
var room2_tex: Texture2D  # sala do Ato 2 (a partir da sala 11)
var room3_tex: Texture2D  # ruínas congeladas do Ato 3 (salas 21–25)
var paused := false
var pause_layer: ColorRect
var info_panel: ColorRect     # Como jogar / Bestiário / Wiki (dentro da pausa)
# Loja e melhorias compradas (duram até o fim da partida)
var upgrades := {}            # id -> true
var up_icons := {}
var merchant := {}            # {"pos", "offers", "sold"} quando a Mercadora está na sala
var merchant_frames := []     # a anjo atrás do balcão (4 poses)
var island_tex: Texture2D
var in_rest := false          # está na Ilha Celestial (descanso + loja)
var shop_open := false
var shop_ui: ColorRect
var light_slashes := []       # cortes de energia da Espada de Luz
var shock_cd := 0.0
var mage_shield := 0.0
var mage_shield_cd := 0.0
# Upgrades pós-sala 10
var play_time := 0.0          # relógio do jogo (para a orbe não acertar o mesmo inimigo toda hora)
var orbit_angle := 0.0
var regen_shield := 0.0       # Escudo que Regenera: pontos atuais
var regen_delay := 0.0        # tempo sem levar dano até voltar a carregar
var swap_buff := 0.0          # Sinergia: bônus depois de trocar
var synergy_cd := 0.0
# Árvore de Habilidades (camada de RPG; reinicia a cada partida)
var skill_ranks := {}         # id do nó -> rank comprado
var skill_stats := {}         # soma dos efeitos (cache, ver _recalc_skills)
var skill_points := 0
var skill_ui: ColorRect
var tree_open := false
var berserk_timer := 0.0
var berserk_cd := 0.0
var dragon_timer := 0.0
var dragon_cd := 0.0
var pact_timer := 0.0
var pact_cd := 0.0
var bench_regen_acc := 0.0
var skill_icons := []         # 12 ícones da árvore
var alt_icons := {}           # ícones das árvores alternativas (desenhados por código)
var skill_loadout := ["steel", "fire"]  # árvores sorteadas: [Cavaleiro, Mago]
var skill_nodes := {}         # nós da combinação desta run
var skill_edges := []
var skill_roots := []
var resets_left := 0
var rerolls_left := 0
var forms: RefCounted         # Forma de Raio, Necromante e aliados (skill_forms.gd)
var wiki := {"items": {}, "enemies": {}}
var save_wiki := true         # os testes automáticos desligam para não marcar tudo como descoberto
var party_bar_tex: Texture2D
var party_bar_rects := [Rect2(), Rect2()]  # área vermelha de cada barra, achada na imagem
var title_font: SystemFont
var ui_font: SystemFont
var sfx: Node
var hud: Label
var msg_label: Label
var overlay: Label
var title_label: Label
var subtitle_label: Label
var controls_label: Label
var prompt_label: Label


func _ready() -> void:
	# O mundo começa em (0,0) no centro da arena; move a origem para o centro da janela
	position = get_viewport_rect().size / 2.0
	rng.randomize()
	_load_wiki()
	# Inimigos: os do jogo base + os do Ato 3 (definidos em act3_data.gd)
	enemy_types = ENEMY_TYPES.merged(Act3.ENEMIES)
	enemy_frame_sets = ENEMY_FRAME_SETS.merged(Act3.FRAMES)
	_setup_input()
	_load_textures()
	forms = SkillForms.new()
	forms.setup(self)
	_build_ui()
	sfx = load("res://scripts/sfx.gd").new()
	add_child(sfx)
	_new_run()
	state = "menu"


# =====================================================================
# Carregamento e interface
# =====================================================================

func _load_texture(res_path: String) -> Texture2D:
	# Lê o PNG direto do disco (funciona mesmo sem importação do editor)
	return ImageTexture.create_from_image(_load_image(res_path))


## No projeto, lê o PNG da pasta do disco; no jogo exportado (.exe), lê a imagem de dentro do pacote .pck.
func _load_image(res_path: String) -> Image:
	var disk := ProjectSettings.globalize_path(res_path)
	if disk != res_path and FileAccess.file_exists(disk):
		return Image.load_from_file(disk)
	if ResourceLoader.exists(res_path):
		var tex: Texture2D = load(res_path)
		return tex.get_image()
	return Image.load_from_file(res_path)


func _load_textures() -> void:
	for key in ["knight", "mage"]:
		textures[key] = {}
		for frame_name in FRAME_NAMES:
			textures[key][frame_name] = _load_texture("res://assets/sprites/%s/%s.png" % [key, frame_name])
	for kind in enemy_types:
		enemy_textures[kind] = {}
		for frame_name in enemy_frame_sets.get(kind, ENEMY_FRAMES):
			enemy_textures[kind][frame_name] = _load_texture("res://assets/sprites/enemies/%s/%s.png" % [kind, frame_name])
	for icon_name in ITEM_ICONS:
		icons[icon_name] = _load_texture("res://assets/sprites/items/%s.png" % icon_name)
	room_tex = _load_texture("res://assets/sprites/room.png")
	room2_tex = _load_texture("res://assets/sprites/room2.png")
	room3_tex = _load_texture("res://assets/sprites/room3.png")
	for id in Data.UPGRADE_ORDER:
		up_icons[id] = _load_texture("res://assets/sprites/shop/icons/%s.png" % id)
	for i in 4:
		merchant_frames.append(_load_texture("res://assets/sprites/shop/counter_%d.png" % i))
	island_tex = _load_texture("res://assets/sprites/shop_island.png")
	for i in 12:
		skill_icons.append(_load_texture("res://assets/sprites/skills/icon_%d.png" % i))
	for id in SkillData.NODES:
		var icon_id: Variant = SkillData.NODES[id].icon
		if icon_id is String:
			alt_icons[icon_id] = _load_texture("res://assets/sprites/skills/alt/%s.png" % icon_id)
	_load_party_bar()


## Carrega a barra dos heróis e encontra sozinho onde ficam as duas partes vermelhas.
func _load_party_bar() -> void:
	var img := _load_image("res://assets/sprites/hud_bar.png")
	party_bar_tex = ImageTexture.create_from_image(img)
	var mins := [Vector2(9999, 9999), Vector2(9999, 9999)]
	var maxs := [Vector2(-1, -1), Vector2(-1, -1)]
	for y in range(80, 175):
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.9 and c.r > 0.6 and c.g < 0.2 and c.b < 0.25:
				var side := 0 if x < HEART_CENTER.x else 1
				mins[side] = mins[side].min(Vector2(x, y))
				maxs[side] = maxs[side].max(Vector2(x, y))
	for side in 2:
		party_bar_rects[side] = Rect2(mins[side], maxs[side] - mins[side] + Vector2.ONE)


func _make_label(font: Font, font_size: int, outline: int = 6) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.03, 0.1))
	l.add_theme_constant_override("outline_size", outline)
	return l


func _centered(l: Label, y: float, h: float) -> void:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = Vector2(0, y)
	l.size = Vector2(1280, h)


func _build_ui() -> void:
	# Fontes do próprio Windows (não precisa baixar nada)
	title_font = SystemFont.new()
	title_font.font_names = PackedStringArray(["Constantia", "Georgia", "Times New Roman"])
	title_font.font_weight = 700
	ui_font = SystemFont.new()
	ui_font.font_names = PackedStringArray(["Segoe UI", "Arial"])
	ui_font.font_weight = 600

	var layer := CanvasLayer.new()
	add_child(layer)

	hud = _make_label(ui_font, 17, 5)
	hud.position = Vector2(16, 10)
	layer.add_child(hud)

	msg_label = _make_label(title_font, 28)
	_centered(msg_label, 630, 50)
	layer.add_child(msg_label)

	overlay = _make_label(title_font, 30)
	_centered(overlay, 0, 720)
	layer.add_child(overlay)

	# Tela inicial
	title_label = _make_label(title_font, 92, 14)
	title_label.add_theme_color_override("font_color", GOLD)
	title_label.add_theme_color_override("font_shadow_color", Color(0.45, 0.15, 0.7, 0.8))
	title_label.add_theme_constant_override("shadow_offset_x", 0)
	title_label.add_theme_constant_override("shadow_offset_y", 6)
	title_label.text = "CLASH OF HUMANS"
	_centered(title_label, 55, 130)
	layer.add_child(title_label)

	subtitle_label = _make_label(title_font, 26)
	subtitle_label.add_theme_color_override("font_color", Color(0.9, 0.85, 1.0))
	subtitle_label.text = "Dois amigos. Vinte e cinco salas. Cinco chefes."
	_centered(subtitle_label, 180, 40)
	layer.add_child(subtitle_label)

	controls_label = _make_label(ui_font, 19, 4)
	controls_label.add_theme_color_override("font_color", Color(0.95, 0.95, 0.95))
	controls_label.add_theme_constant_override("line_spacing", 4)
	controls_label.text = "WASD  mover\nClique esquerdo  atacar (mira no mouse)\nClique direito  habilidade especial\nShift  esquivar      Espaço  trocar de herói\nQ  poção de vida      F  pergaminho      E  loja\nR  comprar poção (%d ouro)      T  árvore      C / V  formas      Esc  pausar" % POTION_PRICE
	_centered(controls_label, 258, 200)
	layer.add_child(controls_label)

	prompt_label = _make_label(title_font, 30, 8)
	prompt_label.add_theme_color_override("font_color", GOLD)
	prompt_label.text = "Pressione ENTER ou clique para começar"
	_centered(prompt_label, 560, 50)
	layer.add_child(prompt_label)

	_build_pause_menu(layer)


## Menu de pausa (Esc): fundo escurecido + botões.
func _build_pause_menu(layer: CanvasLayer) -> void:
	pause_layer = ColorRect.new()
	pause_layer.color = Color(0.03, 0.01, 0.07, 0.72)
	pause_layer.position = Vector2.ZERO
	pause_layer.size = Vector2(1280, 720)
	pause_layer.visible = false
	layer.add_child(pause_layer)

	var title := _make_label(title_font, 72, 12)
	title.add_theme_color_override("font_color", GOLD)
	title.text = "PAUSADO"
	_centered(title, 45, 100)
	pause_layer.add_child(title)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.position = Vector2(490, 150)
	box.size = Vector2(300, 0)
	pause_layer.add_child(box)

	var options := [
		["Continuar", _resume],
		["Árvore de Habilidades", _tree_from_pause],
		["Como jogar", func(): info_panel.show_page("howto")],
		["Bestiário", func(): info_panel.show_page("bestiary")],
		["Wiki de itens", func(): info_panel.show_page("items")],
		["Recomeçar", _restart_from_pause],
		["Menu inicial", _back_to_menu],
		["Sair do jogo", func(): get_tree().quit()],
	]
	for opt in options:
		var b := Button.new()
		b.text = opt[0]
		b.custom_minimum_size = Vector2(300, 46)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_override("font", title_font)
		b.add_theme_font_size_override("font_size", 26)
		b.add_theme_color_override("font_color", Color(0.95, 0.92, 1.0))
		b.add_theme_color_override("font_hover_color", GOLD)
		b.add_theme_color_override("font_pressed_color", GOLD)
		b.add_theme_stylebox_override("normal", _button_style(Color(0.16, 0.09, 0.26, 0.95), Color(0.5, 0.32, 0.75)))
		b.add_theme_stylebox_override("hover", _button_style(Color(0.26, 0.14, 0.4, 0.98), GOLD))
		b.add_theme_stylebox_override("pressed", _button_style(Color(0.12, 0.06, 0.2, 1.0), GOLD))
		b.pressed.connect(opt[1])
		box.add_child(b)

	var hint := _make_label(ui_font, 18, 4)
	hint.add_theme_color_override("font_color", Color(0.8, 0.75, 0.9))
	hint.text = "Esc  voltar ao jogo"
	_centered(hint, 612, 40)
	pause_layer.add_child(hint)

	info_panel = load("res://scripts/info_panel.gd").new()
	info_panel.setup(self, title_font, ui_font)
	pause_layer.add_child(info_panel)

	shop_ui = load("res://scripts/shop_ui.gd").new()
	layer.add_child(shop_ui)
	shop_ui.setup(self, title_font, ui_font)

	skill_ui = load("res://scripts/skill_tree_ui.gd").new()
	layer.add_child(skill_ui)
	skill_ui.setup(self, title_font, ui_font)


func _button_style(bg: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(3)
	s.set_corner_radius_all(10)
	s.shadow_color = Color(0, 0, 0, 0.5)
	s.shadow_size = 6
	return s


func _set_paused(value: bool) -> void:
	paused = value
	pause_layer.visible = value
	info_panel.visible = false
	attack_timer = maxf(attack_timer, 0.3)  # o clique no botão não vira ataque


# ---------------- Loja ----------------

func _tree_from_pause() -> void:
	_set_paused(false)
	_open_tree()


func _open_tree() -> void:
	tree_open = true
	skill_ui.open()
	sfx.play("chest", 0.0)


func _close_tree() -> void:
	tree_open = false
	skill_ui.visible = false
	attack_timer = maxf(attack_timer, 0.3)


func _open_shop() -> void:
	if merchant.is_empty():
		return
	shop_open = true
	shop_ui.open(merchant)
	sfx.play("chest", 0.0)


func _close_shop() -> void:
	shop_open = false
	shop_ui.visible = false
	attack_timer = maxf(attack_timer, 0.3)


## ---- Upgrades modulares (dados em game_data.gd) ----
## Nível comprado (0 = não tem).
func _up(id: String) -> int:
	return int(upgrades.get(id, 0))


## Valor do efeito já multiplicado pelo nível (ex.: 1 salto por nível -> nível 3 = 3 saltos).
func _upv(id: String, key: String) -> float:
	return float(Data.UPGRADES[id].get("values", {}).get(key, 0.0)) * _up(id)


func _max_level(id: String) -> int:
	return int(Data.UPGRADES[id].get("max_level", 1))


## Preço do PRÓXIMO nível (sobe a cada nível já comprado).
func _upgrade_price(id: String) -> int:
	var info: Dictionary = Data.UPGRADES[id]
	return int(round(info.price * (1.0 + float(info.get("price_step", 0.0)) * _up(id))))


## Tenta comprar (ou subir de nível) uma melhoria. Devolve false se faltar ouro.
func _buy_upgrade(id: String) -> bool:
	var price := _upgrade_price(id)
	if gold < price or _up(id) >= _max_level(id):
		return false
	gold -= price
	upgrades[id] = _up(id) + 1
	_wiki_add("items", id)
	sfx.play("level", 0.0)
	sfx.play("coin")
	return true


## Sorteia 3 ou 4 melhorias que ainda dá para comprar. Depois da sala 10 as novas
## (que acumulam níveis) vêm primeiro: até 2 delas por visita.
func _roll_offers() -> Array:
	var late := []
	var early := []
	for id in Data.UPGRADE_ORDER:
		var info: Dictionary = Data.UPGRADES[id]
		if _up(id) >= _max_level(id) or room < int(info.get("min_room", 0)):
			continue
		if int(info.get("min_room", 0)) > 0:
			late.append(id)
		else:
			early.append(id)
	late.shuffle()
	early.shuffle()
	var count := rng.randi_range(3, 4)
	var offers := late.slice(0, mini(2, late.size()))
	for id in early + late.slice(offers.size()):
		if offers.size() >= count:
			break
		offers.append(id)
	offers.shuffle()
	return offers


## A Mercadora aparece a cada 3 salas e depois de cada chefe (menos na última sala).
func _merchant_room() -> bool:
	return room < FINAL_ROOM and (room % 3 == 0 or _is_boss_room())


# ---------------- Wiki / Bestiário (salvos no PC) ----------------

func _load_wiki() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(WIKI_SAVE) != OK:
		return
	for section in wiki:
		if cfg.has_section(section):
			for key in cfg.get_section_keys(section):
				wiki[section][key] = true


func _wiki_add(section: String, id: String) -> void:
	if wiki[section].has(id):
		return
	wiki[section][id] = true
	if not save_wiki:
		return
	var cfg := ConfigFile.new()
	for s in wiki:
		for key in wiki[s]:
			cfg.set_value(s, key, true)
	cfg.save(WIKI_SAVE)


func wiki_known(section: String, id: String) -> bool:
	return wiki[section].has(id)


func _resume() -> void:
	_set_paused(false)


func _restart_from_pause() -> void:
	_set_paused(false)
	_new_run()
	state = "playing"


func _back_to_menu() -> void:
	_set_paused(false)
	_new_run()
	state = "menu"


func _setup_input() -> void:
	# Criado por código para não depender de editar o project.godot à mão.
	var keys := {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP],
		"move_down": [KEY_S, KEY_DOWN],
		"dodge": [KEY_SHIFT],
		"swap": [KEY_SPACE],
		"potion": [KEY_Q],
		"scroll": [KEY_F],
		"buy": [KEY_R],
		"start": [KEY_ENTER, KEY_KP_ENTER],
		"pause": [KEY_ESCAPE, KEY_P],
		"interact": [KEY_E],
		"tree": [KEY_T, KEY_TAB],
		"form": [KEY_C],
		"pact": [KEY_V],
	}
	var mouse := {
		"attack": MOUSE_BUTTON_LEFT,
		"special": MOUSE_BUTTON_RIGHT,
	}
	for action in keys:
		_ensure_action(action)
		for key in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
	for action in mouse:
		_ensure_action(action)
		var mb := InputEventMouseButton.new()
		mb.button_index = mouse[action]
		InputMap.action_add_event(action, mb)


func _ensure_action(action: String) -> void:
	if InputMap.has_action(action):
		InputMap.action_erase_events(action)
	else:
		InputMap.add_action(action)


# =====================================================================
# Partida e salas
# =====================================================================

func _new_run() -> void:
	level = 1
	xp = 0
	gold = 0
	potions = START_POTIONS
	scrolls = START_SCROLLS
	gems = 0
	has_key = false
	kills = 0
	vigor_timer = 0.0
	equip = {}
	equip_count = {}
	upgrades = {}
	shock_cd = 0.0
	mage_shield_cd = 0.0
	regen_shield = 0.0
	regen_delay = 0.0
	swap_buff = 0.0
	synergy_cd = 0.0
	# Árvores sorteadas e zeradas: cada partida monta a sua
	_set_loadout(SkillData.roll(rng))
	resets_left = SkillData.RESETS_PER_RUN
	rerolls_left = SkillData.REROLLS_PER_RUN
	forms.new_run()
	skill_ranks = {}
	skill_stats = {}
	skill_points = SkillData.START_POINTS
	berserk_timer = 0.0
	berserk_cd = 0.0
	dragon_timer = 0.0
	dragon_cd = 0.0
	pact_timer = 0.0
	pact_cd = 0.0
	if skill_ui:
		_close_tree()
	if shop_ui:
		_close_shop()
	for id in EQUIP_ORDER:
		equip[id] = 0.0
		equip_count[id] = 0
	items.clear()
	hp = [_max_hp(0), _max_hp(1)]
	hp_shown = [float(hp[0]), float(hp[1])]
	current = 0
	room = 1
	_start_room()
	_show_loadout_message()


func _is_boss_room() -> bool:
	return room % BOSS_EVERY == 0


func _start_room(rest: bool = false) -> void:
	enemies.clear()
	projectiles.clear()
	effects.clear()
	texts.clear()
	pickups.clear()
	enemy_shots.clear()
	corpses.clear()
	freeze_timer = 0.0
	slow_timer = 0.0
	chest = {}
	merchant = {}
	in_rest = false
	hazards.clear()
	pending_spawns.clear()
	forms.clear_room()
	light_slashes.clear()
	mage_shield = 0.0
	swap_buff = 0.0
	regen_shield = _regen_capacity()  # escudo começa cheio em cada sala
	has_key = false
	room_cleared = false
	pos = PLAYER_START
	attack_timer = 0.0
	dodge_timer = 0.0
	# O amigo caído levanta ao entrar numa sala nova
	for i in 2:
		if hp[i] <= 0:
			hp[i] = int(_max_hp(i) * 0.25)
	if hp[current] <= 0:
		current = 1 - current
	spawn_timer = 1.0
	if rest:  # Ilha Celestial: sem inimigos
		in_rest = true
		to_spawn = 0
		return
	if _is_boss_room():
		# Chefes: Orc Brutal (5, 10, 15), Rei Corrompido (20) e Rainha da Nevasca (25)
		var boss_kind := "orc"
		if room == 20:
			boss_kind = "void"
		elif _act3_room().has("boss"):
			boss_kind = _act3_room().boss
		to_spawn = int(_act3_room().get("count", 3))
		_spawn_enemy(boss_kind, true)
		if boss_kind == "queen":
			# Começa protegida: quebre as joias para a luta começar de verdade
			_queue_jewels(enemies[-1], Act3.JEWELS_PER_PHASE[0])
		_show_message("Sala %d — CHEFE: %s!" % [room, _boss_name(boss_kind)], Color(1.0, 0.45, 0.35))
		if sfx:
			sfx.play("boss", 0.0)
	else:
		to_spawn = mini(4 + room * 2, 22)
		if room >= Act3.START:
			to_spawn = int(_act3_room().count)
		if room == ACT2_START:
			_show_message("ATO 2 — O Abismo: inimigos novos! Use os dois heróis.", PURPLE, 4.5)
		elif room == Act3.START:
			_show_message("ATO 3 — Terras Congeladas: lobos, golens e muito gelo!", Color(0.7, 0.9, 1.0), 4.5)
		else:
			_show_message("Sala %d de %d" % [room, FINAL_ROOM], Color.WHITE)


## Configuração da sala atual do Ato 3 (vazio fora dele). Ver act3_data.gd.
func _act3_room() -> Dictionary:
	return Act3.ROOMS.get(room, {})


## Inimigos que contam para o limite na tela (joias não contam).
func _fighters() -> int:
	var n := 0
	for e in enemies:
		if e.ai != "jewel":
			n += 1
	return n


func _max_on_screen() -> int:
	return int(_act3_room().get("max_on_screen", MAX_ON_SCREEN))


func _spawn_interval() -> float:
	return float(_act3_room().get("interval", SPAWN_INTERVAL))


## Ilha Celestial: sala sem inimigos, com a Mercadora; o santuário de pedra leva à próxima sala.
func _enter_rest() -> void:
	_start_room(true)  # limpa tudo da sala anterior (e levanta quem caiu)
	room_cleared = true
	pos = REST_START
	look_left = false
	merchant = {"pos": REST_MERCHANT, "offers": _roll_offers(), "sold": [], "t": 0.0}
	for i in 2:
		if hp[i] > 0:
			hp[i] = mini(_max_hp(i), hp[i] + int(_max_hp(i) * REST_HEAL))
	_show_message("Ilha Celestial — descansem (+30% de vida) e visitem a Mercadora (E).", Color(1.0, 0.9, 0.55), 4.5)


func _portal_pos() -> Vector2:
	return REST_PORTAL if in_rest else PORTAL_POS


## Na ilha só dá para andar na grama/trilha: leva o ponto para a área andável mais próxima.
func _clamp_rest(p: Vector2) -> Vector2:
	var best := p
	var best_d := INF
	for r: Rect2 in REST_AREAS:
		var c := p.clamp(r.position, r.end)
		var d := c.distance_squared_to(p)
		if d < best_d:
			best_d = d
			best = c
	return best


func _boss_name(kind: String) -> String:
	match kind:
		"void":
			return "Rei Corrompido"
		"queen":
			return "Rainha da Nevasca"
	return "Orc Brutal"


func _on_room_cleared() -> void:
	room_cleared = true
	if room >= FINAL_ROOM:
		state = "victory"
		sfx.play("level", 0.0)
		return
	# Saque e Juros: rende uma parte do ouro guardado
	if _up("up_interest") > 0:
		var bonus := mini(int(gold * _upv("up_interest", "interest")), int(_upv("up_interest", "interest_cap")))
		if bonus > 0:
			gold += bonus
			_float_text(pos + Vector2(0, -150), "Juros +%d ouro" % bonus, GOLD)
			sfx.play("coin")
	# Na sala do chefe o baú vem trancado: precisa da chave que o chefe deixa cair
	chest = {"pos": CHEST_POS, "opened": false, "locked": _is_boss_room()}
	if _is_boss_room():
		_show_message("Pegue a chave do chefe para abrir o baú!", GOLD)
	elif _merchant_room():
		_show_message("Sala limpa! O portal leva à Ilha Celestial da Mercadora.", Color(1.0, 0.9, 0.55), 4.0)
	else:
		_show_message("Sala limpa! Abra o baú e entre no portal.", Color(0.6, 1.0, 0.6))


func _show_message(text: String, color: Color, duration: float = 3.0) -> void:
	message = text
	message_color = color
	message_timer = duration


# =====================================================================
# Atributos (base + nível + equipamentos)
# =====================================================================

func _max_hp(i: int) -> int:
	var base: float = stats_list[i].hp
	# Árvore: + vida do herói e sacrifício de vida máxima (negativo)
	var tree := 1.0 + _sk("knight_hp" if i == 0 else "mage_hp") + _sk("max_hp")
	return maxi(10, int(base * (1.0 + 0.1 * (level - 1)) * tree))


func _damage(i: int) -> int:
	var base: float = stats_list[i].damage
	var gear: float = equip.get("sword", 0.0) if i == 0 else equip.get("hood", 0.0)
	var dmg := base + 2.0 * (level - 1) + 2.0 * gems + 3.0 * gear
	# Sinergia na Troca: bônus de dano logo depois de trocar
	if swap_buff > 0.0:
		dmg *= 1.0 + _upv("up_synergy", "buff")
	# Árvore de Habilidades: ramo do herói + bônus gerais (sacrifícios)
	dmg *= 1.0 + _sk("knight_dmg" if i == 0 else "mage_dmg") + _sk("all_dmg")
	# Estados ativos (só valem para quem está em campo)
	if i == current:
		if i == 0 and _berserk_on():
			dmg *= 1.0 + SkillData.BERSERK_DMG
		if i == 1 and dragon_timer > 0.0:
			dmg *= 1.0 + SkillData.DRAGON_DMG
		if pact_timer > 0.0:
			dmg *= 1.0 + SkillData.PACT_DMG
	return int(round(dmg))


func _speed(i: int) -> float:
	var base: float = stats_list[i].speed
	var mult := 1.3 if vigor_timer > 0.0 else 1.0
	if upgrades.has("up_boots"):
		mult *= 1.2
	if swap_buff > 0.0:
		mult *= 1.0 + _upv("up_synergy", "buff")
	if i == 0 and _berserk_on():
		mult *= 1.0 + SkillData.BERSERK_SPEED
	if i == 1 and dragon_timer > 0.0:
		mult *= 1.0 + SkillData.DRAGON_SPEED
	if i == 0:
		mult *= 1.0 + _sk("knight_speed")  # Tempestade
		if forms.shogun.oni_on():
			mult *= 1.0 + SkillData.ONI_SPEED
		if forms.storm_on():
			mult *= 1.0 + SkillData.STORM_SPEED
	if pact_timer > 0.0:
		mult *= 1.0 + SkillData.PACT_SPEED
	if slow_timer > 0.0:
		mult *= 0.5
	return base * mult


func _attack_cooldown(i: int) -> float:
	var base: float = stats_list[i].cooldown
	if i == 1:
		base /= 1.0 + 0.15 * equip.get("ring", 0.0)
	# Cadência Alta: ataca bem mais rápido
	base /= 1.0 + _upv("up_cadence", "speed")
	# Árvore: velocidade de ataque do ramo; Berserk acelera o Cavaleiro
	var aspd := _sk("knight_aspd" if i == 0 else "mage_aspd")
	if i == 0 and _berserk_on():
		aspd += SkillData.BERSERK_ASPD
	return base / (1.0 + aspd)


func _knight_reach() -> float:
	return KNIGHT.reach + 6.0 * equip.get("sword", 0.0) + _sk("knight_reach")


func _splash_radius() -> float:
	var hood: float = equip.get("hood", 0.0)
	var r := 0.0 if hood <= 0.0 else 30.0 + 15.0 * hood
	r += _sk("mage_splash")
	if dragon_timer > 0.0 and current == 1:
		r += SkillData.DRAGON_SPLASH
	return r


func _damage_reduction() -> float:
	var red: float = 0.07 * equip.get("shield", 0.0)
	if current == 0:
		red += _sk("knight_armor")
	return minf(0.6, red + forms.mage_armor())


# =====================================================================
# Árvore de Habilidades (dados em skill_tree_data.gd)
# =====================================================================

## Soma de um efeito em todos os nós comprados (já multiplicado pelo rank).
func _sk(key: String) -> float:
	return float(skill_stats.get(key, 0.0))


func _recalc_skills() -> void:
	var ratio := [float(hp[0]) / _max_hp(0), float(hp[1]) / _max_hp(1)]
	skill_stats = {}
	for id in skill_ranks:
		var r: int = skill_ranks[id]
		for key in SkillData.NODES[id].effects:
			skill_stats[key] = float(skill_stats.get(key, 0.0)) + float(SkillData.NODES[id].effects[key]) * r
	# Vida máxima mudou: mantém a PORCENTAGEM de vida. Se somasse a diferença,
	# resetar e comprar de novo um nó de vida viraria cura de graça.
	for i in 2:
		if hp[i] > 0:
			hp[i] = clampi(int(round(ratio[i] * _max_hp(i))), 1, _max_hp(i))
			hp_shown[i] = float(hp[i])


func skill_icon(icon: Variant) -> Texture2D:
	if icon is String:
		return alt_icons[icon]
	return skill_icons[int(icon)]


## Troca a combinação de árvores (sorteio da run ou do reset).
func _set_loadout(loadout: Array) -> void:
	skill_loadout = loadout
	var built := SkillData.build(loadout)
	skill_nodes = built.nodes
	skill_edges = built.edges
	skill_roots = built.roots


func _show_loadout_message() -> void:
	var names := [SkillData.TREES[skill_loadout[0]].name, SkillData.TREES[skill_loadout[1]].name]
	_show_message("Árvores desta run: %s + %s  (T)" % names, GOLD, 4.5)


func skill_spent() -> int:
	var total := 0
	for id in skill_ranks:
		total += int(skill_ranks[id]) * int(skill_nodes[id].cost)
	return total


## Fora de combate: sala limpa, Ilha ou antes do primeiro abate da run.
func skill_reset_allowed() -> bool:
	return room_cleared or in_rest or (room == 1 and kills == 0)


## Devolve todos os pontos. reroll = também sorteia outra combinação (limites em skill_tree_data.gd).
func skill_reset(reroll: bool) -> bool:
	if not skill_reset_allowed():
		return false
	if reroll:
		if rerolls_left <= 0:
			return false
		rerolls_left -= 1
	else:
		if resets_left <= 0 or skill_ranks.is_empty():
			return false
		resets_left -= 1
	skill_points += skill_spent()
	skill_ranks = {}
	# As formas desligam, mas as recargas continuam (resetar não recarrega habilidade)
	berserk_timer = 0.0
	dragon_timer = 0.0
	pact_timer = 0.0
	forms.clear()
	projectiles.clear()
	if reroll:
		_set_loadout(SkillData.roll(rng, skill_loadout))
		_show_loadout_message()
	_recalc_skills()
	regen_shield = minf(regen_shield, _regen_capacity())
	sfx.play("special", 0.0)
	return true


func skill_rank(id: String) -> int:
	return int(skill_ranks.get(id, 0))


## Dá para comprar? (tem ponto, não está no máximo e está ligado a um nó comprado ou é raiz)
func skill_can_buy(id: String) -> bool:
	if not skill_nodes.has(id):
		return false  # nó de uma árvore que não saiu nesta run
	var node: Dictionary = skill_nodes[id]
	if skill_rank(id) >= int(node.max) or skill_points < int(node.cost):
		return false
	return skill_reachable(id)


func skill_reachable(id: String) -> bool:
	if skill_rank(id) > 0 or skill_roots.has(id):
		return true
	if skill_nodes[id].get("needs_both_roots", false):
		return skill_rank(skill_roots[0]) > 0 and skill_rank(skill_roots[1]) > 0
	for e in skill_edges:
		if e[0] == id and skill_rank(e[1]) > 0:
			return true
		if e[1] == id and skill_rank(e[0]) > 0:
			return true
	return false


func skill_buy(id: String) -> bool:
	if not skill_can_buy(id):
		return false
	skill_points -= int(skill_nodes[id].cost)
	skill_ranks[id] = skill_rank(id) + 1
	_recalc_skills()
	sfx.play("level", 0.0)
	return true


## Berserk: ligado pela tecla C ou sozinho com pouca vida (só o Cavaleiro).
func _berserk_on() -> bool:
	if _sk("unlock_berserk") <= 0.0:
		return false
	if berserk_timer > 0.0:
		return true
	return hp[0] > 0 and float(hp[0]) / _max_hp(0) < SkillData.BERSERK_LOW_HP


## C: forma do herói em campo (Berserk do Cavaleiro ou Forma Dragão do Mago).
func _activate_form() -> void:
	if current == 0 and _sk("unlock_berserk") > 0.0:
		if berserk_cd > 0.0:
			_show_message("Berserk recarregando (%.0fs)" % ceilf(berserk_cd), Color(1.0, 0.6, 0.5), 1.2)
			return
		berserk_timer = SkillData.BERSERK_TIME
		berserk_cd = SkillData.BERSERK_COOLDOWN
		effects.append({"type": "shock", "pos": _body_pos(), "angle": 0.0, "life": 0.4})
		_show_message("MODO BERSERK!", Color(1.0, 0.3, 0.25), 1.5)
		sfx.play("boss", 0.0)
	elif current == 1 and _sk("unlock_dragon") > 0.0:
		if dragon_cd > 0.0:
			_show_message("Forma Dragão recarregando (%.0fs)" % ceilf(dragon_cd), Color(1.0, 0.7, 0.4), 1.2)
			return
		dragon_timer = SkillData.DRAGON_TIME
		dragon_cd = SkillData.DRAGON_COOLDOWN
		effects.append({"type": "blast", "pos": _body_pos(), "angle": 0.0, "life": 0.25, "radius": 120.0})
		_show_message("FORMA DRAGÃO!", Color(1.0, 0.55, 0.15), 1.5)
		sfx.play("special", 0.0)
	elif current == 0 and _sk("unlock_storm") > 0.0:
		forms.activate_storm()
	elif current == 0 and _sk("unlock_oni") > 0.0:
		forms.shogun.activate()
	elif current == 1 and _sk("unlock_chrono") > 0.0:
		forms.chrono.activate()
	elif current == 1 and _sk("unlock_necro") > 0.0:
		forms.activate_necro()
	else:
		_show_message("Abra a Árvore (T) para liberar a forma deste herói.", Color(0.85, 0.8, 1.0), 2.0)


## V: Pacto de Vínculo — o parceiro sacrifica metade da vida atual; o ativo fica fortíssimo.
func _activate_pact() -> void:
	if _sk("unlock_pact") <= 0.0:
		_show_message("Pacto de Vínculo: libere no centro da Árvore (T).", Color(0.85, 0.8, 1.0), 2.0)
		return
	if pact_cd > 0.0:
		_show_message("Pacto recarregando (%.0fs)" % ceilf(pact_cd), Color(1.0, 0.85, 0.5), 1.2)
		return
	var partner := 1 - current
	if hp[partner] < 4:
		_show_message("O parceiro está fraco demais para o Pacto.", Color(1.0, 0.6, 0.5), 1.5)
		return
	var cost := int(hp[partner] * SkillData.PACT_COST)
	hp[partner] -= cost
	pact_timer = SkillData.PACT_TIME
	pact_cd = SkillData.PACT_COOLDOWN
	effects.append({"type": "revive", "pos": _body_pos(), "angle": 0.0, "life": 1.0})
	_float_text(pos + Vector2(0, -150), "%s sacrificou %d de vida!" % [stats_list[partner].name, cost], Color(1.0, 0.85, 0.4))
	_show_message("PACTO DE VÍNCULO!", GOLD, 1.5)
	sfx.play("level", 0.0)
	sfx.play("boss", 0.0)


func _update_skill_states(delta: float) -> void:
	berserk_timer = maxf(0.0, berserk_timer - delta)
	berserk_cd = maxf(0.0, berserk_cd - delta * forms.chrono.cd_rate())
	dragon_timer = maxf(0.0, dragon_timer - delta)
	dragon_cd = maxf(0.0, dragon_cd - delta * forms.chrono.cd_rate())
	pact_timer = maxf(0.0, pact_timer - delta)
	pact_cd = maxf(0.0, pact_cd - delta)
	# Elo dos Amigos: quem está fora de campo se recupera aos poucos
	var regen := _sk("bench_regen")
	if regen > 0.0:
		var bench := 1 - current
		if hp[bench] > 0 and hp[bench] < _max_hp(bench):
			bench_regen_acc += _max_hp(bench) * regen * delta
			if bench_regen_acc >= 1.0:
				var add := int(bench_regen_acc)
				bench_regen_acc -= add
				hp[bench] = mini(_max_hp(bench), hp[bench] + add)


func _block_chance() -> float:
	return minf(0.3, 0.04 * equip.get("shield", 0.0))


func _special_cooldown() -> float:
	# Sacrifício Arcano deixa a habilidade mais lenta (special_cd positivo)
	return maxf(1.5, SPECIAL_COOLDOWN - 0.4 * equip.get("ring", 0.0)) * (1.0 + _sk("special_cd"))


func _xp_multiplier() -> float:
	return 1.0 + 0.2 * equip.get("grimoire", 0.0)


func _xp_needed() -> int:
	return 20 + 15 * level


func _gain_xp(amount: int) -> void:
	xp += int(round(amount * _xp_multiplier()))
	while xp >= _xp_needed():
		xp -= _xp_needed()
		var old := [_max_hp(0), _max_hp(1)]
		level += 1
		for i in 2:
			if hp[i] > 0:
				hp[i] = mini(_max_hp(i), hp[i] + (_max_hp(i) - old[i]) + int(_max_hp(i) * 0.2))
		skill_points += SkillData.POINTS_PER_LEVEL
		_show_message("Nível %d! +1 ponto na Árvore (T)" % level, GOLD)
		sfx.play("level", 0.0)


func _body_pos() -> Vector2:
	return pos + Vector2(0, HERO_BODY_Y[current])


# =====================================================================
# Loop principal
# =====================================================================

func _process(delta: float) -> void:
	match state:
		"menu":
			if Input.is_action_just_pressed("start") or Input.is_action_just_pressed("attack"):
				_new_run()
				state = "playing"
				attack_timer = 0.3  # evita que o clique de começar já ataque
		"dead", "victory":
			if Input.is_action_just_pressed("start"):
				_new_run()
				state = "playing"
		"playing":
			if tree_open:
				# Árvore aberta: o jogo fica parado; T ou Esc fecha
				if Input.is_action_just_pressed("pause") or Input.is_action_just_pressed("tree"):
					_close_tree()
			elif shop_open:
				# Loja aberta: o jogo fica parado; E ou Esc fecha
				if Input.is_action_just_pressed("pause") or Input.is_action_just_pressed("interact"):
					_close_shop()
			elif Input.is_action_just_pressed("tree") and not paused:
				_open_tree()
			elif Input.is_action_just_pressed("pause"):
				if paused and info_panel.visible:
					info_panel.visible = false  # Esc numa página volta para os botões
				else:
					_set_paused(not paused)
			elif not paused:
				_play(delta)
	_update_ui()
	queue_redraw()


func _play(delta: float) -> void:
	# Mira: do centro do corpo até o mouse
	var to_mouse := get_local_mouse_position() - _body_pos()
	aim_dist = to_mouse.length()
	if to_mouse.length() > 4.0:
		aim = to_mouse.normalized()
	if absf(aim.x) > 0.15:  # pequena folga para o sprite não ficar virando à toa
		look_left = aim.x < 0.0

	if Input.is_action_just_pressed("swap"):
		_swap_character()
	if Input.is_action_just_pressed("potion"):
		_drink_potion()
	if Input.is_action_just_pressed("scroll"):
		_use_scroll()
	if Input.is_action_just_pressed("buy"):
		_buy_potion()
	if Input.is_action_just_pressed("form"):
		_activate_form()
	if Input.is_action_just_pressed("pact"):
		_activate_pact()

	# Movimento e esquiva
	move_dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if freeze_timer > 0.0:  # congelado pelo Espectro de Gelo
		move_dir = Vector2.ZERO
	var still := move_dir == Vector2.ZERO
	if forms.shogun.stance > 0.0:  # postura: firme no lugar
		move_dir = Vector2.ZERO
	moving = move_dir != Vector2.ZERO and dodge_timer <= 0.0
	if dodge_timer > 0.0:
		dodge_timer -= delta
		pos += dodge_dir * DODGE_SPEED * delta
	elif moving:
		# Anda um pouco mais devagar enquanto ataca, para o golpe ficar firme
		var slow := 0.7 if attack_timer > 0.0 else 1.0
		pos += move_dir * _speed(current) * slow * delta
	if in_rest:
		pos = _clamp_rest(pos)
	else:
		pos = pos.clamp(ARENA.position + Vector2(20, 20), ARENA.end - Vector2(20, 20))

	dodge_cd = maxf(0.0, dodge_cd - delta)
	if Input.is_action_just_pressed("dodge") and freeze_timer <= 0.0:
		_press_shift(still)

	# Ataque (segurar o botão ataca em sequência) e habilidade
	attack_timer = maxf(0.0, attack_timer - delta)
	# Mana do Aprendiz: com o Cavaleiro em campo a habilidade recarrega 2x mais rápido
	var cd_speed := 2.0 if upgrades.has("up_mana") and current == 0 else 1.0
	special_cd = maxf(0.0, special_cd - delta * cd_speed * forms.chrono.cd_rate())
	shock_cd = maxf(0.0, shock_cd - delta)
	mage_shield = maxf(0.0, mage_shield - delta)
	mage_shield_cd = maxf(0.0, mage_shield_cd - delta)
	play_time += delta
	swap_buff = maxf(0.0, swap_buff - delta)
	synergy_cd = maxf(0.0, synergy_cd - delta)
	_update_regen_shield(delta)
	_update_orbs(delta)
	_update_skill_states(delta)
	forms.update(delta)
	if dodge_timer <= 0.0 and freeze_timer <= 0.0 and forms.shogun.stance <= 0.0:
		if Input.is_action_just_pressed("special") and special_cd <= 0.0:
			special_cd = _special_cooldown()
			attack_timer = _attack_cooldown(current)
			_special()
		elif Input.is_action_pressed("attack") and attack_timer <= 0.0:
			attack_timer = _attack_cooldown(current)
			_attack()

	flash = maxf(0.0, flash - delta)
	vigor_timer = maxf(0.0, vigor_timer - delta)
	screen_flash = maxf(0.0, screen_flash - delta)
	freeze_timer = maxf(0.0, freeze_timer - delta)
	slow_timer = maxf(0.0, slow_timer - delta)

	# Parte "fantasma" da barra dos heróis: cura aparece na hora, dano desce devagar
	for i in 2:
		if hp[i] >= hp_shown[i]:
			hp_shown[i] = float(hp[i])
		else:
			hp_shown[i] = move_toward(hp_shown[i], hp[i], _max_hp(i) * 0.6 * delta)

	# Inimigos da sala
	spawn_timer -= delta
	if to_spawn > 0 and spawn_timer <= 0.0 and _fighters() < _max_on_screen():
		spawn_timer = _spawn_interval() * (1.0 + _sk("tempo"))
		to_spawn -= 1
		_spawn_enemy(_random_kind(), false)

	_update_enemies(delta)
	_update_projectiles(delta)
	_update_light_slashes(delta)
	_update_enemy_shots(delta)
	_update_hazards(delta)
	_update_snow(delta)
	_update_pickups(delta)
	_update_effects(delta)

	if state != "playing":
		return

	if not room_cleared and to_spawn == 0 and enemies.is_empty():
		_on_room_cleared()

	if not chest.is_empty() and not chest.opened and pos.distance_to(chest.pos) < 55.0:
		if chest.locked and not has_key:
			if message_timer <= 0.0:
				_show_message("Baú trancado: falta a chave do chefe.", Color(1.0, 0.7, 0.4), 1.5)
		else:
			_open_chest()

	if not merchant.is_empty():
		merchant.t += delta
		if pos.distance_to(merchant.pos) < MERCHANT_TALK_DIST and Input.is_action_just_pressed("interact"):
			_open_shop()

	if room_cleared and state == "playing" and pos.distance_to(_portal_pos()) < 60.0:
		sfx.play("portal", 0.0)
		if not in_rest and _merchant_room():
			_enter_rest()  # parada na Ilha Celestial antes da próxima sala
		else:
			room += 1
			_start_room()

	message_timer = maxf(0.0, message_timer - delta)


# =====================================================================
# Combate do jogador
# =====================================================================

func _enemy_radius(e: Dictionary) -> float:
	return e.height * 0.3


func _enemy_center(e: Dictionary) -> Vector2:
	return e.pos + Vector2(0, -e.height * 0.4)


func _attack() -> void:
	if forms.shogun.attack() or forms.chrono.attack():
		return  # combo do Oni ou teleporte do Cronomante
	var dmg := _damage(current)
	# Cadência Alta: golpes mais rápidos, mas um pouco mais fracos
	dmg = maxi(1, int(round(dmg * (1.0 - _upv("up_cadence", "damage_cut")))))
	var body := _body_pos()
	if current == 0:
		# Golpe em arco na direção do mouse
		effects.append({"type": "slash", "pos": body, "angle": aim.angle(), "life": SLASH_TIME, "radius": _knight_reach() - 12.0})
		pos += aim * 10.0  # pequeno avanço no golpe
		sfx.play("swing")
		var reach := _knight_reach()
		var hit_any := false
		for e in enemies:
			var to_enemy: Vector2 = _enemy_center(e) - body
			if e.hp <= 0.0 or to_enemy.length() > reach + _enemy_radius(e):
				continue
			if absf(aim.angle_to(to_enemy)) <= SLASH_ARC or to_enemy.length() < 30.0:
				var swing := int(dmg * forms.shogun.sword_bonus(e))
				var dealt := _hit_enemy(e, swing, true, "physical")
				forms.on_sword_hit(e, swing, dealt)
				_knockback(e, to_enemy.normalized())
				hit_any = true
		forms.shogun.iai = 0.0
		if hit_any:
			effects.append({"type": "spark", "pos": body + aim * 60.0, "angle": 0.0, "life": 0.12})
	else:
		# Bola de fogo na direção do mouse (Fogo Triplo: mais duas em leque, um pouco mais fracas)
		_fireball(body + aim * 24.0, aim * 500.0, dmg, 1.3)
		if upgrades.has("up_triple"):
			for side in [-0.24, 0.24]:
				var v := aim.rotated(side)
				_fireball(body + v * 24.0, v * 500.0, int(ceil(dmg * 0.7)), 1.1)
		sfx.play("fire")


func _special() -> void:
	var dmg := _damage(current)
	var body := _body_pos()
	var grimoire: float = equip.get("grimoire", 0.0)
	sfx.play("special", 0.0)
	if forms.shogun.special():
		return  # ondas do Oni
	if current == 0:
		# Giro: acerta todos em volta (o grimório aumenta o raio)
		var radius := 140.0 + 12.0 * grimoire
		effects.append({"type": "spin", "pos": body, "angle": 0.0, "life": SPIN_TIME, "radius": radius})
		for e in enemies:
			var to_enemy: Vector2 = _enemy_center(e) - body
			if e.hp > 0.0 and to_enemy.length() < radius + _enemy_radius(e):
				var dealt := _hit_enemy(e, int(dmg * 1.5), true, "heavy")
				forms.on_sword_hit(e, int(dmg * 1.5), dealt)
				_knockback(e, to_enemy.normalized() * 1.6)
		# Espada de Luz: o golpe forte solta um corte de energia que atravessa inimigos
		if upgrades.has("up_slash"):
			light_slashes.append({"pos": body + aim * 40.0, "vel": aim * LIGHT_SLASH_SPEED, "damage": int(dmg * 1.3), "life": 0.9, "hit": []})
	else:
		# Explosão de fogo em círculo (o grimório adiciona mais bolas)
		var count := mini(32, 12 + int(4.0 * grimoire) + int(_sk("mage_volley")))
		for i in count:
			var v := Vector2.RIGHT.rotated(TAU * i / count + aim.angle())
			_fireball(body + v * 20.0, v * 420.0, dmg, 1.0)


func _knockback(e: Dictionary, dir: Vector2) -> void:
	if e.mode == "statue" or e.mode == "dive" or e.ai == "jewel":
		return  # joias ficam fixas no lugar
	var force := KNOCKBACK * (0.2 if e.boss or e.kind == "void" else 1.0)
	e.pos = (e.pos + dir * force).clamp(ARENA.position, ARENA.end)


## Tipos de dano: "physical" (espada), "heavy" (giro do Cavaleiro), "magic" (fogo do Mago),
## "pure" (pergaminho/veneno, ignora defesas).
func _hit_enemy(e: Dictionary, dmg: int, play_sound: bool = true, source: String = "physical") -> int:
	var final := _resolve_damage(e, dmg, source)
	e.bar_timer = 2.5
	if final <= 0:
		return 0
	e.hp -= final
	e.flash = 0.12
	_float_text(e.pos + Vector2(0, -e.height * 1.05), str(final), Color.WHITE)
	# Poção verde ativa: o golpe envenena
	if vigor_timer > 0.0:
		e.poison = 3.0
	if play_sound:
		sfx.play("hit")
	return final


## Regras especiais dos inimigos do Ato 2. Devolve o dano que realmente entra na vida.
func _resolve_damage(e: Dictionary, dmg: int, source: String) -> int:
	var top: Vector2 = e.pos + Vector2(0, -e.height * 1.05)
	# Rainha protegida pelas joias (vale até para o pergaminho)
	if e.ai == "queen" and _queen_immune(e):
		if play_time > float(e.get("imm_txt", 0.0)):
			e.imm_txt = play_time + 0.6
			_float_text(top, "Imune! Quebre as joias", Color(0.6, 0.9, 1.0))
		return 0
	if source == "pure":
		return dmg
	var physical := source == "physical" or source == "heavy"
	match e.ai:
		"gargoyle":
			if e.mode == "statue":
				# Estátua: imune; só golpes do Cavaleiro trincam a pedra
				if physical:
					e.statue_hits += 3 if source == "heavy" else 1
					sfx.play("hit")
					if e.statue_hits >= STATUE_HITS:
						e.mode = "fly"
						e.stun = 2.0
						e.vuln = 3.0
						_float_text(top, "Pedra quebrada!", GOLD)
						effects.append({"type": "spark", "pos": _enemy_center(e), "angle": 0.0, "life": 0.12})
						return int(dmg * 1.5)
					_float_text(top, "Trincou %d/%d" % [e.statue_hits, STATUE_HITS], Color(0.85, 0.85, 0.85))
				else:
					_float_text(top, "Imune", Color(0.7, 0.7, 0.7))
				return 0
			if physical and e.vuln <= 0.0:
				dmg = int(dmg * 0.5)  # voando: a espada mal alcança
		"wolf":
			# Ágil: às vezes desvia da bola de fogo (menos durante o bote) — a espada não erra
			if source == "magic" and e.mode != "lunge" and rng.randf() < Act3.WOLF_MAGIC_DODGE:
				_float_text(top, "Desviou!", Color(0.8, 0.9, 1.0))
				return 0
		"jewel":
			# Cristal duro: o fogo só esquenta (60%); a espada estilhaça
			if source == "magic":
				dmg = maxi(1, int(round(dmg * Act3.JEWEL_MAGIC_RESIST)))
		"golem":
			# Gelo maciço: o fogo derrete, a espada quase não entra
			if source == "magic":
				dmg = int(round(dmg * Act3.GOLEM_FIRE_WEAK))
			elif physical:
				dmg = maxi(1, int(round(dmg * Act3.GOLEM_SWORD_RESIST)))
		"wraith", "queen":
			if e.shield > 0.0:
				# Escudo de gelo: fogo derrete rápido, espada quase não arranha
				e.shield -= dmg * (2.0 if source == "magic" else 0.25)
				if e.shield <= 0.0:
					e.shield = 0.0
					_float_text(top, "Escudo de gelo quebrou!", Color(0.6, 0.85, 1.0))
					sfx.play("chest", 0.0)
				else:
					_float_text(top, "Gelo", Color(0.6, 0.85, 1.0))
				e.flash = 0.08
				return 0
		"void":
			if e.barrier > 0.0:
				if source == "electric" or source == "ally":
					return 0  # só golpe de espada quebra a barreira
				if source == "magic":
					# Barreira mágica: absorve e devolve o dano em dobro
					_float_text(top, "Refletido!", PURPLE)
					_damage_player(dmg * 2, e, false)
					return 0
				e.barrier_hits += 3 if source == "heavy" else 1
				if e.barrier_hits >= BARRIER_HITS:
					e.barrier = 0.0
					e.barrier_cd = 7.0
					e.stun = 1.5
					e.vuln = 2.5
					_float_text(top, "Barreira quebrada!", GOLD)
					sfx.play("chest", 0.0)
				else:
					_float_text(top, "Barreira %d/%d" % [e.barrier_hits, BARRIER_HITS], PURPLE)
				return 0
			if source == "physical" and e.stun <= 0.0:
				# Escudo físico: golpe de frente é bloqueado; por trás entra inteiro
				var from_player: float = (pos - e.pos).angle()
				if absf(angle_difference(e.face, from_player)) < VOID_FRONT_ARC:
					_float_text(top, "Bloqueou!", Color(0.75, 0.75, 0.9))
					return int(dmg * 0.15)
	if e.vuln > 0.0:
		dmg = int(dmg * 1.5)
	return dmg


func _update_projectiles(delta: float) -> void:
	for p in projectiles:
		p.pos += p.vel * delta
		p.life -= delta
		for e in enemies:
			if p.has("hit") and p.hit.has(e):
				continue  # já acertou este (ricochete não volta no mesmo)
			var hit_r := 24.0 if p.get("dragon", false) else 10.0
			if e.hp > 0.0 and p.pos.distance_to(_enemy_center(e)) < hit_r + _enemy_radius(e):
				var dealt := _hit_enemy(e, p.damage, true, "magic")
				if p.get("burn", 0.0) > 0.0:
					e.burn = 3.0
					e.burn_dps = p.burn
					e.burn_dark = false
				forms.on_magic_hit(e, p.damage, dealt)
				_knockback(e, p.vel.normalized() * 0.5)
				effects.append({"type": "spark", "pos": p.pos, "angle": 0.0, "life": 0.12})
				# Capuz Arcano: a bola explode e acerta quem está perto
				var splash := _splash_radius()
				if splash > 0.0:
					effects.append({"type": "blast", "pos": p.pos, "angle": 0.0, "life": 0.25, "radius": splash})
					for o in enemies:
						if o != e and o.hp > 0.0 and p.pos.distance_to(_enemy_center(o)) < splash + _enemy_radius(o):
							_hit_enemy(o, int(p.damage * 0.5), false, "magic")
				p.life = 0.0
				# Projétil Ricochete: salta para o inimigo mais perto que ainda não levou
				if p.get("bounces", 0) > 0:
					p.hit.append(e)
					var target: Dictionary = {}
					var best := float(Data.UPGRADES.up_ricochet.values.range)
					for o in enemies:
						if o.hp <= 0.0 or p.hit.has(o):
							continue
						var d: float = p.pos.distance_to(_enemy_center(o))
						if d < best:
							best = d
							target = o
					if not target.is_empty():
						p.bounces -= 1
						p.damage = maxi(1, int(round(p.damage * 0.8)))
						p.vel = (_enemy_center(target) - p.pos).normalized() * p.vel.length()
						p.life = 0.9
						p.bounced = true
				break
	var alive := []
	for p in projectiles:
		if p.life > 0.0 and ROOM_RECT.has_point(p.pos):
			alive.append(p)
	projectiles = alive


## Bola de fogo do Mago (todas passam por aqui para ganhar o Ricochete).
func _fireball(at: Vector2, vel: Vector2, dmg: int, life: float) -> void:
	# Forma Dragão: bola de fogo enorme que queima (Sopro Ardente)
	var dragon := dragon_timer > 0.0 and current == 1
	projectiles.append({"pos": at, "vel": vel, "damage": dmg, "life": life,
		"bounces": int(_upv("up_ricochet", "bounces")), "hit": [],
		"dragon": dragon, "burn": _sk("dragon_burn") if dragon else 0.0})


## Escudo que Regenera: capacidade = % da vida do herói ativo, por nível.
func _regen_capacity() -> float:
	return _max_hp(current) * _upv("up_regen", "capacity")


func _update_regen_shield(delta: float) -> void:
	var cap := _regen_capacity()
	if cap <= 0.0:
		regen_shield = 0.0
		return
	regen_delay = maxf(0.0, regen_delay - delta)
	if regen_delay <= 0.0:
		regen_shield = move_toward(regen_shield, cap, cap * 0.5 * delta)  # enche em 2 s
	regen_shield = minf(regen_shield, cap)


## Posições das orbes em volta do herói ativo.
func _orb_positions() -> Array:
	var out := []
	var n := int(_upv("up_orbit", "orbs"))
	for k in n:
		out.append(_body_pos() + Vector2(80, 0).rotated(orbit_angle + TAU * k / n))
	return out


func _update_orbs(delta: float) -> void:
	if _up("up_orbit") <= 0:
		return
	orbit_angle = fmod(orbit_angle + delta * 3.2, TAU)
	var dmg := 5 + int(_damage(current) * float(Data.UPGRADES.up_orbit.values.damage_mult))
	for o: Vector2 in _orb_positions():
		for e in enemies:
			if e.hp <= 0.0 or o.distance_to(_enemy_center(e)) > 16.0 + _enemy_radius(e):
				continue
			if play_time < float(e.get("orb_t", 0.0)):
				continue
			e.orb_t = play_time + 0.45  # cada inimigo leva no máx. ~2 toques por segundo
			_hit_enemy(e, dmg, false, "pure")
			effects.append({"type": "spark", "pos": o, "angle": 0.0, "life": 0.12})
		# Bloqueia tiros leves (gelo do Espectro)
		var kept := []
		for s in enemy_shots:
			if o.distance_to(s.pos) < 22.0:
				effects.append({"type": "spark", "pos": s.pos, "angle": 0.0, "life": 0.12})
			else:
				kept.append(s)
		enemy_shots = kept


func _update_light_slashes(delta: float) -> void:
	var alive := []
	for s in light_slashes:
		s.pos += s.vel * delta
		s.life -= delta
		for e in enemies:
			if e.hp <= 0.0 or s.hit.has(e):
				continue
			if s.pos.distance_to(_enemy_center(e)) < 34.0 + _enemy_radius(e):
				s.hit.append(e)
				_hit_enemy(e, s.damage, true, "physical")
				_knockback(e, s.vel.normalized())
		if s.life > 0.0 and ROOM_RECT.has_point(s.pos):
			alive.append(s)
	light_slashes = alive


func _update_effects(delta: float) -> void:
	var alive_fx := []
	for f in effects:
		f.life -= delta
		if f.life > 0.0:
			alive_fx.append(f)
	effects = alive_fx

	var alive_corpses := []
	for c in corpses:
		c.life -= delta
		if c.life > 0.0:
			alive_corpses.append(c)
	corpses = alive_corpses

	var alive_txt := []
	for t in texts:
		t.life -= delta
		t.pos.y -= 35.0 * delta
		if t.life > 0.0:
			alive_txt.append(t)
	texts = alive_txt


func _float_text(at: Vector2, text: String, color: Color) -> void:
	texts.append({"pos": at, "text": text, "color": color, "life": 0.8})


## Shift: Parry ou postura (Samurai Shogun) quando couber; senão, esquiva normal.
func _press_shift(still: bool) -> void:
	if dodge_timer > 0.0 or forms.shogun.stance > 0.0:
		return
	if forms.shogun.press_shift(still):
		return
	if dodge_cd > 0.0:
		return
	dodge_dir = move_dir.normalized() if move_dir != Vector2.ZERO else aim
	dodge_timer = DODGE_TIME
	dodge_cd = DODGE_COOLDOWN
	forms.shogun.dash_started()
	sfx.play("dodge")


## Devolve true se o dano entrou (false se esquivou ou bloqueou).
func _damage_player(amount: int, attacker: Dictionary = {}, melee: bool = true) -> bool:
	if state != "playing":
		return false
	# Parry e Oni vêm antes de tudo (o Parry também pega durante a esquiva)
	amount = forms.shogun.intercept(amount, attacker, melee)
	if amount < 0 or dodge_timer > 0.0:
		return false
	# Escudo Azul: Mago invulnerável logo depois da troca
	if current == 1 and mage_shield > 0.0:
		_float_text(pos + Vector2(0, -115), "Protegido!", Color(0.55, 0.8, 1.0))
		return false
	# Escudo: chance de bloquear e redução de dano
	if rng.randf() < _block_chance():
		_float_text(pos + Vector2(0, -125), "Bloqueou!", Color(0.7, 0.85, 1.0))
		sfx.play("hit")
		return false
	amount = maxi(1, int(round(amount * (1.0 - _damage_reduction()))))
	# Árvore: Berserk recebe mais dano (trade-off); Pacto protege o herói ativo
	var taken := 1.0
	if current == 0 and _berserk_on():
		taken += SkillData.BERSERK_TAKEN
	if pact_timer > 0.0:
		taken += SkillData.PACT_TAKEN
	amount = maxi(1, int(round(amount * taken)))
	# Escudo que Regenera: absorve primeiro; qualquer golpe atrasa a recarga
	if _up("up_regen") > 0:
		regen_delay = 4.0
		if regen_shield >= 1.0:
			var absorbed := mini(amount, int(regen_shield))
			regen_shield -= absorbed
			amount -= absorbed
			_float_text(pos + Vector2(0, -105), "Escudo -%d" % absorbed, Color(0.5, 0.95, 1.0))
			if amount <= 0:
				sfx.play("hit")
				return false  # o escudo segurou tudo (gelo não congela)
	hp[current] = maxi(0, hp[current] - amount)
	flash = 0.15
	sfx.play("hurt")
	_float_text(pos + Vector2(0, -125), "-%d" % amount, Color(1.0, 0.35, 0.35))
	# Armadura de Espinhos: o Cavaleiro devolve 20% do golpe corpo a corpo
	if current == 0 and melee and upgrades.has("up_thorns") and not attacker.is_empty() and attacker.hp > 0.0:
		_hit_enemy(attacker, maxi(1, int(round(amount * 0.2))), false, "pure")
		effects.append({"type": "spark", "pos": _enemy_center(attacker), "angle": 0.0, "life": 0.12})
	# Amuleto de Asa: Segunda Chance (uma vez; depois pode comprar de novo)
	if hp[current] == 0 and upgrades.has("up_wing"):
		upgrades.erase("up_wing")
		hp[current] = int(_max_hp(current) * 0.5)
		hp_shown[current] = float(hp[current])
		effects.append({"type": "revive", "pos": _body_pos(), "angle": 0.0, "life": 1.0})
		_show_message("Segunda Chance! %s voltou com 50%% da vida." % stats_list[current].name, Color(1.0, 0.95, 0.6))
		sfx.play("level", 0.0)
		return true
	if hp[current] == 0:
		# Se o outro personagem ainda estiver vivo, troca automaticamente
		var other := 1 - current
		if hp[other] > 0:
			current = other
			_show_message("%s caiu! %s assume." % [stats_list[1 - current].name, stats_list[current].name], Color(1.0, 0.6, 0.4))
		else:
			state = "dead"
			sfx.play("death", 0.0)
	return true


func _heal(i: int, amount: int) -> void:
	hp[i] = mini(_max_hp(i), hp[i] + amount)
	if i == current:
		_float_text(pos + Vector2(0, -125), "+%d" % amount, Color(0.4, 1.0, 0.4))
	else:
		_float_text(pos + Vector2(0, -145), "+%d %s" % [amount, stats_list[i].name], Color(0.4, 1.0, 0.4))
	sfx.play("heal")


func _swap_character() -> void:
	var other := 1 - current
	if hp[other] <= 0:
		return
	current = other
	forms.on_swap()
	# Eco da Troca (árvore): trocar adianta a habilidade especial
	if _sk("swap_refund") > 0.0:
		special_cd = maxf(0.0, special_cd - _sk("swap_refund"))
	# Sinergia na Troca: toda troca dá bônus de velocidade e dano por 3 s;
	# chegando o Mago, ele solta uma rajada de fogo em leque
	if _up("up_synergy") > 0:
		swap_buff = 3.0
		if current == 1 and synergy_cd <= 0.0:
			synergy_cd = 1.5
			var n := int(_upv("up_synergy", "volley")) + 1
			var sdmg := maxi(1, int(_damage(1) * 0.6))
			for k in n:
				var v := aim.rotated(lerpf(-0.55, 0.55, float(k) / (n - 1)))
				_fireball(_body_pos() + v * 24.0, v * 520.0, sdmg, 1.0)
			sfx.play("fire")
	# Escudo Azul: chegou o Mago, 3 s sem levar dano
	if current == 1 and upgrades.has("up_shield") and mage_shield_cd <= 0.0:
		mage_shield = MAGE_SHIELD_TIME
		mage_shield_cd = MAGE_SHIELD_COOLDOWN
	# Onda de Choque: empurra e fere todos em volta
	if upgrades.has("up_shock") and shock_cd <= 0.0:
		shock_cd = SHOCK_COOLDOWN
		var body := _body_pos()
		effects.append({"type": "shock", "pos": body, "angle": 0.0, "life": 0.4})
		sfx.play("special", 0.0)
		var dmg := 8 + 2 * level + gems
		for e in enemies:
			var to_enemy: Vector2 = _enemy_center(e) - body
			if e.hp > 0.0 and to_enemy.length() < SHOCK_RADIUS + _enemy_radius(e):
				_hit_enemy(e, dmg, false, "pure")
				_knockback(e, to_enemy.normalized() * 2.5)


## Poção de vida: cura quem estiver com a menor porcentagem de vida (entre os vivos).
func _drink_potion() -> void:
	if potions <= 0:
		return
	var target := -1
	var lowest := 2.0
	for i in 2:
		var ratio := float(hp[i]) / _max_hp(i)
		if hp[i] > 0 and ratio < 1.0 and ratio < lowest:
			lowest = ratio
			target = i
	if target < 0:
		return
	potions -= 1
	_heal(target, int(_max_hp(target) * POTION_HEAL))


## Pergaminho: magia na tela inteira que fere e paralisa todos os inimigos.
func _use_scroll() -> void:
	if scrolls <= 0 or enemies.is_empty():
		return
	scrolls -= 1
	screen_flash = 0.5
	sfx.play("special", 0.0)
	sfx.play("boss", 0.0)
	var dmg := 40 + 12 * room
	for e in enemies:
		_hit_enemy(e, dmg, false, "pure")
		e.stun = SCROLL_STUN
		e.windup = 0.0
	_show_message("Pergaminho: chuva de meteoros!", PURPLE, 1.5)


func _buy_potion() -> void:
	if gold < POTION_PRICE:
		_show_message("Ouro insuficiente (poção custa %d)." % POTION_PRICE, Color(1.0, 0.7, 0.4), 1.5)
		return
	gold -= POTION_PRICE
	potions += 1
	sfx.play("coin")
	_show_message("Comprou uma poção de vida.", Color(0.5, 1.0, 0.5), 1.5)


# =====================================================================
# Itens no chão
# =====================================================================

func _drop(at: Vector2, type: String, value: int = 0) -> void:
	var offset := Vector2(rng.randf_range(-30.0, 30.0), rng.randf_range(-18.0, 18.0))
	pickups.append({"pos": (at + offset).clamp(ARENA.position, ARENA.end), "type": type, "value": value, "life": PICKUP_LIFE, "t": rng.randf() * 10.0})


func _update_pickups(delta: float) -> void:
	var left := []
	for p in pickups:
		# Chave e gema não somem
		if p.type != "key" and p.type != "gem":
			p.life -= delta
		p.t += delta
		var to_player: Vector2 = pos - p.pos
		var dist := to_player.length()
		# Ímã: puxa os itens próximos; com a sala limpa (ou o Ímã de Moedas), puxa todos
		var magnet := upgrades.has("up_magnet")
		if dist < PICKUP_MAGNET or room_cleared or magnet:
			p.pos += to_player.normalized() * minf(dist, (560.0 if magnet else 420.0) * delta)
		if dist < 28.0:
			_collect(p)
		elif p.life > 0.0:
			left.append(p)
	pickups = left


func _collect(p: Dictionary) -> void:
	var at: Vector2 = p.pos + Vector2(0, -24)
	_wiki_add("items", p.type)
	match p.type:
		"coin", "gold_pile", "gold_sack":
			gold += p.value
			_float_text(at, "+%d ouro" % p.value, GOLD)
			sfx.play("coin")
		"meat":
			_heal(current, int(_max_hp(current) * MEAT_HEAL))
		"potion_red":
			potions += 1
			_float_text(at, "+1 poção de vida", Color(1.0, 0.45, 0.45))
			sfx.play("heal")
		"potion_blue":
			special_cd = 0.0
			_float_text(at, "Habilidade recarregada!", Color(0.45, 0.7, 1.0))
			sfx.play("heal")
		"potion_green":
			vigor_timer = VIGOR_TIME
			_float_text(at, "Vigor! Golpes envenenam", POISON)
			sfx.play("level", 0.0)
		"scroll":
			scrolls += 1
			_float_text(at, "+1 pergaminho", PURPLE)
			sfx.play("chest", 0.0)
		"gem":
			gems += 1
			_float_text(at, "Gema! +2 de dano", PURPLE)
			sfx.play("level", 0.0)
		"key":
			has_key = true
			_float_text(at, "Chave do chefe!", GOLD)
			sfx.play("chest", 0.0)


# =====================================================================
# Inimigos
# =====================================================================

func _random_kind() -> String:
	if room >= Act3.START:
		# Ato 3: sorteio com pesos da tabela da sala (act3_data.gd)
		var pool3: Dictionary = _act3_room().pool
		var total := 0
		for k in pool3:
			total += int(pool3[k])
		var pick := rng.randi() % total
		for k in pool3:
			pick -= int(pool3[k])
			if pick < 0:
				return k
	if room >= ACT2_START:
		# Ato 2: os 4 inimigos complexos aparecem mais, misturados com os antigos
		var act2 := ["skeleton", "orc", "goblin", "wraith", "wraith", "shaman", "gargoyle", "gargoyle", "void", "void"]
		return act2[rng.randi() % act2.size()]
	var pool := ["goblin", "slime"]
	if room >= 2:
		pool.append("skeleton")
	if room >= 3:
		pool.append("orc")
	return pool[rng.randi() % pool.size()]


func _spawn_enemy(kind: String, boss: bool) -> void:
	# Tenta nascer longe do jogador para dar tempo de reagir
	var p := Vector2.ZERO
	for i in 20:
		p = Vector2(
			rng.randf_range(ARENA.position.x + 40.0, ARENA.end.x - 40.0),
			rng.randf_range(ARENA.position.y + 60.0, ARENA.end.y - 120.0))
		if p.distance_to(pos) > SPAWN_SAFE_DISTANCE:
			break
	if boss:
		p = Vector2(0, -40)
	var t: Dictionary = enemy_types[kind]
	var scale := 1.0 + 0.15 * (room - 1)
	var e := {
		"pos": p, "kind": kind, "boss": boss, "ai": t.get("ai", "melee"), "minion": false,
		"hp": t.hp * scale, "max_hp": t.hp * scale, "hp_shown": t.hp * scale, "bar_timer": 0.0,
		"speed": t.speed, "damage": int(t.damage * (1.0 + 0.1 * (room - 1))),
		"cd_max": t.cd, "cd": 0.5 + rng.randf(), "flash": 0.0, "windup": 0.0, "anim": 0.0,
		"stun": 0.0, "poison": 0.0, "poison_tick": 0.0, "vuln": 0.0,
		"moving": false, "phase": rng.randf() * 1000.0,
		"height": t.height, "xp": t.xp, "gold": t.gold, "summon": BOSS_SUMMON_EVERY,
		# Ato 2
		"mode": "fly" if kind == "gargoyle" else "", "mode_t": 0.0, "statue_hits": 0,
		"dive_dir": Vector2.ZERO, "hit_done": false,
		"shield": t.hp * scale * 0.6 if kind == "wraith" else 0.0,
		"barrier": 0.0, "barrier_cd": 4.0 + rng.randf() * 3.0, "barrier_hits": 0, "face": PI,
		"heal_cd": 3.0, "summon_cd": 2.0,
	}
	if boss:
		var mult: float = t.get("boss_mult", 5.0 if kind == "void" else 7.0)
		e.hp *= mult
		e.max_hp = e.hp
		e.hp_shown = e.hp
		e.height *= BOSS_SIZE
		e.damage = int(e.damage * 1.6)
		e.speed *= 0.85
		e.xp *= 8
		e.gold *= 3
	# Ato 3: as ondas ficam mais rápidas a cada sala
	e.speed *= float(_act3_room().get("speed", 1.0))
	# ELITE: só onde a sala permite (act3_data.gd: elite_chance) — nem todo inimigo vira elite
	var elite_chance := float(_act3_room().get("elite_chance", 0.0))
	if not boss and kind != "jewel" and rng.randf() < elite_chance:
		e.elite = true
		e.hp *= Act3.ELITE_HP
		e.max_hp = e.hp
		e.hp_shown = e.hp
		e.damage = int(e.damage * Act3.ELITE_DAMAGE)
		e.speed *= Act3.ELITE_SPEED
		e.height *= Act3.ELITE_SIZE
		e.xp = int(e.xp * Act3.ELITE_REWARD)
		e.gold = int(e.gold * Act3.ELITE_REWARD)
		if kind == "wraith":
			e.shield = e.max_hp * 0.6
	if kind == "queen":
		e.summon_cd = 5.0   # primeiros lobos
		e.heal_cd = 3.5     # primeira nevasca (o timer da nevasca reaproveita heal_cd)
		e.cd = 1.5
		e.phase_n = 1       # barra 1 de 3
		e.phase_pause = 0.0
		e.exposed = false   # true = joias quebradas, dá para bater nela
		e.window = 0.0
		e.lock_hp = e.hp
	_wiki_add("enemies", ("boss_" + kind) if boss else kind)
	enemies.append(e)


## Goblin pequeno e rápido invocado pelo Xamã.
func _spawn_minion(at: Vector2) -> void:
	_spawn_enemy("goblin", false)
	var m: Dictionary = enemies[-1]
	m.pos = (at + Vector2(rng.randf_range(-50, 50), rng.randf_range(-30, 30))).clamp(ARENA.position, ARENA.end)
	m.minion = true
	m.height = 60.0
	m.hp = m.max_hp * 0.5
	m.max_hp = m.hp
	m.hp_shown = m.hp
	m.speed = 145.0
	m.xp = 2
	m.gold = 1


func _update_enemies(delta: float) -> void:
	var summon_points := []
	for e in enemies:
		e.flash = maxf(0.0, e.flash - delta)
		var dt: float = delta * forms.chrono.rate(e)  # Cronomante: inimigo lento vive em câmera lenta
		e.cd = maxf(0.0, e.cd - dt)
		e.anim = maxf(0.0, e.anim - delta)
		e.bar_timer = maxf(0.0, e.bar_timer - delta)
		e.vuln = maxf(0.0, e.vuln - delta)
		# A parte "fantasma" da barra desce devagar até a vida real
		e.hp_shown = move_toward(e.hp_shown, e.hp, e.max_hp * 0.9 * delta)
		# Veneno: dano a cada meio segundo
		if e.poison > 0.0:
			e.poison -= delta
			e.poison_tick -= delta
			if e.poison_tick <= 0.0:
				e.poison_tick = 0.5
				var pd := 2 + room
				e.hp -= pd
				e.bar_timer = 2.5
				_float_text(e.pos + Vector2(0, -e.height * 1.05), str(pd), POISON)
		# Queimadura do Sopro Ardente (Forma Dragão): dano a cada meio segundo
		if e.get("burn", 0.0) > 0.0:
			e.burn -= delta
			e.burn_tick = e.get("burn_tick", 0.0) - delta
			if e.burn_tick <= 0.0:
				e.burn_tick = 0.5
				var bd := maxi(1, int(round(e.burn_dps * 0.5)))
				e.hp -= bd
				e.bar_timer = 2.5
				var burn_col := Color(0.75, 0.45, 1.0) if e.get("burn_dark", false) else Color(1.0, 0.55, 0.15)
				_float_text(e.pos + Vector2(0, -e.height * 1.05), str(bd), burn_col)
		# Rainha: imunidade das joias e as 3 barras de vida (antes de tudo)
		if e.ai == "queen":
			_queen_guard(e)
		# Paralisado pelo pergaminho: não anda nem ataca
		if e.stun > 0.0:
			e.stun -= delta
			e.moving = false
			continue
		match e.ai:
			"wraith":
				_ai_wraith(e, dt)
			"shaman":
				summon_points.append_array(_ai_shaman(e, dt))
			"gargoyle":
				_ai_gargoyle(e, dt)
			"void":
				_ai_void(e, dt)
			# Ato 3 (números em act3_data.gd)
			"wolf":
				_ai_wolf(e, dt)
			"golem":
				_ai_golem(e, dt)
			"queen":
				_ai_queen(e, dt)
			"jewel":
				_ai_jewel(e, dt)
			_:
				_ai_melee(e, dt)
		# Afasta inimigos que ficam um em cima do outro
		for o in enemies:
			if o == e or e.ai == "jewel":  # joia empurra, mas nunca sai do lugar
				continue
			var diff: Vector2 = e.pos - o.pos
			var min_dist: float = (_enemy_radius(e) + _enemy_radius(o)) * 0.9
			if diff.length() < min_dist and diff.length() > 0.01:
				e.pos += diff.normalized() * (min_dist - diff.length()) * 0.5
		e.pos = e.pos.clamp(ARENA.position, ARENA.end)
		# O chefe chama goblins de tempos em tempos
		if e.boss and e.kind == "orc":
			e.summon -= dt
			if e.summon <= 0.0:
				e.summon = BOSS_SUMMON_EVERY
				summon_points.append(e.pos)
				summon_points.append(e.pos)

	var alive := []
	var queen_fell := false
	for e in enemies:
		if e.hp > 0.0:
			alive.append(e)
		else:
			if e.ai == "queen":
				queen_fell = true
			if e.ai == "jewel":
				# Joia estilhaça
				effects.append({"type": "blast", "pos": _enemy_center(e), "angle": 0.0, "life": 0.25, "radius": 70.0})
				sfx.play("chest", 0.0)
			# Inimigos com pose de morte deixam a animação sumindo aos poucos
			if enemy_textures[e.kind].has("death"):
				corpses.append({"kind": e.kind, "pos": e.pos, "height": e.height, "flip": pos.x < e.pos.x, "life": 0.7})
			kills += 1
			forms.on_kill(e)
			# Sede de Sangue: abate durante o Berserk cura o Cavaleiro
			if current == 0 and _berserk_on() and _sk("berserk_heal") > 0.0 and hp[0] > 0:
				var heal := int(_sk("berserk_heal"))
				hp[0] = mini(_max_hp(0), hp[0] + heal)
				_float_text(pos + Vector2(0, -160), "+%d" % heal, Color(1.0, 0.3, 0.3))
			# Espada Vampira: o Cavaleiro em campo recupera vida a cada abate
			if upgrades.has("up_vamp") and current == 0 and hp[0] > 0 and hp[0] < _max_hp(0):
				var vamp := 2 + int(_max_hp(0) * 0.03)
				hp[0] = mini(_max_hp(0), hp[0] + vamp)
				_float_text(pos + Vector2(0, -140), "+%d" % vamp, Color(1.0, 0.35, 0.45))
			_gain_xp(e.xp)
			_enemy_drops(e)
			sfx.play("death")
			if e.boss:
				_show_message("Chefe derrotado! Pegue a chave.", GOLD)
	enemies = alive

	for at in summon_points:
		if enemies.size() < MAX_ON_SCREEN + 4:
			_spawn_minion(at)
	# Rainha caiu: as joias que sobraram se desfazem
	if queen_fell:
		var rest := []
		for e in enemies:
			if e.ai == "jewel":
				effects.append({"type": "blast", "pos": _enemy_center(e), "angle": 0.0, "life": 0.25, "radius": 70.0})
			else:
				rest.append(e)
		enemies = rest
		pending_spawns.clear()
	# Invocações do Ato 3 (lobos da Rainha) e Joias de Gelo (posição exata, sempre nascem)
	for s in pending_spawns:
		var exact: bool = s.size() > 2 and s[2]
		if exact or enemies.size() < _max_on_screen() + 4:
			_spawn_enemy(s[0], false)
			if exact:
				enemies[-1].pos = s[1]
			else:
				enemies[-1].pos = (s[1] + Vector2(rng.randf_range(-60, 60), rng.randf_range(-40, 40))).clamp(ARENA.position, ARENA.end)
			effects.append({"type": "summon", "pos": enemies[-1].pos, "angle": 0.0, "life": 0.6})
	pending_spawns.clear()


# =====================================================================
# Ato 3 — Terras Congeladas (salas 21–25). Números em act3_data.gd
# =====================================================================

## Lobo de Gelo: rodeia o jogador (flanqueia), se agacha piscando e dá um bote rápido.
func _ai_wolf(e: Dictionary, delta: float) -> void:
	var to_player: Vector2 = pos - e.pos
	var d := to_player.length()
	if e.mode == "lunge":
		e.moving = true
		e.mode_t -= delta
		e.pos += e.dive_dir * Act3.WOLF_LUNGE_SPEED * delta
		if not e.hit_done and d < 34.0 + e.height * 0.25:
			e.hit_done = true
			_damage_player(e.damage, e)
		if e.mode_t <= 0.0:
			e.mode = ""
			e.cd = e.cd_max
		return
	if e.windup > 0.0:
		e.moving = false
		e.windup -= delta
		if e.windup <= 0.0:
			# Bote: mira um pouco à frente de para onde você está andando
			var target := pos + move_dir * _speed(current) * Act3.WOLF_LEAD
			e.mode = "lunge"
			e.mode_t = Act3.WOLF_LUNGE_TIME
			e.hit_done = false
			e.dive_dir = (target - e.pos).normalized()
			e.anim = Act3.WOLF_LUNGE_TIME
			sfx.play("dodge")
		return
	# Rodeia: vai e volta até a distância certa e anda de lado (cada lobo para um lado)
	var side := 1.0 if int(e.phase) % 2 == 0 else -1.0
	var radial := to_player.normalized()
	var want := clampf((d - Act3.WOLF_CIRCLE_DIST) / 60.0, -1.0, 1.0)
	e.pos += (radial * want + radial.orthogonal() * side * 0.9).normalized() * e.speed * delta
	e.moving = true
	if e.cd <= 0.0 and d < 320.0:
		e.windup = Act3.WOLF_WINDUP


## Golem de Gelo: lento e resistente. Perto do jogador, soca o chão: um círculo avisa onde vai bater.
func _ai_golem(e: Dictionary, delta: float) -> void:
	var to_player: Vector2 = pos - e.pos
	if e.windup > 0.0:
		e.moving = false
		e.windup -= delta
		if e.windup <= 0.0:
			e.anim = 0.45
		return
	if to_player.length() > Act3.GOLEM_TRIGGER:
		e.moving = true
		e.pos += to_player.normalized() * e.speed * delta
	else:
		e.moving = false
	if e.cd <= 0.0 and to_player.length() < Act3.GOLEM_TRIGGER + 20.0:
		e.cd = e.cd_max
		e.windup = Act3.GOLEM_WINDUP
		hazards.append({"pos": e.pos, "radius": Act3.GOLEM_RADIUS * (1.4 if e.boss else 1.0),
			"warn": Act3.GOLEM_WINDUP, "warn_total": Act3.GOLEM_WINDUP, "damage": e.damage,
			"kind": "slam", "src": e, "done": false, "life": 0.0})


## Rainha da Nevasca (chefe da sala 25): leque de gelo, chama lobos e cria nevascas no chão.
## Abaixo de 50% de vida fica mais rápida e ganha um escudo de gelo (fogo derrete).
func _ai_queen(e: Dictionary, delta: float) -> void:
	var ph: int = e.phase_n
	# Troca de fase: ela fica parada e imune enquanto as joias surgem
	if e.phase_pause > 0.0:
		e.phase_pause -= delta / forms.chrono.rate(e)  # troca de fase em tempo real
		e.moving = false
		e.anim = 0.2
		return
	# Janela de ataque: todas as joias quebradas -> ela fica vulnerável por um tempo;
	# quando o tempo acaba, algumas joias voltam e ela fica imune de novo
	if _jewel_count() == 0 and not e.exposed:
		e.exposed = true
		e.window = Act3.JEWEL_RETURN[ph - 1]
		_show_message("Joias quebradas! Ataquem a Rainha AGORA!", GOLD, 2.5)
		sfx.play("chest", 0.0)
	if e.exposed:
		e.window -= delta / forms.chrono.rate(e)  # lentidão não estica a janela
		if e.window <= 0.0:
			e.exposed = false
			_queue_jewels(e, Act3.JEWELS_RETURNING[ph - 1])
			_show_message("As joias voltaram! Quebre-as de novo.", Color(0.7, 0.9, 1.0), 2.5)
			sfx.play("special", 0.0)
	var haste: float = Act3.QUEEN_PHASE_HASTE[ph - 1]
	e.summon_cd -= delta * haste
	e.heal_cd -= delta * haste
	if e.windup > 0.0:
		e.moving = false
		e.windup -= delta
		if e.windup <= 0.0:
			# Leque de gelo (o mesmo tiro do Espectro: congela e deixa lento)
			e.anim = 0.35
			var from := _enemy_center(e)
			var dir := (_body_pos() - from).normalized()
			var n: int = Act3.QUEEN_PHASE_FAN[ph - 1]
			for k in n:
				var v := dir.rotated(lerpf(-Act3.QUEEN_FAN_SPREAD, Act3.QUEEN_FAN_SPREAD, float(k) / (n - 1)))
				enemy_shots.append({"pos": from + v * 40.0, "vel": v * ICE_SHOT_SPEED, "damage": int(e.damage * 0.6), "life": 3.0, "src": e})
			sfx.play("dodge")
		return
	_keep_distance(e, delta, Act3.QUEEN_NEAR, Act3.QUEEN_FAR)
	if e.cd <= 0.0 and pos.distance_to(e.pos) < 650.0:
		e.cd = e.cd_max / haste
		e.windup = 0.6
	if e.summon_cd <= 0.0:
		e.summon_cd = Act3.QUEEN_SUMMON_CD
		e.anim = 0.6
		effects.append({"type": "summon", "pos": e.pos, "angle": 0.0, "life": 0.6})
		for k in Act3.QUEEN_SUMMON_COUNT:
			pending_spawns.append(["wolf", e.pos])
	if e.heal_cd <= 0.0:
		# Nevasca: o primeiro círculo cai onde você está; os outros, por perto
		e.heal_cd = Act3.QUEEN_BLIZZARD_CD
		e.anim = 0.5
		for k in int(Act3.QUEEN_PHASE_BLIZZARD[ph - 1]):
			var at := pos if k == 0 else pos + Vector2(rng.randf_range(-170, 170), rng.randf_range(-110, 110))
			hazards.append({"pos": at.clamp(ARENA.position, ARENA.end), "radius": Act3.QUEEN_BLIZZARD_RADIUS,
				"warn": Act3.QUEEN_BLIZZARD_WARN + k * 0.15, "warn_total": Act3.QUEEN_BLIZZARD_WARN + k * 0.15,
				"damage": e.damage, "kind": "blizzard", "src": e, "done": false, "life": 0.0})


## ---- Rainha: 3 barras de vida e Joias de Gelo ----

## Imune enquanto houver joia (ou durante a troca de fase).
func _queen_immune(e: Dictionary) -> bool:
	return e.get("phase_pause", 0.0) > 0.0 or _jewel_count() > 0


## Joias vivas + as que vão nascer neste quadro.
func _jewel_count() -> int:
	var n := 0
	for o in enemies:
		if o.ai == "jewel" and o.hp > 0.0:
			n += 1
	for s in pending_spawns:
		if s[0] == "jewel":
			n += 1
	return n


## Agenda joias numa elipse em volta do centro da arena (nascem no fim do quadro).
func _queue_jewels(q: Dictionary, n: int) -> void:
	# Tenta alguns giros da elipse até nenhuma joia nascer em cima da Rainha ou do jogador
	var points := []
	for attempt in 12:
		points.clear()
		var start := rng.randf() * TAU
		var ok := true
		for k in n:
			var a := start + TAU * k / n
			var p := Vector2(cos(a) * Act3.JEWEL_RING.x, 50.0 + sin(a) * Act3.JEWEL_RING.y)
			if p.distance_to(q.pos) < 150.0 or p.distance_to(pos) < 110.0:
				ok = false
			points.append(p)
		if ok:
			break
	for p in points:
		pending_spawns.append(["jewel", p, true])
	q.exposed = false


## Roda todo quadro antes da IA: segura a vida enquanto ela está imune (até veneno/queimadura)
## e não deixa um golpe atravessar de uma barra para a outra. Ao zerar uma barra, troca de fase.
func _queen_guard(e: Dictionary) -> void:
	if _queen_immune(e):
		e.hp = maxf(e.hp, e.lock_hp)
	e.lock_hp = e.hp
	var bar: float = e.max_hp / Act3.QUEEN_PHASES
	var floor_hp: float = bar * (Act3.QUEEN_PHASES - int(e.phase_n))
	if int(e.phase_n) < Act3.QUEEN_PHASES and e.hp <= floor_hp:
		e.hp = floor_hp
		e.lock_hp = floor_hp
		e.phase_n = int(e.phase_n) + 1
		e.phase_pause = Act3.QUEEN_PHASE_PAUSE
		e.windup = 0.0
		_queue_jewels(e, Act3.JEWELS_PER_PHASE[int(e.phase_n) - 1])
		effects.append({"type": "blast", "pos": _enemy_center(e), "angle": 0.0, "life": 0.25, "radius": 160.0})
		_show_message("FASE %d/%d — a Rainha invoca novas joias!" % [e.phase_n, Act3.QUEEN_PHASES], Color(0.7, 0.9, 1.0), 3.0)
		sfx.play("boss", 0.0)


## Joia de Gelo: parada, flutuando; de tempos em tempos atira uma lasca que deixa lento (não congela).
func _ai_jewel(e: Dictionary, _delta: float) -> void:
	e.moving = false
	if e.cd <= 0.0 and pos.distance_to(e.pos) < 700.0:
		e.cd = e.cd_max + rng.randf() * 1.5
		var from := _enemy_center(e)
		var dir := (_body_pos() - from).normalized()
		enemy_shots.append({"pos": from + dir * 24.0, "vel": dir * ICE_SHOT_SPEED * 0.8, "damage": e.damage, "life": 3.0, "freeze": false, "src": e})


func _find_queen() -> Dictionary:
	for o in enemies:
		if o.ai == "queen":
			return o
	return {}


## Perigos no chão: avisam com um círculo que vai enchendo; quando enche, quem estiver dentro leva.
func _update_hazards(delta: float) -> void:
	var left := []
	for h in hazards:
		if not h.done:
			var speed: float = forms.chrono.rate(h.src) if h.kind == "slam" else forms.chrono.flow()
			h.warn -= delta * speed
			var src: Dictionary = h.src
			# Golem morto ou paralisado antes de bater: cancela o soco
			if h.kind == "slam" and (src.hp <= 0.0 or src.stun > 0.0):
				continue
			if h.warn <= 0.0:
				h.done = true
				h.life = 0.4
				sfx.play("hit")
				if pos.distance_to(h.pos) < h.radius:
					if _damage_player(h.damage, src, h.kind == "slam"):
						if h.kind == "slam":
							slow_timer = maxf(slow_timer, Act3.GOLEM_SLOW)
							_float_text(pos + Vector2(0, -150), "Lento!", Color(0.6, 0.85, 1.0))
						else:
							freeze_timer = FREEZE_TIME * 0.8
							slow_timer = maxf(slow_timer, SLOW_TIME)
							_float_text(pos + Vector2(0, -150), "Congelado!", Color(0.6, 0.85, 1.0))
		else:
			h.life -= delta
		if not h.done or h.life > 0.0:
			left.append(h)
	hazards = left


## Neve caindo (só no Ato 3): flocos que descem balançando.
func _update_snow(delta: float) -> void:
	if room < Act3.START or in_rest:
		snowflakes.clear()
		return
	while snowflakes.size() < Act3.SNOW_FLAKES:
		snowflakes.append({"pos": Vector2(rng.randf_range(-660, 660), rng.randf_range(-380, 380)),
			"speed": rng.randf_range(30.0, 80.0), "drift": rng.randf_range(0.0, TAU), "size": rng.randf_range(1.2, 3.2)})
	for f in snowflakes:
		f.drift += delta * 1.5
		f.pos += Vector2(sin(f.drift) * 18.0 - 12.0, f.speed) * delta
		if f.pos.y > 380.0 or f.pos.x < -680.0:
			f.pos = Vector2(rng.randf_range(-640, 700), -380.0)


func _draw_hazards() -> void:
	for h in hazards:
		var r: float = h.radius
		if not h.done:
			# Aviso: contorno + preenchimento crescendo (quando encher, bate)
			var k: float = 1.0 - h.warn / h.warn_total
			var col := Color(0.55, 0.85, 1.0) if h.kind == "blizzard" else Color(0.7, 0.9, 1.0)
			draw_circle(h.pos, r, Color(col, 0.10))
			draw_circle(h.pos, r * k, Color(col, 0.22))
			draw_arc(h.pos, r, 0.0, TAU, 40, Color(col, 0.85), 2.5)
		else:
			# Impacto: estouro branco-azulado e lascas de gelo
			var a: float = h.life / 0.4
			draw_circle(h.pos, r * (1.1 - a * 0.1), Color(0.85, 0.95, 1.0, 0.35 * a))
			draw_arc(h.pos, r * (1.2 - a * 0.2), 0.0, TAU, 40, Color(1, 1, 1, 0.9 * a), 4.0)
			for k in 8:
				var dir := Vector2.RIGHT.rotated(TAU * k / 8.0)
				draw_line(h.pos + dir * r * 0.3, h.pos + dir * r * (0.9 - a * 0.3), Color(0.8, 0.95, 1.0, a), 3.0)


func _draw_snow() -> void:
	if snowflakes.is_empty():
		return
	draw_rect(ROOM_RECT, Act3.COLD_TINT)  # leve tom frio
	for f in snowflakes:
		draw_circle(f.pos, f.size, Color(1, 1, 1, 0.75))


# ---------------- Comportamento de cada tipo de inimigo ----------------

## Corpo a corpo: anda até o jogador, prepara o golpe (pisca) e bate.
func _ai_melee(e: Dictionary, delta: float) -> void:
	var to_player: Vector2 = pos - e.pos
	var reach: float = 26.0 + e.height * 0.22
	if e.windup > 0.0:
		# Preparando o golpe: fica parado; se o jogador ainda estiver perto, acerta
		e.moving = false
		e.windup -= delta
		if e.windup <= 0.0:
			e.anim = 0.25
			if to_player.length() <= reach + 30.0:
				_damage_player(e.damage, e)
	elif to_player.length() > reach:
		e.moving = true
		e.pos += to_player.normalized() * e.speed * delta
	else:
		e.moving = false
		if e.cd <= 0.0:
			e.cd = e.cd_max
			e.windup = ENEMY_WINDUP * (1.5 if e.boss else 1.0)


## Fica entre `near` e `far` do jogador; nessa faixa anda de lado em volta dele.
func _keep_distance(e: Dictionary, delta: float, near: float, far: float) -> void:
	var to_player: Vector2 = pos - e.pos
	var d := to_player.length()
	e.moving = true
	if d < near:
		e.pos -= to_player.normalized() * e.speed * delta
	elif d > far:
		e.pos += to_player.normalized() * e.speed * delta
	else:
		var side := 1.0 if int(e.phase) % 2 == 0 else -1.0
		e.pos += to_player.normalized().orthogonal() * e.speed * 0.4 * side * delta


## Espectro de Gelo: fica longe e atira gelo que congela. Escudo de gelo: fogo derrete.
func _ai_wraith(e: Dictionary, delta: float) -> void:
	if e.windup > 0.0:
		e.moving = false
		e.windup -= delta
		if e.windup <= 0.0:
			e.anim = 0.3
			var from := _enemy_center(e)
			var dir := (_body_pos() - from).normalized()
			enemy_shots.append({"pos": from + dir * 30.0, "vel": dir * ICE_SHOT_SPEED, "damage": e.damage, "life": 3.0, "src": e})
			sfx.play("dodge")
		return
	_keep_distance(e, delta, 200.0, 330.0)
	if e.cd <= 0.0 and pos.distance_to(e.pos) < 520.0:
		e.cd = e.cd_max
		e.windup = 0.5


## Xamã Goblin: fica na retaguarda, invoca goblins e cura os outros inimigos.
## Devolve os pontos onde nascem os goblins invocados.
func _ai_shaman(e: Dictionary, delta: float) -> Array:
	var out := []
	_keep_distance(e, delta, 280.0, 420.0)
	e.summon_cd -= delta
	e.heal_cd -= delta
	if e.summon_cd <= 0.0:
		e.summon_cd = e.cd_max
		e.anim = 0.6
		out.append(e.pos)
		out.append(e.pos)
		effects.append({"type": "summon", "pos": e.pos, "angle": 0.0, "life": 0.6})
	if e.heal_cd <= 0.0:
		e.heal_cd = 4.0
		e.anim = maxf(e.anim, 0.4)
		effects.append({"type": "heal_ring", "pos": _enemy_center(e), "angle": 0.0, "life": 0.6})
		for o in enemies:
			if o != e and o.hp > 0.0 and o.hp < o.max_hp:
				var amount: float = o.max_hp * 0.08
				o.hp = minf(o.max_hp, o.hp + amount)
				_float_text(o.pos + Vector2(0, -o.height * 1.05), "+%d" % int(amount), POISON)
	return out


## Gárgula: voa, mergulha no jogador e às vezes pousa e vira estátua (imune, regenera).
func _ai_gargoyle(e: Dictionary, delta: float) -> void:
	var to_player: Vector2 = pos - e.pos
	match e.mode:
		"statue":
			e.moving = false
			e.mode_t -= delta
			e.hp = minf(e.max_hp, e.hp + e.max_hp * 0.05 * delta)
			if e.mode_t <= 0.0:
				e.mode = "fly"
				e.cd = e.cd_max
		"dive":
			e.moving = true
			e.pos += e.dive_dir * 470.0 * delta
			e.mode_t -= delta
			if not e.hit_done and to_player.length() < 36.0 + e.height * 0.22:
				e.hit_done = true
				_damage_player(e.damage, e)
			if e.mode_t <= 0.0:
				e.cd = e.cd_max
				if rng.randf() < 0.45:
					e.mode = "statue"
					e.mode_t = 3.5
					e.statue_hits = 0
					_float_text(e.pos + Vector2(0, -e.height * 1.05), "Virou pedra!", Color(0.8, 0.8, 0.8))
				else:
					e.mode = "fly"
		_:
			e.moving = true
			var d := to_player.length()
			if d > 170.0:
				e.pos += to_player.normalized() * e.speed * delta
			else:
				e.pos += to_player.normalized().orthogonal() * e.speed * 0.6 * delta
			if e.cd <= 0.0 and d < 360.0:
				e.mode = "dive"
				e.mode_t = 0.55
				e.hit_done = false
				e.dive_dir = to_player.normalized()


## Cavaleiro Corrompido: escudo de frente (vira devagar) e barreira que reflete magia.
func _ai_void(e: Dictionary, delta: float) -> void:
	var to_player: Vector2 = pos - e.pos
	# Vira devagar: dá para esquivar e atacar pelas costas
	e.face = rotate_toward(e.face, to_player.angle(), 1.6 * delta)
	if e.barrier > 0.0:
		e.barrier -= delta
		if e.barrier <= 0.0:
			e.barrier_cd = 7.0
	else:
		e.barrier_cd -= delta
		if e.barrier_cd <= 0.0:
			e.barrier = 4.0
			e.barrier_hits = 0
			sfx.play("special", 0.0)
	_ai_melee(e, delta)


## Projéteis de gelo do Espectro: acertar congela e depois deixa lento.
func _update_enemy_shots(delta: float) -> void:
	var left := []
	for s in enemy_shots:
		var dt: float = delta * forms.chrono.flow()
		s.pos += s.vel * dt
		s.life -= dt
		if s.pos.distance_to(_body_pos()) < 26.0 and (dodge_timer <= 0.0 or forms.shogun.can_catch()):
			if _damage_player(s.damage, s.get("src", {}), false):
				if s.get("freeze", true):
					freeze_timer = FREEZE_TIME
					slow_timer = SLOW_TIME
					_float_text(pos + Vector2(0, -150), "Congelado!", Color(0.6, 0.85, 1.0))
				else:
					slow_timer = maxf(slow_timer, SLOW_TIME * 0.6)  # lasca da joia: só deixa lento
			s.life = 0.0
		if s.life > 0.0 and ROOM_RECT.has_point(s.pos):
			left.append(s)
	enemy_shots = left


## Mais ouro nas salas avançadas: +7% por sala (sala 10 ≈ 1,6x; sala 20 ≈ 2,3x).
## Os preços da Loja não mudam, então no fim do jogo sobra mais para comprar.
func _scaled_gold(base: int) -> int:
	# Saque e Juros: +25% de ouro por nível
	return int(round(base * (1.0 + GOLD_GROWTH * (room - 1)) * (1.0 + _upv("up_interest", "gold"))))


func _enemy_drops(e: Dictionary) -> void:
	if e.ai == "jewel":
		return  # joia não deixa itens
	# Moedas (cada uma vale de 1 a 5)
	var remaining: int = _scaled_gold(e.gold)
	while remaining > 0:
		var v := mini(rng.randi_range(1, _scaled_gold(3)), remaining)
		_drop(e.pos, "coin", v)
		remaining -= v
	if e.boss:
		_drop(e.pos, "key")
		_drop(e.pos, "gem")
		_drop(e.pos, "potion_red")
		for i in 2:
			_drop(e.pos, "gold_pile", _scaled_gold(GOLD_PILE_VALUE))
		return
	if rng.randf() < GOLD_PILE_CHANCE.get(e.kind, 0.0):
		_drop(e.pos, "gold_pile", _scaled_gold(GOLD_PILE_VALUE))
	if rng.randf() < GEM_CHANCE.get(e.kind, 0.0):
		_drop(e.pos, "gem")
	for type in DROP_CHANCES:
		if rng.randf() < DROP_CHANCES[type]:
			_drop(e.pos, type)


# =====================================================================
# Baú e equipamentos
# =====================================================================

func _open_chest() -> void:
	chest.opened = true
	sfx.play("chest", 0.0)
	var boss_chest: bool = chest.locked
	# Raridade sorteada por peso; o baú do chefe é sempre Épico ou melhor
	var r := _roll_rarity()
	if boss_chest:
		r = maxi(2, maxi(r, _roll_rarity()))
		has_key = false
	var rarity: Dictionary = RARITIES[r]
	var item: Dictionary = _roll_equipment()
	_wiki_add("items", "chest")
	_wiki_add("items", item.id)
	var mult: float = rarity.mult
	equip[item.id] += mult
	equip_count[item.id] += 1
	var label := "%s (%s)" % [item.name, rarity.name]
	items.append({"label": label, "color": rarity.color})
	_show_message("Baú: %s — %s" % [label, item.desc], rarity.color, 4.5)
	# O baú também espalha recompensas no chão
	var c: Vector2 = chest.pos
	if boss_chest:
		_drop(c, "gold_sack", _scaled_gold(GOLD_SACK_VALUE))
		_drop(c, "scroll")
	else:
		for i in rng.randi_range(2, 4):
			_drop(c, "coin", rng.randi_range(1, _scaled_gold(3)))
		if rng.randf() < 0.15:
			_drop(c, "scroll")


func _roll_rarity() -> int:
	var total := 0
	for r in RARITIES:
		total += int(r.weight)
	var pick := rng.randi() % total
	for i in RARITIES.size():
		pick -= int(RARITIES[i].weight)
		if pick < 0:
			return i
	return 0


func _roll_equipment() -> Dictionary:
	var total := 0
	for it in EQUIPMENT:
		total += int(it.weight)
	var pick := rng.randi() % total
	for it in EQUIPMENT:
		pick -= int(it.weight)
		if pick < 0:
			return it
	return EQUIPMENT[0]


# =====================================================================
# Interface (HUD e telas)
# =====================================================================

func _update_ui() -> void:
	# Canto esquerdo: progresso. Vida dos heróis fica na barra do topo; inventário em ícones.
	var lines := PackedStringArray()
	if in_rest:
		lines.append("Ilha Celestial    Nível %d" % level)
	else:
		lines.append("Sala %d/%d    Nível %d" % [room, FINAL_ROOM, level])
	lines.append("XP %d/%d" % [xp, _xp_needed()])
	if special_cd > 0.0:
		lines.append("Habilidade: %.1fs" % special_cd)
	else:
		lines.append("Habilidade: pronta")
	if vigor_timer > 0.0:
		lines.append("Vigor: %.0fs" % ceilf(vigor_timer))
	hud.text = "\n".join(lines)
	hud.visible = state == "playing"

	msg_label.text = message if message_timer > 0.0 and state == "playing" and not paused and not shop_open else ""
	msg_label.add_theme_color_override("font_color", message_color)

	var in_menu := state == "menu"
	title_label.visible = in_menu
	subtitle_label.visible = in_menu
	controls_label.visible = in_menu
	prompt_label.visible = in_menu
	prompt_label.modulate.a = 0.55 + 0.45 * sin(Time.get_ticks_msec() / 300.0)

	match state:
		"dead":
			overlay.text = "VOCÊS CAÍRAM\n\nSala %d   Nível %d   %d abates   %d ouro\n\nPressione ENTER para tentar de novo" % [room, level, kills, gold]
		"victory":
			overlay.text = "VITÓRIA!\n\nVocês limparam todas as %d salas.\nNível %d   %d abates   %d ouro   %d equipamentos\n\nPressione ENTER para jogar de novo" % [FINAL_ROOM, level, kills, gold, items.size()]
		_:
			overlay.text = ""


# =====================================================================
# Desenho
# =====================================================================

func _draw() -> void:
	# A partir da sala 11 (Ato 2) o fundo muda para a masmorra do Abismo
	var act2 := room >= ACT2_START and state != "menu"
	var bg := room2_tex if act2 else room_tex
	if room >= Act3.START and state != "menu":
		bg = room3_tex  # Ato 3: neve
	if in_rest and state != "menu":
		bg = island_tex  # Ilha Celestial da Mercadora
	draw_texture_rect(bg, ROOM_RECT, false)

	if state == "menu":
		_draw_menu()
		return

	# Portal aberto (brilho pulsando)
	if room_cleared and state == "playing":
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 200.0)
		var pp := _portal_pos()
		draw_circle(pp, 46.0 + pulse * 8.0, Color(0.7, 0.3, 1.0, 0.25 + 0.2 * pulse))
		draw_arc(pp, 40.0, 0.0, TAU, 32, Color(PURPLE, 0.9), 3.0)
		if in_rest:
			_draw_small_text(pp + Vector2(-62, -52), "Próxima sala", Color(0.9, 0.8, 1.0), 16)

	_draw_chest()
	_draw_merchant()
	for p in pickups:
		_draw_pickup(p)

	# Inimigos morrendo (pose de morte sumindo)
	for c in corpses:
		var ctex: Texture2D = enemy_textures[c.kind]["death"]
		_draw_sprite(ctex, c.pos, c.height / ART_HEIGHT, c.flip, Color(1, 1, 1, clampf(c.life / 0.5, 0.0, 1.0)))

	# Sombras no chão
	for e in enemies:
		_draw_shadow(e.pos, _enemy_radius(e) * 1.3)
	_draw_shadow(pos, 26.0 if current == 0 else 20.0)

	# Aura verde da poção de vigor
	if vigor_timer > 0.0:
		var vp := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 150.0)
		draw_arc(pos + Vector2(0, -6), 30.0 + vp * 4.0, 0.0, TAU, 28, Color(POISON, 0.6), 3.0)

	# Avisos e impactos no chão (Golem e Rainha)
	_draw_hazards()

	# Inimigos atrás do jogador primeiro, depois o jogador, depois os da frente
	for e in enemies:
		if e.pos.y <= pos.y:
			_draw_enemy(e)
	forms.draw_allies(false)
	_draw_player()
	forms.draw_allies(true)
	for e in enemies:
		if e.pos.y > pos.y:
			_draw_enemy(e)

	# Barras de vida por cima de todos
	for e in enemies:
		var bar_y: float = e.pos.y - e.height - 14.0 - _hover(e)
		if not e.boss and (e.bar_timer > 0.0 or e.hp < e.max_hp):
			_draw_health_bar(Vector2(e.pos.x, bar_y), 56.0, 8.0, e.hp / e.max_hp, e.hp_shown / e.max_hp)
		# Escudo de gelo do Espectro: barra azul em cima da vida
		if e.shield > 0.0:
			var sr: float = e.shield / float(e.get("shield_max", e.max_hp * 0.6))
			var srect := Rect2(e.pos.x - 28, bar_y - 14, 56, 5)
			draw_rect(srect.grow(1.5), Color(0.05, 0.05, 0.15, 0.9))
			draw_rect(Rect2(srect.position, Vector2(56.0 * sr, 5)), Color(0.55, 0.85, 1.0))

	_draw_effects()
	forms.draw_arcs()
	forms.chrono.draw_front()
	forms.shogun.draw_front()

	# Gelo do Espectro
	for s in enemy_shots:
		var sback: Vector2 = s.vel.normalized() * -16.0
		draw_circle(s.pos + sback, 6.0, Color(0.6, 0.85, 1.0, 0.35))
		draw_circle(s.pos, 12.0, Color(0.5, 0.8, 1.0, 0.35))
		draw_circle(s.pos, 7.0, Color(0.75, 0.92, 1.0))
		draw_circle(s.pos, 3.0, Color.WHITE)

	# Cortes de energia da Espada de Luz (meia-lua dourada)
	for s in light_slashes:
		var ang: float = s.vel.angle()
		var fade: float = clampf(s.life / 0.3, 0.0, 1.0)
		draw_arc(s.pos - s.vel.normalized() * 26.0, 40.0, ang - 1.1, ang + 1.1, 20, Color(1.0, 0.85, 0.4, 0.35 * fade), 18.0)
		draw_arc(s.pos - s.vel.normalized() * 26.0, 42.0, ang - 1.0, ang + 1.0, 20, Color(1.0, 1.0, 0.9, 0.95 * fade), 5.0)

	# Bolas de fogo com rastro
	for p in projectiles:
		var back: Vector2 = p.vel.normalized() * -14.0
		# Forma Dragão: bola de fogo bem maior e mais vermelha
		var big := 2.0 if p.get("dragon", false) else 1.0
		if skill_loadout[1] == "chrono" and skill_rank("t_root") > 0:
			draw_circle(p.pos + back, 7.0, Color(0.2, 0.8, 0.8, 0.35))  # magia do tempo
			draw_arc(p.pos, 11.0, 0.0, TAU, 16, Color(1.0, 0.82, 0.4), 2.0)
			draw_circle(p.pos, 7.0, Color(0.35, 0.95, 0.9))
			draw_line(p.pos, p.pos + Vector2.RIGHT.rotated(p.life * 14.0) * 7.0, Color.WHITE, 2.0)
			continue
		if skill_loadout[1] == "necro" and skill_rank("n_root") > 0:
			draw_circle(p.pos + back, 7.0, Color(0.4, 0.1, 0.7, 0.4))  # magia sombria
			draw_circle(p.pos, 12.0, Color(0.5, 0.15, 0.9, 0.4))
			draw_circle(p.pos, 7.0, Color(0.2, 0.05, 0.35))
			draw_circle(p.pos, 3.5, Color(0.5, 1.0, 0.7))
			continue
		draw_circle(p.pos + back * big, 7.0 * big, Color(1.0, 0.35, 0.05, 0.35))
		draw_circle(p.pos, 12.0 * big, Color(1.0, 0.3 if big > 1.0 else 0.45, 0.1, 0.35))
		draw_circle(p.pos, 7.0 * big, Color(1.0, 0.65 if big > 1.0 else 0.8, 0.3))
		draw_circle(p.pos, 3.5 * big, Color(1.0, 1.0, 0.85))

	# Mira do mouse
	if state == "playing":
		var m := get_local_mouse_position()
		draw_arc(m, 9.0, 0.0, TAU, 20, Color(1, 1, 1, 0.8), 2.0)
		draw_circle(m, 2.0, Color(1, 1, 1, 0.9))

	# Números e avisos flutuantes
	for t in texts:
		var c: Color = t.color
		c.a = clampf(t.life / 0.4, 0.0, 1.0)
		draw_string_outline(ui_font, t.pos - Vector2(90, 0), t.text, HORIZONTAL_ALIGNMENT_CENTER, 180, 20, 5, Color(0, 0, 0, c.a))
		draw_string(ui_font, t.pos - Vector2(90, 0), t.text, HORIZONTAL_ALIGNMENT_CENTER, 180, 20, c)

	# Neve caindo (Ato 3)
	_draw_snow()

	# Clarão do pergaminho
	if screen_flash > 0.0:
		draw_rect(ROOM_RECT, Color(0.85, 0.6, 1.0, screen_flash * 0.7))

	# Barra de vida do chefe (logo abaixo da barra dos heróis)
	for e in enemies:
		if e.boss and e.ai == "queen":
			_draw_queen_bar(e)
		elif e.boss:
			_draw_health_bar(Vector2(0, -236), 460.0, 16.0, e.hp / e.max_hp, e.hp_shown / e.max_hp)
			var bname := _boss_name(e.kind)
			draw_string_outline(title_font, Vector2(-230, -251), bname, HORIZONTAL_ALIGNMENT_CENTER, 460, 20, 5, Color.BLACK)
			draw_string(title_font, Vector2(-230, -251), bname, HORIZONTAL_ALIGNMENT_CENTER, 460, 20, Color.WHITE)

	_draw_party_bar()
	if state == "playing":
		_draw_inventory()
		_draw_equipment()
		_draw_upgrades()
		_draw_skill_bar()

	# Escurece a tela na derrota/vitória
	if state != "playing":
		draw_rect(ROOM_RECT, Color(0, 0, 0, 0.65))


func _draw_menu() -> void:
	draw_rect(ROOM_RECT, Color(0.04, 0.02, 0.08, 0.62))
	# Faixa escura atrás do título
	draw_rect(Rect2(-640, -300, 1280, 150), Color(0, 0, 0, 0.35))
	# Painel dos controles
	var panel := Rect2(-300, -110, 600, 216)
	draw_rect(panel, Color(0.08, 0.04, 0.14, 0.82))
	draw_rect(panel, Color(GOLD, 0.7), false, 2.0)
	draw_rect(panel.grow(-6.0), Color(PURPLE, 0.35), false, 1.0)
	# Os dois heróis, grandes, de frente um para o outro, respirando
	var bob := sin(Time.get_ticks_msec() / 400.0) * 4.0
	_draw_sprite(textures.knight.idle, Vector2(-430, 250 + bob), 1.25, false, Color.WHITE)
	_draw_sprite(textures.mage.idle, Vector2(430, 250 - bob), 1.0, true, Color.WHITE)
	# Brilho do portal
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 250.0)
	draw_circle(Vector2(0, -305), 30.0 + pulse * 10.0, Color(0.7, 0.3, 1.0, 0.18))


func _draw_shadow(at: Vector2, r: float) -> void:
	var pts := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		pts.append(at + Vector2(cos(a) * r, sin(a) * r * 0.35))
	draw_colored_polygon(pts, Color(0, 0, 0, 0.28))


## Desenha um ícone de item centralizado, com a altura pedida.
func _draw_icon(icon_name: String, center: Vector2, height: float, tint: Color = Color.WHITE) -> void:
	var tex: Texture2D = icons[icon_name]
	var size := Vector2(tex.get_width(), tex.get_height())
	size *= height / size.y
	draw_texture_rect(tex, Rect2(center - size / 2.0, size), false, tint)


## Texto pequeno com contorno (contadores do HUD).
func _draw_small_text(at: Vector2, text: String, color: Color = Color.WHITE, size: int = 16) -> void:
	draw_string_outline(ui_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color.BLACK)
	draw_string(ui_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## Inventário no canto esquerdo: ouro, poções (Q), pergaminhos (F), gemas e chave.
func _draw_inventory() -> void:
	var base := Vector2(-640 + 30, -360 + 146)  # tela (30, 146), abaixo do texto do canto
	var x := base.x
	var entries := [
		["coin", str(gold), GOLD],
		["potion_red", "%d Q" % potions, Color.WHITE],
		["scroll", "%d F" % scrolls, Color.WHITE],
		["gem", str(gems), PURPLE],
	]
	if has_key:
		entries.append(["key", "", GOLD])
	for entry in entries:
		_draw_icon(entry[0], Vector2(x, base.y), 26.0)
		if entry[1] != "":
			_draw_small_text(Vector2(x + 15, base.y + 7), entry[1], entry[2])
		x += 34.0 + 9.0 * str(entry[1]).length()


## Equipamentos no canto direito: ícone de cada equipamento achado e quantas vezes.
func _draw_equipment() -> void:
	var x := 640.0 - 34.0
	var y := -360.0 + 30.0
	for i in range(EQUIP_ORDER.size() - 1, -1, -1):
		var id: String = EQUIP_ORDER[i]
		if equip_count.get(id, 0) <= 0:
			continue
		draw_circle(Vector2(x, y), 19.0, Color(0.05, 0.02, 0.08, 0.6))
		draw_arc(Vector2(x, y), 19.0, 0.0, TAU, 24, Color(GOLD, 0.6), 1.5)
		_draw_icon(id, Vector2(x, y), 28.0)
		if equip_count[id] > 1:
			_draw_small_text(Vector2(x + 6, y + 20), "x%d" % equip_count[id], Color.WHITE, 14)
		x -= 46.0


## Converte um ponto da imagem da barra (1024x254) para a tela.
func _bar_point(p: Vector2) -> Vector2:
	return PARTY_BAR_POS + p * PARTY_BAR_SCALE


## Barra de vida dos dois heróis no topo, usando a arte feita pelo usuário.
## Cavaleiro: barra da esquerda, esvazia em direção ao retrato.
## Mago: barra da direita, esvazia em direção ao retrato.
func _draw_party_bar() -> void:
	var s := PARTY_BAR_SCALE
	# Brilho atrás do coração (rosa do cavaleiro, azul do mago)
	var heart := _bar_point(HEART_CENTER)
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 350.0)
	draw_circle(heart + Vector2(-10, 0), 34.0 + pulse * 4.0, Color(0.85, 0.3, 1.0, 0.25))
	draw_circle(heart + Vector2(10, 0), 34.0 + pulse * 4.0, Color(0.3, 0.55, 1.0, 0.25))

	var size := Vector2(party_bar_tex.get_width(), party_bar_tex.get_height()) * s
	draw_texture_rect(party_bar_tex, Rect2(PARTY_BAR_POS, size), false)

	for i in 2:
		var r: Rect2 = party_bar_rects[i]
		var bar := Rect2(_bar_point(r.position), r.size * s)
		var w := bar.size.x
		var ratio := clampf(float(hp[i]) / _max_hp(i), 0.0, 1.0)
		var shown := clampf(hp_shown[i] / _max_hp(i), ratio, 1.0)
		var empty := Color(0.1, 0.03, 0.06, 0.95)
		var ghost := Color(1.0, 0.9, 0.75, 0.9)
		if i == 0:
			# Cheia a partir da esquerda (retrato do cavaleiro)
			var x_fill := bar.position.x + w * ratio
			var x_ghost := bar.position.x + w * shown
			draw_rect(Rect2(x_ghost, bar.position.y, bar.end.x - x_ghost, bar.size.y), empty)
			draw_rect(Rect2(x_fill, bar.position.y, x_ghost - x_fill, bar.size.y), ghost)
		else:
			# Cheia a partir da direita (retrato do mago)
			var x_fill2 := bar.end.x - w * ratio
			var x_ghost2 := bar.end.x - w * shown
			draw_rect(Rect2(bar.position.x, bar.position.y, x_ghost2 - bar.position.x, bar.size.y), empty)
			draw_rect(Rect2(x_ghost2, bar.position.y, x_fill2 - x_ghost2, bar.size.y), ghost)
		# Números da vida em cima da barra
		var label := "%d/%d" % [hp[i], _max_hp(i)]
		var baseline := bar.position.y + bar.size.y / 2.0 + 6.0
		draw_string_outline(ui_font, Vector2(bar.position.x, baseline), label, HORIZONTAL_ALIGNMENT_CENTER, w, 15, 4, Color.BLACK)
		draw_string(ui_font, Vector2(bar.position.x, baseline), label, HORIZONTAL_ALIGNMENT_CENTER, w, 15, Color.WHITE)

		# Retrato: herói ativo com anel dourado pulsando; o outro fica mais escuro
		var center := _bar_point(PORTRAITS[i])
		var radius := PORTRAIT_RADIUS * s
		if hp[i] <= 0:
			draw_circle(center, radius * 0.9, Color(0, 0, 0, 0.7))
			draw_line(center + Vector2(-12, -12), center + Vector2(12, 12), Color(0.9, 0.15, 0.15), 4.0)
			draw_line(center + Vector2(12, -12), center + Vector2(-12, 12), Color(0.9, 0.15, 0.15), 4.0)
		elif i == current:
			draw_arc(center, radius + 3.0, 0.0, TAU, 40, Color(GOLD, 0.6 + 0.4 * pulse), 3.0)
		else:
			draw_circle(center, radius * 0.9, Color(0, 0, 0, 0.45))


## Barra de vida com moldura, parte "fantasma" (dano recente) e brilho.
func _draw_health_bar(center: Vector2, w: float, h: float, ratio: float, shown_ratio: float) -> void:
	var r := Rect2(center.x - w / 2.0, center.y - h / 2.0, w, h)
	ratio = clampf(ratio, 0.0, 1.0)
	shown_ratio = clampf(shown_ratio, ratio, 1.0)
	draw_rect(r.grow(3.0), Color(0.05, 0.02, 0.05, 0.9))         # moldura escura
	draw_rect(r.grow(1.5), Color(0.55, 0.45, 0.3))               # aro dourado
	draw_rect(r, Color(0.18, 0.05, 0.06))                         # fundo vazio
	draw_rect(Rect2(r.position, Vector2(w * shown_ratio, h)), Color(1.0, 0.92, 0.75))  # dano recente
	var fill := Color(0.85, 0.15, 0.15)
	if ratio < 0.3:
		fill = Color(0.95, 0.35, 0.1)
	draw_rect(Rect2(r.position, Vector2(w * ratio, h)), fill)
	draw_rect(Rect2(r.position, Vector2(w * ratio, h * 0.4)), Color(1, 1, 1, 0.25))  # brilho
	# marcações a cada 25%
	for i in range(1, 4):
		var x := r.position.x + w * i / 4.0
		draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color(0, 0, 0, 0.35), 1.0)


## Barra da Rainha: mostra só a barra ATUAL (1 de 3) e três losangos com as barras que faltam.
## Enquanto está imune, a barra fica azul-gelo e aparece quantas joias faltam quebrar.
func _draw_queen_bar(e: Dictionary) -> void:
	var phases := Act3.QUEEN_PHASES
	var bar: float = e.max_hp / phases
	var ph: int = e.phase_n
	var floor_hp: float = bar * (phases - ph)
	var ratio: float = (e.hp - floor_hp) / bar
	var shown: float = (e.hp_shown - floor_hp) / bar
	var center := Vector2(0, -236)
	_draw_health_bar(center, 460.0, 16.0, ratio, shown)
	var immune := _queen_immune(e)
	if immune:
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 160.0)
		draw_rect(Rect2(center.x - 230, center.y - 8, 460 * clampf(ratio, 0.0, 1.0), 16), Color(0.3, 0.7, 1.0, 0.75 + 0.15 * pulse))
		draw_rect(Rect2(center.x - 230, center.y - 8, 460 * clampf(ratio, 0.0, 1.0), 6), Color(0.85, 0.97, 1.0, 0.5))
	# Nome + fase
	var title := "%s   —   Barra %d/%d" % [_boss_name(e.kind), ph, phases]
	draw_string_outline(title_font, Vector2(-260, -251), title, HORIZONTAL_ALIGNMENT_CENTER, 520, 20, 5, Color.BLACK)
	draw_string(title_font, Vector2(-260, -251), title, HORIZONTAL_ALIGNMENT_CENTER, 520, 20, Color.WHITE)
	# Losangos das barras: cheio = barra que ainda falta
	for k in phases:
		var c := Vector2(-252 - 22 * (phases - 1 - k), -236)
		var left: bool = k >= ph - 1
		var d := 7.0
		var dia := PackedVector2Array([c + Vector2(0, -d), c + Vector2(d, 0), c + Vector2(0, d), c + Vector2(-d, 0)])
		draw_colored_polygon(dia, Color(0.85, 0.2, 0.25) if left else Color(0.2, 0.15, 0.2))
		draw_polyline(dia + PackedVector2Array([dia[0]]), GOLD, 1.5)
	# Situação: imune (joias) ou janela de ataque
	var info := ""
	var col := Color(0.6, 0.9, 1.0)
	if e.phase_pause > 0.0:
		info = "Trocando de fase..."
	elif immune:
		var n := _jewel_count()
		info = "IMUNE — quebre %d joia%s" % [n, "" if n == 1 else "s"]
	elif e.exposed:
		info = "VULNERÁVEL!  %.0fs até as joias voltarem" % ceilf(e.window)
		col = GOLD
	draw_string_outline(ui_font, Vector2(-230, -212), info, HORIZONTAL_ALIGNMENT_CENTER, 460, 16, 4, Color.BLACK)
	draw_string(ui_font, Vector2(-230, -212), info, HORIZONTAL_ALIGNMENT_CENTER, 460, 16, col)


## Joia de Gelo: flutua, brilha e tem um raio de gelo ligado à Rainha. Rachada com menos de metade da vida.
func _draw_jewel(e: Dictionary) -> void:
	var t: float = (Time.get_ticks_msec() + e.phase) / 1000.0
	var bob := sin(t * 2.2) * 6.0
	var center := _enemy_center(e) + Vector2(0, bob)
	var r := _enemy_radius(e)
	var q := _find_queen()
	if not q.is_empty():
		var qc := _enemy_center(q)
		var pulse := 0.5 + 0.5 * sin(t * 6.0)
		draw_line(center, qc, Color(0.55, 0.9, 1.0, 0.18), 10.0)
		draw_line(center, qc, Color(0.8, 0.97, 1.0, 0.55 + 0.3 * pulse), 2.5)
	draw_circle(center, r * 1.6, Color(0.5, 0.85, 1.0, 0.18))
	# Lascas de gelo girando em volta
	for k in 5:
		var a: float = t * 1.6 + TAU * k / 5.0
		draw_circle(center + Vector2(cos(a) * r * 1.5, sin(a) * r * 0.7), 3.0, Color(0.85, 0.97, 1.0, 0.85))
	var frame := "cracked" if e.hp < e.max_hp * 0.5 else "idle"
	var tint := Color.WHITE if e.flash <= 0.0 else Color(1.0, 0.6, 0.6)
	_draw_sprite(enemy_textures["jewel"][frame], e.pos + Vector2(0, bob), e.height / ART_HEIGHT, false, tint)


func _draw_pickup(p: Dictionary) -> void:
	# Pisca nos últimos 3 segundos
	if p.life < 3.0 and int(p.t * 8.0) % 2 == 0:
		return
	var bob := sin(p.t * 5.0) * 4.0
	var height: float = ICON_SIZE.get(p.type, 28.0)
	var center: Vector2 = p.pos + Vector2(0, -height * 0.6 + bob)
	_draw_shadow(p.pos, height * 0.45)
	# Brilho em volta para chamar atenção (cor de acordo com o item)
	var glow := Color(GOLD, 0.25)
	match p.type:
		"potion_red", "meat":
			glow = Color(1.0, 0.35, 0.35, 0.25)
		"potion_blue":
			glow = Color(0.35, 0.6, 1.0, 0.3)
		"potion_green":
			glow = Color(POISON, 0.3)
		"gem", "scroll":
			glow = Color(PURPLE, 0.35)
	draw_circle(center, height * 0.6 + sin(p.t * 6.0) * 2.0, glow)
	_draw_icon(p.type, center, height)


func _draw_effects() -> void:
	for f in effects:
		match f.type:
			"slash":
				# Arco que varre de um lado ao outro durante o golpe
				var t: float = 1.0 - f.life / SLASH_TIME
				var start: float = f.angle - SLASH_ARC
				var end: float = start + SLASH_ARC * 2.0 * minf(1.0, t * 1.6)
				var a: float = 1.0 - t * 0.7
				var rad: float = f.radius
				draw_arc(f.pos, rad - 6.0, start, end, 24, Color(PURPLE, 0.35 * a), 22.0)
				draw_arc(f.pos, rad, start, end, 24, Color(1, 1, 1, 0.9 * a), 5.0)
			"spin":
				var a2: float = f.life / SPIN_TIME
				var rad2: float = f.radius
				draw_arc(f.pos, rad2 * (1.15 - a2 * 0.15), 0.0, TAU, 48, Color(PURPLE, 0.4 * a2), 20.0)
				draw_arc(f.pos, (rad2 + 5.0) * (1.15 - a2 * 0.15), 0.0, TAU, 48, Color(1, 1, 1, 0.9 * a2), 5.0)
			"spark":
				var a3: float = f.life / 0.12
				draw_circle(f.pos, 18.0 * (1.5 - a3 * 0.5), Color(1.0, 0.95, 0.8, 0.6 * a3))
			"summon":
				var a5: float = f.life / 0.6
				draw_circle(f.pos, 70.0 * (1.2 - a5 * 0.2), Color(0.3, 1.0, 0.35, 0.25 * a5))
				draw_arc(f.pos, 70.0 * (1.2 - a5 * 0.2), 0.0, TAU, 32, Color(0.5, 1.0, 0.5, 0.8 * a5), 3.0)
			"heal_ring":
				var a6: float = f.life / 0.6
				draw_arc(f.pos, 40.0 + (1.0 - a6) * 220.0, 0.0, TAU, 48, Color(0.45, 1.0, 0.45, 0.7 * a6), 6.0)
			"shock":
				var a7: float = f.life / 0.4
				var r7: float = SHOCK_RADIUS * (1.0 - a7 * 0.7)
				draw_circle(f.pos, r7, Color(0.55, 0.8, 1.0, 0.18 * a7))
				draw_arc(f.pos, r7, 0.0, TAU, 48, Color(0.85, 0.95, 1.0, 0.9 * a7), 6.0)
				draw_arc(f.pos, r7 * 0.8, 0.0, TAU, 48, Color(PURPLE, 0.6 * a7), 3.0)
			"revive":
				var a8: float = f.life
				draw_circle(f.pos, 40.0 + (1.0 - a8) * 90.0, Color(1.0, 0.95, 0.6, 0.3 * a8))
				for k in 8:
					var dir := Vector2.RIGHT.rotated(TAU * k / 8.0 + (1.0 - a8) * 2.0)
					draw_line(f.pos + dir * 30.0, f.pos + dir * (60.0 + (1.0 - a8) * 80.0), Color(1.0, 1.0, 0.8, a8), 3.0)
			"blast":
				var a4: float = f.life / 0.25
				draw_circle(f.pos, f.radius * (1.1 - a4 * 0.3), Color(1.0, 0.5, 0.15, 0.35 * a4))
				draw_arc(f.pos, f.radius * (1.1 - a4 * 0.3), 0.0, TAU, 28, Color(1.0, 0.85, 0.4, 0.8 * a4), 3.0)


func _draw_chest() -> void:
	if chest.is_empty():
		return
	var c: Vector2 = chest.pos
	_draw_shadow(c + Vector2(0, 10), 34.0)
	var tint := Color(0.55, 0.5, 0.5) if chest.opened else Color.WHITE
	_draw_icon("chest", c + Vector2(0, -18), 54.0, tint)
	if chest.opened:
		return
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 250.0)
	if chest.locked and not has_key:
		# Trancado: mostra a chave que falta, apagada
		_draw_icon("key", c + Vector2(0, -66 + pulse * 3.0), 26.0, Color(1, 1, 1, 0.45))
		draw_arc(c + Vector2(0, -14), 46.0, 0.0, TAU, 28, Color(1.0, 0.4, 0.3, 0.3 + 0.3 * pulse), 2.0)
	else:
		draw_arc(c + Vector2(0, -14), 46.0, 0.0, TAU, 28, Color(GOLD, 0.3 + 0.3 * pulse), 2.0)


## Mercadora Celestial: a anjo atrás do balcão (por cima do balcão desenhado na ilha).
## O balão "SHOP" já faz parte da imagem da ilha. Perto dela aparece o aviso do E.
func _draw_merchant() -> void:
	if merchant.is_empty():
		return
	var m: Vector2 = merchant.pos
	var t: float = merchant.t
	var near := pos.distance_to(m) < MERCHANT_TALK_DIST
	# Poses em sequência lenta (ida e volta), mais rápido quando o jogador chega perto
	var seq := [0, 1, 2, 3, 2, 1]
	var speed := 5.0 if near else 3.0
	var frame: Texture2D = merchant_frames[seq[int(t * speed) % seq.size()]]
	var size := Vector2(frame.get_width(), frame.get_height()) * MERCHANT_SCALE
	draw_texture_rect(frame, Rect2(m + Vector2(-size.x / 2.0, -size.y + 4.0), size), false)
	# Brilho suave em volta quando dá para falar com ela
	if near and not shop_open:
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 250.0)
		draw_arc(m + Vector2(0, -50), 95.0 + pulse * 6.0, 0.0, TAU, 40, Color(1.0, 0.9, 0.5, 0.25 + 0.25 * pulse), 2.0)
		var tip := "E  —  Loja"
		draw_string_outline(title_font, m + Vector2(-90, 34), tip, HORIZONTAL_ALIGNMENT_CENTER, 180, 24, 6, Color.BLACK)
		draw_string(title_font, m + Vector2(-90, 34), tip, HORIZONTAL_ALIGNMENT_CENTER, 180, 24, GOLD)


## Canto inferior esquerdo: habilidades ativas da Árvore (C e V) com recarga, e aviso de pontos.
func _draw_skill_bar() -> void:
	var x := -640.0 + 40.0
	var y := 360.0 - 62.0
	var slots := []
	if current == 0 and _sk("unlock_berserk") > 0.0:
		slots.append(["C", 3, berserk_cd, SkillData.BERSERK_COOLDOWN, _berserk_on()])
	if current == 1 and _sk("unlock_dragon") > 0.0:
		slots.append(["C", 7, dragon_cd, SkillData.DRAGON_COOLDOWN, dragon_timer > 0.0])
	if current == 0 and _sk("unlock_storm") > 0.0:
		slots.append(["C", "s_form", berserk_cd, SkillData.STORM_COOLDOWN, forms.storm_on()])
	if current == 0 and _sk("unlock_parry") > 0.0:
		slots.append(["Shift", "h_parry", forms.shogun.parry_cd, forms.shogun.cooldown(), forms.shogun.stance > 0.0])
	if current == 0 and _sk("unlock_oni") > 0.0:
		slots.append(["C", "h_form", berserk_cd, SkillData.ONI_COOLDOWN, forms.shogun.oni_on()])
	if current == 1 and _sk("unlock_chrono") > 0.0:
		slots.append(["C", "t_form", dragon_cd, SkillData.CHRONO_COOLDOWN, forms.chrono.active()])
	if current == 1 and _sk("unlock_necro") > 0.0:
		slots.append(["C", "n_form", dragon_cd, SkillData.NECRO_COOLDOWN, forms.necro_on()])
	if _sk("unlock_pact") > 0.0:
		slots.append(["V", 11, pact_cd, SkillData.PACT_COOLDOWN, pact_timer > 0.0])
	for s in slots:
		var c := Vector2(x, y)
		var tex: Texture2D = skill_icon(s[1])
		var ready: bool = s[2] <= 0.0
		draw_texture_rect(tex, Rect2(c - Vector2(26, 26), Vector2(52, 52)), false, Color.WHITE if ready else Color(0.7, 0.7, 0.75))
		if not ready:
			# "Relógio" escuro mostrando quanto falta
			var frac: float = s[2] / s[3]
			draw_arc(c, 24.0, -PI / 2.0, -PI / 2.0 + TAU * frac, 32, Color(0, 0, 0, 0.75), 5.0)
			_draw_small_text(c + Vector2(-9, 6), "%d" % ceili(s[2]), Color.WHITE, 15)
		if s[4]:  # ativo agora: anel pulsando
			var pl := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 120.0)
			draw_arc(c, 29.0 + pl * 3.0, 0.0, TAU, 32, Color(1.0, 0.8, 0.3, 0.9), 3.0)
		_draw_small_text(c + Vector2(14, 28), s[0], GOLD, 15)
		x += 64.0
	if skill_points > 0:
		var a := 0.6 + 0.4 * sin(Time.get_ticks_msec() / 250.0)
		_draw_small_text(Vector2(x - 26.0, y + 6.0), "T  Árvore: %d ponto%s" % [skill_points, "" if skill_points == 1 else "s"], Color(0.7, 1.0, 0.75, a), 17)


## Melhorias compradas na Loja: ícones pequenos abaixo dos equipamentos (canto direito).
func _draw_upgrades() -> void:
	var x := 640.0 - 30.0
	var y := -360.0 + 80.0
	for i in range(Data.UPGRADE_ORDER.size() - 1, -1, -1):
		var id: String = Data.UPGRADE_ORDER[i]
		if not upgrades.has(id):
			continue
		var tex: Texture2D = up_icons[id]
		var s := Vector2(tex.get_width(), tex.get_height())
		s *= 32.0 / s.y
		draw_texture_rect(tex, Rect2(Vector2(x, y) - s / 2.0, s), false)
		if _up(id) > 1:  # nível acumulado
			_draw_small_text(Vector2(x + 4, y + 18), "%d" % _up(id), GOLD, 14)
		x -= 38.0
		if x < 640.0 - 30.0 - 38.0 * 8:  # no máximo 8 por linha (não encosta na barra do topo)
			x = 640.0 - 30.0
			y += 40.0
	# Escudo Azul recarregando: aviso pequeno
	if upgrades.has("up_shield") and mage_shield_cd > 0.0 and mage_shield <= 0.0:
		_draw_small_text(Vector2(640 - 190, y + 40), "Escudo Azul: %.0fs" % ceilf(mage_shield_cd), Color(0.6, 0.8, 1.0), 14)


func _enemy_frame(e: Dictionary) -> String:
	var frames: Dictionary = enemy_textures[e.kind]
	if e.mode == "statue":
		return "statue"
	if e.mode == "dive":
		return "attack"
	if e.flash > 0.0 and e.ai != "melee" and frames.has("hurt"):
		return "hurt"
	if e.windup > 0.0 or e.anim > 0.0:
		return "attack"
	if e.barrier > 0.0 and frames.has("barrier"):
		return "barrier"
	if e.moving or e.ai == "gargoyle":
		var step := int((Time.get_ticks_msec() + e.phase) / 180.0) % 2
		return "walk1" if step == 0 else "walk2"
	return "idle"


## Altura em que a gárgula voa (a sombra fica no chão).
func _hover(e: Dictionary) -> float:
	if e.ai == "gargoyle" and (e.mode == "fly" or e.mode == ""):
		return 30.0 + sin((Time.get_ticks_msec() + e.phase) / 250.0) * 6.0
	if e.ai == "gargoyle" and e.mode == "dive":
		return 12.0
	return 0.0


func _draw_enemy(e: Dictionary) -> void:
	if e.ai == "jewel":
		_draw_jewel(e)
		return
	# ELITE: aura gelada pulsando no chão e um losango em cima da cabeça
	if e.get("elite", false):
		var ep := 0.5 + 0.5 * sin((Time.get_ticks_msec() + e.phase) / 140.0)
		var er := _enemy_radius(e)
		draw_arc(e.pos, er * 1.5 + ep * 4.0, 0.0, TAU, 32, Color(0.55, 0.4, 1.0, 0.75), 3.0)
		draw_circle(_enemy_center(e), er * 1.7, Color(0.4, 0.3, 1.0, 0.10 + 0.08 * ep))
		var tip: Vector2 = e.pos + Vector2(0, -e.height - 30.0)
		var dia := PackedVector2Array([tip + Vector2(0, -7), tip + Vector2(6, 0), tip + Vector2(0, 7), tip + Vector2(-6, 0)])
		draw_colored_polygon(dia, Color(0.75, 0.55, 1.0))
	# Rainha imune: bolha de cristal em volta
	if e.ai == "queen" and _queen_immune(e):
		var qp := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 200.0)
		var qc := _enemy_center(e)
		draw_circle(qc, _enemy_radius(e) * 1.6, Color(0.55, 0.88, 1.0, 0.14 + 0.08 * qp))
		draw_arc(qc, _enemy_radius(e) * 1.6, 0.0, TAU, 40, Color(0.85, 0.97, 1.0, 0.85), 3.0)
	var frame := _enemy_frame(e)
	var tex: Texture2D = enemy_textures[e.kind][frame]
	var center := _enemy_center(e) + Vector2(0, -_hover(e))
	var r := _enemy_radius(e)
	var pulse := 0.5 + 0.5 * sin((Time.get_ticks_msec() + e.phase) / 180.0)
	# Escudo de frente do Cavaleiro Corrompido (mostra para onde ele está virado)
	if e.ai == "void" and e.barrier <= 0.0 and e.stun <= 0.0:
		draw_arc(center, r * 1.6, e.face - VOID_FRONT_ARC, e.face + VOID_FRONT_ARC, 20, Color(0.8, 0.8, 1.0, 0.35), 5.0)
	# Aura verde do Xamã invocando/curando
	if e.ai == "shaman" and e.anim > 0.0:
		draw_circle(center, r * 2.0, Color(0.3, 1.0, 0.35, 0.18 + 0.12 * pulse))
	var tint := Color.WHITE
	if e.mode == "statue":
		tint = Color(0.75, 0.75, 0.8)
	if e.poison > 0.0:
		tint = Color(0.65, 1.0, 0.55)   # verde: envenenado
	if e.stun > 0.0:
		tint = Color(0.7, 0.6, 1.0)     # roxo: paralisado
	if e.flash > 0.0:
		tint = Color(1.0, 0.45, 0.45)
	if e.windup > 0.0 and int(e.windup * 20.0) % 2 == 0:
		tint = Color(1.0, 0.85, 0.6)  # pisca antes de atacar (aviso para esquivar)
	var flip: bool = pos.x < e.pos.x  # vira para o jogador
	if e.ai == "void":
		flip = cos(e.face) < 0.0     # o Cavaleiro Corrompido olha para onde o escudo está
	if e.mode == "dive":
		flip = e.dive_dir.x < 0.0
	if frame in ART_FACES_LEFT.get(e.kind, []):
		flip = not flip
	_draw_sprite(tex, e.pos + Vector2(0, -_hover(e)), e.height / ART_HEIGHT, flip, tint)
	# Escudo de gelo do Espectro
	if e.shield > 0.0:
		draw_circle(center, r * 1.5, Color(0.55, 0.85, 1.0, 0.15 + 0.08 * pulse))
		draw_arc(center, r * 1.5, 0.0, TAU, 28, Color(0.75, 0.92, 1.0, 0.7), 2.0)
	# Barreira mágica roxa do Cavaleiro Corrompido
	if e.barrier > 0.0:
		draw_circle(center, r * 1.8, Color(0.6, 0.25, 1.0, 0.2 + 0.12 * pulse))
		draw_arc(center, r * 1.8, 0.0, TAU, 36, Color(PURPLE, 0.9), 3.0)
	# Estátua: anel cinza mostrando quantos golpes faltam
	if e.mode == "statue":
		draw_arc(center, r * 1.5, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - float(e.statue_hits) / STATUE_HITS), 28, Color(0.85, 0.85, 0.85, 0.8), 3.0)


## Desenha um sprite no formato padrão (canvas 360x220, pés em y=210, centro em x=180).
## Espelha em volta dos pés, então o corpo não sai do lugar ao virar.
func _draw_sprite(tex: Texture2D, feet: Vector2, scale: float, flip: bool, tint: Color) -> void:
	var size := Vector2(tex.get_width(), tex.get_height()) * scale
	draw_set_transform(feet, 0.0, Vector2(-1.0 if flip else 1.0, 1.0))
	draw_texture_rect(tex, Rect2(-size.x / 2.0, -FEET_Y * scale, size.x, size.y), false, tint)
	draw_set_transform(Vector2.ZERO)


func _draw_player() -> void:
	var key: String = "knight" if current == 0 else "mage"
	var tint := Color.WHITE
	var body := _body_pos()
	var t := Time.get_ticks_msec() / 1000.0
	var pulse := 0.5 + 0.5 * sin(t * 9.0)
	# --- Auras da Árvore (atrás do herói) ---
	if current == 0 and _berserk_on():
		tint = Color(1.0, 0.62, 0.55)  # Cavaleiro avermelhado
		for k in 3:
			draw_circle(body, 46.0 + k * 10.0 + pulse * 6.0, Color(1.0, 0.15, 0.1, 0.10))
		# Chamas de fúria subindo
		for k in 6:
			var a := TAU * k / 6.0 + t * 2.0
			var base := body + Vector2(cos(a) * 30.0, 30.0)
			draw_line(base, base + Vector2(0, -26.0 - 14.0 * sin(t * 12.0 + k)), Color(1.0, 0.25, 0.15, 0.7), 4.0)
	if current == 1 and dragon_timer > 0.0:
		tint = Color(1.0, 0.82, 0.62)
		draw_circle(body, 60.0 + pulse * 5.0, Color(1.0, 0.45, 0.1, 0.16))
		# Asas de fogo (dois triângulos que batem)
		var flap := sin(t * 7.0) * 10.0
		for side in [-1.0, 1.0]:
			var root := body + Vector2(side * 10.0, -6.0)
			var wing := PackedVector2Array([root,
				root + Vector2(side * 78.0, -46.0 + flap),
				root + Vector2(side * 62.0, -8.0 + flap * 0.5),
				root + Vector2(side * 70.0, 18.0),
				root + Vector2(side * 26.0, 22.0)])
			draw_colored_polygon(wing, Color(1.0, 0.4, 0.08, 0.55))
			draw_polyline(wing + PackedVector2Array([root]), Color(1.0, 0.8, 0.3, 0.9), 2.0)
	if pact_timer > 0.0:
		draw_circle(body, 54.0, Color(1.0, 0.85, 0.3, 0.12))
		draw_arc(body, 54.0 + pulse * 4.0, 0.0, TAU, 40, Color(1.0, 0.85, 0.35, 0.9), 3.0)
		draw_arc(body, 40.0, t * 3.0, t * 3.0 + PI, 20, Color(1.0, 0.95, 0.6, 0.8), 2.0)
	if slow_timer > 0.0:
		tint = Color(0.7, 0.85, 1.0)
	if flash > 0.0:
		tint = Color(1.0, 0.5, 0.5)
	if dodge_timer > 0.0:
		tint.a = 0.5
	forms.draw_aura()
	var pose := _player_frame()
	var hero_tex: Texture2D = forms.player_texture(pose)
	if hero_tex == null:
		hero_tex = textures[key][pose]
	_draw_sprite(hero_tex, pos, HERO_SCALE[current], look_left, tint)
	# Sinergia na Troca: brilho dourado enquanto o bônus dura
	if swap_buff > 0.0:
		var ba := clampf(swap_buff / 0.6, 0.0, 1.0)
		draw_arc(pos + Vector2(0, -4), 34.0, 0.0, TAU, 28, Color(1.0, 0.75, 0.25, 0.7 * ba), 4.0)
	# Escudo que Regenera: anel ciano que enche conforme carrega
	var cap := _regen_capacity()
	if cap > 0.0 and regen_shield > 0.5:
		var ratio := regen_shield / cap
		draw_arc(body, 50.0, -PI / 2.0, -PI / 2.0 + TAU * ratio, 40, Color(0.45, 0.95, 1.0, 0.85), 4.0)
		draw_circle(body, 48.0, Color(0.45, 0.95, 1.0, 0.07 + 0.08 * ratio))
	# Orbes orbitais
	for o: Vector2 in _orb_positions():
		draw_circle(o, 15.0, Color(0.6, 0.4, 1.0, 0.3))
		draw_circle(o, 9.0, Color(0.75, 0.6, 1.0))
		draw_circle(o, 4.0, Color(1.0, 0.95, 1.0))
	# Escudo Azul: bolha em volta do Mago
	if current == 1 and mage_shield > 0.0:
		var sp := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 90.0)
		var blink := 1.0 if mage_shield > 0.8 else sp  # pisca quando está acabando
		draw_circle(_body_pos(), 58.0, Color(0.4, 0.7, 1.0, 0.16 * blink))
		draw_arc(_body_pos(), 58.0 + sp * 2.0, 0.0, TAU, 40, Color(0.6, 0.85, 1.0, 0.85 * blink), 3.0)
	# Congelado: bloco de gelo em volta
	if freeze_timer > 0.0:
		var box := Rect2(body - Vector2(34, 58), Vector2(68, 108))
		draw_rect(box, Color(0.6, 0.85, 1.0, 0.35))
		draw_rect(box, Color(0.85, 0.95, 1.0, 0.9), false, 2.0)


func _player_frame() -> String:
	if state == "dead":
		return "death"
	if flash > 0.0:
		return "hurt"
	if attack_timer > _attack_cooldown(current) * 0.45:
		return "attack"
	if moving:
		return "walk1" if int(Time.get_ticks_msec() / 130) % 2 == 0 else "walk2"
	return "idle"
