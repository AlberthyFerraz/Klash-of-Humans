extends Node
## Efeitos sonoros gerados por código (não precisa de arquivos de áudio).
## Uso: sfx.play("hit")

const RATE := 22050

var sounds := {}
var players: Array[AudioStreamPlayer] = []
var next_player := 0


func _ready() -> void:
	for i in 12:
		var p := AudioStreamPlayer.new()
		p.volume_db = -10.0
		add_child(p)
		players.append(p)
	# Cada som: lista de trechos [freq inicial, freq final, duração], tipo de onda, volume, mistura de ruído
	sounds["swing"] = _make([[1600.0, 500.0, 0.11]], "noise", 0.5)
	sounds["hit"] = _make([[190.0, 55.0, 0.10]], "square", 0.4, 0.35)
	sounds["fire"] = _make([[700.0, 200.0, 0.20]], "noise", 0.5)
	sounds["coin"] = _make([[988.0, 988.0, 0.06], [1319.0, 1319.0, 0.12]], "square", 0.22)
	sounds["heal"] = _make([[523.0, 523.0, 0.07], [659.0, 659.0, 0.07], [784.0, 784.0, 0.16]], "sine", 0.5)
	sounds["hurt"] = _make([[260.0, 90.0, 0.16]], "square", 0.35, 0.3)
	sounds["level"] = _make([[523.0, 523.0, 0.08], [659.0, 659.0, 0.08], [784.0, 784.0, 0.08], [1046.0, 1046.0, 0.28]], "square", 0.25)
	sounds["chest"] = _make([[392.0, 392.0, 0.08], [523.0, 523.0, 0.08], [659.0, 659.0, 0.22]], "sine", 0.55)
	sounds["portal"] = _make([[180.0, 900.0, 0.55]], "sine", 0.45)
	sounds["dodge"] = _make([[2200.0, 800.0, 0.09]], "noise", 0.35)
	sounds["death"] = _make([[320.0, 60.0, 0.22]], "square", 0.28, 0.5)
	sounds["special"] = _make([[300.0, 1200.0, 0.25]], "noise", 0.55)
	sounds["boss"] = _make([[110.0, 70.0, 0.6]], "square", 0.35, 0.2)


func play(sound_name: String, pitch_jitter: float = 0.08) -> void:
	if not sounds.has(sound_name):
		return
	var p := players[next_player]
	next_player = (next_player + 1) % players.size()
	p.stream = sounds[sound_name]
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.play()


func _make(segments: Array, wave: String, volume: float, noise_mix: float = 0.0) -> AudioStreamWAV:
	var total := 0
	for seg in segments:
		total += int(seg[2] * RATE)
	var data := PackedByteArray()
	data.resize(total * 2)
	var phase := 0.0
	var lp := 0.0
	var idx := 0
	for seg in segments:
		var n := int(seg[2] * RATE)
		for i in n:
			var t := float(i) / n
			var f: float = lerpf(seg[0], seg[1], t)
			phase += f / RATE
			var s := 0.0
			match wave:
				"sine":
					s = sin(TAU * phase)
				"square":
					s = 1.0 if fmod(phase, 1.0) < 0.5 else -1.0
				"noise":
					# ruído filtrado: a "frequência" controla o filtro (mais alto = mais chiado)
					var a := clampf(f / RATE * 4.0, 0.01, 1.0)
					lp += (randf_range(-1.0, 1.0) - lp) * a
					s = clampf(lp * 2.5, -1.0, 1.0)
			if noise_mix > 0.0:
				s = lerpf(s, randf_range(-1.0, 1.0), noise_mix)
			# envelope: ataque rápido e queda suave
			var env := minf(1.0, i / (RATE * 0.004)) * pow(1.0 - t, 1.6)
			data.encode_s16(idx * 2, int(clampf(s * env * volume, -1.0, 1.0) * 32767.0))
			idx += 1
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w
