extends SceneTree
## Recorta os sprites gerados (fundo de cor lisa) e salva PNGs prontos para o jogo.
## - Heróis: 6 poses em linha -> idle, walk1, walk2, attack, hurt, death
##   salvos num canvas 360x220 com os pés em y=210 e o CENTRO DOS PÉS em x=180,
##   para o corpo não "pular" quando o personagem vira (o game.gd espera esse formato).
## - Inimigos: 4 em linha -> goblin, orc, slime, skeleton (recortados, altura 160px).
## - Sala: copiada como fundo (room.png).
## Rodar: godot --headless --path "<pasta do projeto>" --script res://tools/extract_generated.gd

const CANVAS_W := 360
const CANVAS_H := 220
const FEET_Y := 210
const HERO_HEIGHT := 170.0
const ENEMY_HEIGHT := 160.0
const KEY_TOLERANCE := 0.22  # distância de cor até o fundo para virar transparente
const MIN_RUN := 20          # largura mínima (px) de um bloco para contar como sprite

const HERO_FRAMES := ["idle", "walk1", "walk2", "attack", "hurt", "death"]
const ENEMY_NAMES := ["goblin", "orc", "slime", "skeleton"]


const MONSTER_FRAMES := ["idle", "walk1", "walk2", "attack"]


func _init() -> void:
	# ONLY_ITEMS=1 refaz só os ícones; ONLY_ELITE=1 só os inimigos do Ato 2 (mais rápido)
	if OS.get_environment("ONLY_ITEMS") == "1":
		_items("res://assets/source/items_sheet.webp", "res://assets/sprites/items")
		quit()
		return
	if OS.get_environment("ONLY_ACT3") == "1":
		_act3()
		quit()
		return
	if OS.get_environment("ONLY_SKILLS") == "1":
		_skills()
		quit()
		return
	if OS.get_environment("ONLY_LATE_ICONS") == "1":
		_late_icons()
		quit()
		return
	if OS.get_environment("ONLY_ORC") == "1":
		_orc()
		quit()
		return
	if OS.get_environment("ONLY_SHOP") == "1":
		_shop()
		quit()
		return
	if OS.get_environment("ONLY_ROOM2") == "1":
		_room2("res://assets/source/room2_gen.webp", "res://assets/sprites/room2.png")
		quit()
		return
	if OS.get_environment("ONLY_ELITE") == "1":
		_elite("res://assets/source/elite_sheet.webp")
		quit()
		return
	_hero("res://assets/source/knight_gen.png", "res://assets/sprites/knight", HERO_FRAMES)
	_hero("res://assets/source/mage_gen.png", "res://assets/sprites/mage", HERO_FRAMES)
	# Monstros: 4 poses cada, mesmo formato dos heróis (canvas 360x220, pés centralizados)
	for kind in ENEMY_NAMES:
		var src := "res://assets/source/%s_gen.png" % kind
		if FileAccess.file_exists(ProjectSettings.globalize_path(src)):
			_hero(src, "res://assets/sprites/enemies/" + kind, MONSTER_FRAMES)
	_room("res://assets/source/room_gen.png", "res://assets/sprites/room.png")
	_hud("res://assets/source/hud_bar.png", "res://assets/sprites/hud_bar.png")
	_items("res://assets/source/items_sheet.webp", "res://assets/sprites/items")
	_elite("res://assets/source/elite_sheet.webp")
	_room2("res://assets/source/room2_gen.webp", "res://assets/sprites/room2.png")
	_shop()
	_orc()  # depois dos monstros: troca o orc pela folha nova do usuário
	_late_icons()
	_skills()
	_act3()
	quit()


## Inimigos do Ato 2 (folha do usuário 1024x765, 4 linhas, fundo xadrez "pintado").
## Cada linha: [tipo, nomes das poses na ordem, apelidos (pose que falta -> pose que existe)]
const ELITE_ROWS := [
	["wraith", ["idle", "walk1", "walk2", "attack", "hurt", "death"], {}],
	["shaman", ["idle", "walk1", "walk2", "attack", "hurt", "death"], {}],
	["gargoyle", ["idle", "walk2", "attack", "statue", "death"], {"walk1": "idle", "hurt": "idle"}],
	["void", ["idle", "walk1", "attack", "barrier", "death"], {"walk2": "idle", "hurt": "idle"}],
]
# Recorte feito pelo usuário (fundo transparente de verdade, em tamanho menor).
# É usado como máscara em cima da folha original, que tem resolução maior.
const ELITE_MASK := "res://assets/source/elite_cut.png"


func _elite(src: String) -> void:
	var img := _load(src)
	if img == null:
		return
	var mask_path := ProjectSettings.globalize_path(ELITE_MASK)
	var use_mask := FileAccess.file_exists(mask_path)
	if use_mask:
		var mask := Image.load_from_file(mask_path)
		mask.convert(Image.FORMAT_RGBA8)
		mask.resize(img.get_width(), img.get_height(), Image.INTERPOLATE_BILINEAR)
		for y in img.get_height():
			for x in img.get_width():
				var c := img.get_pixel(x, y)
				c.a = 1.0 if mask.get_pixel(x, y).a > 0.5 else 0.0
				img.set_pixel(x, y, c)
		print("usando o recorte do usuário como máscara")
	var band := img.get_height() / 4.0
	for row in 4:
		var kind: String = ELITE_ROWS[row][0]
		var names: Array = ELITE_ROWS[row][1]
		var aliases: Dictionary = ELITE_ROWS[row][2]
		var strip := img.get_region(Rect2i(0, int(row * band), img.get_width(), int(band)))
		if not use_mask:
			_clear_checker(strip)
		var parts := _split_into(strip, names.size())
		print(kind, ": ", parts.size(), " poses")
		var out := ProjectSettings.globalize_path("res://assets/sprites/enemies/" + kind)
		DirAccess.make_dir_recursive_absolute(out)
		var scale := HERO_HEIGHT / float(parts[0].get_height())
		for i in parts.size():
			var part: Image = parts[i]
			var s := scale
			if part.get_height() * s > FEET_Y:
				s = FEET_Y / float(part.get_height())
			var anchor := _feet_center_x(part) * s
			part.resize(maxi(1, int(part.get_width() * s)), maxi(1, int(part.get_height() * s)), Image.INTERPOLATE_LANCZOS)
			var canvas := Image.create_empty(CANVAS_W, CANVAS_H, false, Image.FORMAT_RGBA8)
			canvas.fill(Color(0, 0, 0, 0))
			canvas.blend_rect(part, Rect2i(Vector2i.ZERO, part.get_size()), Vector2i(CANVAS_W / 2 - int(anchor), FEET_Y - part.get_height()))
			canvas.save_png(out + "/" + names[i] + ".png")
		for alias in aliases:
			DirAccess.copy_absolute(out + "/" + aliases[alias] + ".png", out + "/" + alias + ".png")


## Apaga o xadrez (tons ~14 e ~100, cinza puro) ligado às bordas.
func _clear_checker(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	var stack: Array[Vector2i] = []
	for x in w:
		stack.append(Vector2i(x, 0))
		stack.append(Vector2i(x, h - 1))
	for y in h:
		stack.append(Vector2i(0, y))
		stack.append(Vector2i(w - 1, y))
	while not stack.is_empty():
		var p: Vector2i = stack.pop_back()
		if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h:
			continue
		var i := p.y * w + p.x
		if seen[i] == 1:
			continue
		seen[i] = 1
		var c := img.get_pixelv(p)
		var mx := maxf(c.r, maxf(c.g, c.b)) * 255.0
		var mn := minf(c.r, minf(c.g, c.b)) * 255.0
		var lum := (c.r + c.g + c.b) / 3.0 * 255.0
		var is_checker := mx - mn <= 4.0 and lum <= 112.0
		if not is_checker:
			continue
		img.set_pixelv(p, Color(0, 0, 0, 0))
		stack.append(p + Vector2i(1, 0))
		stack.append(p + Vector2i(-1, 0))
		stack.append(p + Vector2i(0, 1))
		stack.append(p + Vector2i(0, -1))


## Divide por colunas vazias e junta os pedaços menores (projéteis, poeira, faíscas)
## ao vizinho mais próximo até sobrar exatamente `count` poses.
func _split_into(img: Image, count: int) -> Array[Image]:
	var cols: Array[bool] = []
	for x in img.get_width():
		var any := false
		for y in img.get_height():
			if img.get_pixel(x, y).a > 0.5:
				any = true
				break
		cols.append(any)
	var runs: Array[Vector2i] = []
	var start := -1
	for x in img.get_width() + 1:
		var on := x < img.get_width() and cols[x]
		if on and start < 0:
			start = x
		elif not on and start >= 0:
			if x - start >= 3:
				runs.append(Vector2i(start, x))
			start = -1
	while runs.size() > count:
		var smallest := 0
		for i in runs.size():
			if runs[i].y - runs[i].x < runs[smallest].y - runs[smallest].x:
				smallest = i
		var left_gap := 99999 if smallest == 0 else runs[smallest].x - runs[smallest - 1].y
		var right_gap := 99999 if smallest == runs.size() - 1 else runs[smallest + 1].x - runs[smallest].y
		var other := smallest - 1 if left_gap <= right_gap else smallest + 1
		var a := mini(smallest, other)
		runs[a] = Vector2i(runs[a].x, runs[a + 1].y)
		runs.remove_at(a + 1)
	var result: Array[Image] = []
	for r in runs:
		var region := img.get_region(Rect2i(r.x, 0, r.y - r.x, img.get_height()))
		result.append(region.get_region(region.get_used_rect()))
	return result


## Ícones de itens (imagem 4x4 feita pelo usuário, fundo xadrez "pintado").
const ITEM_GRID := [
	["potion_red", "potion_blue", "gold_pile", "coin"],
	["sword", "shield", "ring", "hood"],
	["grimoire", "gem", "chest", "key"],
	["potion_green", "meat", "gold_sack", "scroll"],
]


func _items(src: String, out: String) -> void:
	var img := _load(src)
	if img == null:
		return
	var dir := ProjectSettings.globalize_path(out)
	DirAccess.make_dir_recursive_absolute(dir)
	var cw := img.get_width() / 4.0
	var ch := img.get_height() / 4.0
	for row in 4:
		for col in 4:
			var cell := img.get_region(Rect2i(int(col * cw), int(row * ch), int(cw), int(ch)))
			_clear_border_bg(cell, 10.0, 60.0, 128.0, [])
			if ITEM_GRID[row][col] == "ring":
				# o furo do anel também tem xadrez e não encosta na borda
				_clear_border_bg(cell, 10.0, 60.0, 128.0, [Vector2i(cell.get_width() / 2, int(cell.get_height() * 0.55))])
			_keep_largest(cell)
			var used := cell.get_used_rect()
			var icon := cell.get_region(used)
			var path: String = dir + "/" + ITEM_GRID[row][col] + ".png"
			icon.save_png(path)
			print("  ícone: ", ITEM_GRID[row][col], " ", icon.get_size())


## Apaga o fundo cinza (xadrez) ligado às bordas da imagem, sem atravessar contornos escuros.
## Se `seeds` vier vazio, começa pelas bordas; senão, começa pelos pontos dados.
func _clear_border_bg(img: Image, sat_max: float, lum_min: float, lum_max: float, seeds: Array) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	var stack: Array[Vector2i] = []
	if seeds.is_empty():
		for x in w:
			stack.append(Vector2i(x, 0))
			stack.append(Vector2i(x, h - 1))
		for y in h:
			stack.append(Vector2i(0, y))
			stack.append(Vector2i(w - 1, y))
	else:
		for s in seeds:
			stack.append(s)
	while not stack.is_empty():
		var p: Vector2i = stack.pop_back()
		if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h:
			continue
		var i := p.y * w + p.x
		if seen[i] == 1:
			continue
		seen[i] = 1
		var c := img.get_pixelv(p)
		var mx := maxf(c.r, maxf(c.g, c.b)) * 255.0
		var mn := minf(c.r, minf(c.g, c.b)) * 255.0
		var lum := (c.r + c.g + c.b) / 3.0 * 255.0
		if mx - mn > sat_max or lum < lum_min or lum > lum_max:
			continue
		img.set_pixelv(p, Color(0, 0, 0, 0))
		stack.append(p + Vector2i(1, 0))
		stack.append(p + Vector2i(-1, 0))
		stack.append(p + Vector2i(0, 1))
		stack.append(p + Vector2i(0, -1))


## Barra de vida dos heróis (imagem feita pelo usuário com fundo xadrez "pintado").
## Apaga o xadrez com preenchimento a partir das bordas: só remove cinzas neutros
## ligados à borda, então a moldura de metal no meio não é afetada.
func _hud(src: String, out: String) -> void:
	var img := _load(src)
	if img == null:
		return
	var w := img.get_width()
	var h := img.get_height()
	var seen := PackedByteArray()
	seen.resize(w * h)
	var stack: Array[Vector2i] = []
	for x in w:
		stack.append(Vector2i(x, 0))
		stack.append(Vector2i(x, h - 1))
	for y in h:
		stack.append(Vector2i(0, y))
		stack.append(Vector2i(w - 1, y))
	var removed := 0
	while not stack.is_empty():
		var p: Vector2i = stack.pop_back()
		if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h:
			continue
		var i := p.y * w + p.x
		if seen[i] == 1:
			continue
		seen[i] = 1
		var c := img.get_pixelv(p)
		var mx := maxf(c.r, maxf(c.g, c.b)) * 255.0
		var mn := minf(c.r, minf(c.g, c.b)) * 255.0
		var lum := (c.r + c.g + c.b) / 3.0 * 255.0
		if mx - mn > 8.0 or lum < 54.0 or lum > 104.0:
			continue
		img.set_pixelv(p, Color(0, 0, 0, 0))
		removed += 1
		stack.append(p + Vector2i(1, 0))
		stack.append(p + Vector2i(-1, 0))
		stack.append(p + Vector2i(0, 1))
		stack.append(p + Vector2i(0, -1))
	# Segunda passada só em volta do coração: o brilho rosa/azul tingiu o xadrez,
	# então aceita cinzas levemente coloridos, partindo do que já ficou transparente.
	var glow := Rect2i(400, 30, 224, 194)
	for y in range(glow.position.y, glow.end.y):
		for x in range(glow.position.x, glow.end.x):
			if img.get_pixel(x, y).a == 0.0:
				stack.append(Vector2i(x, y))
	seen.fill(0)
	while not stack.is_empty():
		var p: Vector2i = stack.pop_back()
		if not glow.has_point(p):
			continue
		var i := p.y * w + p.x
		if seen[i] == 1:
			continue
		seen[i] = 1
		var c := img.get_pixelv(p)
		if c.a > 0.0:
			var mx := maxf(c.r, maxf(c.g, c.b)) * 255.0
			var mn := minf(c.r, minf(c.g, c.b)) * 255.0
			var lum := (c.r + c.g + c.b) / 3.0 * 255.0
			if mx - mn > 50.0 or lum < 52.0 or lum > 135.0:
				continue
			img.set_pixelv(p, Color(0, 0, 0, 0))
			removed += 1
		stack.append(p + Vector2i(1, 0))
		stack.append(p + Vector2i(-1, 0))
		stack.append(p + Vector2i(0, 1))
		stack.append(p + Vector2i(0, -1))
	img.save_png(ProjectSettings.globalize_path(out))
	print("barra de vida salva: ", out, " (", removed, " pixels de fundo removidos)")


func _load(res_path: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(res_path))
	if img == null:
		push_error("Nao consegui abrir " + res_path)
		return null
	img.convert(Image.FORMAT_RGBA8)
	return img


func _hero(src: String, out: String, names: Array) -> void:
	var img := _load(src)
	if img == null:
		return
	_key_background(img)
	var parts := _split(img)
	print(src, ": ", parts.size(), " poses encontradas")
	if parts.is_empty():
		return
	# Escala única para o personagem inteiro, baseada na pose parada
	var scale := HERO_HEIGHT / float(parts[0].get_height())
	var dir := ProjectSettings.globalize_path(out)
	DirAccess.make_dir_recursive_absolute(dir)
	for i in mini(parts.size(), names.size()):
		var part: Image = parts[i]
		# Mesma escala em todas as poses (tamanho consistente)
		var s := scale
		if part.get_height() * s > FEET_Y:
			s = FEET_Y / float(part.get_height())
		var anchor := _feet_center_x(part) * s
		part.resize(maxi(1, int(part.get_width() * s)), maxi(1, int(part.get_height() * s)), Image.INTERPOLATE_LANCZOS)
		var canvas := Image.create_empty(CANVAS_W, CANVAS_H, false, Image.FORMAT_RGBA8)
		canvas.fill(Color(0, 0, 0, 0))
		var dst := Vector2i(CANVAS_W / 2 - int(anchor), FEET_Y - part.get_height())
		canvas.blend_rect(part, Rect2i(Vector2i.ZERO, part.get_size()), dst)
		var path: String = dir + "/" + names[i] + ".png"
		canvas.save_png(path)
		print("  salvo: ", path)


func _enemies(src: String, out: String) -> void:
	var img := _load(src)
	if img == null:
		return
	_key_background(img)
	var parts := _split(img)
	print(src, ": ", parts.size(), " inimigos encontrados")
	var dir := ProjectSettings.globalize_path(out)
	DirAccess.make_dir_recursive_absolute(dir)
	for i in mini(parts.size(), ENEMY_NAMES.size()):
		var part: Image = parts[i]
		var s := ENEMY_HEIGHT / float(part.get_height())
		part.resize(maxi(1, int(part.get_width() * s)), int(ENEMY_HEIGHT), Image.INTERPOLATE_LANCZOS)
		var path: String = dir + "/" + ENEMY_NAMES[i] + ".png"
		part.save_png(path)
		print("  salvo: ", path)


func _room(src: String, out: String) -> void:
	var img := _load(src)
	if img == null:
		return
	img.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	img.save_png(ProjectSettings.globalize_path(out))
	print("sala salva: ", out)


## Orc novo (folha do usuário, fundo transparente, 4 linhas de poses): só as 5 principais.
const ORC_POSES := {
	"idle": Rect2i(46, 24, 81, 82),      # linha 1, parado
	"walk1": Rect2i(42, 130, 87, 81),    # linha 2, passo 1
	"walk2": Rect2i(321, 130, 87, 81),   # linha 2, passo 2
	"attack": Rect2i(307, 228, 124, 85), # linha 3, clava batendo no chão
	"death": Rect2i(349, 366, 97, 55),   # linha 4, caído
}


func _orc() -> void:
	var img := _load("res://assets/source/orc_sheet.png")
	if img == null:
		return
	var out := ProjectSettings.globalize_path("res://assets/sprites/enemies/orc")
	DirAccess.make_dir_recursive_absolute(out)
	var parts := {}
	for name in ORC_POSES:
		var part := img.get_region(ORC_POSES[name])
		parts[name] = part.get_region(part.get_used_rect())
	# Mesma escala para todas as poses, pela altura da pose parada (igual aos outros monstros)
	var scale := HERO_HEIGHT / float(parts.idle.get_height())
	for name in parts:
		var part: Image = parts[name]
		var s := scale
		if part.get_height() * s > FEET_Y:
			s = FEET_Y / float(part.get_height())
		var anchor := _feet_center_x(part) * s
		part.resize(maxi(1, int(part.get_width() * s)), maxi(1, int(part.get_height() * s)), Image.INTERPOLATE_LANCZOS)
		var canvas := Image.create_empty(CANVAS_W, CANVAS_H, false, Image.FORMAT_RGBA8)
		canvas.fill(Color(0, 0, 0, 0))
		var x := clampi(CANVAS_W / 2 - int(anchor), 0, maxi(0, CANVAS_W - part.get_width()))
		canvas.blend_rect(part, Rect2i(Vector2i.ZERO, part.get_size()), Vector2i(x, FEET_Y - part.get_height()))
		canvas.save_png(out + "/" + name + ".png")
	print("orc novo: ", parts.keys())


## Ilha Celestial (sala da loja): a imagem inteira do usuário, esticada para 1280x720.
const ISLAND_CROP := Rect2i(0, 0, 1024, 572)


func _island() -> void:
	var img := _load("res://assets/source/shop_island.webp")
	if img == null:
		return
	var part := img.get_region(ISLAND_CROP)
	part.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	part.save_png(ProjectSettings.globalize_path("res://assets/sprites/shop_island.png"))
	print("ilha salva")


## Loja: mercadora celestial (merchant_sheet.png) e ícones/selos (shop_sheet.png).
## As duas imagens do usuário já têm fundo transparente; só recortamos por retângulo.
const ANGEL_FLY_X := [[19, 86], [114, 182], [208, 280], [299, 366], [391, 463], [478, 563]]
const ANGEL_TALK_X := [[19, 92], [115, 188], [207, 280], [299, 372], [392, 462], [478, 561]]
const SHOP_ICONS := {
	"up_shock": Rect2i(283, 228, 64, 53),
	"up_shield": Rect2i(492, 26, 66, 76),
	"up_vamp": Rect2i(407, 124, 64, 76),
	"up_slash": Rect2i(492, 124, 64, 76),
	"up_triple": Rect2i(433, 228, 58, 54),
	"up_mana": Rect2i(500, 226, 60, 56),
	"up_magnet": Rect2i(284, 294, 63, 54),
	"up_wing": Rect2i(362, 294, 59, 54),
	"up_thorns": Rect2i(433, 293, 58, 55),
	"up_boots": Rect2i(501, 294, 58, 54),
}
const SHOP_PARTS := {
	"badge": Rect2i(384, 356, 98, 63),
	"soldout": Rect2i(484, 360, 80, 54),
	"bag": Rect2i(289, 365, 75, 45),
	"bubble": Rect2i(127, 240, 67, 46),
}


func _shop() -> void:
	var out := ProjectSettings.globalize_path("res://assets/sprites/shop")
	DirAccess.make_dir_recursive_absolute(out + "/icons")
	_island()
	# Folha nova do usuário (retocada); se não existir, usa a primeira
	var sheet_path := "res://assets/source/merchant_sheet2.png"
	if not FileAccess.file_exists(ProjectSettings.globalize_path(sheet_path)):
		sheet_path = "res://assets/source/merchant_sheet.png"
	var angels := _load(sheet_path)
	var sheet := _load("res://assets/source/shop_sheet.png")
	if angels == null or sheet == null:
		return
	# Poses da anjo num canvas igual (pés embaixo, centralizada) para não "pular" na animação
	for i in 6:
		var a: Array = ANGEL_FLY_X[i]
		_pad_save(angels.get_region(Rect2i(a[0] - 2, 8, a[1] - a[0] + 5, 99)), 100, 112, out + "/angel_%d.png" % i)
		var t: Array = ANGEL_TALK_X[i]
		_pad_save(angels.get_region(Rect2i(t[0] - 2, 112, t[1] - t[0] + 5, 104)), 100, 112, out + "/talk_%d.png" % i)
	# Barraca sozinha (sem a anjo) para a anjo flutuar atrás dela
	angels.get_region(Rect2i(228, 326, 125, 95)).save_png(out + "/stall.png")
	# Linha 3: a anjo atrás do balcão (6 poses). Os balcões quase se encostam, então o corte
	# entre um e outro é a coluna com menos pixels; os balões soltos (SHOP, poção) são tirados.
	var cuts := [16, 112, 207, 301, 394]
	var best_x := 480
	var best_n := 9999
	for x in range(468, 498):
		var n := 0
		for y in range(216, 324):
			if angels.get_pixel(x, y).a > 0.3:
				n += 1
		if n < best_n:
			best_n = n
			best_x = x
	cuts.append(best_x)
	cuts.append(570)
	for i in 6:
		var part := angels.get_region(Rect2i(cuts[i], 214, cuts[i + 1] - cuts[i], 110))
		_keep_largest(part)
		_pad_save(part, 112, 112, out + "/counter_%d.png" % i)
	for key in SHOP_ICONS:
		var r: Rect2i = SHOP_ICONS[key]
		sheet.get_region(r.grow(2)).save_png(out + "/icons/" + key + ".png")
	for key in SHOP_PARTS:
		var r2: Rect2i = SHOP_PARTS[key]
		sheet.get_region(r2.grow(2)).save_png(out + "/" + key + ".png")
	print("loja recortada em ", out)


func _pad_save(part: Image, cw: int, ch: int, path: String) -> void:
	var canvas := Image.create(cw, ch, false, Image.FORMAT_RGBA8)
	canvas.fill(Color(0, 0, 0, 0))
	var used := part.get_used_rect()
	var dst := Vector2i((cw - used.size.x) / 2, ch - used.size.y - 2)
	canvas.blend_rect(part, used, dst)
	canvas.save_png(path)


## Sala do Ato 2: a imagem tem cantos brancos/transparentes fora da sala.
## Pinta esses cantos (ligados à borda) de pedra escura e estica para 1280x720.
func _room2(src: String, out: String) -> void:
	var img := _load(src)
	if img == null:
		return
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	var dark := Color(0.07, 0.05, 0.11)
	var seen := PackedByteArray()
	seen.resize(w * h)
	var stack: Array[Vector2i] = []
	for x in w:
		stack.append(Vector2i(x, 0))
		stack.append(Vector2i(x, h - 1))
	for y in h:
		stack.append(Vector2i(0, y))
		stack.append(Vector2i(w - 1, y))
	while not stack.is_empty():
		var p: Vector2i = stack.pop_back()
		if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h or seen[p.y * w + p.x]:
			continue
		seen[p.y * w + p.x] = 1
		var c := img.get_pixel(p.x, p.y)
		var outside := c.a < 0.5 or (c.r > 0.8 and c.g > 0.8 and c.b > 0.8)
		if not outside:
			continue
		img.set_pixel(p.x, p.y, dark)
		stack.append(p + Vector2i(1, 0))
		stack.append(p + Vector2i(-1, 0))
		stack.append(p + Vector2i(0, 1))
		stack.append(p + Vector2i(0, -1))
	img.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	img.save_png(ProjectSettings.globalize_path(out))
	print("sala do Ato 2 salva: ", out, " (original ", w, "x", h, ")")


## Mantém só o maior pedaço conectado de pixels visíveis (tira pontinhos soltos de fundo).
func _keep_largest(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var label := PackedInt32Array()
	label.resize(w * h)
	var sizes := [0]
	var next := 1
	for y in h:
		for x in w:
			var i := y * w + x
			if label[i] != 0 or img.get_pixel(x, y).a == 0.0:
				continue
			var count := 0
			var stack: Array[Vector2i] = [Vector2i(x, y)]
			label[i] = next
			while not stack.is_empty():
				var p: Vector2i = stack.pop_back()
				count += 1
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						var q := p + Vector2i(dx, dy)
						if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h:
							continue
						var j := q.y * w + q.x
						if label[j] == 0 and img.get_pixelv(q).a > 0.0:
							label[j] = next
							stack.append(q)
			sizes.append(count)
			next += 1
	var best := 0
	for k in range(1, sizes.size()):
		if best == 0 or sizes[k] > sizes[best]:
			best = k
	for y in h:
		for x in w:
			if label[y * w + x] != best:
				img.set_pixel(x, y, Color(0, 0, 0, 0))


## Centro horizontal dos pés: média entre a coluna mais à esquerda e a mais à direita
## com pixels visíveis nas últimas 12% das linhas (ignora espada e efeitos no meio do corpo).
func _feet_center_x(img: Image) -> float:
	var h := img.get_height()
	var min_x := img.get_width()
	var max_x := -1
	for y in range(int(h * 0.88), h):
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.5:
				min_x = mini(min_x, x)
				max_x = maxi(max_x, x)
	if max_x < 0:
		return img.get_width() / 2.0
	return (min_x + max_x) / 2.0


## Ícones dos upgrades pós-sala 10 (gerados em grade 3x2, fundo magenta).
const LATE_ICONS := ["up_ricochet", "up_orbit", "up_cadence", "up_interest", "up_regen", "up_synergy"]


func _late_icons() -> void:
	var img := _load("res://assets/source/upgrades_late_gen.png")
	if img == null:
		return
	var out := ProjectSettings.globalize_path("res://assets/sprites/shop/icons")
	var cw := img.get_width() / 3
	var ch := img.get_height() / 2
	for i in 6:
		var cell := img.get_region(Rect2i((i % 3) * cw, (i / 3) * ch, cw, ch))
		_flood_key(cell, 0.35)
		_keep_largest(cell)
		var used := cell.get_used_rect()
		var icon := cell.get_region(used)
		# Mesmo tamanho dos outros ícones da loja (~64 px de altura)
		var s := 66.0 / float(icon.get_height())
		icon.resize(maxi(1, int(icon.get_width() * s)), 66, Image.INTERPOLATE_LANCZOS)
		icon.save_png(out + "/" + LATE_ICONS[i] + ".png")
	print("ícones novos: ", LATE_ICONS)


## Ato 3: cenário de neve e inimigos novos (gerados com fundo magenta, poses em uma linha).
const ACT3_ENEMIES := {
	"wolf": ["idle", "walk1", "walk2", "attack"],
	"golem": ["idle", "walk1", "walk2", "attack"],
	"queen": ["idle", "walk1", "walk2", "attack", "death"],
	"jewel": ["idle", "cracked"],
}
# A Rainha tem um raio de gelo entre o ataque e a pose caída: corta por colunas fixas
const ACT3_CUTS := {
	"queen": [[0, 420], [420, 850], [850, 1270], [1270, 1690], [1850, 2400]],
	"jewel": [[0, 1200], [1200, 2400]],  # inteira | rachada
}


func _act3() -> void:
	var room := _load("res://assets/source/room3_gen.png")
	if room != null:
		room.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
		room.save_png(ProjectSettings.globalize_path("res://assets/sprites/room3.png"))
	for kind in ACT3_ENEMIES:
		var names: Array = ACT3_ENEMIES[kind]
		var img := _load("res://assets/source/%s_gen.png" % kind)
		if img == null:
			continue
		_key_background(img)
		var parts: Array[Image] = []
		if ACT3_CUTS.has(kind):
			# Cortes fixos (em pixels da imagem de 2400 de largura)
			var k := img.get_width() / 2400.0
			for c in ACT3_CUTS[kind]:
				var part := img.get_region(Rect2i(int(c[0] * k), 0, int((c[1] - c[0]) * k), img.get_height()))
				_keep_largest(part)
				parts.append(part.get_region(part.get_used_rect()))
		else:
			parts = _split_into(img, names.size())
		print(kind, ": ", parts.size(), " poses")
		var out := ProjectSettings.globalize_path("res://assets/sprites/enemies/" + kind)
		DirAccess.make_dir_recursive_absolute(out)
		var scale := HERO_HEIGHT / float(parts[0].get_height())
		for i in mini(parts.size(), names.size()):
			var part: Image = parts[i]
			_keep_largest(part)
			part = part.get_region(part.get_used_rect())
			var s := scale
			if part.get_height() * s > FEET_Y:
				s = FEET_Y / float(part.get_height())
			if part.get_width() * s > CANVAS_W - 8:  # bote do lobo é comprido: não pode cortar
				s = (CANVAS_W - 8) / float(part.get_width())
			var anchor := _feet_center_x(part) * s
			part.resize(maxi(1, int(part.get_width() * s)), maxi(1, int(part.get_height() * s)), Image.INTERPOLATE_LANCZOS)
			var canvas := Image.create_empty(CANVAS_W, CANVAS_H, false, Image.FORMAT_RGBA8)
			canvas.fill(Color(0, 0, 0, 0))
			var x := clampi(CANVAS_W / 2 - int(anchor), 0, maxi(0, CANVAS_W - part.get_width()))
			canvas.blend_rect(part, Rect2i(Vector2i.ZERO, part.get_size()), Vector2i(x, FEET_Y - part.get_height()))
			canvas.save_png(out + "/" + names[i] + ".png")


## Árvore de Habilidades: 12 ícones (grade 4x3, fundo magenta) e o fundo da tela.
func _skills() -> void:
	var out := ProjectSettings.globalize_path("res://assets/sprites/skills")
	DirAccess.make_dir_recursive_absolute(out)
	var img := _load("res://assets/source/skill_icons_gen.png")
	if img != null:
		var cw := img.get_width() / 4
		var ch := img.get_height() / 3
		for i in 12:
			var cell := img.get_region(Rect2i((i % 4) * cw, (i / 4) * ch, cw, ch))
			_flood_key(cell, 0.35)
			_keep_largest(cell)
			var used := cell.get_used_rect()
			# Quadrado centrado no ícone (o jogo desenha em círculo)
			var side := maxi(used.size.x, used.size.y)
			var sq := Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
			sq.fill(Color(0, 0, 0, 0))
			sq.blit_rect(cell, used, Vector2i((side - used.size.x) / 2, (side - used.size.y) / 2))
			sq.resize(128, 128, Image.INTERPOLATE_LANCZOS)
			sq.save_png(out + "/icon_%d.png" % i)
	var bg := _load("res://assets/source/skill_tree_bg_gen.png")
	if bg != null:
		bg.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
		bg.save_png(out + "/tree_bg.png")
	print("árvore: ícones e fundo salvos")


## Apaga o fundo ligado às bordas que tem cor parecida com a do canto (não mexe no rosa de dentro do ícone).
func _flood_key(img: Image, tol: float) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var bg := img.get_pixel(1, 1)
	var seen := PackedByteArray()
	seen.resize(w * h)
	var stack: Array[Vector2i] = []
	for x in w:
		stack.append(Vector2i(x, 0))
		stack.append(Vector2i(x, h - 1))
	for y in h:
		stack.append(Vector2i(0, y))
		stack.append(Vector2i(w - 1, y))
	while not stack.is_empty():
		var p: Vector2i = stack.pop_back()
		if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h or seen[p.y * w + p.x]:
			continue
		seen[p.y * w + p.x] = 1
		var c := img.get_pixel(p.x, p.y)
		if Vector3(c.r - bg.r, c.g - bg.g, c.b - bg.b).length() > tol:
			continue
		img.set_pixel(p.x, p.y, Color(0, 0, 0, 0))
		stack.append(p + Vector2i(1, 0))
		stack.append(p + Vector2i(-1, 0))
		stack.append(p + Vector2i(0, 1))
		stack.append(p + Vector2i(0, -1))


## Remove pixels parecidos com a cor do canto superior esquerdo (o fundo).
func _key_background(img: Image) -> void:
	var bg := img.get_pixel(2, 2)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			var d := Vector3(c.r - bg.r, c.g - bg.g, c.b - bg.b).length()
			if d < KEY_TOLERANCE:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
			elif d < KEY_TOLERANCE * 1.5:
				# borda suave: deixa semitransparente para não ficar contorno rosa
				c.a = (d - KEY_TOLERANCE) / (KEY_TOLERANCE * 0.5)
				img.set_pixel(x, y, c)


## Divide a imagem em blocos separados por colunas vazias e recorta cada um.
func _split(img: Image) -> Array[Image]:
	var cols: Array[bool] = []
	for x in img.get_width():
		var any := false
		for y in range(0, img.get_height(), 2):
			if img.get_pixel(x, y).a > 0.5:
				any = true
				break
		cols.append(any)
	var result: Array[Image] = []
	var start := -1
	for x in img.get_width() + 1:
		var on := x < img.get_width() and cols[x]
		if on and start < 0:
			start = x
		elif not on and start >= 0:
			if x - start >= MIN_RUN:
				var region := img.get_region(Rect2i(start, 0, x - start, img.get_height()))
				result.append(region.get_region(region.get_used_rect()))
			start = -1
	return result
