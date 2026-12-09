extends Node
## Sons sintetizados por código (autoload). Nenhum arquivo de áudio.
## Efeitos curtos em WAV 8-bit gerados em _ready + música ambiente em loop.

const TAXA := 22050

var mudo := false
var _musica_player: AudioStreamPlayer
var _sfx: Array[AudioStreamPlayer] = []
var _sons: Dictionary = {}

func _ready() -> void:
	_musica_player = AudioStreamPlayer.new()
	_musica_player.volume_db = -16.0
	add_child(_musica_player)
	for i in 4:
		var p := AudioStreamPlayer.new()
		p.volume_db = -8.0
		add_child(p)
		_sfx.append(p)
	_sons["clique"] = _tom(660.0, 660.0, 0.07, 0.5)
	_sons["golpe"] = _tom(320.0, 110.0, 0.16, 0.8)
	_sons["dano"] = _tom(150.0, 70.0, 0.22, 0.8)
	_sons["parry"] = _tom(880.0, 1320.0, 0.2, 0.7)
	_sons["cura"] = _tom(520.0, 880.0, 0.3, 0.6)
	_sons["moeda"] = _melodia([[988.0, 0.0, 0.09], [1319.0, 0.09, 0.14]], 0.25, 0.55)
	_sons["vitoria"] = _melodia(
		[[523.0, 0.0, 0.16], [659.0, 0.16, 0.16], [784.0, 0.32, 0.16], [1047.0, 0.48, 0.4]],
		0.95, 0.6)
	_sons["derrota"] = _melodia(
		[[392.0, 0.0, 0.25], [330.0, 0.25, 0.25], [262.0, 0.5, 0.5]],
		1.05, 0.6)
	_musica_player.stream = _musica()

## Tom simples com frequência que desliza de f_ini até f_fim.
func _tom(f_ini: float, f_fim: float, dur: float, amp: float) -> AudioStreamWAV:
	var n := int(TAXA * dur)
	var dados := PackedByteArray()
	dados.resize(n)
	var fase := 0.0
	for i in n:
		var t := float(i) / TAXA
		var f := lerpf(f_ini, f_fim, t / dur)
		fase += TAU * f / TAXA
		var env := 1.0 - (t / dur)
		var v := sin(fase) * amp * env + sin(fase * 2.0) * amp * 0.25 * env
		dados[i] = int(clampf(128.0 + v * 120.0, 0.0, 255.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_8_BITS
	w.mix_rate = TAXA
	w.data = dados
	return w

## Sequência de notas [freq, inicio, duracao].
func _melodia(notas: Array, dur_total: float, amp: float) -> AudioStreamWAV:
	var n := int(TAXA * dur_total)
	var dados := PackedByteArray()
	dados.resize(n)
	for i in n:
		var t := float(i) / TAXA
		var v := 0.0
		for nota in notas:
			var f: float = nota[0]
			var ini: float = nota[1]
			var dur: float = nota[2]
			if t >= ini and t <= ini + dur:
				var lt := (t - ini) / dur
				v += sin(TAU * f * t) * amp * (1.0 - lt * 0.7)
		dados[i] = int(clampf(128.0 + v * 110.0, 0.0, 255.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_8_BITS
	w.mix_rate = TAXA
	w.data = dados
	return w

## Música ambiente sombria em loop: drone grave + arpejo em lá menor.
func _musica() -> AudioStreamWAV:
	var dur_total := 8.0
	var notas := [
		[220.0, 0.0, 0.9], [261.6, 0.5, 0.9], [329.6, 1.0, 0.9],
		[293.7, 1.5, 0.9], [261.6, 2.0, 0.9], [220.0, 2.5, 0.9],
		[196.0, 3.0, 0.9], [164.8, 3.5, 0.9], [220.0, 4.0, 0.9],
		[261.6, 4.5, 0.9], [329.6, 5.0, 0.9], [392.0, 5.5, 0.9],
		[329.6, 6.0, 0.9], [293.7, 6.5, 0.9], [261.6, 7.0, 0.9],
		[246.9, 7.5, 0.5],
	]
	var n := int(TAXA * dur_total)
	var dados := PackedByteArray()
	dados.resize(n)
	for i in n:
		var t := float(i) / TAXA
		var v := sin(TAU * 55.0 * t) * 0.22 + sin(TAU * 110.0 * t) * 0.08
		for nota in notas:
			var f: float = nota[0]
			var ini: float = nota[1]
			var dur: float = nota[2]
			if t >= ini and t <= ini + dur:
				var lt := (t - ini) / dur
				v += sin(TAU * f * t) * 0.30 * (1.0 - lt * 0.6)
		# Fade nas pontas para o loop não estalar.
		var borda := minf(t, dur_total - t) * 4.0
		v *= clampf(borda, 0.0, 1.0)
		dados[i] = int(clampf(128.0 + v * 100.0, 0.0, 255.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_8_BITS
	w.mix_rate = TAXA
	w.data = dados
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	return w

func tocar(nome: String) -> void:
	if mudo or not _sons.has(nome):
		return
	for p in _sfx:
		if not p.playing:
			p.stream = _sons[nome]
			p.play()
			return
	_sfx[0].stream = _sons[nome]
	_sfx[0].play()

func iniciar_musica() -> void:
	if mudo:
		return
	if not _musica_player.playing:
		_musica_player.play()

func parar_musica() -> void:
	_musica_player.stop()

func alternar_som() -> bool:
	mudo = not mudo
	if mudo:
		parar_musica()
	else:
		iniciar_musica()
	return not mudo
