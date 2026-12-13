extends ColorRect
## Páginas do menu de pausa: "Como jogar", "Bestiário" e "Wiki de itens".
## O que ainda não foi encontrado aparece como "???" (as descobertas ficam salvas no PC).

const Data := preload("res://scripts/game_data.gd")

var game: Node
var title_font: Font
var ui_font: Font
var title_label: Label
var scroll: ScrollContainer
var list: VBoxContainer
var counter_label: Label
var cropped := {}  # cache de texturas recortadas (sprites de inimigos têm muito espaço vazio)


func setup(g: Node, tfont: Font, ufont: Font) -> void:
	game = g
	title_font = tfont
	ui_font = ufont
	color = Color(0.03, 0.01, 0.07, 0.92)
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP

	var panel := Panel.new()
	panel.position = Vector2(110, 40)
	panel.size = Vector2(1060, 640)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.1, 0.05, 0.17, 0.98)
	st.border_color = Color(1.0, 0.82, 0.35)
	st.set_border_width_all(3)
	st.set_corner_radius_all(16)
	panel.add_theme_stylebox_override("panel", st)
	add_child(panel)

	title_label = game._make_label(title_font, 40, 8)
	title_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.35))
	title_label.position = Vector2(140, 50)
	title_label.size = Vector2(700, 60)
	add_child(title_label)

	counter_label = game._make_label(ui_font, 18, 4)
	counter_label.add_theme_color_override("font_color", Color(0.8, 0.75, 0.9))
	counter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	counter_label.position = Vector2(840, 66)
	counter_label.size = Vector2(300, 30)
	add_child(counter_label)

	scroll = ScrollContainer.new()
	scroll.position = Vector2(140, 115)
	scroll.size = Vector2(1000, 480)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	list.custom_minimum_size = Vector2(975, 0)
	scroll.add_child(list)

	var back := Button.new()
	back.text = "Voltar  (Esc)"
	back.focus_mode = Control.FOCUS_NONE
	back.position = Vector2(510, 610)
	back.size = Vector2(260, 52)
	back.add_theme_font_override("font", title_font)
	back.add_theme_font_size_override("font_size", 24)
	back.add_theme_color_override("font_color", Color(0.95, 0.92, 1.0))
	back.add_theme_color_override("font_hover_color", Color(1.0, 0.82, 0.35))
	back.add_theme_stylebox_override("normal", game._button_style(Color(0.16, 0.09, 0.26, 0.95), Color(0.5, 0.32, 0.75)))
	back.add_theme_stylebox_override("hover", game._button_style(Color(0.26, 0.14, 0.4, 0.98), Color(1.0, 0.82, 0.35)))
	back.add_theme_stylebox_override("pressed", game._button_style(Color(0.12, 0.06, 0.2, 1.0), Color(1.0, 0.82, 0.35)))
	back.pressed.connect(func(): visible = false)
	add_child(back)


func show_page(page: String) -> void:
	for c in list.get_children():
		c.queue_free()
	scroll.scroll_vertical = 0
	match page:
		"howto":
			title_label.text = "Como jogar"
			counter_label.text = ""
			var l := _text(Data.HOW_TO_PLAY, ui_font, 18, Color(0.94, 0.91, 1.0))
			l.custom_minimum_size = Vector2(960, 0)
			list.add_child(l)
		"bestiary":
			title_label.text = "Bestiário"
			var found := 0
			for id in Data.BESTIARY_ORDER:
				var info: Array = Data.ENEMY_INFO[id]
				var known: bool = game.wiki_known("enemies", id)
				if known:
					found += 1
				var kind: String = id.trim_prefix("boss_")
				var tex := _crop(game.enemy_textures[kind]["idle"])
				var desc := "%s\nComo vencer: %s" % [info[1], info[2]]
				_entry(tex, info[0], desc, known)
			counter_label.text = "Descobertos: %d/%d" % [found, Data.BESTIARY_ORDER.size()]
		"items":
			title_label.text = "Wiki de itens"
			var found := 0
			var total := 0
			for id in Data.ITEM_WIKI_ORDER:
				var info: Array = Data.ITEM_INFO[id]
				var known: bool = game.wiki_known("items", id)
				found += int(known)
				total += 1
				_entry(game.icons[id], info[0], info[1], known)
			var header := _text("— Melhorias da Mercadora —", title_font, 22, Color(1.0, 0.82, 0.35))
			header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			list.add_child(header)
			for id in Data.UPGRADE_ORDER:
				var up: Dictionary = Data.UPGRADES[id]
				var known: bool = game.wiki_known("items", id)
				found += int(known)
				total += 1
				var max_lv: int = game._max_level(id)
				var lv: int = game._up(id)
				var owned := ""
				if lv > 0:
					owned = "  (ativo: nível %d/%d)" % [lv, max_lv] if max_lv > 1 else "  (ativo nesta partida)"
				var extra := ""
				if max_lv > 1:
					extra = " Acumula até %d níveis; aparece depois da sala %d." % [max_lv, int(up.get("min_room", 0))]
				_entry(game.up_icons[id], up.name + owned, "%s  Preço: %d de ouro.%s" % [up.desc, up.price, extra], known)
			counter_label.text = "Descobertos: %d/%d" % [found, total]
	visible = true


func _entry(tex: Texture2D, title: String, desc: String, known: bool) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var bg := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.17, 0.09, 0.27, 0.9) if known else Color(0.1, 0.07, 0.14, 0.9)
	st.border_color = Color(0.5, 0.32, 0.75) if known else Color(0.28, 0.22, 0.34)
	st.set_border_width_all(2)
	st.set_corner_radius_all(10)
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	bg.add_theme_stylebox_override("panel", st)
	bg.add_child(row)

	var icon := TextureRect.new()
	icon.texture = tex
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(72, 72)
	if not known:
		icon.modulate = Color(0, 0, 0, 0.75)  # silhueta
	row.add_child(icon)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(col)
	var name_l := _text(title if known else "???", title_font, 22, Color(1.0, 0.82, 0.35) if known else Color(0.6, 0.55, 0.65))
	col.add_child(name_l)
	var desc_l := _text(desc if known else "Ainda não encontrado.", ui_font, 16, Color(0.92, 0.89, 1.0) if known else Color(0.55, 0.5, 0.6))
	desc_l.custom_minimum_size = Vector2(840, 0)
	col.add_child(desc_l)
	list.add_child(bg)


func _text(text: String, font: Font, font_size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.03, 0.1))
	l.add_theme_constant_override("outline_size", 3)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## Recorta o espaço vazio em volta do sprite (o canvas dos inimigos é 360x220).
func _crop(tex: Texture2D) -> Texture2D:
	if cropped.has(tex):
		return cropped[tex]
	var used := tex.get_image().get_used_rect()
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = Rect2(used)
	cropped[tex] = at
	return at
