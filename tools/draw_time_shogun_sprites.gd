extends "res://tools/draw_skill_sprites.gd"
## Desenha por código a arte das árvores Cronomante e Samurai Shogun (nada baixado).
## Reaproveita as peças básicas de draw_skill_sprites.gd.
##  - chrono  : Cronomante                      - temporal: forma final do Cronomante
##  - shogun  : Samurai Shogun (pose "parry")   - oni     : Shogun Oni (3 ataques diferentes)
## Rodar: godot --headless --path "<pasta>" --script res://tools/draw_time_shogun_sprites.gd

const BASE_POSES := ["idle", "walk1", "walk2", "attack", "hurt", "death"]
const GOLD_TRIM := "#e8b94a"
const IVORY := "#f2e6c9"

# mão de trás, mão da frente, ponta da arma, passo, inclinação, flutuação
const WARRIOR := {
	"idle": [Vector2(143, 138), Vector2(218, 134), Vector2(272, 172), 0.0, 0.0, 0.0],
	"walk1": [Vector2(138, 128), Vector2(220, 138), Vector2(280, 160), 18.0, 5.0, 2.0],
	"walk2": [Vector2(148, 142), Vector2(222, 130), Vector2(282, 150), -12.0, 5.0, 0.0],
	"attack": [Vector2(140, 120), Vector2(236, 116), Vector2(316, 96), 24.0, 8.0, 0.0],
	"attack2": [Vector2(134, 136), Vector2(242, 134), Vector2(336, 134), 30.0, 4.0, 0.0],
	"attack3": [Vector2(196, 118), Vector2(228, 122), Vector2(286, 198), 26.0, 8.0, 0.0],
	"parry": [Vector2(200, 130), Vector2(228, 122), Vector2(264, 46), 20.0, 0.0, 0.0],
	"hurt": [Vector2(132, 106), Vector2(214, 106), Vector2(262, 70), 6.0, -14.0, 0.0],
	"death": [Vector2(146, 150), Vector2(214, 146), Vector2(214, 206), 4.0, 0.0, 0.0],
}


func _initialize() -> void:
	var size := Vector2i(360, 220)
	for pose in BASE_POSES:
		_save(_figure(pose, _chrono(pose)), size, "chrono/%s.png" % pose)
		_save(_figure(pose, _temporal(pose)), size, "temporal/%s.png" % pose)
	for pose in BASE_POSES + ["parry"]:
		_save(_warrior_frame(pose, _samurai(pose)), size, "shogun/%s.png" % pose)
	for pose in BASE_POSES + ["parry", "attack2", "attack3"]:
		_save(_warrior_frame(pose, _oni(pose)), size, "oni/%s.png" % pose)
	var icons := _new_icons()
	for id in icons:
		_save(_badge(icons[id][0], icons[id][1], icons[id][2]), Vector2i(128, 128), "alt/%s.png" % id)
	print("sprites desenhados: ", BASE_POSES.size() * 4 + 4, " poses e ", icons.size(), " icones")
	quit()


func _warrior_frame(pose: String, body: String) -> String:
	var p: Array = WARRIOR[pose]
	var move := "translate(0 %s) rotate(%s 180 208)" % [-p[5], p[4]]
	if pose == "death":
		move = "translate(84 -56) rotate(-84 180 208)"
	return "<svg xmlns='http://www.w3.org/2000/svg' width='360' height='220'><g transform='%s'>%s</g></svg>" % [move, body]


func _limb(points: Array, color: String, width: float) -> String:
	var text := ""
	for p in points:
		text += _pair(p) + " "
	return _line(text, INK, width + 7) + _line(text, color, width)


func _blade(from: Vector2, to: Vector2, width: float, color: String) -> String:
	var dir := (to - from).normalized()
	var side := dir.orthogonal() * width
	var neck := to - dir * 16.0
	var pts := [from + side, neck + side, to, neck - side * 0.4, from - side]
	var text := ""
	for p in pts:
		text += _pair(p) + " "
	var guard := _line("%s %s" % [_pair(from + side * 2.2), _pair(from - side * 2.2)], GOLD_TRIM, 5)
	return _poly(text, color, INK, 3) + _line("%s %s" % [_pair(from), _pair(neck)], "#ffffff", 1.5) + guard


func _star(x: float, y: float, size: float, fill: String) -> String:
	return _at(x, y, size, _poly("0,-28 6,-7 26,-14 11,2 24,20 4,10 -8,28 -7,6 -28,2 -8,-7", fill, "#ffffff", 2))


func _clock(x: float, y: float, r: float, face: String, rim: String, width: float = 5.0) -> String:
	var s := _dot(x, y, r, face, rim, width)
	for k in 12:
		var dir := Vector2.UP.rotated(TAU * k / 12.0)
		var a := Vector2(x, y) + dir * (r * 0.7)
		var b := Vector2(x, y) + dir * (r * 0.88)
		s += _line("%s %s" % [_pair(a), _pair(b)], rim, 2)
	return s


func _hourglass(x: float, y: float, size: float) -> String:
	return _at(x, y, size, _poly("-16,-22 16,-22 3,0 16,22 -16,22 -3,0", "#bdf7f0")
		+ _poly("-9,-12 9,-12 0,-2", GOLD_TRIM, "none") + _poly("-10,18 10,18 0,8", GOLD_TRIM, "none")
		+ _line("-19,-24 19,-24", "#8a5a2b", 6) + _line("-19,24 19,24", "#8a5a2b", 6))


# ---------------- Cronomante ----------------

func _chrono(pose: String) -> String:
	var p: Dictionary = POSES[pose]
	var back: Vector2 = p.back
	var front: Vector2 = p.front
	var hem: float = p.step * 0.6
	var s := ""
	if pose != "death":
		s += _clock(174, 66, 38, "#0d3b45", GOLD_TRIM)
	# fraque de duas caudas
	s += _poly("154,120 %s,190 %s,178 170,130" % [124 - hem, 148 - hem], "#0f5560")
	s += _limb([Vector2(154, 102), back], "#0f5560", 12) + _dot(back.x, back.y, 7, "#d9a577", INK)
	s += _limb([Vector2(172, 150), Vector2(166 - hem, 204)], "#23233d", 11)
	s += _limb([Vector2(192, 150), Vector2(198 + hem, 204)], "#30305a", 11)
	s += _poly("%s,199 %s,199 %s,210 %s,210" % [158 - hem, 173 - hem, 180 - hem, 157 - hem], "#8a5a2b")
	s += _poly("%s,199 %s,199 %s,210 %s,210" % [190 + hem, 205 + hem, 214 + hem, 189 + hem], "#8a5a2b")
	s += _poly("152,96 210,96 206,132 %s,176 182,156 %s,178 156,132" % [218 + hem, 150 - hem], "#14808c")
	s += _poly("172,98 192,98 187,136 178,136", IVORY, "none") + _line("172,98 178,136", GOLD_TRIM, 3) + _line("192,98 187,136", GOLD_TRIM, 3)
	s += _line("157,136 205,136", INK, 10) + _line("159,136 203,136", "#8a5a2b", 5) + _clock(182, 136, 9, IVORY, GOLD_TRIM, 3)
	# cabeça: monóculo de latão e cabelo prateado
	s += _poly("162,96 156,76 176,90 200,78 206,96", "#0f5560")
	s += _dot(183, 72, 19, "#d9a577", INK)
	s += _path("M163 74 C156 46 190 40 205 60 C192 60 180 56 176 66 C172 70 168 76 163 74 Z", "#dfe6ee")
	s += _line("164,72 152,86 156,98", "#dfe6ee", 6)
	s += _line("181,69 186,69", INK, 3) + _dot(196, 69, 7, "#9ff3ec", GOLD_TRIM, 3) + _line("184,82 194,81", INK, 2)
	# cajado com ampulheta
	var top := front + Vector2(8, -60)
	var foot := front + Vector2(-6, 56)
	if pose == "attack":
		top = front + Vector2(22, -40)
		foot = front + Vector2(-26, 50)
	var shaft := "%s %s" % [_pair(foot), _pair(top)]
	s += _line(shaft, INK, 11) + _line(shaft, GOLD_TRIM, 5) + _hourglass(top.x, top.y - 10, 0.65)
	if pose == "attack":
		s += _dot(top.x + 4, top.y - 10, 24, "none", "#7ef9ee", 4)
	s += _limb([Vector2(206, 102), front], "#1a9aa6", 12) + _dot(front.x, front.y, 7, "#d9a577", INK)
	return s


# ---------------- Forma Temporal: corpo de ampulheta, rosto de relógio ----------------

func _temporal(pose: String) -> String:
	var p: Dictionary = POSES[pose]
	var back: Vector2 = p.back
	var front: Vector2 = p.front
	var step: float = p.step
	var s := ""
	if pose != "death":
		s += _clock(176, 96, 58, "none", GOLD_TRIM)
		# ecos atrás (rastro de tempo)
		s += _line("132,108 100,108", "#7ef9ee", 4) + _line("130,134 90,134", "#38b6c8", 4) + _line("138,160 106,160", "#7ef9ee", 3)
	s += _limb([Vector2(154, 104), back], "#38b6c8", 10) + _dot(back.x, back.y, 8, "#bdf7f0", INK)
	s += _poly("170,158 190,158 %s,188 %s,210 %s,190" % [196 + step, 170 - step, 160 - step], "#38b6c8")
	s += _poly("150,96 210,96 186,130 208,164 152,164 174,130", "#bdf7f0")
	s += _poly("164,106 196,106 180,126", GOLD_TRIM, "none") + _poly("160,158 200,158 180,140", GOLD_TRIM, "none")
	s += _line("146,96 214,96", GOLD_TRIM, 6) + _line("148,164 212,164", GOLD_TRIM, 6)
	s += _clock(183, 68, 22, IVORY, GOLD_TRIM)
	if pose == "death":
		s += _line("183,68 175,76", INK, 3)
	else:
		s += _line("183,68 183,54", INK, 3) + _line("183,68 195,73", INK, 3) + _dot(183, 68, 3, INK)
	s += _limb([Vector2(206, 104), front], "#7ef9ee", 10) + _dot(front.x, front.y, 9, "#ffffff", "#38b6c8", 4)
	if pose == "attack":
		s += _dot(front.x + 8, front.y, 26, "none", "#7ef9ee", 4) + _star(front.x + 12, front.y, 0.7, "#7ef9ee")
	return s


# ---------------- Samurai Shogun ----------------

func _samurai(pose: String) -> String:
	var p: Array = WARRIOR[pose]
	var back: Vector2 = p[0]
	var front: Vector2 = p[1]
	var tip: Vector2 = p[2]
	var step: float = p[3]
	var s := ""
	if pose != "death":
		# estandarte nas costas
		s += _line("156,112 138,18", INK, 8) + _line("156,112 138,18", "#8a5a2b", 3)
		s += _poly("139,22 104,28 112,86 150,80", IVORY) + _poly("125,40 136,53 128,68 116,55", "#b3263a", "none")
	s += _limb([Vector2(156, 102), Vector2(144, 122), back], "#26305c", 12) + _dot(back.x, back.y, 8, "#23233d", INK)
	# calça larga
	s += _poly("164,146 184,146 %s,200 %s,200" % [182 - step, 148 - step], "#1c2550")
	s += _poly("182,146 202,146 %s,200 %s,200" % [218 + step, 186 + step], "#2c3a74")
	s += _poly("%s,198 %s,198 %s,210 %s,210" % [154 - step, 174 - step, 180 - step, 152 - step], IVORY)
	s += _poly("%s,198 %s,198 %s,210 %s,210" % [192 + step, 211 + step, 219 + step, 190 + step], IVORY)
	# armadura laqueada em lâminas
	s += _poly("154,92 208,92 202,146 160,146", "#23233d")
	for y in [106, 118, 130]:
		s += _line("160,%d 202,%d" % [y, y], "#d8434f", 4)
	s += _poly("158,138 204,138 210,160 188,156 182,164 176,156 152,160", "#b3263a") + _line("160,140 202,140", GOLD_TRIM, 5)
	s += _poly("134,92 158,86 162,116 132,118", "#8e1d2e") + _line("136,102 158,100", GOLD_TRIM, 3)
	# elmo com crista em leque
	s += _poly("158,62 148,92 170,94 206,92 210,62", "#23233d") + _line("154,80 170,82", "#d8434f", 3)
	s += _poly("170,62 204,62 203,82 192,90 174,86", "#d9a577")
	s += _poly("172,76 204,76 200,88 190,93 174,88", "#8e1d2e")
	if pose == "death":
		s += _line("184,70 190,70", INK, 3)
	else:
		s += _poly("183,66 191,69 183,71", INK, "none") + _poly("202,66 196,69 201,71", INK, "none")
	s += _path("M158 64 C158 32 206 30 208 62 Z", "#8e1d2e") + _line("154,64 212,62", GOLD_TRIM, 5)
	s += _poly("188,44 178,20 188,28 194,14 200,28 210,22 200,44", GOLD_TRIM)
	# katana
	s += _blade(front, tip, 4.5, "#dfeaf5")
	s += _limb([Vector2(204, 102), Vector2(214, 122), front], "#2c3a74", 12)
	s += _poly("198,86 222,90 228,118 200,116", "#b3263a") + _line("202,100 222,102", GOLD_TRIM, 3)
	s += _dot(front.x, front.y, 8, "#23233d", INK)
	if pose == "attack":
		s += _path("M246 40 Q338 62 316 168 Q306 84 246 40 Z", "#f3f8ff", "#d8434f", 2)
	if pose == "parry":
		s += _star(260, 74, 0.9, "#ffd978")
	return s


# ---------------- Shogun Oni ----------------

func _oni(pose: String) -> String:
	var p: Array = WARRIOR[pose]
	var back: Vector2 = p[0]
	var front: Vector2 = p[1]
	var tip: Vector2 = p[2]
	var step: float = p[3]
	var s := ""
	if pose != "death":
		for f in [[126, 70, 1.0], [114, 112, 0.8], [134, 34, 0.7], [128, 150, 0.6]]:
			s += _flame(f[0], f[1], f[2], "#f05a28")
	# juba branca
	s += _poly("170,40 140,44 150,58 124,70 144,78 126,104 156,98 164,118 184,88", "#eef0f4")
	s += _limb([Vector2(154, 100), Vector2(134, 120), back], "#a8242b", 17) + _dot(back.x, back.y, 10, "#7d161c", INK)
	s += _poly("162,144 186,144 %s,200 %s,200" % [184 - step, 144 - step], "#17172b")
	s += _poly("182,144 204,144 %s,200 %s,200" % [222 + step, 186 + step], "#24243f")
	s += _poly("%s,198 %s,198 %s,210 %s,210" % [148 - step, 176 - step, 184 - step, 146 - step], "#a8242b")
	s += _poly("%s,198 %s,198 %s,210 %s,210" % [192 + step, 214 + step, 226 + step, 188 + step], "#d13b3b")
	# peito nu com armadura partida
	s += _poly("146,88 214,88 206,146 158,146", "#c8323a")
	s += _line("182,96 182,138", "#7d161c", 3) + _line("164,108 180,112 198,108", "#7d161c", 3)
	s += _poly("146,88 170,88 162,146 156,146", "#17172b") + _line("150,104 164,104", GOLD_TRIM, 3) + _line("154,122 163,122", GOLD_TRIM, 3)
	s += _poly("154,138 208,138 216,164 190,156 182,168 174,156 146,164", "#17172b")
	s += _line("156,142 206,142", IVORY, 7) + _dot(182, 144, 7, GOLD_TRIM, INK)
	s += _poly("130,92 160,82 164,112 128,116", "#17172b") + _line("134,104 160,100", GOLD_TRIM, 3)
	# máscara com um chifre inteiro e um quebrado
	s += _poly("164,54 182,44 204,52 208,78 196,94 176,92 162,78", IVORY)
	s += _poly("174,50 162,24 168,8 180,38 186,46", GOLD_TRIM)
	s += _poly("194,48 204,30 208,38 212,34 206,56", GOLD_TRIM)
	s += _poly("170,62 188,66 185,74 172,70", INK, "none") + _poly("208,60 195,66 197,74 207,68", INK, "none")
	if pose != "death":
		s += _dot(181, 69, 3, "#ffb030") + _dot(202, 68, 3, "#ffb030")
	s += _poly("174,82 204,80 198,90 180,90", "#7d161c")
	s += _poly("177,86 181,72 185,86", "#ffffff", INK, 1.5) + _poly("195,85 200,72 203,83", "#ffffff", INK, 1.5)
	# espada enorme em brasa
	var arm := [Vector2(206, 100), Vector2(224, 118), front]
	s += _blade(front, tip, 8.0, "#ff8a4c")
	s += _limb(arm, "#d13b3b", 17) + _line("208,94 224,106", IVORY, 6)
	s += _dot(front.x, front.y, 10, "#7d161c", INK)
	match pose:
		"attack":
			s += _path("M244 26 Q346 62 318 176 Q304 78 244 26 Z", "#ff5a36", "#ffd978", 2)
		"attack2":
			s += _poly("262,112 330,130 262,122", "#ffd978", "none") + _poly("262,156 330,140 262,146", "#ffd978", "none")
		"attack3":
			s += _star(288, 190, 0.9, "#ff5a36") + _line("246,206 330,206", "#ffd978", 4)
		"parry":
			s += _star(262, 76, 1.0, "#ff5a36")
	return s


# ---------------- Ícones ----------------

func _new_icons() -> Dictionary:
	var teal := ["#157a86", "#06202b"]
	var red := ["#9b2230", "#1d0710"]
	var out := {}
	var hands := _line("0,0 0,-19", INK, 4) + _line("0,0 14,8", INK, 4)
	out.t_root = [_clock(0, 0, 30, IVORY, GOLD_TRIM) + hands] + teal
	out.t_slow = [_hourglass(0, 0, 1.2)] + teal
	out.t_haste = [_path("M-24 6 A25 25 0 1 1 6 24", "none", "#7ef9ee", 7) + _poly("10,14 10,34 -8,24", "#7ef9ee") + _line("0,-12 0,0 10,4", IVORY, 4)] + teal
	out.t_stasis = [_dot(0, 0, 29, "none", "#7ef9ee", 4) + _poly("-13,-18 -4,-18 -4,18 -13,18", IVORY) + _poly("4,-18 13,-18 13,18 4,18", IVORY)] + teal
	out.t_tempo = [_poly("-9,-28 9,-28 22,26 -22,26", "#8a5a2b") + _line("0,16 18,-20", GOLD_TRIM, 5) + _dot(12, -9, 7, "#7ef9ee", INK)] + teal
	out.t_swap = [_path("M-24 -4 A24 24 0 0 1 22 -10", "none", "#7ef9ee", 6) + _poly("26,-20 28,0 10,-4", "#7ef9ee") + _path("M24 6 A24 24 0 0 1 -22 12", "none", GOLD_TRIM, 6) + _poly("-27,22 -28,2 -10,6", GOLD_TRIM) + _hourglass(0, 1, 0.45)] + teal
	out.t_form = [_clock(10, 0, 23, IVORY, GOLD_TRIM) + _line("10,0 10,-14", INK, 3) + _line("10,0 19,5", INK, 3) + _line("-38,-10 -16,-10", "#7ef9ee", 5) + _line("-36,2 -20,2", "#38b6c8", 5) + _line("-34,14 -16,14", "#7ef9ee", 5)] + teal
	out.t_echo = [_dot(-16, 0, 18, "none", "#38b6c8", 4) + _dot(-2, 0, 18, "none", "#7ef9ee", 4) + _dot(14, 0, 18, "none", IVORY, 4)] + teal

	var sword := _blade(Vector2(-16, 16), Vector2(26, -28), 4.5, "#dfeaf5") + _line("-16,16 -27,28", "#26305c", 8)
	out.h_root = [_path("M-25 4 C-25 -28 25 -28 25 4 Z", "#8e1d2e") + _poly("-29,4 29,4 24,22 8,14 -8,14 -24,22", "#23233d") + _poly("-8,-10 -16,-30 -5,-22 0,-33 5,-22 16,-30 8,-10", GOLD_TRIM)] + red
	out.h_blade = [sword] + red
	out.h_parry = [_line("-24,22 22,-22", "#dfeaf5", 7) + _line("-24,-22 22,22", "#b9c4d6", 7) + _star(0, 0, 0.6, "#ffd978")] + red
	out.h_stance = [_poly("-24,-24 24,-24 22,8 0,28 -22,8", "#23233d") + _line("-18,-12 18,-12", "#d8434f", 4) + _line("-16,0 16,0", "#d8434f", 4) + _line("0,-30 0,34", "#dfeaf5", 5)] + red
	out.h_riposte = [_star(-8, 6, 0.8, "#ff5a36") + _blade(Vector2(-18, 16), Vector2(26, -26), 4.5, "#dfeaf5")] + red
	out.h_swap = [_path("M-26 2 A26 26 0 0 1 22 -14", "none", GOLD_TRIM, 6) + _poly("27,-24 28,-4 11,-8", GOLD_TRIM) + _blade(Vector2(-18, 22), Vector2(20, -2), 4, "#dfeaf5")] + red
	out.h_form = [_poly("-20,-18 0,-26 20,-18 22,8 10,24 -10,24 -22,8", IVORY) + _poly("-14,-20 -26,-38 -4,-24", GOLD_TRIM) + _poly("14,-20 22,-30 6,-24", GOLD_TRIM) + _poly("-16,-8 -3,-2 -6,4 -15,1", INK) + _poly("16,-8 3,-2 6,4 15,1", INK) + _poly("-12,18 -9,6 -5,18", "#ffffff") + _poly("12,18 9,6 5,18", "#ffffff") + _line("-8,17 8,17", "#7d161c", 4)] + red
	out.h_wrath = [_flame(0, 6, 1.5, "#f05a28") + _flame(-22, 14, 0.7, "#f05a28") + _flame(22, 14, 0.7, "#f05a28")] + red
	out.x_moment = [_clock(0, 0, 29, "#0d3b45", "#7ef9ee") + _blade(Vector2(-16, 18), Vector2(24, -26), 4.5, "#ff8a4c")] + ["#7a5a1c", "#1c1206"]
	return out
