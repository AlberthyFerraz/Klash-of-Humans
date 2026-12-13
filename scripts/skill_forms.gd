extends RefCounted
## Comportamento das árvores alternativas. Cronomante e Shogun têm módulo próprio (tree_chrono.gd e
## tree_shogun.gd); aqui ficam Tempestade e Necromante: Forma de Raio, arcos elétricos, dreno,
## monstros recrutados e o Juramento Cruzado. Os números ficam em skill_tree_data.gd.
##
## Obs.: um inimigo nunca guarda referência de aliado (e vice-versa). No Godot, == entre
## dicionários compara o conteúdo, então referências cruzadas virariam comparação infinita.

const SkillData := preload("res://scripts/skill_tree_data.gd")
const Chrono := preload("res://scripts/tree_chrono.gd")
const Shogun := preload("res://scripts/tree_shogun.gd")
const STORM_COLOR := Color(0.45, 0.93, 1.0)
const SOUL_COLOR := Color(0.4, 1.0, 0.65)
const DARK_COLOR := Color(0.68, 0.35, 1.0)
const POSE_NAMES := ["idle", "walk1", "walk2", "attack", "hurt", "death"]
const RANGED := ["wraith", "shaman"]   # recrutados que atacam de longe
const MAX_ARCS := 40                   # limite de raios desenhados ao mesmo tempo

var game: Node2D
var textures := {}
var storm_timer := 0.0
var necro_timer := 0.0
var allies := []
var killed := []          # tipos dos monstros mortos nesta run (um por abate)
var arcs := []            # só visual: {"from", "to", "life", "color"}
var drain_left := [0.0, 0.0]
var drain_fraction := [0.0, 0.0]
var chrono: RefCounted
var shogun: RefCounted


func setup(g: Node2D) -> void:
	game = g
	chrono = Chrono.new()
	chrono.setup(g)
	shogun = Shogun.new()
	shogun.setup(g)
	for form in ["storm", "necro"]:
		textures[form] = {}
		for pose in POSE_NAMES:
			textures[form][pose] = game._load_texture("res://assets/sprites/skills/%s/%s.png" % [form, pose])


func new_run() -> void:
	killed.clear()
	drain_left = [0.0, 0.0]
	drain_fraction = [0.0, 0.0]
	chrono.new_run()
	shogun.new_run()
	clear()


## Troca de sala: os recrutados e os raios somem; o tempo da Forma de Raio continua.
func clear_room() -> void:
	allies.clear()
	arcs.clear()
	necro_timer = 0.0
	chrono.clear_room()
	shogun.clear_room()


## Reset da árvore ou run nova: desliga tudo.
func clear() -> void:
	storm_timer = 0.0
	clear_room()
	chrono.clear()
	shogun.clear()


func storm_on() -> bool:
	return game.current == 0 and storm_timer > 0.0


func necro_on() -> bool:
	return game.current == 1 and necro_timer > 0.0


# ---------------- Ativação (tecla C) ----------------

func activate_storm() -> void:
	if game.berserk_cd > 0.0:
		game._show_message("Forma de Raio recarregando (%.0fs)" % ceilf(game.berserk_cd), STORM_COLOR, 1.2)
		return
	storm_timer = SkillData.STORM_TIME + game._sk("storm_time")
	game.berserk_cd = SkillData.STORM_COOLDOWN
	game.effects.append({"type": "shock", "pos": game._body_pos(), "angle": 0.0, "life": 0.4})
	game._show_message("FORMA DE RAIO!", STORM_COLOR, 1.5)
	game.sfx.play("boss", 0.0)


func activate_necro() -> void:
	if game.dragon_cd > 0.0:
		game._show_message("Necromante recarregando (%.0fs)" % ceilf(game.dragon_cd), DARK_COLOR, 1.2)
		return
	if game.in_rest or game.room_cleared:
		game._show_message("Guarde o Necromante para quando houver inimigos.", DARK_COLOR, 1.5)
		return
	if killed.is_empty():
		game._show_message("Nenhuma alma ainda: derrote um monstro primeiro.", DARK_COLOR, 1.8)
		return
	var low := mini(SkillData.RECRUIT_MAX, 1 + int(game._sk("recruit_min")))
	var count := mini(killed.size(), game.rng.randi_range(low, SkillData.RECRUIT_MAX))
	var duration: float = SkillData.NECRO_TIME + game._sk("necro_time")
	allies.clear()
	# Sorteia abates sem repetir o mesmo abate (dois goblins mortos podem virar dois goblins)
	var picked := {}
	while picked.size() < count:
		picked[game.rng.randi() % killed.size()] = true
	var k := 0
	for index in picked:
		_recruit(killed[index], TAU * k / count, duration)
		k += 1
	necro_timer = duration
	game.dragon_cd = SkillData.NECRO_COOLDOWN
	var label := "1 monstro se levanta" if count == 1 else "%d monstros se levantam" % count
	game._show_message("NECROMANTE DAS TREVAS! %s." % label, DARK_COLOR, 1.8)
	game.sfx.play("special", 0.0)


func _recruit(kind: String, angle: float, duration: float) -> void:
	var info: Dictionary = game.enemy_types[kind]
	var at: Vector2 = (game.pos + Vector2(90, 0).rotated(angle)).clamp(game.ARENA.position, game.ARENA.end)
	allies.append({"kind": kind, "pos": at, "height": float(info.height) * 0.9,
		"speed": maxf(170.0, float(info.speed) * 1.5),
		"power": clampf(float(info.damage) / 11.0, 0.75, 1.5),
		"life": duration, "cd": 0.3, "anim": 0.0, "moving": false, "flip": false, "slot": angle})
	game.effects.append({"type": "summon", "pos": at, "angle": 0.0, "life": 0.6})


# ---------------- A cada quadro ----------------

func update(delta: float) -> void:
	storm_timer = maxf(0.0, storm_timer - delta)
	necro_timer = maxf(0.0, necro_timer - delta)
	chrono.update(delta)
	shogun.update(delta)
	for i in 2:
		var cap: float = game._max_hp(i) * SkillData.DRAIN_CAP
		drain_left[i] = minf(cap, drain_left[i] + cap * delta)
	for a in arcs:
		a.life -= delta
	arcs = arcs.filter(func(a): return a.life > 0.0)
	if storm_on() and game.hp[0] > 0:
		_storm_contact()
	for a in allies:
		_update_ally(a, delta)
	allies = allies.filter(func(a): return a.life > 0.0)


func _storm_contact() -> void:
	var body: Vector2 = game._body_pos()
	var power: float = SkillData.STORM_CONTACT * (1.0 + game._sk("storm_contact") + game._sk("shock_dmg"))
	var dmg := maxi(1, int(game._damage(0) * power))
	for e in game.enemies:
		if e.hp <= 0.0 or game.play_time < float(e.get("storm_t", 0.0)):
			continue
		var center: Vector2 = game._enemy_center(e)
		var radius: float = SkillData.STORM_RADIUS + game._enemy_radius(e)
		# Pelo corpo ou pelos pés, para inimigo alto e baixo contarem igual
		if minf(center.distance_to(body), e.pos.distance_to(game.pos)) > radius:
			continue
		e.storm_t = game.play_time + SkillData.STORM_TICK
		_add_arc(body, center, STORM_COLOR)
		game._hit_enemy(e, dmg, false, "electric")


func _update_ally(a: Dictionary, delta: float) -> void:
	a.life -= delta
	a.cd = maxf(0.0, a.cd - delta)
	a.anim = maxf(0.0, a.anim - delta)
	var target := _pick_target(a.pos)
	var ranged: bool = RANGED.has(a.kind)
	var goal: Vector2 = game.pos + Vector2(85, 0).rotated(a.slot)
	var stop := 8.0
	if not target.is_empty():
		goal = target.pos
		stop = 230.0 if ranged else 28.0 + game._enemy_radius(target)
	var gap: Vector2 = goal - a.pos
	a.moving = gap.length() > stop
	if absf(gap.x) > 2.0:
		a.flip = gap.x < 0.0
	if a.moving:
		var next: Vector2 = a.pos + gap.normalized() * minf(a.speed * delta, gap.length())
		a.pos = next.clamp(game.ARENA.position, game.ARENA.end)
	if target.is_empty() or a.cd > 0.0 or gap.length() > stop + 14.0:
		return
	a.cd = SkillData.ALLY_COOLDOWN
	a.anim = 0.25
	var hit_at: Vector2 = game._enemy_center(target)
	if ranged:
		_add_arc(a.pos + Vector2(0, -a.height * 0.5), hit_at, SOUL_COLOR)
	var power: float = SkillData.ALLY_DAMAGE * a.power * (1.0 + game._sk("ally_power"))
	game._hit_enemy(target, maxi(1, int(game._damage(1) * power)), false, "ally")
	game.effects.append({"type": "spark", "pos": hit_at, "angle": 0.0, "life": 0.12})


## Inimigo mais perto que dá para ferir (joias antes; pula Rainha imune, estátua e barreira).
func _pick_target(from: Vector2) -> Dictionary:
	var best := {}
	var best_d := INF
	for e in game.enemies:
		if e.hp <= 0.0 or e.mode == "statue" or e.barrier > 0.0:
			continue
		if e.ai == "queen" and game._queen_immune(e):
			continue
		var d: float = from.distance_to(e.pos)
		if e.ai == "jewel":
			d -= 10000.0
		if d < best_d:
			best_d = d
			best = e
	return best


# ---------------- Ganchos do combate ----------------

## Golpe da espada (ataque ou giro) que acertou `e`.
func on_sword_hit(e: Dictionary, dmg: int, dealt: int) -> void:
	var shock: float = game._sk("shock_dmg")
	if shock > 0.0 and e.hp > 0.0:
		game._hit_enemy(e, maxi(1, int(dmg * shock)), false, "electric")
	var jumps := int(game._sk("arc_jumps"))
	if jumps > 0:
		_chain(e, dmg, jumps)
	if game._sk("cross") > 0.0 and game.skill_loadout[1] == "fire" and dealt > 0:
		e.burn = 3.0
		e.burn_dps = game._damage(1) * SkillData.CROSS_BURN
		e.burn_dark = false
	if game._sk("cross") > 0.0 and game.skill_loadout[1] == "necro":
		_drain(0, dealt * SkillData.CROSS_DRAIN)


## Projétil do Mago que acertou `e`.
func on_magic_hit(e: Dictionary, dmg: int, dealt: int) -> void:
	chrono.on_magic_hit(e)
	var drain: float = game._sk("drain")
	if drain > 0.0:
		_drain(1, dealt * drain * (2.0 if necro_timer > 0.0 else 1.0))
	var dot: float = game._sk("shadow_dot")
	if dot > 0.0 and dealt > 0:
		e.burn = 3.0
		e.burn_dps = dmg * dot
		e.burn_dark = true
	if game._sk("cross") > 0.0 and game.skill_loadout[0] == "storm":
		_chain(e, dmg, SkillData.CROSS_ARC_JUMPS + int(game._sk("arc_jumps")) / 2)


func on_kill(e: Dictionary) -> void:
	if e.ai == "jewel":
		return
	var heal := int(game._sk("soul_heal"))
	if heal > 0:
		for i in 2:
			if game.hp[i] > 0:
				game.hp[i] = mini(game._max_hp(i), game.hp[i] + heal)
	if not e.boss:
		killed.append(e.kind)


func on_swap() -> void:
	chrono.on_swap()
	shogun.on_swap()


## Juramento Cruzado (Aço): o Mago recebe menos dano.
func mage_armor() -> float:
	if game.current == 1 and game._sk("cross") > 0.0 and game.skill_loadout[0] == "steel":
		return SkillData.CROSS_ARMOR
	return 0.0


## Arco elétrico: salta de inimigo em inimigo, sem repetir.
func _chain(start: Dictionary, dmg: int, jumps: int) -> void:
	var power := maxi(1, int(dmg * (SkillData.ARC_DAMAGE + game._sk("arc_dmg"))))
	var visited := [start]
	var from: Vector2 = game._enemy_center(start)
	for step in jumps:
		var next := {}
		var best: float = SkillData.ARC_RANGE
		for e in game.enemies:
			if e.hp <= 0.0:
				continue
			var seen := false
			for v in visited:
				if is_same(v, e):
					seen = true
			if seen:
				continue
			var d: float = from.distance_to(game._enemy_center(e))
			if d < best:
				best = d
				next = e
		if next.is_empty():
			return
		var to: Vector2 = game._enemy_center(next)
		_add_arc(from, to, STORM_COLOR)
		game._hit_enemy(next, power, false, "electric")
		visited.append(next)
		from = to


## Dreno com teto por segundo; guarda as frações para 3% de um golpe pequeno também valer.
func _drain(hero: int, amount: float) -> void:
	if amount <= 0.0 or game.hp[hero] <= 0 or game.hp[hero] >= game._max_hp(hero):
		return
	var take := minf(amount, drain_left[hero])
	drain_left[hero] -= take
	drain_fraction[hero] += take
	var whole := int(drain_fraction[hero])
	if whole > 0:
		drain_fraction[hero] -= whole
		game.hp[hero] = mini(game._max_hp(hero), game.hp[hero] + whole)


func _add_arc(from: Vector2, to: Vector2, color: Color) -> void:
	if arcs.size() < MAX_ARCS:
		arcs.append({"from": from, "to": to, "life": 0.16, "color": color})


# ---------------- Desenho ----------------

## Textura da forma ativa, ou null para usar o sprite normal do herói.
func player_texture(pose: String) -> Texture2D:
	if storm_on():
		return textures.storm[pose]
	if necro_on():
		return textures.necro[pose]
	var tex: Texture2D = shogun.player_texture(pose)
	if tex == null:
		tex = chrono.player_texture(pose)
	return tex


func draw_aura() -> void:
	chrono.draw_aura()
	shogun.draw_aura()
	var body: Vector2 = game._body_pos()
	var t := Time.get_ticks_msec() / 1000.0
	if storm_on():
		var r: float = SkillData.STORM_RADIUS + 16.0
		game.draw_circle(body, r, Color(STORM_COLOR, 0.12))
		for k in 5:
			var a := t * 4.0 + TAU * k / 5.0
			_zigzag(body + Vector2(r, 0).rotated(a), body + Vector2(r, 0).rotated(a + 0.8), STORM_COLOR, 2.0)
	elif necro_on():
		game.draw_circle(game.pos, 58.0, Color(DARK_COLOR, 0.14))
		game.draw_arc(game.pos, 58.0, 0.0, TAU, 40, Color(DARK_COLOR, 0.8), 2.5)
		for k in 6:
			var a := t + TAU * k / 6.0
			game.draw_circle(game.pos + Vector2(58, 0).rotated(a), 4.0, SOUL_COLOR)


## `front` = aliados na frente do jogador (mesma ordem de profundidade dos inimigos).
func draw_allies(front: bool) -> void:
	for a in allies:
		if (a.pos.y > game.pos.y) != front:
			continue
		var frames: Dictionary = game.enemy_textures[a.kind]
		var pose := "idle"
		if a.anim > 0.0:
			pose = "attack"
		elif a.moving:
			pose = "walk1" if int(Time.get_ticks_msec() / 170) % 2 == 0 else "walk2"
		var flip: bool = a.flip
		if pose in game.ART_FACES_LEFT.get(a.kind, []):
			flip = not flip
		var fade := clampf(a.life / 1.5, 0.0, 1.0)
		game._draw_shadow(a.pos, a.height * 0.35)
		game.draw_arc(a.pos, a.height * 0.38, 0.0, TAU, 28, Color(SOUL_COLOR, 0.9 * fade), 3.0)
		game._draw_sprite(frames[pose], a.pos, a.height / game.ART_HEIGHT, flip, Color(0.5, 1.0, 0.7, 0.85 * fade))
		game._draw_small_text(a.pos + Vector2(-20, -a.height - 8.0), "ALIADO", Color(SOUL_COLOR, fade), 12)


func draw_arcs() -> void:
	for a in arcs:
		var col := Color(a.color, clampf(a.life / 0.1, 0.0, 1.0))
		_zigzag(a.from, a.to, col, 4.0)
		_zigzag(a.from, a.to, Color(1, 1, 1, col.a), 1.5)


func _zigzag(from: Vector2, to: Vector2, col: Color, width: float) -> void:
	var side := (to - from).normalized().orthogonal()
	var frame := int(Time.get_ticks_msec() / 50)
	var pts := PackedVector2Array([from])
	for i in range(1, 6):
		var shift := 8.0 * sin(i * 2.4 + frame * 1.7)
		pts.append(from.lerp(to, i / 6.0) + side * shift)
	pts.append(to)
	game.draw_polyline(pts, col, width)
