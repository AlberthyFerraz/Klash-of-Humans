extends SceneTree
## Teste do Cronomante e do Samurai Shogun contra os ataques de verdade de cada inimigo.
## Rodar: godot --headless --fixed-fps 60 --path "<pasta>" --script res://tools/time_shogun_test.gd

const Skills := preload("res://scripts/skill_tree_data.gd")
const DT := 1.0 / 60.0
const ATTACKS := ["goblin", "slime", "skeleton", "orc", "void", "boss_orc", "boss_void",
	"wolf", "gargoyle", "wraith", "jewel", "queen_fan", "blizzard", "golem"]

var g: Node2D
var frame := 0
var checks := 0
var fails := 0


func _initialize() -> void:
	g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	g.save_wiki = false


func _process(_delta: float) -> bool:
	frame += 1
	if frame < 3:
		return false
	g.set_process(false)  # o teste controla cada passo
	for attack in ATTACKS:
		_test_parry(attack)
		_test_oni_reflect(attack)
	_test_parry_rules()
	_test_stance()
	_test_oni_attacks()
	_test_slow()
	_test_stasis()
	_test_blink()
	_test_synergy()
	_test_reset()
	print("RESULTADO: ", checks - fails, "/", checks, " verificacoes ok")
	quit(1 if fails > 0 else 0)
	return true


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FALHOU: ", what)


func fresh(room: int = 13) -> void:
	g._new_run()
	g.state = "playing"
	g._set_loadout(["shogun", "chrono"])
	g.room = room
	g._start_room()
	g.to_spawn = 0
	g.enemies.clear()
	g.pending_spawns.clear()
	g.pos = Vector2(0, 100)
	g.aim = Vector2.RIGHT
	g.move_dir = Vector2.ZERO
	g.current = 0
	g.dodge_cd = 0.0
	g.dodge_timer = 0.0
	g.play_time += 20.0
	g.level = 30  # vida de sobra para um golpe de chefe não derrubar
	g.hp = [g._max_hp(0), g._max_hp(1)]


func give(ids: Array) -> void:
	for id in ids:
		g.skill_ranks[id] = int(g.skill_ranks.get(id, 0)) + 1
	g._recalc_skills()


func foe(kind: String, at: Vector2, boss: bool = false) -> Dictionary:
	g._spawn_enemy(kind, boss)
	var e: Dictionary = g.enemies[-1]
	e.pos = at
	e.hp = 100000.0
	e.max_hp = 100000.0
	e.hp_shown = 100000.0
	e.lock_hp = 100000.0
	e.shield = 0.0
	e.barrier_cd = 999.0
	e.cd = 99.0
	return e


## Prepara um ataque daquele tipo prestes a acontecer.
func setup_attack(attack: String) -> Dictionary:
	var e := {}
	var p: Vector2 = g.pos
	match attack:
		"wolf":
			e = foe("wolf", p + Vector2(140, 0))
			e.windup = 0.35
		"gargoyle":
			e = foe("gargoyle", p + Vector2(165, 0))
			e.cd = 0.0
		"wraith":
			e = foe("wraith", p + Vector2(240, 0))
			e.windup = 0.2
		"jewel":
			e = foe("jewel", p + Vector2(240, 0))
			e.cd = 0.0
		"queen_fan":
			e = foe("queen", p + Vector2(260, 0), true)
			e.windup = 0.2
			e.summon_cd = 99.0
			e.heal_cd = 99.0
			e.exposed = true
			e.window = 99.0
		"blizzard":
			e = foe("queen", p + Vector2(260, 0), true)
			e.summon_cd = 99.0
			e.heal_cd = 0.0
			e.exposed = true
			e.window = 99.0
		"golem":
			e = foe("golem", p + Vector2(70, 0))
			e.cd = 0.0
		"boss_orc", "boss_void":
			e = foe(attack.trim_prefix("boss_"), p + Vector2(40, 0), true)
			e.windup = 0.45
			e.summon = 999.0
		_:
			e = foe(attack, p + Vector2(34, 0))
			e.windup = 0.3
	return e


func step() -> void:
	g.play_time += DT
	g.dodge_timer = maxf(0.0, g.dodge_timer - DT)
	g.forms.update(DT)
	g._update_enemies(DT)
	g._update_enemy_shots(DT)
	g._update_hazards(DT)


func _test_parry(attack: String) -> void:
	# Sem Parry o ataque precisa acertar (senão o teste não prova nada)
	fresh()
	var full: int = g.hp[0]
	setup_attack(attack)
	for i in 150:
		step()
	check(g.hp[0] < full, "controle: ataque nao acertou: %s" % attack)

	# Com Parry, em dois momentos: assim que a janela abre e um pouco depois
	for wait in [0, 4]:
		fresh()
		give(["h_root"])
		full = g.hp[0]
		var e := setup_attack(attack)
		var pressed := false
		var seen := 0
		for i in 150:
			if not pressed and not g.forms.shogun._threats().is_empty():
				if seen >= wait:
					g._press_shift(true)
					pressed = true
					break
				seen += 1
			step()
		check(pressed, "janela nunca abriu: %s (espera %d)" % [attack, wait])
		check(g.forms.shogun.parry_cd > 0.0 and g.dodge_timer == 0.0, "Shift nao virou Parry: %s" % attack)
		for i in 12:
			step()
		check(g.hp[0] == full, "Parry nao anulou: %s" % attack)
		check(g.freeze_timer == 0.0, "Parry nao evitou congelar: %s" % attack)
		check(e.hp < 100000.0, "Parry nao puniu: %s" % attack)


func _test_oni_reflect(attack: String) -> void:
	fresh()
	give(["h_root", "h_form"])
	var full: int = g.hp[0]
	g.forms.shogun.activate()
	var e := setup_attack(attack)
	var lowest: float = e.hp  # menor vida vista (a gargula vira pedra e se cura depois)
	for i in 150:
		step()
		lowest = minf(lowest, e.hp)
	check(g.hp[0] == full and g.freeze_timer == 0.0, "Oni levou dano: %s" % attack)
	check(lowest < 100000.0, "Oni nao refletiu: %s" % attack)


func _test_parry_rules() -> void:
	# 100% refletido: exatamente o dano bruto
	fresh()
	give(["h_root", "h_form"])
	var e := foe("skeleton", g.pos + Vector2(300, 0))
	g.forms.shogun.activate()
	check(not g._damage_player(123, e, false) and e.hp == 100000.0 - 123.0, "reflexo de exatamente 100%")

	# Recarga: o segundo Shift esquiva
	fresh()
	give(["h_root"])
	setup_attack("goblin")
	g._press_shift(true)
	check(absf(g.forms.shogun.parry_cd - Skills.PARRY_COOLDOWN) < 0.01, "recarga de 4 s")
	setup_attack("goblin")
	g._press_shift(true)
	check(g.dodge_timer > 0.0, "em recarga o Shift deve esquivar")

	# Sem ameaça, esquiva normal e não gasta o Parry
	fresh()
	give(["h_root"])
	g._press_shift(false)
	check(g.dodge_timer > 0.0 and g.forms.shogun.parry_cd == 0.0, "esquiva sem ameaca")
	var attacker := foe("goblin", g.pos + Vector2(30, 0))
	var full: int = g.hp[0]
	g._damage_player(40, attacker)
	check(g.hp[0] == full and attacker.hp < 100000.0, "golpe durante a esquiva vira Parry")

	# Mago e Cavaleiro sem a raiz: Shift de sempre
	for hero in [0, 1]:
		fresh()
		if hero == 1:
			give(["h_root"])
		g.current = hero
		setup_attack("goblin")
		g._press_shift(true)
		check(g.dodge_timer > 0.0 and g.forms.shogun.parry_cd == 0.0, "Parry fora do Samurai (heroi %d)" % hero)

	# Ponteiro Veloz acelera o Parry
	fresh()
	give(["t_haste", "t_haste"])
	g.forms.shogun.parry_cd = 4.0
	g.forms.update(1.0)
	check(absf(g.forms.shogun.parry_cd - 2.7) < 0.01, "recarga acelerada pelo Cronomante")

	# Troca Iaijutsu
	fresh()
	give(["h_root", "h_swap"])
	g.forms.shogun.parry_cd = 3.0
	g.current = 1
	g._swap_character()
	check(absf(g.forms.shogun.parry_cd - 1.0) < 0.01, "troca adianta o Parry")
	check(absf(g.forms.shogun.sword_bonus({}) - 1.5) < 0.01, "golpe Iaijutsu")


func _test_stance() -> void:
	fresh()
	give(["h_root", "h_stance"])
	var e := foe("orc", g.pos + Vector2(400, 0))
	var full: int = g.hp[0]
	g._press_shift(true)
	check(g.forms.shogun.stance > 0.0 and g.dodge_timer == 0.0, "Shift parado = postura")
	g._damage_player(100, e)
	check(g.hp[0] == full and e.hp < 100000.0, "postura perfeita")

	fresh()
	give(["h_root", "h_stance"])
	e = foe("orc", g.pos + Vector2(400, 0))
	full = g.hp[0]
	g._press_shift(true)
	for i in 30:
		g.forms.update(DT)
	g._damage_player(100, e)
	check(full - g.hp[0] == 30, "postura tardia reduz 70%% (tirou %d)" % (full - g.hp[0]))

	fresh()
	give(["h_root", "h_stance"])
	g._press_shift(true)
	for i in 70:
		g.forms.update(DT)
	check(g.forms.shogun.stance == 0.0 and g.forms.shogun.parry_cd > 0.0, "postura errada tem recarga")


func _test_oni_attacks() -> void:
	fresh()
	give(["h_root", "h_form"])
	g.forms.shogun.activate()
	var start: Vector2 = g.pos
	var a := foe("skeleton", start + Vector2(70, 0))
	g._attack()
	check(a.hp < 100000.0 and g.forms.shogun.last_attack == "attack", "Oni 1: corte largo")
	g.enemies.clear()
	var b := foe("skeleton", start + Vector2(170, 0))
	g._attack()
	check(b.hp < 100000.0 and g.pos.x > start.x + 100.0 and g.forms.shogun.last_attack == "attack2", "Oni 2: investida")
	g.enemies.clear()
	var c := foe("skeleton", g.pos + Vector2(-120, 0))
	g._attack()
	check(c.hp < 100000.0 and c.stun > 0.0 and g.forms.shogun.last_attack == "attack3", "Oni 3: pisao")
	g.enemies.clear()
	var d := foe("skeleton", g.pos + Vector2(300, 0))
	g._special()
	for i in 50:
		g.forms.update(DT)
	check(d.hp < 100000.0, "Oni especial: ondas")
	for i in 420:
		g.forms.update(DT)
	check(not g.forms.shogun.oni_on(), "Oni acaba")


func _test_slow() -> void:
	var walked := []
	for slowed in [false, true]:
		fresh()
		give(["t_root", "t_slow", "t_slow"])  # 45%
		var e := foe("skeleton", g.pos + Vector2(-400, 0))
		if slowed:
			g.forms.chrono.slow(e)
		var from: Vector2 = e.pos
		for i in 60:
			step()
		walked.append(from.distance_to(e.pos))
	check(absf(walked[1] / walked[0] - 0.55) < 0.03, "lento anda 45%% menos: %s" % [walked])

	fresh()
	give(["t_root"])
	var boss := foe("orc", Vector2.ZERO, true)
	g.forms.chrono.slow(boss)
	check(absf(g.forms.chrono.rate(boss) - 0.875) < 0.001, "chefe: metade da lentidao")

	# A janela da Rainha não estica com lentidão
	fresh(25)
	give(["t_root", "t_slow", "t_slow", "t_slow"])
	var q := foe("queen", Vector2(0, -100), true)
	q.exposed = true
	q.window = 5.0
	q.summon_cd = 99.0
	q.heal_cd = 99.0
	g.forms.chrono.slow(q)
	for i in 60:
		step()
	check(absf(q.window - 4.0) < 0.03, "janela da Rainha em tempo real: %f" % q.window)

	fresh()
	give(["t_tempo", "t_tempo"])
	g.enemy_shots.append({"pos": Vector2(-300, -100), "vel": Vector2(300, 0), "damage": 1, "life": 3.0})
	g._update_enemy_shots(1.0 / 30.0)
	check(absf(g.enemy_shots[0].pos.x - (-300.0 + 7.0)) < 0.01, "tiros 30% mais lentos")


func _test_stasis() -> void:
	fresh()
	give(["t_root", "t_stasis"])
	var e := foe("skeleton", Vector2.ZERO)
	for i in 3:
		g.forms.on_magic_hit(e, 10, 10)
	check(e.stun == 0.0, "estase antes da hora")
	g.forms.on_magic_hit(e, 10, 10)
	check(absf(e.stun - 0.8) < 0.01, "estase no 4o acerto")
	e.stun = 0.0
	for i in 4:
		g.forms.on_magic_hit(e, 10, 10)
	check(e.stun == 0.0, "resistencia entre estases")
	var boss := foe("orc", Vector2.ZERO, true)
	g.forms.chrono.stasis(boss, 1.0)
	check(absf(boss.stun - Skills.STASIS_BOSS) < 0.01, "chefe para menos")
	var q := foe("queen", Vector2.ZERO, true)
	check(not g.forms.chrono.stasis(q, 1.0) and q.stun == 0.0, "Rainha nunca para")

	fresh()
	give(["t_root", "t_swap"])
	var near := foe("goblin", g.pos + Vector2(80, 0))
	var far := foe("goblin", g.pos + Vector2(430, 0))
	g._swap_character()
	check(near.stun > 0.0 and g.forms.chrono.affected(near) and not g.forms.chrono.affected(far), "pulso da troca")


func _test_blink() -> void:
	fresh()
	give(["t_root", "t_form", "t_echo"])
	g.current = 1
	g.forms.chrono.timer = 5.0
	var start := Vector2(-200, 100)
	g.pos = start
	var path := foe("skeleton", Vector2(-110, 105))
	var land := foe("skeleton", Vector2(90, 100))
	var away := foe("skeleton", Vector2(-100, -180))
	g.aim = Vector2.RIGHT
	g.aim_dist = 240.0
	g._attack()
	check(absf(g.pos.x - 40.0) < 1.0, "teleporta ate o mouse")
	check(path.hp < 100000.0 and land.hp < 100000.0 and away.hp == 100000.0, "dano no caminho e na chegada")
	check(100000.0 - land.hp > 100000.0 - path.hp, "chegada bate mais forte")
	check(g.forms.chrono.affected(land), "teleporte deixa lento")
	check(g.attack_timer >= Skills.BLINK_COOLDOWN, "intervalo do teleporte")
	var origin := foe("skeleton", start)
	for i in 40:
		g.forms.update(DT)
	check(origin.hp < 100000.0, "eco na origem")
	g.forms.chrono.blink(Vector2(5000, 5000))
	check(g.ARENA.has_point(g.pos), "teleporte fica na arena")

	fresh()
	give(["t_root", "t_form"])
	g.current = 1
	var q := foe("queen", g.pos + Vector2(100, 0), true)
	foe("jewel", Vector2(-400, -150))
	g.forms.chrono.timer = 5.0
	g.forms.chrono.blink(g.pos + Vector2(90, 0))
	check(q.hp == 100000.0, "Rainha imune ao teleporte")


func _test_synergy() -> void:
	fresh()
	check(g.skill_nodes.has("x_moment"), "Instante Perfeito na dupla certa")
	var other := Skills.build(["shogun", "fire"])
	check(not other.nodes.has("x_moment"), "Instante Perfeito fora da dupla")

	var punish := []
	for boosted in [false, true]:
		fresh()
		give(["h_root", "t_root"] + (["x_moment"] if boosted else []))
		var e := foe("skeleton", g.pos + Vector2(34, 0))
		var side := foe("goblin", g.pos + Vector2(-120, 0))
		g.forms.chrono.slow(e)
		check(absf(g.forms.shogun._window(e) - (0.525 if boosted else 0.35)) < 0.001, "janela maior contra lento")
		g.forms.shogun.intercept(1, e, true)  # sem nada ativo nao intercepta
		e.windup = 0.2
		g._press_shift(true)
		punish.append(100000.0 - e.hp)
		check((side.stun > 0.0) == boosted, "Parry para o tempo em volta")
	check(absf(punish[1] / punish[0] - 1.6) < 0.05, "punicao +60%% em lento: %s" % [punish])

	fresh()
	give(["h_root", "t_root", "h_form", "x_moment"])
	g.forms.shogun.activate()
	var r := foe("orc", g.pos + Vector2(60, 0))
	g._damage_player(20, r)
	check(r.stun > 0.0, "reflexo paralisa")

	fresh()
	give(["h_root", "t_root", "c_cross"])
	var s := foe("skeleton", g.pos + Vector2(34, 0))
	g.forms.chrono.slow(s)
	check(absf(g.forms.shogun.sword_bonus(s) - 1.3) < 0.001, "espada +30% em lento")
	g.dragon_cd = 10.0
	s.windup = 0.15
	g._press_shift(true)
	check(absf(g.dragon_cd - 7.0) < 0.01, "Parry adianta a forma do Mago")


func _test_reset() -> void:
	fresh()
	g.kills = 3
	g.skill_points = 30
	for id in ["h_root", "h_blade", "h_riposte", "h_form", "t_root", "x_moment"]:
		check(g.skill_buy(id), "compra %s" % id)
	g.forms.shogun.activate()
	g.forms.shogun.parry_cd = 3.0
	g.room_cleared = true
	check(g.skill_reset(false), "reset")
	check(g.skill_points == 30 and not g.forms.shogun.oni_on(), "reset devolve e desliga o Oni")
	check(g.forms.shogun.parry_cd == 3.0 and g.berserk_cd > 0.0, "reset nao zera recargas")
	check(g.forms.player_texture("idle") == null, "reset tira o visual")
	check(g.skill_reset(true) and g.skill_loadout != ["shogun", "chrono"] and not g.skill_nodes.has("x_moment"), "novo sorteio tira o no da dupla")
