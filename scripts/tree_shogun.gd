extends RefCounted
## Árvore do Samurai Shogun: Parry no Shift, postura, troca Iaijutsu e a forma Shogun Oni.
## Os números ficam em skill_tree_data.gd.
##
## Regra do Shift (só com o Cavaleiro e o Parry carregado):
##  1. tem golpe chegando dentro da janela -> Parry na hora, sem sair do lugar
##  2. parado e com Postura do Shogun      -> entra em postura
##  3. senão -> esquiva normal (um golpe que pegar durante ela também vira Parry)

const SkillData := preload("res://scripts/skill_tree_data.gd")
const STEEL := Color(1.0, 0.92, 0.6)
const ONI_RED := Color(1.0, 0.3, 0.22)
const BASE_POSES := ["idle", "walk1", "walk2", "attack", "hurt", "death", "parry"]
const ONI_ATTACKS := ["attack", "attack2", "attack3"]

var game: Node2D
var textures := {}
var parry_cd := 0.0
var dash_window := 0.0    # esquiva em andamento que ainda pode virar Parry
var stance := 0.0
var stance_age := 0.0
var guard := 0.0          # proteção curtinha depois de um Parry
var parry_anim := 0.0
var iai := 0.0
var oni := 0.0
var combo := 0
var last_attack := "attack"
var waves := []           # ondas do especial do Oni
var fx := []              # efeitos visuais


func setup(g: Node2D) -> void:
	game = g
	var sets := {"shogun": BASE_POSES, "oni": BASE_POSES + ["attack2", "attack3"]}
	for form in sets:
		textures[form] = {}
		for pose in sets[form]:
			textures[form][pose] = game._load_texture("res://assets/sprites/skills/%s/%s.png" % [form, pose])


func new_run() -> void:
	parry_cd = 0.0
	clear()


func clear_room() -> void:
	waves.clear()
	fx.clear()
	stance = 0.0
	dash_window = 0.0


## Reset da árvore: desliga tudo, mas a recarga do Parry continua.
func clear() -> void:
	oni = 0.0
	iai = 0.0
	guard = 0.0
	parry_anim = 0.0
	combo = 0
	clear_room()


func oni_on() -> bool:
	return game.current == 0 and oni > 0.0


func parry_ready() -> bool:
	return game.current == 0 and parry_cd <= 0.0 and game._sk("unlock_parry") > 0.0


func cooldown() -> float:
	return maxf(1.0, SkillData.PARRY_COOLDOWN - game._sk("parry_cd"))


## Tiros precisam chegar ao dano mesmo durante a esquiva, se puderem virar Parry.
func can_catch() -> bool:
	if game.current != 0:
		return false
	return oni > 0.0 or stance > 0.0 or guard > 0.0 or dash_window > 0.0


# ---------------- Shift ----------------

## Devolve true se o Shift virou Parry ou postura (aí não esquiva).
func press_shift(still: bool) -> bool:
	if not parry_ready() or oni > 0.0:
		return false
	var threats := _threats()
	if not threats.is_empty():
		_instant_parry(threats)
		return true
	if still and game._sk("stance") > 0.0 and not game.room_cleared:
		stance = SkillData.STANCE_BASE + game._sk("stance")
		stance_age = 0.0
		game.sfx.play("swing")
		return true
	return false


func dash_started() -> void:
	if parry_ready():
		dash_window = game.DODGE_TIME


## Tudo que vai acertar o Cavaleiro dentro da janela: {"src", "kind", "thing"}.
func _threats() -> Array:
	var out := []
	var body: Vector2 = game._body_pos()
	var chrono: RefCounted = game.forms.chrono
	for e in game.enemies:
		if e.hp <= 0.0 or e.stun > 0.0:
			continue
		var window := _window(e)
		var speed: float = chrono.rate(e)
		var gap: Vector2 = game.pos - e.pos
		var coming := false
		match e.ai:
			"melee", "void":
				var reach: float = 26.0 + e.height * 0.22 + 30.0
				coming = e.windup > 0.0 and e.windup / speed <= window and gap.length() <= reach
			"wolf":
				if e.mode == "lunge":
					var vel: Vector2 = e.dive_dir * game.Act3.WOLF_LUNGE_SPEED * speed
					coming = not e.hit_done and _arrives(gap, vel, minf(window, e.mode_t / speed), 34.0 + e.height * 0.25)
				else:
					coming = e.windup > 0.0 and e.windup / speed <= window and gap.length() < 120.0
			"gargoyle":
				if e.mode == "dive" and not e.hit_done:
					var vel: Vector2 = e.dive_dir * 470.0 * speed
					coming = _arrives(gap, vel, minf(window, e.mode_t / speed), 36.0 + e.height * 0.22)
		if coming:
			out.append({"src": e, "kind": "melee", "thing": e})
	for s in game.enemy_shots:
		var src: Dictionary = s.get("src", {})
		if _arrives(body - s.pos, s.vel * chrono.flow(), _window(src), 26.0):
			out.append({"src": src, "kind": "shot", "thing": s})
	for h in game.hazards:
		if h.done or game.pos.distance_to(h.pos) >= h.radius:
			continue
		var speed: float = chrono.rate(h.src) if h.kind == "slam" else chrono.flow()
		if h.warn / maxf(0.05, speed) <= _window(h.src):
			out.append({"src": h.src, "kind": "hazard", "thing": h})
	return out


## Algo com velocidade `vel` chega a `radius` do alvo (que está em `gap`) dentro do tempo?
func _arrives(gap: Vector2, vel: Vector2, time: float, radius: float) -> bool:
	var closest := 0.0
	if vel.length_squared() > 1.0:
		closest = clampf(gap.dot(vel) / vel.length_squared(), 0.0, time)
	return (gap - vel * closest).length() <= radius


## Janela do Parry; com o Instante Perfeito cresce contra quem está lento ou parado.
func _window(e: Dictionary) -> float:
	var window := SkillData.PARRY_WINDOW
	if not e.is_empty() and game._sk("moment") > 0.0 and game.forms.chrono.affected(e):
		window *= 1.0 + SkillData.MOMENT_WINDOW
	return window


func _instant_parry(threats: Array) -> void:
	_start_parry()
	var punished := []
	for threat in threats:
		match threat.kind:
			"shot":
				threat.thing.life = 0.0
			"hazard":
				threat.thing.done = true
				threat.thing.life = 0.2
		var src: Dictionary = threat.src
		if src.is_empty():
			continue
		var repeated := false
		for p in punished:
			if is_same(p, src):
				repeated = true
		if not repeated:
			punished.append(src)
			_punish(src, 1.0, threat.kind == "melee")
	game.enemy_shots = game.enemy_shots.filter(func(s): return s.life > 0.0)


func _start_parry() -> void:
	parry_cd = cooldown()
	guard = SkillData.PARRY_GUARD
	parry_anim = 0.3
	stance = 0.0
	dash_window = 0.0
	var body: Vector2 = game._body_pos()
	fx.append({"type": "parry", "at": body + game.aim * 30.0, "life": 0.35, "max": 0.35})
	game._float_text(game.pos + Vector2(0, -176), "PARRY!", STEEL)
	game.sfx.play("chest", 0.0)
	if game._sk("cross") > 0.0 and game.skill_loadout[0] == "shogun":
		game.dragon_cd = maxf(0.0, game.dragon_cd - SkillData.CROSS_PARRY_FORM)
		game.special_cd = maxf(0.0, game.special_cd - SkillData.CROSS_PARRY_SPECIAL)
	if game._sk("moment") > 0.0:
		# Instante Perfeito: o Parry para o tempo em volta
		fx.append({"type": "moment", "at": body, "life": 0.45, "max": 0.45})
		for e in game.enemies:
			if body.distance_to(game._enemy_center(e)) < SkillData.MOMENT_RADIUS + game._enemy_radius(e):
				game.forms.chrono.slow(e)
				game.forms.chrono.stasis(e, SkillData.MOMENT_STASIS)


## Punição: interrompe o golpe, fere e atordoa.
func _punish(e: Dictionary, strength: float, interrupt: bool) -> void:
	if e.hp <= 0.0:
		return
	if interrupt:
		e.windup = 0.0
		e.hit_done = true
		e.cd = e.cd_max
		if e.mode == "lunge":
			e.mode = ""
		elif e.mode == "dive":
			e.mode = "fly"
	var power: float = SkillData.PARRY_DMG * (1.0 + game._sk("riposte")) * strength
	if game._sk("moment") > 0.0 and game.forms.chrono.affected(e):
		power *= 1.0 + SkillData.MOMENT_DMG
	var body: Vector2 = game._body_pos()
	var center: Vector2 = game._enemy_center(e)
	fx.append({"type": "riposte", "from": body, "to": center, "life": 0.22, "max": 0.22})
	var dmg := maxi(1, int(game._damage(0) * power))
	var dealt: int = game._hit_enemy(e, dmg, true, "heavy")
	if dealt > 0 and e.ai != "queen" and e.ai != "jewel":
		e.stun = maxf(e.stun, SkillData.PARRY_STUN * strength)
		game._knockback(e, (center - body).normalized())


# ---------------- Dano recebido ----------------

## Chamado antes de qualquer defesa. Devolve -1 se anulou, ou o dano que sobra.
func intercept(amount: int, attacker: Dictionary, melee: bool) -> int:
	if game.current != 0:
		return amount
	if oni > 0.0:
		_reflect(amount, attacker)
		return -1
	if guard > 0.0:
		return -1
	if stance > 0.0:
		if stance_age <= SkillData.STANCE_PERFECT:
			_start_parry()
			if not attacker.is_empty():
				_punish(attacker, 1.0, melee)
			return -1
		stance = 0.0
		parry_cd = cooldown()
		parry_anim = 0.2
		game._float_text(game.pos + Vector2(0, -140), "Defendeu!", STEEL)
		if not attacker.is_empty():
			_punish(attacker, 0.5, melee)
		return maxi(1, int(amount * (1.0 - SkillData.STANCE_REDUCTION)))
	if dash_window > 0.0:
		_start_parry()
		if not attacker.is_empty():
			_punish(attacker, 1.0, melee)
		return -1
	return amount


func _reflect(amount: int, attacker: Dictionary) -> void:
	var body: Vector2 = game._body_pos()
	fx.append({"type": "shield", "at": body, "life": 0.3, "max": 0.3})
	game.sfx.play("hit")
	if attacker.is_empty() or attacker.hp <= 0.0:
		return
	fx.append({"type": "reflect", "from": body, "to": game._enemy_center(attacker), "life": 0.35, "max": 0.35})
	game._float_text(game.pos + Vector2(0, -140), "Refletiu %d" % amount, ONI_RED)
	game._hit_enemy(attacker, amount, false, "pure")
	if game._sk("moment") > 0.0:
		game.forms.chrono.slow(attacker)
		game.forms.chrono.stasis(attacker, SkillData.MOMENT_STASIS)


# ---------------- Espada e troca ----------------

func sword_bonus(e: Dictionary) -> float:
	var bonus := 1.0
	if iai > 0.0:
		bonus += game._sk("iai")
	if game._sk("cross") > 0.0 and game.skill_loadout[1] == "chrono" and game.forms.chrono.affected(e):
		bonus += SkillData.CROSS_SLOWED_DMG
	return bonus


func on_swap() -> void:
	stance = 0.0
	dash_window = 0.0
	var bonus: float = game._sk("iai")
	if game.current == 0 and bonus > 0.0:
		iai = SkillData.IAI_TIME
		parry_cd = maxf(0.0, parry_cd - SkillData.IAI_PARRY_REFUND * (bonus / 0.5))


# ---------------- Shogun Oni ----------------

func activate() -> void:
	if game.berserk_cd > 0.0:
		game._show_message("Shogun Oni recarregando (%.0fs)" % ceilf(game.berserk_cd), ONI_RED, 1.2)
		return
	if game.in_rest or game.room_cleared:
		game._show_message("Guarde o Shogun Oni para quando houver inimigos.", ONI_RED, 1.5)
		return
	oni = SkillData.ONI_TIME + game._sk("oni_time")
	game.berserk_cd = SkillData.ONI_COOLDOWN
	combo = 0
	stance = 0.0
	fx.append({"type": "quake", "at": game.pos, "life": 0.4, "max": 0.4})
	game._show_message("SHOGUN ONI! Reflete 100% do dano.", ONI_RED, 1.5)
	game.sfx.play("boss", 0.0)


## Combo de 3 golpes do Oni. Devolve false quando o ataque deve ser o normal.
func attack() -> bool:
	if not oni_on():
		return false
	var step := combo
	combo = (combo + 1) % 3
	last_attack = ONI_ATTACKS[step]
	var body: Vector2 = game._body_pos()
	var base: float = game._damage(0) * (1.0 + game._sk("oni_dmg"))
	match step:
		0:  # corte cruzado: arco bem largo
			var reach: float = game._knight_reach() * 1.4
			fx.append({"type": "cleave", "at": body, "angle": game.aim.angle(), "radius": reach, "life": 0.25, "max": 0.25})
			for e in game.enemies:
				var gap: Vector2 = game._enemy_center(e) - body
				if gap.length() < reach + game._enemy_radius(e) and absf(game.aim.angle_to(gap)) < 2.0:
					_oni_hit(e, base * 1.3, "physical", 0.0)
		1:  # investida: avança furando tudo na linha
			var edge := Vector2(20, 20)
			var start: Vector2 = game.pos
			game.pos = (start + game.aim * 150.0).clamp(game.ARENA.position + edge, game.ARENA.end - edge)
			var tip: Vector2 = game._body_pos() + game.aim * 70.0
			fx.append({"type": "thrust", "from": body, "to": tip, "life": 0.25, "max": 0.25})
			for e in game.enemies:
				var center: Vector2 = game._enemy_center(e)
				var near := Geometry2D.get_closest_point_to_segment(center, body, tip)
				if near.distance_to(center) < 40.0 + game._enemy_radius(e):
					_oni_hit(e, base * 1.6, "physical", 0.0)
		2:  # pisão: terremoto em volta, atordoa
			fx.append({"type": "quake", "at": game.pos, "life": 0.4, "max": 0.4})
			for e in game.enemies:
				if body.distance_to(game._enemy_center(e)) < 175.0 + game._enemy_radius(e):
					_oni_hit(e, base * 2.0, "heavy", 0.4)
	iai = 0.0
	if step == 2:
		game.attack_timer *= 1.4
	game.sfx.play("swing")
	return true


func _oni_hit(e: Dictionary, amount: float, source: String, stun: float) -> void:
	if e.hp <= 0.0:
		return
	var dmg := int(amount * sword_bonus(e))
	var dealt: int = game._hit_enemy(e, dmg, true, source)
	game.forms.on_sword_hit(e, dmg, dealt)
	game._knockback(e, (game._enemy_center(e) - game._body_pos()).normalized())
	if game._sk("moment") > 0.0:
		game.forms.chrono.slow(e)
	if dealt > 0 and stun > 0.0 and e.ai != "queen" and e.ai != "jewel":
		e.stun = maxf(e.stun, stun)


## Especial do Oni: 3 ondas de sangue em leque.
func special() -> bool:
	if not oni_on():
		return false
	last_attack = "attack"
	var body: Vector2 = game._body_pos()
	var dmg: float = game._damage(0) * 1.6 * (1.0 + game._sk("oni_dmg"))
	for turn in [-0.4, 0.0, 0.4]:
		var dir: Vector2 = game.aim.rotated(turn)
		waves.append({"at": body + dir * 30.0, "vel": dir * 520.0, "dmg": dmg, "life": 1.0, "hit": []})
	return true


func update(delta: float) -> void:
	parry_cd = maxf(0.0, parry_cd - delta * game.forms.chrono.cd_rate())
	if stance > 0.0:
		stance -= delta
		stance_age += delta
		if stance <= 0.0:
			stance = 0.0
			parry_cd = SkillData.STANCE_MISS_COOLDOWN  # postura que não pegou nada
	dash_window = maxf(0.0, dash_window - delta)
	guard = maxf(0.0, guard - delta)
	parry_anim = maxf(0.0, parry_anim - delta)
	iai = maxf(0.0, iai - delta)
	oni = maxf(0.0, oni - delta)
	for w in waves:
		w.at += w.vel * delta
		w.life -= delta
		for e in game.enemies:
			if e.hp <= 0.0 or w.at.distance_to(game._enemy_center(e)) > 46.0 + game._enemy_radius(e):
				continue
			var seen := false
			for old in w.hit:
				if is_same(old, e):
					seen = true
			if not seen:
				w.hit.append(e)
				_oni_hit(e, w.dmg, "heavy", 0.0)
	waves = waves.filter(func(w): return w.life > 0.0)
	for f in fx:
		f.life -= delta
	fx = fx.filter(func(f): return f.life > 0.0)


# ---------------- Desenho ----------------

func player_texture(pose: String) -> Texture2D:
	if game.current != 0:
		return null
	var key := ""
	if oni > 0.0:
		key = "oni"
	elif game.skill_rank("h_root") > 0:
		key = "shogun"
	if key == "":
		return null
	var shown := pose
	if pose != "death":
		if stance > 0.0 or parry_anim > 0.0:
			shown = "parry"
		elif key == "oni" and pose == "attack":
			shown = last_attack
	return textures[key].get(shown, textures[key].idle)


func draw_aura() -> void:
	if game.current != 0:
		return
	var body: Vector2 = game._body_pos()
	var t := Time.get_ticks_msec() / 1000.0
	if stance > 0.0:
		var perfect := stance_age <= SkillData.STANCE_PERFECT
		var col := Color.WHITE if perfect else STEEL
		game.draw_arc(body, 62.0, 0.0, TAU, 8, Color(col, 0.9), 4.0 if perfect else 2.0)
	if oni > 0.0:
		# Escudo de reflexão: hexágono girando com setas apontando para fora
		var blink := 1.0 if oni > 1.2 else 0.35 + 0.65 * absf(sin(t * 14.0))
		var pts := PackedVector2Array()
		for k in 7:
			pts.append(body + Vector2(70, 0).rotated(t * 1.4 + TAU * k / 6.0))
		game.draw_circle(body, 66.0, Color(ONI_RED, 0.12 * blink))
		game.draw_polyline(pts, Color(ONI_RED, 0.9 * blink), 3.0)
		for k in 6:
			var dir := Vector2.RIGHT.rotated(t * 1.4 + TAU * (k + 0.5) / 6.0)
			var base := body + dir * 70.0
			var side := dir.orthogonal() * 6.0
			game.draw_colored_polygon(PackedVector2Array([base + side, base + dir * 13.0, base - side]), Color(STEEL, blink))
	if iai > 0.0:
		game.draw_arc(game.pos, 36.0, 0.0, TAU, 24, Color(STEEL, 0.8), 2.0)


func draw_front() -> void:
	for w in waves:
		var ang: float = w.vel.angle()
		var back: Vector2 = w.at - w.vel.normalized() * 30.0
		game.draw_arc(back, 48.0, ang - 1.0, ang + 1.0, 20, Color(ONI_RED, 0.5), 20.0)
		game.draw_arc(back, 50.0, ang - 0.9, ang + 0.9, 20, STEEL, 4.0)
	for f in fx:
		var a: float = f.life / f.max
		match f.type:
			"parry":
				game.draw_circle(f.at, 16.0 + 14.0 * a, Color(1, 1, 1, 0.8 * a))
				game.draw_arc(f.at, 100.0 * (1.0 - a) + 20.0, 0.0, TAU, 32, Color(STEEL, a), 5.0)
				for k in 10:
					var dir := Vector2.RIGHT.rotated(TAU * k / 10.0)
					game.draw_line(f.at + dir * 22.0, f.at + dir * (40.0 + 70.0 * (1.0 - a)), Color(STEEL, a), 3.0)
			"moment":
				game.draw_arc(f.at, SkillData.MOMENT_RADIUS * (1.0 - a * 0.5), 0.0, TAU, 40, Color(0.45, 0.98, 0.92, a), 4.0)
			"riposte":
				game.draw_line(f.from, f.to, Color(STEEL, 0.4 * a), 14.0)
				game.draw_line(f.from, f.to, Color(1, 1, 1, a), 3.0)
			"shield":
				game.draw_arc(f.at, 70.0 + 24.0 * (1.0 - a), 0.0, TAU, 6, Color(1, 1, 1, a), 5.0)
			"reflect":
				var dir: Vector2 = (f.to - f.from).normalized()
				var side := dir.orthogonal() * 14.0
				game.draw_line(f.from, f.to, Color(ONI_RED, 0.4 * a), 16.0)
				game.draw_line(f.from, f.to, Color(STEEL, a), 4.0)
				game.draw_polyline(PackedVector2Array([f.to - dir * 24.0 + side, f.to, f.to - dir * 24.0 - side]), Color(STEEL, a), 5.0)
			"cleave":
				game.draw_arc(f.at, f.radius - 14.0, f.angle - 2.0, f.angle + 2.0, 32, Color(ONI_RED, 0.5 * a), 28.0)
				game.draw_arc(f.at, f.radius, f.angle - 2.0, f.angle + 2.0, 32, Color(STEEL, a), 5.0)
			"thrust":
				game.draw_line(f.from, f.to, Color(ONI_RED, 0.5 * a), 44.0 * a + 8.0)
				game.draw_line(f.from, f.to, Color(STEEL, a), 5.0)
			"quake":
				game.draw_arc(f.at, 175.0 * (1.0 - a * 0.6), 0.0, TAU, 40, Color(ONI_RED, a), 8.0)
				for k in 9:
					var dir := Vector2.RIGHT.rotated(TAU * k / 9.0 + 0.3)
					var bend := dir.rotated(0.18)
					game.draw_polyline(PackedVector2Array([f.at + dir * 20.0, f.at + bend * 80.0, f.at + dir * 160.0 * (1.0 - a * 0.4)]), Color(0.25, 0.05, 0.05, a), 3.0)
