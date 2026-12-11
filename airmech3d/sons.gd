extends Node
## Sons sintetizados por código (AudioStreamWAV gerado, sem arquivos).
## O volume vem de Jogo.volume (bus Master).

var _jogadores: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
## Último som tocado (o teste confere o som certo de cada evento;
## ouvir de verdade só dá no computador do jogador).
var ultimo_tocado: String = ""
## Música por mapa (v6): tema atual e o tocador dedicado (volume
## mais baixo que os efeitos, para não abafar nada).
var musica_atual: String = ""
var _tocador_musica: AudioStreamPlayer = null
var _musicas: Dictionary = {}

func _ready() -> void:
	for i in range(6):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_jogadores.append(p)
	_tocador_musica = AudioStreamPlayer.new()
	_tocador_musica.bus = "Master"
	_tocador_musica.volume_db = -16.0
	add_child(_tocador_musica)
	_streams["clique"] = _gerar_tom([880.0], 0.07, 0.5, false)
	_streams["tiro"] = _gerar_tom([220.0], 0.12, 0.6, true)
	_streams["explosao"] = _gerar_tom([90.0], 0.45, 0.9, true)
	_streams["captura"] = _gerar_tom([523.0, 659.0, 784.0], 0.35, 0.6, false)
	_streams["vitoria"] = _gerar_tom([523.0, 659.0, 784.0, 1046.0], 0.7, 0.6, false)
	_streams["derrota"] = _gerar_tom([392.0, 330.0, 262.0], 0.7, 0.6, false)
	_streams["moeda"] = _gerar_tom([988.0, 1319.0], 0.25, 0.6, false)
	_streams["transformar"] = _gerar_tom([330.0, 660.0, 990.0], 0.4, 0.6, false)
	# Sons novos da v4 (todos sintetizados por código, sem arquivos).
	_streams["comprar"] = _gerar_tom([988.0, 1319.0, 1760.0], 0.35, 0.6, false)
	_streams["equipar"] = _gerar_tom([660.0, 880.0], 0.2, 0.6, false)
	_streams["erro"] = _gerar_tom([180.0, 140.0], 0.3, 0.6, true)
	_streams["onda"] = _gerar_tom([330.0, 440.0, 550.0, 660.0], 0.5, 0.6, false)
	_streams["desbloqueio"] = _gerar_tom([659.0, 784.0, 988.0, 1319.0], 0.55, 0.6, false)
	# Sons novos da v5 (todos sintetizados por código, sem arquivos).
	_streams["chefe"] = _gerar_tom([110.0, 98.0, 82.0, 65.0], 0.9, 0.8, true)
	_streams["missil"] = _gerar_tom([1200.0, 900.0, 600.0], 0.35, 0.6, true)
	_streams["escudo"] = _gerar_tom([440.0, 660.0, 880.0], 0.4, 0.6, false)
	_streams["reparo"] = _gerar_tom([523.0, 784.0, 1046.0], 0.4, 0.6, false)
	# Sons novos da v6 (todos sintetizados por código, sem arquivos).
	_streams["conquista"] = _gerar_tom([523.0, 659.0, 784.0, 1046.0, 1319.0], 0.6, 0.6, false)
	_streams["construir"] = _gerar_tom([220.0, 330.0, 440.0], 0.3, 0.6, false)
	# Trovão do Pântano (v15): estrondo grave sintetizado.
	_streams["trovao"] = _gerar_trovao()
	aplicar_volumes()

## Volumes separados (v7): música e efeitos com volume próprio
## (0–100%). O volume geral (bus Master) continua em Jogo.volume.
func aplicar_volumes() -> void:
	if _tocador_musica != null:
		_tocador_musica.volume_db = -80.0 if Jogo.volume_musica <= 0.01 else -16.0 + linear_to_db(Jogo.volume_musica)
	for p in _jogadores:
		p.volume_db = -80.0 if Jogo.volume_efeitos <= 0.01 else linear_to_db(Jogo.volume_efeitos)

func _gerar_tom(freqs: Array, dur: float, volume: float, ruido: bool) -> AudioStreamWAV:
	var taxa := 22050
	var n := int(taxa * dur)
	var dados := PackedByteArray()
	dados.resize(n * 2)
	var por_nota := maxi(1, n / freqs.size())
	for i in range(n):
		var f: float = freqs[clampi(i / por_nota, 0, freqs.size() - 1)]
		var t := float(i) / taxa
		var s := sin(TAU * f * t)
		if ruido:
			s = s * 0.5 + randf_range(-0.5, 0.5)
		var env := 1.0 - float(i) / float(n)
		var v := int(clampf(s * env * volume, -1.0, 1.0) * 32767.0)
		dados.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = taxa
	wav.stereo = false
	wav.data = dados
	return wav

## Trovão (v15): ruído filtrado bem grave com ataque rápido e
## cauda longa de estrondo, sem arquivo de áudio.
func _gerar_trovao() -> AudioStreamWAV:
	var taxa := 22050
	var dur := 1.6
	var n := int(taxa * dur)
	var dados := PackedByteArray()
	dados.resize(n * 2)
	var filtrado := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 15015
	for i in range(n):
		var t := float(i) / taxa
		# Filtro passa-baixas simples: sobra só o estrondo grave.
		filtrado = lerpf(filtrado, rng.randf_range(-1.0, 1.0), 0.045)
		var ataque := minf(1.0, t / 0.035)
		var cauda := exp(-t * 2.4)
		var grave := sin(TAU * 46.0 * t) * 0.35 * cauda
		var s := (filtrado * 1.9 + grave) * ataque * cauda
		var v := int(clampf(s, -1.0, 1.0) * 32767.0)
		dados.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = taxa
	wav.stereo = false
	wav.data = dados
	return wav

func tocar(nome: String) -> void:
	if not _streams.has(nome):
		return
	ultimo_tocado = nome
	for p in _jogadores:
		if not p.playing:
			p.stream = _streams[nome]
			p.play()
			return
	_jogadores[0].stream = _streams[nome]
	_jogadores[0].play()

## --- Música por mapa (v6) ---

## Toca o tema do mapa (uma voz + baixo, em loop). Se já é o tema
## atual, não reinicia (trocar de cena não corta a música).
func tocar_musica(tema: String) -> void:
	if not Dados.MUSICAS.has(tema):
		tema = "planicie"
	if musica_atual == tema and _tocador_musica != null and _tocador_musica.playing:
		return
	musica_atual = tema
	if _tocador_musica == null:
		return
	if not _musicas.has(tema):
		_musicas[tema] = _gerar_musica(tema)
	_tocador_musica.stream = _musicas[tema]
	_tocador_musica.play()

func parar_musica() -> void:
	musica_atual = ""
	if _tocador_musica != null:
		_tocador_musica.stop()

## Gera o loop do tema: notas da melodia + baixo (metade da
## frequência, mais baixo) e, na Selva, um grave de tambor a cada
## 2 notas. O WAV entra em loop do início ao fim.
func _gerar_musica(tema: String) -> AudioStreamWAV:
	var d: Dictionary = Dados.MUSICAS[tema]
	var notas: Array = d["notas"]
	var tambor: bool = bool(d.get("tambor", false))
	var taxa := 22050
	var dur_total := 0.0
	for n in notas:
		dur_total += float(n[1])
	var n_total := int(taxa * dur_total)
	var dados := PackedByteArray()
	dados.resize(n_total * 2)
	var indice_nota := 0
	var inicio_nota := 0.0
	for i in range(n_total):
		var t := float(i) / taxa
		while indice_nota < notas.size() - 1 and t >= inicio_nota + float(notas[indice_nota][1]):
			inicio_nota += float(notas[indice_nota][1])
			indice_nota += 1
		var nota: Array = notas[clampi(indice_nota, 0, notas.size() - 1)]
		var freq := float(nota[0])
		var dur := float(nota[1])
		var t_nota := t - inicio_nota
		var s := 0.0
		if freq > 0.0:
			# Melodia com ataque rápido e decaimento suave.
			var env := minf(1.0, t_nota / 0.05) * (1.0 - 0.6 * (t_nota / dur))
			s += sin(TAU * freq * t_nota) * env * 0.5
			# Baixo: metade da frequência, volume menor.
			s += sin(TAU * (freq * 0.5) * t_nota) * env * 0.22
		if tambor and indice_nota % 2 == 0 and t_nota < 0.15:
			# Tambor: grave de 90 Hz com decaimento rápido.
			s += sin(TAU * 90.0 * t_nota) * exp(-t_nota * 28.0) * 0.7
		var v := int(clampf(s, -1.0, 1.0) * 32767.0)
		dados.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = taxa
	wav.stereo = false
	wav.data = dados
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n_total
	return wav
