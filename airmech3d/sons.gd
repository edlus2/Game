extends Node
## Sons sintetizados por código (AudioStreamWAV gerado, sem arquivos).
## O volume vem de Jogo.volume (bus Master).

var _jogadores: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
## Último som tocado (o teste confere o som certo de cada evento;
## ouvir de verdade só dá no computador do jogador).
var ultimo_tocado: String = ""

func _ready() -> void:
	for i in range(6):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_jogadores.append(p)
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
