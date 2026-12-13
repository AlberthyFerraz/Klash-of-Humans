extends SceneTree
## Desenha por código (SVG -> pixel art) a arte das árvores Tempestade e Necromante.
## Nada é baixado: as formas, os ícones e as cores estão todos neste arquivo.
##  - Formas: mesmo canvas dos heróis (360x220, pés em y=210, centro em x=180, olhando para a direita)
##  - Ícones: 128x128, moldura dourada redonda como os outros ícones da árvore
## Rodar: godot --headless --path "<pasta>" --script res://tools/draw_skill_sprites.gd

const OUT := "res://assets/sprites/skills/"
const INK := "#0b0817"

# mão de trás, mão da frente, passo (afastamento dos pés), inclinação em graus, flutuação
const POSES := {
	"idle": {"back": Vector2(139, 137), "front": Vector2(224, 136), "step": 0.0, "lean": 0.0, "lift": 0.0},
	"walk1": {"back": Vector2(134, 126), "front": Vector2(226, 142), "step": 18.0, "lean": 5.0, "lift": 3.0},
	"walk2": {"back": Vector2(146, 146), "front": Vector2(230, 126), "step": -12.0, "lean": 5.0, "lift": 0.0},
	"attack": {"back": Vector2(130, 112), "front": Vector2(250, 98), "step": 24.0, "lean": 9.0, "lift": 0.0},
	"hurt": {"back": Vector2(128, 100), "front": Vector2(216, 92), "step": 6.0, "lean": -14.0, "lift": 0.0},
	"death": {"back": Vector2(140, 150), "front": Vector2(220, 150), "step": 4.0, "lean": 0.0, "lift": 0.0},
}


func _initialize() -> void:
	for pose in POSES:
		_save(_figure(pose, _storm(pose)), Vector2i(360, 220), "storm/%s.png" % pose)
		_save(_figure(pose, _necro(pose)), Vector2i(360, 220), "necro/%s.png" % pose)
	var icons := _icons()
	for id in icons:
		_save(_badge(icons[id][0], icons[id][1], icons[id][2]), Vector2i(128, 128), "alt/%s.png" % id)
	print("sprites desenhados: ", POSES.size() * 2, " poses e ", icons.size(), " icones")
	quit()


## Rasteriza na metade do tamanho e amplia sem suavizar: fica com cara de pixel art.
func _save(svg: String, size: Vector2i, rel: String) -> void:
	var img := Image.new()
	if img.load_svg_from_string(svg, 0.5) != OK:
		push_error("SVG invalido: " + rel)
		return
	img.resize(size.x, size.y, Image.INTERPOLATE_NEAREST)
	var path := ProjectSettings.globalize_path(OUT + rel)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	img.save_png(path)


# ---------------- Peças básicas ----------------

func _poly(points: String, fill: String, edge: String = INK, width: float = 3.5) -> String:
	return "<polygon points='%s' fill='%s' stroke='%s' stroke-width='%s' stroke-linejoin='round'/>" % [points, fill, edge, width]


func _line(points: String, color: String, width: float) -> String:
	return "<polyline points='%s' fill='none' stroke='%s' stroke-width='%s' stroke-linejoin='round' stroke-linecap='round'/>" % [points, color, width]


func _dot(x: float, y: float, r: float, fill: String, edge: String = "none", width: float = 3.0) -> String:
	return "<circle cx='%s' cy='%s' r='%s' fill='%s' stroke='%s' stroke-width='%s'/>" % [x, y, r, fill, edge, width]


func _path(d: String, fill: String, edge: String = INK, width: float = 3.5) -> String:
	return "<path d='%s' fill='%s' stroke='%s' stroke-width='%s' stroke-linejoin='round' stroke-linecap='round'/>" % [d, fill, edge, width]


func _at(x: float, y: float, size: float, inner: String) -> String:
	return "<g transform='translate(%s %s) scale(%s)'>%s</g>" % [x, y, size, inner]


func _bolt(x: float, y: float, size: float, fill: String = "#fff36b") -> String:
	return _at(x, y, size, _poly("5,-22 -11,4 -1,4 -6,22 12,-6 2,-6 9,-22", fill))


func _flame(x: float, y: float, size: float, outer: String = "#48e08c") -> String:
	return _at(x, y, size, _path("M0 -24 C12 -10 14 2 9 10 C4 17 -7 17 -11 8 C-15 -2 -3 -8 0 -24 Z", outer)
		+ _path("M1 -7 C6 0 6 8 0 10 C-6 9 -5 1 1 -7 Z", "#d9ffe9", "none"))


func _skull(x: float, y: float, size: float, eye: String = "#48e08c") -> String:
	return _at(x, y, size, _path("M-19 2 C-22 -24 22 -24 19 2 L14 9 L12 20 L-12 20 L-14 9 Z", "#efe6cf")
		+ _poly("-13,-4 -3,-1 -6,6 -13,5", eye) + _poly("13,-4 3,-1 6,6 13,5", eye)
		+ _poly("0,8 -3,13 3,13", INK) + _line("-6,20 -6,15", INK, 2) + _line("0,20 0,16", INK, 2)
		+ _line("6,20 6,15", INK, 2))


func _pair(v: Vector2) -> String:
	return "%d,%d" % [int(v.x), int(v.y)]


func _figure(pose: String, body: String) -> String:
	var p: Dictionary = POSES[pose]
	var move := "translate(0 %s) rotate(%s 180 208)" % [-p.lift, p.lean]
	if pose == "death":
		move = "translate(84 -56) rotate(-84 180 208)"  # caído no chão
	return "<svg xmlns='http://www.w3.org/2000/svg' width='360' height='220'><g transform='%s'>%s</g></svg>" % [move, body]


# ---------------- Avatar da Tempestade: nuvem de trovão com corpo de relâmpago ----------------

func _storm(pose: String) -> String:
	var p: Dictionary = POSES[pose]
	var step: float = p.step
	var back: Vector2 = p.back
	var front: Vector2 = p.front
	var s := ""
	# raios saindo das costas
	s += _poly("160,92 128,74 137,71 104,50 150,64 141,69 170,82", "#38bdf8")
	s += _poly("160,104 124,108 132,99 98,96 140,88 134,97 164,94", "#7dd3fc")
	# pernas
	var l := 163.0 - step
	var r := 197.0 + step
	s += _poly("166,142 181,146 %s,176 %s,176 %s,209 %s,182 %s,182" % [l + 10, l + 16, l - 7, l - 1, l - 8], "#2563a8")
	s += _poly("185,146 200,140 %s,174 %s,174 %s,209 %s,182 %s,182" % [r + 8, r + 15, r - 2, r + 1, r - 7], "#38bdf8")
	# braço de trás
	var elbow_back := Vector2(152, 100).lerp(back, 0.5) + Vector2(-7, 2)
	var back_line := "152,100 %s %s" % [_pair(elbow_back), _pair(back)]
	s += _line(back_line, INK, 19) + _line(back_line, "#2563a8", 12)
	s += _dot(back.x, back.y, 10, "#7dd3fc", INK)
	# tronco
	s += _poly("149,90 211,90 208,116 198,150 180,160 162,150 152,116", "#1c2b55")
	s += _poly("152,92 180,96 174,154 163,147 154,116", "#152041", "none")
	s += _line("186,98 176,116 189,122 178,148", "#22d3ee", 7) + _line("186,98 176,116 189,122 178,148", "#f0fdff", 2.5)
	s += _line("201,106 196,124 202,132", "#38bdf8", 3)
	# ombros de nuvem
	for c in [[144, 96, 13], [157, 87, 15], [170, 93, 11], [218, 97, 12], [206, 87, 14], [194, 93, 10]]:
		s += _dot(c[0], c[1], c[2], "#53658f", INK)
	for c in [[142, 93, 5], [155, 82, 6], [205, 82, 6], [216, 94, 4]]:
		s += _dot(c[0], c[1], c[2], "#93a6cc")
	# cabeça sem rosto, com crina de relâmpago
	s += _poly("186,42 160,34 169,44 130,40 152,55 138,60 164,70 194,62", "#e0f7ff")
	s += _poly("183,48 160,45 167,52 148,52 168,62", "#67e8f9", "none")
	s += _poly("163,54 180,46 201,53 206,70 195,86 174,88 161,74", "#24366b")
	if pose == "death":
		s += _line("181,69 189,67", "#7dd3fc", 3) + _line("197,67 202,66", "#7dd3fc", 3)
	else:
		s += _poly("178,64 192,68 190,72 180,71", "#f0fdff", "#22d3ee", 2)
		s += _poly("204,62 197,68 198,72 205,69", "#f0fdff", "#22d3ee", 2)
	# braço da frente
	var elbow_front := Vector2(206, 100).lerp(front, 0.5) + Vector2(3, 9)
	var front_line := "206,100 %s %s" % [_pair(elbow_front), _pair(front)]
	s += _line(front_line, INK, 20) + _line(front_line, "#38bdf8", 12) + _line(front_line, "#e0f7ff", 3)
	if pose == "attack":
		var x := front.x
		var y := front.y
		s += _poly("%s,%s %s,%s %s,%s %s,%s %s,%s %s,%s" % [x - 8, y - 4, x + 34, y - 12, x + 28, y - 2, x + 76, y - 8, x + 22, y + 10, x + 28, y], "#fff36b")
	s += _dot(front.x, front.y, 11, "#e0f7ff", "#22d3ee", 4)
	if pose != "death":
		s += _bolt(228, 62, 0.5) + _bolt(126, 160, 0.4, "#7dd3fc")
	return s


# ---------------- Necromante das Trevas: portador da lanterna das almas ----------------

func _necro(pose: String) -> String:
	var p: Dictionary = POSES[pose]
	var step: float = p.step
	var back: Vector2 = p.back
	var front: Vector2 = p.front
	var s := ""
	# gola alta atrás da cabeça
	s += _poly("150,98 140,42 168,64 180,58 196,64 224,44 210,98", "#3b1460")
	s += _poly("154,92 149,58 168,74 196,74 215,60 206,92", "#160b26", "none")
	# manga de trás
	var back_line := "154,100 %s" % _pair(back)
	s += _line(back_line, INK, 22) + _line(back_line, "#3b1460", 15)
	s += _dot(back.x, back.y, 7, "#efe6cf", INK)
	# manto rasgado
	var hem := step * 0.6
	s += _poly("150,94 210,94 206,124 %s,206 %s,194 %s,210 182,197 %s,210 %s,193 %s,205 154,124" % [224 + hem, 211 + hem, 200 + hem, 168 - hem, 153 - hem, 132 - hem], "#24123f")
	s += _poly("180,100 198,100 196,130 %s,194 182,194" % (204 + hem), "#4c1d80", "none")
	s += _poly("154,104 166,104 %s,194 %s,192" % [160 - hem, 146 - hem], "#180c2b", "none")
	s += _line("155,134 205,134", INK, 11) + _line("157,134 203,134", "#6b4a35", 6)
	s += _skull(184, 135, 0.38)
	# costelas no peito
	for y in [105, 113, 121]:
		s += _line("169,%d 182,%d 195,%d" % [y, y + 4, y], "#efe6cf", 3)
	s += _line("182,104 182,126", "#efe6cf", 2)
	# ombreiras de osso
	s += _poly("142,98 152,86 168,94 160,106", "#b9ad93") + _poly("196,94 212,86 222,100 204,106", "#efe6cf")
	# máscara de osso com capuz justo
	s += _path("M157 78 C154 42 208 40 207 76 L200 92 L166 92 Z", "#12091f")
	var eye := "#23402f" if pose == "death" else "#5dffa0"
	s += _skull(186, 69, 0.92, eye)
	s += _line("186,53 183,60 188,64", INK, 2)
	# cajado com a lanterna
	var top := front + Vector2(8, -72)
	var foot := front + Vector2(-6, 56)
	if pose == "attack":
		top = front + Vector2(6, -54)
		foot = front + Vector2(-22, 58)
	var shaft := "%s %s" % [_pair(foot), _pair(top)]
	s += _line(shaft, INK, 11) + _line(shaft, "#8a6748", 5)
	var hook := top + Vector2(22, -2)
	var bend := "%s %s %s" % [_pair(top), _pair(top + Vector2(10, -10)), _pair(hook)]
	s += _line(bend, INK, 9) + _line(bend, "#8a6748", 4)
	var lamp := hook + Vector2(0, 20)
	s += _line("%s %s" % [_pair(hook), _pair(lamp + Vector2(0, -12))], "#b9ad93", 2)
	if pose == "attack":
		s += _flame(lamp.x + 24, lamp.y, 1.3, "#8b5cf6")
	s += _at(lamp.x, lamp.y, 1.0, _poly("-10,-9 0,-16 10,-9 12,12 -12,12", "#332a3d") + _poly("-6,-6 6,-6 8,8 -8,8", "#0e3d2a", "none") + _flame(0, 0, 0.45))
	# manga da frente
	var front_line := "206,101 %s" % _pair(front)
	s += _line(front_line, INK, 22) + _line(front_line, "#5b2395", 15)
	s += _dot(front.x, front.y, 7, "#efe6cf", INK)
	# almas flutuando
	if pose != "death":
		s += _flame(146, 34, 0.55) + _flame(180, 26, 0.65, "#8b5cf6") + _flame(216, 33, 0.5)
	return s


# ---------------- Ícones ----------------

func _badge(glyph: String, glow: String, dark: String) -> String:
	var s := "<svg xmlns='http://www.w3.org/2000/svg' width='128' height='128'>"
	s += "<defs><radialGradient id='g' gradientUnits='userSpaceOnUse' cx='64' cy='64' r='54'>"
	s += "<stop offset='0' stop-color='%s'/><stop offset='1' stop-color='%s'/></radialGradient></defs>" % [glow, dark]
	s += _dot(64, 64, 59, "#e0912a", "#3a1d06", 4) + _dot(64, 64, 55, "none", "#ffd978", 2)
	s += _dot(64, 64, 49, "url(#g)", "#3a1d06", 4)
	s += "<g transform='translate(64 64) scale(1.12)'>%s</g>" % glyph
	for c in [[64, 8], [120, 64], [64, 120], [8, 64]]:
		s += _at(c[0], c[1], 1.0, _poly("0,-8 8,0 0,8 -8,0", "#ffd978", "#3a1d06", 2.5))
	return s + "</svg>"


## id -> [desenho (centrado em 0,0), cor do centro, cor da borda]
func _icons() -> Dictionary:
	var blue := ["#1e6fb8", "#07122b"]
	var dark := ["#5b2395", "#100719"]
	var gold := ["#8a6320", "#1c1206"]
	var out := {}
	var cloud := ""
	for c in [[-16, -8, 13], [0, -15, 16], [16, -8, 13], [-6, -5, 13], [7, -5, 13]]:
		cloud += _dot(c[0], c[1], c[2], "#93a6cc", INK, 2)
	out.s_root = [cloud + _bolt(0, 17, 0.9)] + blue
	out.s_step = [_path("M-12 -26 L8 -26 L8 4 L26 11 C33 22 24 25 18 25 L-14 25 Z", "#c5d5ee") + _line("-14,14 24,16", INK, 3) + _line("-32,-10 -18,-10", "#7dd3fc", 5) + _line("-36,4 -20,4", "#7dd3fc", 5) + _bolt(-2, -4, 0.6)] + blue
	out.s_volt = [_poly("24,-30 30,-22 -6,14 -14,6", "#dff4ff") + _poly("-22,0 -2,20 -8,25 -28,5", "#e0912a") + _line("-18,15 -28,26", "#8a6748", 8) + _bolt(16, 12, 0.8)] + blue
	out.s_haste = [_line("-34,4 -18,4 -9,-22 4,24 13,-8 19,4 34,4", INK, 10) + _line("-34,4 -18,4 -9,-22 4,24 13,-8 19,4 34,4", "#fff36b", 5)] + blue
	out.s_arc = [_line("-24,14 -14,-4 -5,0 1,-22 12,-6 24,-10 18,8 24,20", "#e0f7ff", 5) + _dot(-24, 14, 9, "#22d3ee", INK) + _dot(1, -22, 9, "#22d3ee", INK) + _dot(24, 20, 9, "#22d3ee", INK)] + blue
	out.s_over = [_path("M0 26 C-36 2 -28 -28 -8 -24 L0 -16 L8 -24 C28 -28 36 2 0 26 Z", "#e64055") + _bolt(1, 1, 1.15)] + blue
	out.s_form = [_poly("8,-28 -22,-34 -12,-22 -36,-18 -14,-8", "#e0f7ff") + _poly("-20,-10 0,-22 24,-14 28,10 12,28 -12,28 -24,8", "#24366b") + _poly("-6,0 8,5 5,10 -4,8", "#f0fdff", "#22d3ee", 2) + _poly("26,-3 15,5 17,10 27,6", "#f0fdff", "#22d3ee", 2) + _bolt(-24, 18, 0.55)] + blue
	out.s_thunder = [_dot(0, 0, 27, "none", "#22d3ee", 5) + _bolt(0, 0, 1.3) + _bolt(-26, -16, 0.4) + _bolt(26, 16, 0.4)] + blue
	out.n_root = [_path("M-32 0 C-14 -26 14 -26 32 0 C14 26 -14 26 -32 0 Z", "#24123f") + _dot(0, 0, 14, "#48e08c", INK) + _poly("0,-12 4,0 0,12 -4,0", INK)] + dark
	out.n_curse = [_path("M0 28 C-38 2 -28 -28 -8 -24 L0 -16 L8 -24 C28 -28 38 2 0 28 Z", "#37114f") + _line("2,-15 -7,-2 5,5 -4,20", "#b978ff", 4)] + dark
	out.n_leech = [_path("M0 -30 C14 -10 24 4 18 18 C10 32 -14 30 -19 14 C-22 2 -8 -14 0 -30 Z", "#9b1c48") + _poly("-11,-1 -3,-1 -7,12", "#efe6cf") + _poly("3,-1 11,-1 7,12", "#efe6cf")] + dark
	out.n_grave = [_path("M-32 24 L-32 -4 C-30 -18 -10 -18 -8 -4 L-8 24 Z", "#6c6880") + _path("M2 24 L2 -14 C4 -30 28 -30 30 -14 L30 24 Z", "#9a96ad") + _line("16,-16 16,8", INK, 4) + _line("8,-8 24,-8", INK, 4) + _flame(-18, 4, 0.6)] + dark
	out.n_rot = [_skull(0, 6, 1.0, "#9be15d") + _dot(-24, -18, 7, "#9be15d", INK) + _dot(22, -22, 5, "#9be15d", INK) + _dot(2, -28, 4, "#9be15d", INK)] + dark
	out.n_soul = [_flame(-20, 8, 1.0) + _flame(20, 8, 1.0) + _flame(0, -6, 1.3, "#8b5cf6")] + dark
	out.n_form = [_poly("-30,26 -34,-24 -14,-8 14,-8 34,-24 30,26", "#12091f") + _skull(0, 6, 1.1) + _flame(0, -27, 0.5)] + dark
	out.n_lord = [_poly("-28,8 -28,-20 -14,-8 0,-28 14,-8 28,-20 28,8", "#efe6cf") + _skull(0, 14, 0.7) + _dot(-28, -20, 4, "#48e08c") + _dot(28, -20, 4, "#48e08c")] + dark
	out.c_cross = [_dot(-12, 0, 19, "none", INK, 11) + _dot(12, 0, 19, "none", INK, 11) + _dot(-12, 0, 19, "none", "#38bdf8", 6) + _dot(12, 0, 19, "none", "#c26bff", 6) + _bolt(0, 0, 0.75)] + gold
	return out
