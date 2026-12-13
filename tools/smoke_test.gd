extends SceneTree
## Teste automático: joga as 25 salas sozinho (invencível, atacando o inimigo mais próximo),
## abre baús e entra nos portais. Serve para achar erros de script em todo o fluxo.
## LOADOUT=shogun,chrono força uma combinação de árvores.
## Rodar: godot --headless --fixed-fps 60 --path "<pasta>" --script res://tools/smoke_test.gd

var game: Node2D
var frame := 0
var last_room := 0
var last_phase := 0
var was_exposed := false
var form_uses := 0
var recruited := 0
var did_resets := 0
var parries := 0
var blinks := 0


func _initialize() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.save_wiki = false


func _process(_delta: float) -> bool:
	frame += 1
	var g := game
	if frame == 2:
		g._new_run()
		g.state = "playing"
		var forced := OS.get_environment("LOADOUT")
		if forced != "":
			g._set_loadout(Array(forced.split(",")))
		print("arvores: ", g.skill_loadout)
	if frame < 3:
		return false
	# Teste rápido: gemas extras deixam o dano alto para avançar logo pelas 20 salas
	# (as regras de escudo, estátua e barreira continuam valendo).
	g.gems = maxi(g.gems, 25)
	if g.room != last_room:
		last_room = g.room
		print("sala ", g.room, " (frame ", frame, ")")
	# Árvore de Habilidades: gasta os pontos em qualquer nó disponível (ordem aleatória)
	if g.skill_points > 0:
		var ids: Array = g.skill_nodes.keys()
		ids.shuffle()
		# Keystones primeiro; se uma estiver ao alcance, junta os 2 pontos
		for id in g.skill_nodes:
			if g.skill_nodes[id].kind == "keystone" and g.skill_rank(id) == 0 and g.skill_reachable(id):
				ids = [id]
				break
		for id in ids:
			if g.skill_buy(id):
				print("  árvore: ", id, " -> rank ", g.skill_rank(id), " (pontos ", g.skill_points, ")")
				break
	if frame == 300:
		g._open_tree()
		g.skill_ui.on_tree_input(InputEventMouseMotion.new())
		g._close_tree()
	if g.state == "victory":
		print("OK: vitória! sala=", g.room, " nível=", g.level, " abates=", g.kills, " ouro=", g.gold, " equipamentos=", g.equip_count, " gemas=", g.gems, " frames=", frame)
		print("   formas=", form_uses, " parries=", parries, " teleportes=", blinks, " recrutados=", recruited, " resets=", did_resets)
		print("   árvore=", g.skill_ranks, " vida máx=", [g._max_hp(0), g._max_hp(1)])
		return true
	if g.state == "dead":
		print("ERRO: morreu no teste (não deveria)")
		return true
	if frame > 60 * 60 * 15:
		print("ERRO: tempo esgotado na sala ", g.room, " inimigos=", g.enemies.size(), " a_nascer=", g.to_spawn)
		return true

	for i in 2:
		g.hp[i] = g._max_hp(i)  # invencível no teste

	if not g.enemies.is_empty():
		var e: Dictionary = g.enemies[0]
		# Chefe final: primeiro as joias (enquanto houver, a Rainha é imune)
		for o in g.enemies:
			if o.ai == "jewel":
				e = o
				break
		var q: Dictionary = g._find_queen()
		if not q.is_empty() and int(q.phase_n) != last_phase:
			last_phase = int(q.phase_n)
			print("  rainha: barra ", last_phase, " vida=", int(q.hp), "/", int(q.max_hp), " joias=", g._jewel_count(), " (frame ", frame, ")")
		if not q.is_empty() and q.exposed and not was_exposed:
			print("  rainha: joias quebradas -> vulnerável (frame ", frame, ")")
		if not q.is_empty():
			was_exposed = q.exposed
		g.pos = e.pos + Vector2(-50, 0)
		g.aim = Vector2.RIGHT
		g.attack_timer = 0.0
		# Samurai: tenta o Parry quando a janela abre
		if g.forms.shogun.parry_ready() and not g.forms.shogun._threats().is_empty():
			g._press_shift(true)
			parries += 1
		g.aim_dist = 120.0
		if g.forms.chrono.active():
			blinks += 1
		g._attack()
		if frame % 120 == 0:
			g._special()
			g._swap_character()
		if frame % 600 == 0:
			g._drink_potion()
			g._buy_potion()
		if frame % 90 == 0:
			var cds: float = g.berserk_cd + g.dragon_cd
			g._activate_form()  # forma do herói em campo (se liberada)
			if g.berserk_cd + g.dragon_cd > cds:
				form_uses += 1
				recruited += g.forms.allies.size()
		if frame % 1300 == 0:
			g._activate_pact()
		if frame % 900 == 0:
			g.scrolls += 1
			g._use_scroll()
	elif g.room_cleared:
		# Reset de pontos nas salas 8 e 16 (mesmas árvores)
		if did_resets < 2 and g.room == [8, 16][did_resets]:
			if g.skill_reset(false):
				did_resets += 1
				print("  reset: pontos=", g.skill_points)
		# Loja: abre, compra tudo que estiver à venda e fecha
		if not g.merchant.is_empty() and not g.merchant.has("tested"):
			g.merchant.tested = true
			g.gold += 1500
			g._open_shop()
			for id in g.merchant.offers.duplicate():
				g.shop_ui._on_buy(id)
			print("  ilha depois da sala ", g.room, " (descanso=", g.in_rest, ")", ": ofertas=", g.merchant.offers, " compradas=", g.merchant.sold, " níveis=", g.upgrades)
			g._close_shop()
			# Páginas da pausa
			g._set_paused(true)
			for page in ["howto", "bestiary", "items"]:
				g.info_panel.show_page(page)
			g._set_paused(false)
		if not g.chest.is_empty() and not g.chest.opened:
			g.pos = g.chest.pos
		else:
			g.pos = g._portal_pos()
	return false
