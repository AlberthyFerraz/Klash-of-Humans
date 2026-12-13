extends ColorRect
## Tela da Loja da Mercadora Celestial.
## O game.gd chama setup() uma vez e open(merchant) ao apertar E perto da barraca.
## A compra em si (tirar ouro, ligar o upgrade) é feita por game._buy_upgrade(id).

const Data := preload("res://scripts/game_data.gd")
const CARD_W := 158.0
const CARD_H := 400.0
const CARD_GAP := 12.0
const CARDS_X := 440.0
const CARDS_W := 668.0
const CARDS_Y := 150.0

var game: Node
var title_font: Font
var ui_font: Font
var merchant: Dictionary = {}
var angel_frames: Array[Texture2D] = []
var talk_frames: Array[Texture2D] = []
var tex := {}  # coin, badge, soldout

var angel_rect: TextureRect
var bubble_label: Label
var gold_label: Label
var cards_root: Control
var cards := {}  # id -> {"button", "soldout", "badge", "panel"}
var talk_timer := 0.0
var t := 0.0


func setup(g: Node, tfont: Font, ufont: Font) -> void:
	game = g
	title_font = tfont
	ui_font = ufont
	color = Color(0.03, 0.01, 0.07, 0.75)
	position = Vector2.ZERO
	size = Vector2(1280, 720)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	for i in 6:
		angel_frames.append(game._load_texture("res://assets/sprites/shop/angel_%d.png" % i))
		talk_frames.append(game._load_texture("res://assets/sprites/shop/talk_%d.png" % i))
	tex.badge = game._load_texture("res://assets/sprites/shop/badge.png")
	tex.soldout = game._load_texture("res://assets/sprites/shop/soldout.png")
	tex.coin = game.icons["coin"]

	var panel := Panel.new()
	panel.position = Vector2(110, 60)
	panel.size = Vector2(1060, 600)
	panel.add_theme_stylebox_override("panel", _style(Color(0.1, 0.05, 0.17, 0.97), Color(1.0, 0.82, 0.35), 3, 16))
	add_child(panel)

	var title: Label = game._make_label(title_font, 40, 8)
	title.add_theme_color_override("font_color", Color(1.0, 0.82, 0.35))
	title.text = "Mercadora Celestial"
	title.position = Vector2(140, 72)
	title.size = Vector2(600, 56)
	add_child(title)

	var coin_icon := TextureRect.new()
	coin_icon.texture = tex.coin
	coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin_icon.position = Vector2(930, 84)
	coin_icon.size = Vector2(34, 34)
	add_child(coin_icon)
	gold_label = game._make_label(title_font, 30, 6)
	gold_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.35))
	gold_label.position = Vector2(972, 78)
	gold_label.size = Vector2(180, 44)
	add_child(gold_label)

	angel_rect = TextureRect.new()
	angel_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	angel_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	angel_rect.size = Vector2(250, 280)
	angel_rect.position = Vector2(150, 160)
	add_child(angel_rect)

	var bubble := Panel.new()
	bubble.position = Vector2(140, 455)
	bubble.size = Vector2(270, 120)
	bubble.add_theme_stylebox_override("panel", _style(Color(0.98, 0.95, 0.88), Color(0.55, 0.4, 0.2), 3, 14))
	add_child(bubble)
	bubble_label = Label.new()
	bubble_label.add_theme_font_override("font", ui_font)
	bubble_label.add_theme_font_size_override("font_size", 17)
	bubble_label.add_theme_color_override("font_color", Color(0.2, 0.12, 0.08))
	bubble_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bubble_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bubble_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bubble_label.position = Vector2(152, 462)
	bubble_label.size = Vector2(246, 106)
	add_child(bubble_label)

	cards_root = Control.new()
	add_child(cards_root)

	var close := Button.new()
	close.text = "Sair  (E ou Esc)"
	close.focus_mode = Control.FOCUS_NONE
	close.position = Vector2(674, 588)
	close.size = Vector2(260, 52)
	_style_button(close, 24)
	close.pressed.connect(func(): game._close_shop())
	add_child(close)


func open(m: Dictionary) -> void:
	merchant = m
	visible = true
	t = 0.0
	_say(Data.MERCHANT_LINES[randi() % Data.MERCHANT_LINES.size()])
	_build_cards()
	_refresh()


func _build_cards() -> void:
	for c in cards_root.get_children():
		c.queue_free()
	cards.clear()
	var offers: Array = merchant.offers
	if offers.is_empty():
		_say("Vocês já compraram tudo que eu tinha! Voltem mais tarde.")
		return
	var total_w := offers.size() * CARD_W + (offers.size() - 1) * CARD_GAP
	var x := CARDS_X + (CARDS_W - total_w) / 2.0
	for id in offers:
		_make_card(id, Vector2(x, CARDS_Y))
		x += CARD_W + CARD_GAP


func _make_card(id: String, at: Vector2) -> void:
	var info: Dictionary = Data.UPGRADES[id]
	var panel := Panel.new()
	panel.position = at
	panel.size = Vector2(CARD_W, CARD_H)
	panel.add_theme_stylebox_override("panel", _style(Color(0.17, 0.09, 0.27, 0.98), Color(0.55, 0.36, 0.8), 2, 12))
	cards_root.add_child(panel)

	var icon := TextureRect.new()
	icon.texture = game.up_icons[id]
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.position = Vector2(24, 14)
	icon.size = Vector2(CARD_W - 48, 100)
	panel.add_child(icon)

	var name_l := _label(info.name, title_font, 19, Color(1.0, 0.82, 0.35))
	name_l.position = Vector2(6, 118)
	name_l.size = Vector2(CARD_W - 12, 50)
	panel.add_child(name_l)

	# Upgrades que acumulam mostram o nível que vai comprar (ex.: "Mago • Nível 2/3")
	var hero_text: String = info.hero
	var max_lv: int = game._max_level(id)
	if max_lv > 1:
		hero_text += "  •  Nível %d/%d" % [game._up(id) + 1, max_lv]
	var hero_l := _label(hero_text, ui_font, 13, Color(0.75, 0.68, 0.9) if max_lv == 1 else Color(0.5, 0.95, 1.0))
	hero_l.position = Vector2(6, 166)
	hero_l.size = Vector2(CARD_W - 12, 18)
	panel.add_child(hero_l)

	var desc := _label(info.desc, ui_font, 14, Color(0.93, 0.9, 1.0))
	desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	desc.position = Vector2(8, 188)
	desc.size = Vector2(CARD_W - 16, 130)
	panel.add_child(desc)

	var coin := TextureRect.new()
	coin.texture = tex.coin
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin.position = Vector2(40, 318)
	coin.size = Vector2(24, 24)
	panel.add_child(coin)
	var price := _label(str(game._upgrade_price(id)), title_font, 22, Color(1.0, 0.82, 0.35))
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	price.position = Vector2(70, 314)
	price.size = Vector2(80, 30)
	panel.add_child(price)

	var b := Button.new()
	b.text = "Comprar"
	b.focus_mode = Control.FOCUS_NONE
	b.position = Vector2(14, 350)
	b.size = Vector2(CARD_W - 28, 40)
	_style_button(b, 19)
	b.pressed.connect(_on_buy.bind(id))
	panel.add_child(b)

	var sold := TextureRect.new()
	sold.texture = tex.soldout
	sold.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sold.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sold.size = Vector2(150, 104)
	sold.position = Vector2((CARD_W - 150) / 2.0, 130)
	sold.pivot_offset = sold.size / 2.0
	sold.rotation = -0.18
	sold.visible = false
	panel.add_child(sold)

	var badge := TextureRect.new()
	badge.texture = tex.badge
	badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge.size = Vector2(170, 110)
	badge.position = Vector2((CARD_W - 170) / 2.0, 20)
	badge.pivot_offset = badge.size / 2.0
	badge.visible = false
	panel.add_child(badge)

	cards[id] = {"button": b, "soldout": sold, "badge": badge, "panel": panel}


func _on_buy(id: String) -> void:
	if not game._buy_upgrade(id):
		_say(Data.MERCHANT_POOR)
		return
	merchant.sold.append(id)
	_say(Data.MERCHANT_THANKS[randi() % Data.MERCHANT_THANKS.size()])
	var c: Dictionary = cards[id]
	# Efeito "Upgrade Level Up": o selo cresce, brilha e some; depois carimba SOLD OUT
	var badge: TextureRect = c.badge
	badge.visible = true
	badge.scale = Vector2(0.2, 0.2)
	badge.modulate = Color(1, 1, 1, 1)
	var tw := create_tween()
	tw.tween_property(badge, "scale", Vector2(1.25, 1.25), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(badge, "scale", Vector2(1.0, 1.0), 0.15)
	tw.tween_interval(0.5)
	tw.tween_property(badge, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func(): badge.visible = false)
	var sold: TextureRect = c.soldout
	sold.visible = true
	sold.scale = Vector2(2.2, 2.2)
	sold.modulate.a = 0.0
	var tw2 := create_tween()
	tw2.tween_interval(0.55)
	tw2.tween_property(sold, "modulate:a", 1.0, 0.05)
	tw2.parallel().tween_property(sold, "scale", Vector2(1.0, 1.0), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_refresh()


func _refresh() -> void:
	gold_label.text = str(game.gold)
	for id in cards:
		var c: Dictionary = cards[id]
		var b: Button = c.button
		var price: int = game._upgrade_price(id)
		if merchant.sold.has(id):
			b.disabled = true
			b.text = "Esgotado"
			c.soldout.visible = true
		elif game.gold < price:
			b.disabled = false
			b.text = "Falta ouro"
		else:
			b.disabled = false
			b.text = "Comprar"


func _say(text: String) -> void:
	bubble_label.text = text
	talk_timer = 1.6


func _process(delta: float) -> void:
	if not visible:
		return
	t += delta
	talk_timer = maxf(0.0, talk_timer - delta)
	# Falando: poses com auréola e braços; senão, voando parada
	var frames := talk_frames if talk_timer > 0.0 else angel_frames
	angel_rect.texture = frames[int(t * 7.0) % frames.size()]
	angel_rect.position.y = 160.0 + sin(t * 2.4) * 8.0
	if gold_label.text != str(game.gold):
		_refresh()


# ---------------- Estilo ----------------

func _label(text: String, font: Font, font_size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.03, 0.1))
	l.add_theme_constant_override("outline_size", 3)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _style(bg: Color, border: Color, width: int, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.shadow_color = Color(0, 0, 0, 0.5)
	s.shadow_size = 8
	return s


func _style_button(b: Button, font_size: int) -> void:
	b.add_theme_font_override("font", title_font)
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color(0.95, 0.92, 1.0))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.82, 0.35))
	b.add_theme_color_override("font_disabled_color", Color(0.6, 0.55, 0.65))
	b.add_theme_stylebox_override("normal", _style(Color(0.3, 0.16, 0.45), Color(0.6, 0.4, 0.85), 2, 8))
	b.add_theme_stylebox_override("hover", _style(Color(0.4, 0.22, 0.58), Color(1.0, 0.82, 0.35), 2, 8))
	b.add_theme_stylebox_override("pressed", _style(Color(0.22, 0.1, 0.33), Color(1.0, 0.82, 0.35), 2, 8))
	b.add_theme_stylebox_override("disabled", _style(Color(0.18, 0.14, 0.22), Color(0.35, 0.3, 0.4), 2, 8))
