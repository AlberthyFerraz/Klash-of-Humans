extends SceneTree
## Teste das árvores sorteadas, do reset, da Forma de Raio e do Necromante.
## Rodar: godot --headless --fixed-fps 60 --path "<pasta>" --script res://tools/skill_test.gd

const Skills := preload("res://scripts/skill_tree_data.gd")
const COMBOS := [["steel", "fire"], ["steel", "necro"], ["steel", "chrono"],
	["storm", "fire"], ["storm", "necro"], ["storm", "chrono"],
	["shogun", "fire"], ["shogun", "necro"], ["shogun", "chrono"]]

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
	_test_roll()
	for combo in COMBOS:
		_test_tree(combo)
	_test_reset()
	_test_storm()
	_test_necro()
	_test_drain()
	_test_cross()
	print("RESULTADO: ", checks - fails, "/", checks, " verificacoes ok")
	quit(1 if fails > 0 else 0)
	return true


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FALHOU: ", what)


func fresh(combo: Array, room: int = 13) -> void:
	g._new_run()
	g.state = "playing"
	g._set_loadout(combo)
	g.room = room
	g._start_room()
	g.to_spawn = 0
	g.enemies.clear()
	g.pos = Vector2.ZERO
	g.play_time += 10.0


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
	e.lock_hp = 100000.0
	return e


func _test_roll() -> void:
	var seen := {}
	for i in 900:
		g._new_run()
		seen[str(g.skill_loadout)] = int(seen.get(str(g.skill_loadout), 0)) + 1
	print("sorteio em 900 runs: ", seen)
	check(seen.size() == 9, "as 9 combinacoes aparecem")
	for combo in COMBOS:
		for i in 50:
			check(Skills.roll(g.rng, combo) != combo, "novo sorteio repetiu a combinacao")


func _test_tree(combo: Array) -> void:
	fresh(combo)
	g.skill_points = 100
	check(not g.skill_can_buy("c_cross"), "cruzado sem as raizes %s" % [combo])
	var bought := true
	while bought:
		bought = false
		for id in g.skill_nodes:
			if g.skill_buy(id):
				bought = true
	for id in g.skill_nodes:
		var node: Dictionary = g.skill_nodes[id]
		check(g.skill_rank(id) == int(node.max), "no inalcancavel: %s" % id)
		check(g.skill_icon(node.icon) != null, "sem icone: %s" % id)
		for other in g.skill_nodes:
			if other != id:
				check(node.pos.distance_to(g.skill_nodes[other].pos) > 70.0, "nos sobrepostos: %s %s" % [id, other])
		# O texto precisa caber no cartão
		g.skill_ui.hovered = id
		g.skill_ui._update_tip()
		var tip: Label = g.skill_ui.tip_desc
		var line_h: int = g.ui_font.get_height(15) + tip.get_theme_constant("line_spacing")
		var text_h: float = g.ui_font.get_multiline_string_size(tip.text, HORIZONTAL_ALIGNMENT_LEFT, 312, 15).y
		check(text_h <= 136.0 + line_h * 0.3, "texto nao cabe: %s (%d px)" % [id, text_h])
	for id in Skills.NODES:
		if not g.skill_nodes.has(id):
			check(not g.skill_can_buy(id), "comprou no de outra arvore: %s" % id)
	check(g._max_hp(0) >= 10 and g._max_hp(1) >= 10, "vida maxima minima")
	print("arvore ", combo, ": ", g.skill_nodes.size(), " nos, ", g.skill_spent(), " pontos, vida max ", [g._max_hp(0), g._max_hp(1)])


func _test_reset() -> void:
	fresh(["steel", "fire"])
	g.kills = 5
	g.skill_points = 12
	g.hp = [60, 40]
	var start: Array = g.hp.duplicate()
	for id in ["k_root", "k_iron", "k_iron", "k_iron", "m_root"]:
		g.skill_buy(id)
	check(not g.skill_reset(false), "reset em combate deveria falhar")
	g.room_cleared = true
	g.berserk_cd = 17.0
	check(g.skill_reset(false), "reset com sala limpa")
	check(g.skill_points == 12 and g.skill_ranks.is_empty(), "reembolso exato")
	check(absi(g.hp[0] - start[0]) <= 1 and absi(g.hp[1] - start[1]) <= 1, "reset virou cura: %s -> %s" % [start, g.hp])
	check(g.berserk_cd == 17.0, "reset recarregou a forma")
	check(g.resets_left == Skills.RESETS_PER_RUN - 1, "contador de reset")
	for i in 5:
		g.skill_buy("k_root")
		g.skill_reset(false)
	check(g.resets_left == 0, "limite de resets")
	var before: Array = g.skill_loadout.duplicate()
	var total: int = g.skill_points + g.skill_spent()
	check(g.skill_reset(true), "novo sorteio")
	check(g.skill_loadout != before and g.skill_points == total and g.skill_ranks.is_empty(), "sorteio muda e devolve")
	check(not g.skill_reset(true), "limite de sorteio")
	g._new_run()
	check(g.resets_left == Skills.RESETS_PER_RUN and g.rerolls_left == Skills.REROLLS_PER_RUN, "run nova renova limites")
	# Botão da tela: primeiro clique só pede confirmação
	g.skill_buy(g.skill_roots[0])
	g._open_tree()
	g.skill_ui.reset_button.pressed.emit()
	check(g.skill_spent() == 1, "primeiro clique nao reseta")
	g.skill_ui.reset_button.pressed.emit()
	check(g.skill_spent() == 0, "segundo clique reseta")
	g._close_tree()


func _test_storm() -> void:
	fresh(["storm", "fire"])
	var hp_before: int = g._max_hp(0)
	var speed_before: float = g._speed(0)
	give(["s_root", "s_step"])
	check(g._max_hp(0) < hp_before and g._speed(0) > speed_before, "troca de vida por velocidade")
	give(["s_form"])
	g.current = 0
	var near := foe("skeleton", Vector2(30, 0))
	var far := foe("skeleton", Vector2(420, 0))
	g._activate_form()
	check(g.forms.storm_on() and g.berserk_cd > 0.0, "C ativa o Raio")
	check(g.forms.player_texture("idle") != null, "sprite do Raio")
	g.forms.update(0.016)
	check(near.hp < 100000.0 and far.hp == 100000.0, "dano so em quem encosta")
	var once: float = near.hp
	g.forms.update(0.016)
	check(near.hp == once, "intervalo entre choques")
	g.current = 1
	check(not g.forms.storm_on(), "Raio so com o Cavaleiro")

	# Arco: 4 saltos com rank 2, sem repetir alvo
	fresh(["storm", "fire"])
	give(["s_arc", "s_arc"])
	var line := []
	for i in 7:
		line.append(foe("skeleton", Vector2(-420 + i * 120, 0)))
	g.forms.on_sword_hit(line[0], 100, 100)
	var hit := 0
	for i in range(1, 7):
		if line[i].hp < 100000.0:
			hit += 1
			check(line[i].hp == 100000.0 - 35.0, "arco bateu duas vezes no mesmo")
	check(hit == 4, "arco deveria saltar 4, saltou %d" % hit)

	# Defesas continuam valendo
	var statue := foe("gargoyle", Vector2(0, 150))
	statue.mode = "statue"
	check(g._hit_enemy(statue, 50, false, "electric") == 0 and statue.statue_hits == 0, "estatua contra choque")
	var knight := foe("void", Vector2(0, 150))
	knight.barrier = 3.0
	check(g._hit_enemy(knight, 50, false, "electric") == 0 and knight.barrier_hits == 0, "barreira contra choque")
	fresh(["storm", "fire"], 25)
	var queen := foe("queen", Vector2.ZERO, true)
	foe("jewel", Vector2(300, 0))
	check(g._hit_enemy(queen, 999, false, "electric") == 0, "Rainha imune ao choque")
	check(g._hit_enemy(queen, 999, false, "ally") == 0, "Rainha imune aos aliados")


func _test_necro() -> void:
	fresh(["steel", "necro"])
	give(["n_root", "n_form"])
	g.current = 1
	g._activate_form()
	check(g.forms.allies.is_empty() and g.dragon_cd == 0.0, "sem almas nao gasta recarga")
	for kind in ["goblin", "wolf", "wraith", "golem"]:
		g.forms.on_kill(foe(kind, Vector2(200, 0)))
	g.forms.on_kill(foe("orc", Vector2.ZERO, true))
	g.forms.on_kill(foe("jewel", Vector2.ZERO))
	check(g.forms.killed == ["goblin", "wolf", "wraith", "golem"], "chefes e joias nao viram aliados")
	var counts := {}
	for i in 300:
		g.dragon_cd = 0.0
		g._activate_form()
		var n: int = g.forms.allies.size()
		counts[n] = int(counts.get(n, 0)) + 1
		for a in g.forms.allies:
			check(a.kind in g.forms.killed, "recrutou tipo que nao matou")
	print("recrutados em 300 usos: ", counts)
	check(counts.keys().size() == 3 and counts.has(1) and counts.has(2) and counts.has(3), "recruta de 1 a 3")
	give(["n_lord", "n_lord"])
	for i in 30:
		g.dragon_cd = 0.0
		g._activate_form()
		check(g.forms.allies.size() == 3, "Senhor do Sepulcro garante 3")

	# Todo tipo comum tem de lutar sem erro (inclusive Espectro e Xamã, que atiram)
	for kind in g.enemy_types:
		if kind in ["queen", "jewel"]:
			continue
		g.enemies.clear()
		g.forms.allies.clear()
		var target := foe("skeleton", Vector2(80, 0))
		g.forms._recruit(kind, 0.0, 12.0)
		for i in 180:
			g.forms.update(1.0 / 60.0)
		check(target.hp < 100000.0, "aliado nao causou dano: %s" % kind)
	g.current = 0
	check(not g.forms.allies.is_empty() and not g.forms.necro_on(), "aliados ficam ao trocar de heroi")
	for i in 800:
		g.forms.update(1.0 / 60.0)
	check(g.forms.allies.is_empty(), "aliados expiram")
	g.forms._recruit("goblin", 0.0, 12.0)
	g._start_room()
	check(g.forms.allies.is_empty(), "aliados somem na troca de sala")


func _test_drain() -> void:
	fresh(["steel", "necro"])
	give(["n_root", "n_leech", "n_leech"])
	g.hp[1] = 10
	g.forms.update(5.0)
	var e := foe("skeleton", Vector2(50, 0))
	for i in 50:
		g.forms.on_magic_hit(e, 500, 500)
	var cap: float = g._max_hp(1) * Skills.DRAIN_CAP
	check(g.hp[1] > 10 and g.hp[1] - 10 <= cap + 1.0, "teto do dreno")
	give(["n_rot"])
	g.forms.on_magic_hit(e, 100, 100)
	check(e.get("burn", 0.0) > 0.0 and e.burn_dark, "praga sombria")


func _test_cross() -> void:
	for combo in COMBOS:
		fresh(combo)
		give(["c_cross"])
		var a := foe("skeleton", Vector2(0, 0))
		var b := foe("skeleton", Vector2(90, 0))
		g.current = 1
		check((g.forms.mage_armor() > 0.0) == (combo[0] == "steel"), "cruzado Aco %s" % [combo])
		g.forms.on_magic_hit(a, 100, 100)
		check((b.hp < 100000.0) == (combo[0] == "storm"), "cruzado Tempestade %s" % [combo])
		g.forms.update(2.0)
		g.hp[0] = 10
		g.forms.on_sword_hit(a, 100, 100)
		check((a.get("burn", 0.0) > 0.0) == (combo[1] == "fire"), "cruzado Fogo %s" % [combo])
		check((g.hp[0] > 10) == (combo[1] == "necro"), "cruzado Necromante %s" % [combo])
