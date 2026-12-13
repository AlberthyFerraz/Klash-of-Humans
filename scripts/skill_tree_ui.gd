extends ColorRect
## Tela da Árvore de Habilidades (tecla T). Desenha a rede de nós por cima do fundo gerado,
## mostra um cartão com a descrição ao passar o mouse e compra o nó com um clique.
## A lógica (pontos, pré-requisitos, efeitos) fica no game.gd; os dados em skill_tree_data.gd.

const SkillData := preload("res://scripts/skill_tree_data.gd")
const RADIUS := {"minor": 25.0, "notable": 31.0, "keystone": 42.0}
const KIND_NAME := {"minor": "Nó", "notable": "Nó Notável", "keystone": "KEYSTONE — muda o jogo"}
const GOLD := Color(1.0, 0.82, 0.35)


## Camada que desenha linhas e nós (fica por cima do fundo).
class TreeCanvas extends Control:
	var ui: Node

	func _draw() -> void:
		ui.draw_tree(self)

	func _gui_input(ev: InputEvent) -> void:
		ui.on_tree_input(ev)


var game: Node
var title_font: Font
var ui_font: Font
var canvas: TreeCanvas
var points_label: Label
var tip_panel: Panel
var tip_title: Label
var tip_kind: Label
var tip_desc: Label
var tip_state: Label
var hovered := ""
var t := 0.0
var bursts := []  # brilho ao aprender um nó: {"pos", "life", "color"}
var reset_button: Button
var reroll_button: Button
var reset_note: Label
var reroll_note: Label
var confirm := ""      # "reset" ou "reroll": esperando o segundo clique
var confirm_until := 0.0


func setup(g: Node, tfont: Font, ufont: Font) -> void:
	game = g
	title_font = tfont
	ui_font = ufont
	color = Color(0.02, 0.01, 0.05, 1.0)
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP

	var bg := TextureRect.new()
	bg.texture = game._load_texture("res://assets/sprites/skills/tree_bg.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.size = Vector2(1280, 720)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var shade := ColorRect.new()  # escurece um pouco para os nós aparecerem
	shade.color = Color(0.02, 0.01, 0.06, 0.38)
	shade.size = Vector2(1280, 720)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	canvas = TreeCanvas.new()
	canvas.ui = self
	canvas.size = Vector2(1280, 720)
	canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(canvas)

	var title: Label = game._make_label(title_font, 40, 10)
	title.add_theme_color_override("font_color", GOLD)
	title.text = "ÁRVORE DE HABILIDADES"
	title.position = Vector2(0, 8)
	title.size = Vector2(1280, 56)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title)

	points_label = game._make_label(title_font, 26, 7)
	points_label.add_theme_color_override("font_color", Color(0.75, 1.0, 0.8))
	points_label.position = Vector2(960, 18)
	points_label.size = Vector2(300, 40)
	points_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	points_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(points_label)

	var help: Label = game._make_label(ui_font, 14, 4)
	help.add_theme_color_override("font_color", Color(0.75, 0.72, 0.85))
	help.text = "Clique num nó brilhando para aprender   •   C: forma do herói   •   V: Pacto de Vínculo   •   T ou Esc: fechar"
	help.position = Vector2(0, 694)
	help.size = Vector2(1280, 26)
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(help)

	# Reset da run (cantos de baixo). Pede um segundo clique para confirmar.
	reset_button = _make_button(Vector2(10, 578), Color(0.35, 0.65, 1.0))
	reset_button.pressed.connect(_press_reset.bind(false))
	reroll_button = _make_button(Vector2(1008, 578), Color(0.75, 0.45, 1.0))
	reroll_button.pressed.connect(_press_reset.bind(true))
	reset_note = _label(ui_font, 13, Color(0.8, 0.78, 0.9))
	reset_note.position = Vector2(12, 620)
	reset_note.size = Vector2(260, 20)
	add_child(reset_note)
	reroll_note = _label(ui_font, 13, Color(0.8, 0.78, 0.9))
	reroll_note.position = Vector2(1010, 620)
	reroll_note.size = Vector2(260, 20)
	add_child(reroll_note)

	# Cartão de descrição (aparece ao passar o mouse num nó)
	tip_panel = Panel.new()
	tip_panel.size = Vector2(340, 228)
	tip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.07, 0.04, 0.12, 0.96)
	st.border_color = GOLD
	st.set_border_width_all(2)
	st.set_corner_radius_all(10)
	st.shadow_color = Color(0, 0, 0, 0.6)
	st.shadow_size = 10
	tip_panel.add_theme_stylebox_override("panel", st)
	tip_panel.visible = false
	add_child(tip_panel)
	tip_title = _label(title_font, 22, GOLD)
	tip_title.position = Vector2(14, 8)
	tip_title.size = Vector2(312, 30)
	tip_panel.add_child(tip_title)
	tip_kind = _label(ui_font, 13, Color(0.75, 0.7, 0.9))
	tip_kind.position = Vector2(14, 38)
	tip_kind.size = Vector2(312, 18)
	tip_panel.add_child(tip_kind)
	tip_desc = _label(ui_font, 15, Color(0.95, 0.93, 1.0))
	tip_desc.position = Vector2(14, 60)
	tip_desc.size = Vector2(312, 136)
	tip_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	tip_panel.add_child(tip_desc)
	tip_state = _label(ui_font, 14, Color(0.7, 1.0, 0.75))
	tip_state.position = Vector2(14, 198)
	tip_state.size = Vector2(312, 22)
	tip_panel.add_child(tip_state)


func _make_button(at: Vector2, col: Color) -> Button:
	var b := Button.new()
	b.position = at
	b.size = Vector2(262, 40)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", title_font)
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_disabled_color", Color(0.5, 0.48, 0.58))
	b.add_theme_stylebox_override("normal", game._button_style(Color(0.09, 0.05, 0.16, 0.92), col))
	b.add_theme_stylebox_override("hover", game._button_style(Color(0.2, 0.11, 0.32, 0.97), GOLD))
	b.add_theme_stylebox_override("pressed", game._button_style(Color(0.06, 0.03, 0.1, 1.0), GOLD))
	b.add_theme_stylebox_override("disabled", game._button_style(Color(0.07, 0.06, 0.1, 0.85), Color(0.3, 0.28, 0.36)))
	add_child(b)
	return b


func _press_reset(reroll: bool) -> void:
	var what := "reroll" if reroll else "reset"
	if confirm != what:
		confirm = what
		confirm_until = t + 4.0
	else:
		confirm = ""
		if game.skill_reset(reroll):
			hovered = ""
			bursts.clear()
	_refresh()


func _refresh_buttons() -> void:
	var allowed: bool = game.skill_reset_allowed()
	var blocked := "Só com a sala limpa ou na Ilha"
	var spent: int = game.skill_spent()
	reset_button.text = "Clique para confirmar" if confirm == "reset" else "Resetar pontos (%d)" % game.resets_left
	reroll_button.text = "Clique para confirmar" if confirm == "reroll" else "Resetar e sortear (%d)" % game.rerolls_left
	reset_button.disabled = not allowed or game.resets_left <= 0 or spent == 0
	reroll_button.disabled = not allowed or game.rerolls_left <= 0
	reset_note.text = "Devolve %d pontos, mesmas árvores" % spent if allowed else blocked
	reroll_note.text = "Devolve tudo e muda as árvores" if allowed else blocked
	if game.rerolls_left <= 0:
		reroll_note.text = "Sorteio já usado nesta run"
	if game.resets_left <= 0:
		reset_note.text = "Resets já usados nesta run"


func open() -> void:
	visible = true
	confirm = ""
	hovered = ""
	tip_panel.visible = false
	_refresh()


func _refresh() -> void:
	var p: int = game.skill_points
	points_label.text = "Pontos: %d" % p
	points_label.add_theme_color_override("font_color", Color(0.75, 1.0, 0.8) if p > 0 else Color(0.7, 0.65, 0.8))
	_refresh_buttons()
	_update_tip()


func _process(delta: float) -> void:
	if not visible:
		return
	t += delta
	if confirm != "" and t > confirm_until:
		confirm = ""
		_refresh_buttons()
	for b in bursts:
		b.life -= delta
	bursts = bursts.filter(func(b): return b.life > 0.0)
	canvas.queue_redraw()


# ---------------- Entrada ----------------

func on_tree_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		var h := _node_at(ev.position)
		if h != hovered:
			hovered = h
			_update_tip()
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var id := _node_at(ev.position)
		if id != "" and game.skill_buy(id):
			var node: Dictionary = game.skill_nodes[id]
			bursts.append({"pos": node.pos, "life": 0.7, "color": _branch_color(id)})
			_refresh()


func _node_at(p: Vector2) -> String:
	for id in game.skill_nodes:
		var node: Dictionary = game.skill_nodes[id]
		if p.distance_to(node.pos) <= RADIUS[node.kind] + 4.0:
			return id
	return ""


func _update_tip() -> void:
	if hovered == "":
		tip_panel.visible = false
		return
	var node: Dictionary = game.skill_nodes[hovered]
	var rank: int = game.skill_rank(hovered)
	tip_title.text = node.name
	tip_title.add_theme_color_override("font_color", _branch_color(hovered).lerp(Color.WHITE, 0.25))
	tip_kind.text = "%s   •   Rank %d/%d   •   Custo %d" % [KIND_NAME[node.kind], rank, node.max, node.cost]
	tip_desc.text = node.desc
	if node.effects.has("cross"):
		# O Juramento Cruzado muda conforme as árvores sorteadas
		for tree in game.skill_loadout:
			tip_desc.text += "\n• " + SkillData.TREES[tree].cross
	if rank >= int(node.max):
		tip_state.text = "✔ Aprendido"
		tip_state.add_theme_color_override("font_color", GOLD)
	elif not game.skill_reachable(hovered):
		tip_state.text = "Precisa das duas raízes" if node.get("needs_both_roots", false) else "Precisa de um nó vizinho aprendido"
		tip_state.add_theme_color_override("font_color", Color(1.0, 0.55, 0.5))
	elif game.skill_points < int(node.cost):
		tip_state.text = "Faltam pontos (suba de nível)"
		tip_state.add_theme_color_override("font_color", Color(1.0, 0.7, 0.45))
	else:
		tip_state.text = "Clique para aprender"
		tip_state.add_theme_color_override("font_color", Color(0.6, 1.0, 0.65))
	# Cartão ao lado do nó, sem sair da tela
	var p: Vector2 = node.pos + Vector2(RADIUS[node.kind] + 16.0, -40.0)
	if p.x + tip_panel.size.x > 1270.0:
		p.x = node.pos.x - RADIUS[node.kind] - 16.0 - tip_panel.size.x
	p.y = clampf(p.y, 60.0, 720.0 - tip_panel.size.y - 34.0)
	tip_panel.position = p
	tip_panel.visible = true


# ---------------- Desenho ----------------

func _branch_color(id: String) -> Color:
	return SkillData.BRANCHES[game.skill_nodes[id].branch].color


func draw_tree(c: Control) -> void:
	var pulse := 0.5 + 0.5 * sin(t * 4.0)
	# Nomes das regiões
	var left: Dictionary = SkillData.TREES[game.skill_loadout[0]]
	var right: Dictionary = SkillData.TREES[game.skill_loadout[1]]
	var regions := [[left.branch, Vector2(330, 676), left.name], ["core", Vector2(640, 676), ""], [right.branch, Vector2(950, 676), right.name]]
	for b in regions:
		var info: Dictionary = SkillData.BRANCHES[b[0]]
		var col: Color = info.color
		var region: String = info.name
		if b[2] != "":
			region += ": " + str(b[2]).to_upper()
		c.draw_string_outline(title_font, b[1] - Vector2(200, 0), region, HORIZONTAL_ALIGNMENT_CENTER, 400, 20, 6, Color(0, 0, 0, 0.9))
		c.draw_string(title_font, b[1] - Vector2(200, 0), region, HORIZONTAL_ALIGNMENT_CENTER, 400, 20, col)

	# Ligações
	for e in game.skill_edges:
		var a: Dictionary = game.skill_nodes[e[0]]
		var b: Dictionary = game.skill_nodes[e[1]]
		var ra: int = game.skill_rank(e[0])
		var rb: int = game.skill_rank(e[1])
		var pa: Vector2 = a.pos
		var pb: Vector2 = b.pos
		if ra > 0 and rb > 0:
			# As duas pontas aprendidas: energia brilhando na cor do ramo
			var col := _branch_color(e[0]).lerp(_branch_color(e[1]), 0.5)
			c.draw_line(pa, pb, Color(col, 0.25), 14.0)
			c.draw_line(pa, pb, Color(col, 0.9), 5.0)
			c.draw_line(pa, pb, Color(1, 1, 1, 0.7), 1.5)
			# Faísca correndo pela ligação
			var f := fmod(t * 0.6 + pa.x * 0.001, 1.0)
			c.draw_circle(pa.lerp(pb, f), 4.0, Color(1, 1, 0.9, 0.9))
		elif ra > 0 or rb > 0:
			# Caminho aberto (dá para seguir por aqui)
			c.draw_line(pa, pb, Color(1.0, 0.95, 0.8, 0.25 + 0.2 * pulse), 4.0)
		else:
			c.draw_line(pa, pb, Color(0.55, 0.5, 0.7, 0.28), 3.0)

	# Nós
	for id in game.skill_nodes:
		_draw_node(c, id, pulse)

	# Brilho de "aprendeu!"
	for b in bursts:
		var k: float = b.life / 0.7
		c.draw_circle(b.pos, 70.0 * (1.2 - k * 0.6), Color(b.color, 0.35 * k))
		c.draw_arc(b.pos, 80.0 * (1.3 - k * 0.5), 0.0, TAU, 40, Color(1, 1, 1, 0.9 * k), 3.0)


func _draw_node(c: Control, id: String, pulse: float) -> void:
	var node: Dictionary = game.skill_nodes[id]
	var p: Vector2 = node.pos
	var r: float = RADIUS[node.kind]
	if id == hovered:
		r *= 1.12
	var rank: int = game.skill_rank(id)
	var col := _branch_color(id)
	var can_buy: bool = game.skill_can_buy(id)
	var reachable: bool = game.skill_reachable(id)

	# Brilho atrás
	if rank > 0:
		c.draw_circle(p, r + 14.0, Color(col, 0.22 + 0.08 * pulse))
	elif can_buy:
		c.draw_circle(p, r + 12.0, Color(1.0, 0.95, 0.7, 0.12 + 0.18 * pulse))
	# Keystone: losango grande atrás do ícone
	if node.kind == "keystone":
		var d := r + 12.0
		var dia := PackedVector2Array([p + Vector2(0, -d), p + Vector2(d, 0), p + Vector2(0, d), p + Vector2(-d, 0), p + Vector2(0, -d)])
		c.draw_colored_polygon(dia, Color(0.05, 0.02, 0.1, 0.9))
		c.draw_polyline(dia, Color(col, 0.95) if rank > 0 else Color(0.6, 0.55, 0.7, 0.7), 3.0)
	c.draw_circle(p, r + 2.0, Color(0.04, 0.02, 0.08, 0.95))

	# Ícone
	var icon: Texture2D = game.skill_icon(node.icon)
	var tint := Color.WHITE
	if rank == 0:
		tint = Color(0.85, 0.85, 0.9) if reachable else Color(0.32, 0.3, 0.38)
	c.draw_texture_rect(icon, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, tint)

	# Anel de estado
	if rank >= int(node.max):
		c.draw_arc(p, r + 4.0, 0.0, TAU, 40, GOLD, 3.0)
	elif rank > 0:
		c.draw_arc(p, r + 4.0, 0.0, TAU, 40, col, 3.0)
	elif can_buy:
		c.draw_arc(p, r + 4.0 + pulse * 3.0, 0.0, TAU, 40, Color(1.0, 0.95, 0.7, 0.6 + 0.4 * pulse), 2.5)

	# Rank (ex.: 2/3)
	if int(node.max) > 1 or rank > 0:
		var txt := "%d/%d" % [rank, node.max]
		var tp := p + Vector2(-30, r + 20.0)
		c.draw_string_outline(ui_font, tp, txt, HORIZONTAL_ALIGNMENT_CENTER, 60, 15, 4, Color.BLACK)
		c.draw_string(ui_font, tp, txt, HORIZONTAL_ALIGNMENT_CENTER, 60, 15, GOLD if rank > 0 else Color(0.8, 0.78, 0.88))


func _label(font: Font, font_size: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.08))
	l.add_theme_constant_override("outline_size", 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
