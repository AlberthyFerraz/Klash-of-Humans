extends RefCounted
## Árvore do Cronomante: lentidão, estase, ritmo da luta e o Passo Temporal (teleporte com dano).
## Os números ficam em skill_tree_data.gd.

const SkillData := preload("res://scripts/skill_tree_data.gd")
const TIME_COLOR := Color(0.45, 0.98, 0.92)
const CLOCK_GOLD := Color(1.0, 0.82, 0.4)
const POSE_NAMES := ["idle", "walk1", "walk2", "attack", "hurt", "death"]

var game: Node2D
var textures := {}
var timer := 0.0          # Passo Temporal ligado
var pulse_cd := 0.0       # pulso da Troca Temporal
var echoes := []          # {"at", "t", "dmg"}: explosões atrasadas
var ghosts := []          # {"at", "life", "flip"}: rastro do teleporte
var waves := []           # {"at", "life", "radius"}: ondas de impacto
var trails := []          # {"from", "to", "life"}


func setup(g: Node2D) -> void:
	game = g
	for form in ["chrono", "temporal"]:
		textures[form] = {}
		for pose in POSE_NAMES:
			textures[form][pose] = game._load_texture("res://assets/sprites/skills/%s/%s.png" % [form, pose])


func new_run() -> void:
	pulse_cd = 0.0
	clear()


func clear_room() -> void:
	echoes.clear()
	ghosts.clear()
	waves.clear()
	trails.clear()


func clear() -> void:
	timer = 0.0
	clear_room()


func active() -> bool:
	return game.current == 1 and timer > 0.0


# ---------------- Tempo dos inimigos ----------------

## Velocidade do relógio do inimigo: 1 = normal, 0.6 = 40% mais lento.
func rate(e: Dictionary) -> float:
	if e.get("slow_t", 0.0) <= 0.0:
		return 1.0
	return 1.0 - float(e.slow_amount)


## Ritmo Distorcido: velocidade dos tiros e nevascas.
func flow() -> float:
	return 1.0 - game._sk("tempo")


func cd_rate() -> float:
	return 1.0 + game._sk("cdr")


func affected(e: Dictionary) -> bool:
	return e.get("slow_t", 0.0) > 0.0 or e.get("stasis", 0.0) > 0.0


func slow(e: Dictionary) -> void:
	var amount: float = minf(game._sk("slow_power"), SkillData.SLOW_MAX)
	if amount <= 0.0 or e.hp <= 0.0 or e.ai == "jewel":
		return
	if e.boss:
		amount *= 0.5
	e.slow_t = SkillData.SLOW_DURATION
	e.slow_amount = amount


## Para o tempo do inimigo. A Rainha nunca para (só fica lenta) e há resistência entre uma estase e outra.
func stasis(e: Dictionary, seconds: float) -> bool:
	if seconds <= 0.0 or e.hp <= 0.0 or e.ai == "queen" or e.ai == "jewel" or e.mode == "statue":
		return false
	if game.play_time < float(e.get("stasis_ready", 0.0)):
		return false
	var time: float = seconds * (SkillData.STASIS_BOSS if e.boss else 1.0)
	e.stun = maxf(e.stun, time)
	e.stasis = time
	e.stasis_ready = game.play_time + time + SkillData.STASIS_RESIST
	game._float_text(e.pos + Vector2(0, -e.height * 1.2), "Estase!", TIME_COLOR)
	return true


# ---------------- Ganchos ----------------

func on_magic_hit(e: Dictionary) -> void:
	if game._sk("slow_power") <= 0.0:
		return
	slow(e)
	var time: float = game._sk("stasis")
	if time > 0.0:
		e.time_hits = int(e.get("time_hits", 0)) + 1
		if e.time_hits >= SkillData.STASIS_HITS:
			e.time_hits = 0
			stasis(e, time)


func on_swap() -> void:
	var time: float = game._sk("swap_stasis")
	if time <= 0.0 or pulse_cd > 0.0:
		return
	pulse_cd = SkillData.TIME_PULSE_COOLDOWN
	var body: Vector2 = game._body_pos()
	waves.append({"at": body, "life": 0.45, "radius": SkillData.TIME_PULSE_RADIUS})
	for e in game.enemies:
		if body.distance_to(game._enemy_center(e)) < SkillData.TIME_PULSE_RADIUS + game._enemy_radius(e):
			slow(e)
			stasis(e, time)


# ---------------- Passo Temporal ----------------

func activate() -> void:
	if game.dragon_cd > 0.0:
		game._show_message("Passo Temporal recarregando (%.0fs)" % ceilf(game.dragon_cd), TIME_COLOR, 1.2)
		return
	if game.in_rest or game.room_cleared:
		game._show_message("Guarde o Passo Temporal para quando houver inimigos.", TIME_COLOR, 1.5)
		return
	if game.freeze_timer > 0.0:
		return
	timer = SkillData.CHRONO_TIME
	game.dragon_cd = SkillData.CHRONO_COOLDOWN
	game._show_message("PASSO TEMPORAL! Clique para teleportar.", TIME_COLOR, 1.5)
	game.sfx.play("portal", 0.0)
	blink(_target())


## Ataque durante a forma. Devolve false quando o ataque deve ser o normal.
func attack() -> bool:
	if not active() or game.in_rest or game.room_cleared:
		return false
	blink(_target())
	game.attack_timer = SkillData.BLINK_COOLDOWN
	return true


func _target() -> Vector2:
	var reach: float = clampf(game.aim_dist, 60.0, SkillData.BLINK_RANGE)
	return game.pos + game.aim * reach


## Teleporta: fere quem está no caminho e explode ao chegar (cada inimigo leva uma vez).
func blink(to: Vector2) -> void:
	var start: Vector2 = game.pos
	var edge := Vector2(20, 20)
	var end: Vector2 = to.clamp(game.ARENA.position + edge, game.ARENA.end - edge)
	var body_a: Vector2 = game._body_pos()
	game.pos = end
	var body_b: Vector2 = game._body_pos()
	var dmg: int = game._damage(1)
	for e in game.enemies:
		if e.hp <= 0.0:
			continue
		var center: Vector2 = game._enemy_center(e)
		var r: float = game._enemy_radius(e)
		var power := 0.0
		if center.distance_to(body_b) < SkillData.BLINK_RADIUS + r:
			power = SkillData.BLINK_LAND_DMG
		elif Geometry2D.get_closest_point_to_segment(center, body_a, body_b).distance_to(center) < 30.0 + r:
			power = SkillData.BLINK_PATH_DMG
		if power <= 0.0:
			continue
		var hit := int(dmg * power)
		var dealt: int = game._hit_enemy(e, hit, true, "magic")
		game.forms.on_magic_hit(e, hit, dealt)
	for k in 4:
		ghosts.append({"at": start.lerp(end, k / 4.0), "life": 0.2 + k * 0.07, "flip": end.x < start.x})
	trails.append({"from": body_a, "to": body_b, "life": 0.3})
	waves.append({"at": body_b, "life": 0.45, "radius": SkillData.BLINK_RADIUS})
	if game._sk("echo") > 0.0:
		echoes.append({"at": body_a, "t": SkillData.ECHO_DELAY, "dmg": int(dmg * game._sk("echo"))})
	game.sfx.play("dodge")


func update(delta: float) -> void:
	timer = maxf(0.0, timer - delta)
	pulse_cd = maxf(0.0, pulse_cd - delta)
	for e in game.enemies:
		if e.has("slow_t"):
			e.slow_t = maxf(0.0, e.slow_t - delta)
		if e.has("stasis"):
			e.stasis = maxf(0.0, e.stasis - delta)
	for echo in echoes:
		echo.t -= delta
		if echo.t > 0.0:
			continue
		waves.append({"at": echo.at, "life": 0.45, "radius": SkillData.BLINK_RADIUS})
		for e in game.enemies:
			if e.hp > 0.0 and echo.at.distance_to(game._enemy_center(e)) < SkillData.BLINK_RADIUS + game._enemy_radius(e):
				var dealt: int = game._hit_enemy(e, echo.dmg, false, "magic")
				game.forms.on_magic_hit(e, echo.dmg, dealt)
	echoes = echoes.filter(func(x): return x.t > 0.0)
	ghosts = _age(ghosts, delta)
	waves = _age(waves, delta)
	trails = _age(trails, delta)


func _age(list: Array, delta: float) -> Array:
	for item in list:
		item.life -= delta
	return list.filter(func(x): return x.life > 0.0)


# ---------------- Desenho ----------------

func player_texture(pose: String) -> Texture2D:
	if game.current != 1:
		return null
	var key := ""
	if timer > 0.0:
		key = "temporal"
	elif game.skill_rank("t_root") > 0:
		key = "chrono"
	if key == "":
		return null
	return textures[key].get(pose, textures[key].idle)


## Atrás do herói: fantasmas do rastro e o relógio no chão.
func draw_aura() -> void:
	for g in ghosts:
		var a: float = clampf(g.life / 0.4, 0.0, 1.0)
		game._draw_sprite(textures.temporal.attack, g.at, game.HERO_SCALE[1], g.flip, Color(0.6, 1.0, 1.0, 0.55 * a))
	if not active():
		return
	var t := Time.get_ticks_msec() / 1000.0
	var center: Vector2 = game.pos
	game.draw_circle(center, 60.0, Color(TIME_COLOR, 0.12))
	game.draw_arc(center, 60.0, 0.0, TAU, 40, Color(CLOCK_GOLD, 0.8), 2.5)
	for k in 12:
		var dir := Vector2.RIGHT.rotated(TAU * k / 12.0)
		game.draw_line(center + dir * 50.0, center + dir * 58.0, Color(CLOCK_GOLD, 0.8), 2.0)
	game.draw_line(center, center + Vector2.RIGHT.rotated(t * 5.0) * 46.0, Color(TIME_COLOR, 0.9), 3.0)
	game.draw_line(center, center + Vector2.RIGHT.rotated(t * 0.8) * 30.0, Color(CLOCK_GOLD, 0.9), 3.0)


## Por cima de tudo: rastro, ondas e os relógios nos inimigos lentos ou parados.
func draw_front() -> void:
	for tr in trails:
		var a: float = tr.life / 0.3
		game.draw_line(tr.from, tr.to, Color(TIME_COLOR, 0.3 * a), 26.0)
		game.draw_line(tr.from, tr.to, Color(1, 1, 1, 0.9 * a), 3.0)
	for w in waves:
		var a: float = w.life / 0.45
		var r: float = w.radius * (1.0 - a * 0.6)
		game.draw_circle(w.at, r, Color(TIME_COLOR, 0.14 * a))
		game.draw_arc(w.at, r, 0.0, TAU, 40, Color(TIME_COLOR, a), 5.0)
		game.draw_arc(w.at, r * 0.7, 0.0, TAU, 32, Color(CLOCK_GOLD, 0.8 * a), 2.0)
	for e in game.enemies:
		if not affected(e):
			continue
		var r: float = game._enemy_radius(e)
		var stopped: bool = e.get("stasis", 0.0) > 0.0
		var center: Vector2 = game._enemy_center(e)
		if stopped:
			game.draw_circle(center, r * 1.4, Color(TIME_COLOR, 0.22))
			game.draw_arc(center, r * 1.4, 0.0, TAU, 28, TIME_COLOR, 2.0)
		# relógio pequeno em cima da cabeça (parado = ponteiro imóvel)
		var top: Vector2 = e.pos + Vector2(r + 8.0, -e.height)
		var turn: float = 0.0 if stopped else Time.get_ticks_msec() / 400.0
		game.draw_circle(top, 9.0, Color(0.03, 0.2, 0.24, 0.9))
		game.draw_arc(top, 9.0, 0.0, TAU, 20, TIME_COLOR, 2.0)
		game.draw_line(top, top + Vector2.UP.rotated(turn) * 7.0, CLOCK_GOLD, 2.0)
