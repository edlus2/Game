extends Node
# Gerenciador de sons do Alice — tudo sintetizado por código em runtime.
# NÃO há arquivos de áudio (.wav/.mp3/.ogg): cada efeito é uma sequência
# de segmentos (frequência inicial/final, duração, forma de onda e
# volume) gerados com AudioStreamGenerator. É um autoload ("Sons"),
# então o som continua tocando mesmo quando a cena muda, e qualquer
# script pode chamar Sons.tocar("clique").
# O mudo é só em memória nesta versão (não salva em arquivo).
# A música de fundo (temas "aventura" e "luta") usa o mesmo princípio:
# um sequenciador em loop com melodia + baixo, numa voz dedicada,
# mais baixa que os efeitos. API: Sons.tocar_musica("aventura"),
# Sons.parar_musica(), Sons.musica_atual().

const TAXA := 22050

# Formas de onda dos segmentos.
const ONDA_SENO := 0
const ONDA_QUADRADA := 1
const ONDA_TRIANGULO := 2
const ONDA_RUIDO := 3
const ONDA_SERRA := 4

# Efeitos: nome -> lista de segmentos.
# Cada segmento: {"f0": freq inicial, "f1": freq final (glide),
# "dur": segundos, "onda": forma, "vol": volume 0.0-1.0}.
# Segmento com "vol": 0.0 é silêncio (serve de pausa entre batidas).
const EFEITOS := {
	"clique": [
		{"f0": 880.0, "f1": 660.0, "dur": 0.06, "onda": ONDA_QUADRADA, "vol": 0.35},
	],
	"dado": [
		{"f0": 1200.0, "f1": 1200.0, "dur": 0.03, "onda": ONDA_QUADRADA, "vol": 0.30},
		{"f0": 0.0, "f1": 0.0, "dur": 0.05, "onda": ONDA_SENO, "vol": 0.0},
		{"f0": 1200.0, "f1": 1200.0, "dur": 0.03, "onda": ONDA_QUADRADA, "vol": 0.30},
		{"f0": 0.0, "f1": 0.0, "dur": 0.05, "onda": ONDA_SENO, "vol": 0.0},
		{"f0": 1200.0, "f1": 1200.0, "dur": 0.03, "onda": ONDA_QUADRADA, "vol": 0.30},
		{"f0": 0.0, "f1": 0.0, "dur": 0.05, "onda": ONDA_SENO, "vol": 0.0},
		{"f0": 1200.0, "f1": 1200.0, "dur": 0.03, "onda": ONDA_QUADRADA, "vol": 0.30},
		{"f0": 0.0, "f1": 0.0, "dur": 0.05, "onda": ONDA_SENO, "vol": 0.0},
		{"f0": 1200.0, "f1": 1200.0, "dur": 0.03, "onda": ONDA_QUADRADA, "vol": 0.30},
		{"f0": 0.0, "f1": 0.0, "dur": 0.05, "onda": ONDA_SENO, "vol": 0.0},
		{"f0": 1200.0, "f1": 1200.0, "dur": 0.03, "onda": ONDA_QUADRADA, "vol": 0.30},
	],
	"dado_fim": [
		{"f0": 660.0, "f1": 660.0, "dur": 0.08, "onda": ONDA_SENO, "vol": 0.40},
		{"f0": 990.0, "f1": 990.0, "dur": 0.14, "onda": ONDA_SENO, "vol": 0.40},
	],
	"passo": [
		{"f0": 0.0, "f1": 0.0, "dur": 0.05, "onda": ONDA_RUIDO, "vol": 0.10},
	],
	"ataque": [
		{"f0": 0.0, "f1": 0.0, "dur": 0.08, "onda": ONDA_RUIDO, "vol": 0.35},
		{"f0": 400.0, "f1": 120.0, "dur": 0.10, "onda": ONDA_QUADRADA, "vol": 0.30},
	],
	"acerto": [
		{"f0": 220.0, "f1": 90.0, "dur": 0.10, "onda": ONDA_QUADRADA, "vol": 0.45},
		{"f0": 0.0, "f1": 0.0, "dur": 0.05, "onda": ONDA_RUIDO, "vol": 0.25},
	],
	"dano": [
		{"f0": 180.0, "f1": 60.0, "dur": 0.18, "onda": ONDA_SERRA, "vol": 0.40},
		{"f0": 0.0, "f1": 0.0, "dur": 0.06, "onda": ONDA_RUIDO, "vol": 0.25},
	],
	"defesa": [
		{"f0": 700.0, "f1": 700.0, "dur": 0.06, "onda": ONDA_TRIANGULO, "vol": 0.35},
		{"f0": 500.0, "f1": 500.0, "dur": 0.08, "onda": ONDA_TRIANGULO, "vol": 0.30},
	],
	"fuga": [
		{"f0": 400.0, "f1": 900.0, "dur": 0.15, "onda": ONDA_SENO, "vol": 0.30},
	],
	"magia": [
		{"f0": 800.0, "f1": 1600.0, "dur": 0.25, "onda": ONDA_SENO, "vol": 0.35},
		{"f0": 1200.0, "f1": 1800.0, "dur": 0.15, "onda": ONDA_TRIANGULO, "vol": 0.20},
	],
	"fogo": [
		{"f0": 0.0, "f1": 0.0, "dur": 0.28, "onda": ONDA_RUIDO, "vol": 0.30},
		{"f0": 200.0, "f1": 80.0, "dur": 0.20, "onda": ONDA_SERRA, "vol": 0.25},
	],
	"pocao": [
		{"f0": 500.0, "f1": 300.0, "dur": 0.09, "onda": ONDA_SENO, "vol": 0.35},
		{"f0": 400.0, "f1": 250.0, "dur": 0.09, "onda": ONDA_SENO, "vol": 0.35},
		{"f0": 600.0, "f1": 900.0, "dur": 0.12, "onda": ONDA_SENO, "vol": 0.35},
	],
	"moeda": [
		{"f0": 988.0, "f1": 988.0, "dur": 0.07, "onda": ONDA_SENO, "vol": 0.40},
		{"f0": 1319.0, "f1": 1319.0, "dur": 0.20, "onda": ONDA_SENO, "vol": 0.40},
	],
	"bau": [
		{"f0": 150.0, "f1": 220.0, "dur": 0.15, "onda": ONDA_QUADRADA, "vol": 0.30},
		{"f0": 880.0, "f1": 880.0, "dur": 0.12, "onda": ONDA_SENO, "vol": 0.35},
	],
	"loja": [
		{"f0": 988.0, "f1": 988.0, "dur": 0.07, "onda": ONDA_SENO, "vol": 0.40},
		{"f0": 1319.0, "f1": 1319.0, "dur": 0.12, "onda": ONDA_SENO, "vol": 0.40},
		{"f0": 1568.0, "f1": 1568.0, "dur": 0.16, "onda": ONDA_TRIANGULO, "vol": 0.30},
	],
	"porta": [
		{"f0": 80.0, "f1": 130.0, "dur": 0.30, "onda": ONDA_SERRA, "vol": 0.30},
		{"f0": 440.0, "f1": 440.0, "dur": 0.18, "onda": ONDA_SENO, "vol": 0.30},
	],
	"cura": [
		{"f0": 523.0, "f1": 523.0, "dur": 0.10, "onda": ONDA_SENO, "vol": 0.30},
		{"f0": 659.0, "f1": 659.0, "dur": 0.10, "onda": ONDA_SENO, "vol": 0.30},
		{"f0": 784.0, "f1": 784.0, "dur": 0.18, "onda": ONDA_SENO, "vol": 0.30},
	],
	"nivel": [
		{"f0": 523.0, "f1": 523.0, "dur": 0.09, "onda": ONDA_SENO, "vol": 0.40},
		{"f0": 659.0, "f1": 659.0, "dur": 0.09, "onda": ONDA_SENO, "vol": 0.40},
		{"f0": 784.0, "f1": 784.0, "dur": 0.09, "onda": ONDA_SENO, "vol": 0.40},
		{"f0": 1047.0, "f1": 1047.0, "dur": 0.22, "onda": ONDA_SENO, "vol": 0.40},
	],
	"vitoria": [
		{"f0": 523.0, "f1": 523.0, "dur": 0.13, "onda": ONDA_QUADRADA, "vol": 0.35},
		{"f0": 659.0, "f1": 659.0, "dur": 0.13, "onda": ONDA_QUADRADA, "vol": 0.35},
		{"f0": 784.0, "f1": 784.0, "dur": 0.13, "onda": ONDA_QUADRADA, "vol": 0.35},
		{"f0": 1047.0, "f1": 1047.0, "dur": 0.34, "onda": ONDA_QUADRADA, "vol": 0.35},
	],
	"derrota": [
		{"f0": 300.0, "f1": 70.0, "dur": 0.65, "onda": ONDA_SERRA, "vol": 0.35},
	],
	"chefe": [
		{"f0": 110.0, "f1": 90.0, "dur": 0.22, "onda": ONDA_QUADRADA, "vol": 0.40},
		{"f0": 0.0, "f1": 0.0, "dur": 0.06, "onda": ONDA_RUIDO, "vol": 0.25},
		{"f0": 110.0, "f1": 80.0, "dur": 0.28, "onda": ONDA_QUADRADA, "vol": 0.40},
	],
	"erro": [
		{"f0": 160.0, "f1": 120.0, "dur": 0.14, "onda": ONDA_QUADRADA, "vol": 0.30},
	],
}


# Música de fundo: temas em loop, estilo chiptune calmo e aventureiro.
# Cada tema: andamento (bpm), onda/volume da melodia e do baixo, e duas
# trilhas de notas [midi, duracao_em_tempos]. As duas trilhas somam o
# mesmo total de tempos, então o loop recomeça junto. midi 0 = pausa.
# Frequência da nota: 440 * 2^((midi - 69) / 12).
const MUSICAS := {
	"aventura": {
		"bpm": 112.0,
		"onda_melodia": ONDA_QUADRADA,
		"vol_melodia": 0.20,
		"onda_baixo": ONDA_TRIANGULO,
		"vol_baixo": 0.32,
		# Dó maior, melodia alegre e calma (8 compassos, 32 tempos).
		"melodia": [
			[76, 1], [79, 1], [81, 1], [79, 1],
			[76, 1], [74, 1], [76, 2],
			[72, 1], [74, 1], [76, 1], [74, 1],
			[72, 1], [74, 1], [72, 2],
			[76, 1], [79, 1], [81, 1], [79, 1],
			[81, 1], [79, 1], [76, 1], [74, 1],
			[76, 1], [74, 1], [72, 1], [74, 1],
			[72, 4],
		],
		# Baixo: tônicas dos acordes C - F - G - C, em mínimas.
		"baixo": [
			[48, 2], [55, 2],
			[53, 2], [48, 2],
			[55, 2], [50, 2],
			[48, 2], [55, 2],
			[48, 2], [55, 2],
			[53, 2], [48, 2],
			[55, 2], [50, 2],
			[48, 4],
		],
	},
	"luta": {
		"bpm": 150.0,
		"onda_melodia": ONDA_QUADRADA,
		"vol_melodia": 0.22,
		"onda_baixo": ONDA_SERRA,
		"vol_baixo": 0.22,
		# Lá menor, melodia curta e urgente em colcheias (4 compassos, 16 tempos).
		"melodia": [
			[69, 0.5], [72, 0.5], [76, 0.5], [81, 0.5], [79, 0.5], [76, 0.5], [72, 0.5], [76, 0.5],
			[77, 0.5], [81, 0.5], [79, 0.5], [77, 0.5], [76, 0.5], [74, 0.5], [76, 0.5], [0, 0.5],
			[69, 0.5], [72, 0.5], [76, 0.5], [81, 0.5], [84, 0.5], [81, 0.5], [79, 0.5], [76, 0.5],
			[81, 1], [79, 0.5], [76, 0.5], [74, 0.5], [76, 0.5], [72, 1],
		],
		# Baixo marcado em colcheias: Am - F - Am - G.
		"baixo": [
			[45, 0.5], [45, 0.5], [52, 0.5], [45, 0.5], [45, 0.5], [45, 0.5], [52, 0.5], [57, 0.5],
			[41, 0.5], [41, 0.5], [48, 0.5], [41, 0.5], [41, 0.5], [48, 0.5], [41, 0.5], [41, 0.5],
			[45, 0.5], [45, 0.5], [52, 0.5], [45, 0.5], [45, 0.5], [45, 0.5], [52, 0.5], [57, 0.5],
			[43, 0.5], [43, 0.5], [50, 0.5], [43, 0.5], [45, 0.5], [45, 0.5], [45, 0.5], [45, 0.5],
		],
	},
}


# Uma voz: um player com gerador próprio e sua fila de segmentos.
class Voz:
	var playback: AudioStreamGeneratorPlayback
	var fila: Array = []
	var atual: Dictionary = {}
	var tempo: float = 0.0
	var fase: float = 0.0


# Uma trilha do sequenciador de música (melodia ou baixo): posição
# atual na lista de notas, nota tocando e fase da onda.
class TrilhaMusica:
	var idx := 0
	var midi := 0
	var tempo_restante := 0.0
	var dur := 0.0
	var fase := 0.0


var mudo := false
var _vozes: Array[Voz] = []

# Estado do sequenciador de música (voz dedicada, separada dos efeitos).
var _musica_player: AudioStreamPlayer
var _musica_playback: AudioStreamGeneratorPlayback
var _musica_tema := ""
var _musica_bpm := 112.0
var _trilha_mel := TrilhaMusica.new()
var _trilha_baixo := TrilhaMusica.new()


func _ready() -> void:
	# O som toca mesmo com a árvore pausada (o jogo não pausa, mas
	# o autoload não pode depender disso).
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Três vozes: efeitos curtos podem se sobrepor um pouco (ex.:
	# ataque + dano) sem cortar um ao outro.
	for i in range(3):
		var gerador := AudioStreamGenerator.new()
		gerador.mix_rate = TAXA
		gerador.buffer_length = 0.1
		var player := AudioStreamPlayer.new()
		player.stream = gerador
		player.volume_db = -8.0
		add_child(player)
		player.play()
		var voz := Voz.new()
		voz.playback = player.get_stream_playback()
		_vozes.append(voz)
	# Voz dedicada à música: um gerador próprio, volume mais baixo
	# que os efeitos para não brigar com eles.
	var gerador_musica := AudioStreamGenerator.new()
	gerador_musica.mix_rate = TAXA
	gerador_musica.buffer_length = 0.1
	_musica_player = AudioStreamPlayer.new()
	_musica_player.stream = gerador_musica
	_musica_player.volume_db = -18.0
	add_child(_musica_player)
	_musica_player.play()
	_musica_playback = _musica_player.get_stream_playback()


func _process(_delta: float) -> void:
	for voz in _vozes:
		var disponiveis: int = voz.playback.get_frames_available()
		for i in range(disponiveis):
			var a: float = _amostra(voz)
			voz.playback.push_frame(Vector2(a, a))
	if _musica_playback != null:
		var disponiveis_musica: int = _musica_playback.get_frames_available()
		for i in range(disponiveis_musica):
			var m: float = _amostra_musica()
			_musica_playback.push_frame(Vector2(m, m))


# Toca um efeito pelo nome (ex.: Sons.tocar("moeda")).
# Nome desconhecido ou mudo: não faz nada (sem erro).
func tocar(nome: String) -> void:
	if mudo:
		return
	if not EFEITOS.has(nome):
		return
	var voz: Voz = _voz_livre()
	for seg in EFEITOS[nome]:
		voz.fila.append((seg as Dictionary).duplicate())


# Liga/desliga o som; mutar no meio de um efeito corta a fila e
# para a música também. Devolve o novo estado (true = mudo).
# Desmutar não retoma a música sozinha: quem chama tocar_musica
# decide quando ela volta.
func alternar_mudo() -> bool:
	mudo = not mudo
	if mudo:
		for voz in _vozes:
			voz.fila.clear()
			voz.atual = {}
		parar_musica()
	return mudo


func esta_mudo() -> bool:
	return mudo


# Começa a música de fundo do tema ("aventura" ou "luta").
# Se o mesmo tema já estiver tocando, não reinicia do zero;
# trocar de tema muda na hora, do começo do novo tema.
# Tema desconhecido ou mudo: não faz nada (sem erro).
func tocar_musica(tema: String) -> void:
	if mudo:
		return
	if not MUSICAS.has(tema):
		return
	if _musica_tema == tema:
		if not _musica_player.playing:
			_musica_player.play()
		return
	_musica_tema = tema
	_musica_bpm = float(MUSICAS[tema]["bpm"])
	_trilha_mel = TrilhaMusica.new()
	_trilha_baixo = TrilhaMusica.new()
	if not _musica_player.playing:
		_musica_player.play()


# Para a música de fundo.
func parar_musica() -> void:
	_musica_tema = ""
	_trilha_mel = TrilhaMusica.new()
	_trilha_baixo = TrilhaMusica.new()
	if _musica_player != null:
		_musica_player.stop()


# Tema tocando agora ("" se nenhuma música).
func musica_atual() -> String:
	return _musica_tema


# Voz livre (sem nada tocando); senão a com a fila mais curta.
func _voz_livre() -> Voz:
	var melhor: Voz = _vozes[0]
	for voz in _vozes:
		if voz.atual.is_empty() and voz.fila.is_empty():
			return voz
		if voz.fila.size() < melhor.fila.size():
			melhor = voz
	return melhor


# Próxima amostra da voz: segmento atual com glide de frequência
# e envelope (ataque rápido + liberação no fim, sem estalo).
func _amostra(voz: Voz) -> float:
	if voz.atual.is_empty():
		if voz.fila.is_empty():
			return 0.0
		voz.atual = voz.fila.pop_front()
		voz.tempo = 0.0
	var seg: Dictionary = voz.atual
	var dur: float = seg["dur"]
	var t: float = voz.tempo
	if t >= dur:
		voz.atual = {}
		voz.tempo = 0.0
		return _amostra(voz)
	voz.tempo = t + 1.0 / TAXA
	var f: float = lerpf(float(seg["f0"]), float(seg["f1"]), t / dur)
	voz.fase = fmod(voz.fase + f / TAXA, 1.0)
	var s: float = _forma_onda(int(seg["onda"]), voz.fase)
	var ataque := 0.008
	var liberacao: float = minf(0.06, dur * 0.4)
	var env: float = minf(1.0, t / ataque)
	env = minf(env, (dur - t) / liberacao)
	env = maxf(env, 0.0)
	return clampf(s * float(seg["vol"]) * env, -1.0, 1.0)


# Amostra de uma forma de onda na fase dada (0.0-1.0).
func _forma_onda(onda: int, fase: float) -> float:
	match onda:
		ONDA_SENO:
			return sin(TAU * fase)
		ONDA_QUADRADA:
			return 0.6 if sin(TAU * fase) >= 0.0 else -0.6
		ONDA_TRIANGULO:
			return asin(sin(TAU * fase)) * 2.0 / PI
		ONDA_RUIDO:
			return randf() * 2.0 - 1.0
		ONDA_SERRA:
			return 2.0 * (fase - floor(fase + 0.5))
	return 0.0


# Próxima amostra da música: melodia + baixo do tema atual, em loop.
# Sem tema ou com mudo: silêncio.
func _amostra_musica() -> float:
	if _musica_tema.is_empty() or mudo:
		return 0.0
	var dados: Dictionary = MUSICAS[_musica_tema]
	var tempo: float = 60.0 / _musica_bpm
	var s := 0.0
	s += _amostra_trilha(_trilha_mel, dados["melodia"], tempo, int(dados["onda_melodia"]), float(dados["vol_melodia"]))
	s += _amostra_trilha(_trilha_baixo, dados["baixo"], tempo, int(dados["onda_baixo"]), float(dados["vol_baixo"]))
	return clampf(s, -1.0, 1.0)


# Próxima amostra de uma trilha da música: avança as notas no ritmo
# do tema e volta ao início quando a lista acaba (loop). O envelope
# suave (ataque curto + liberação no fim da nota) evita estalos.
func _amostra_trilha(trilha: TrilhaMusica, notas: Array, tempo: float, onda: int, vol: float) -> float:
	if trilha.tempo_restante <= 0.0:
		var nota: Array = notas[trilha.idx]
		trilha.midi = int(nota[0])
		trilha.dur = float(nota[1]) * tempo
		trilha.tempo_restante = trilha.dur
		trilha.idx = (trilha.idx + 1) % notas.size()
	var t: float = trilha.dur - trilha.tempo_restante
	trilha.tempo_restante -= 1.0 / TAXA
	if trilha.midi <= 0:
		return 0.0
	var f: float = 440.0 * pow(2.0, (float(trilha.midi) - 69.0) / 12.0)
	trilha.fase = fmod(trilha.fase + f / TAXA, 1.0)
	var ataque := 0.01
	var liberacao: float = minf(0.08, trilha.dur * 0.3)
	var env: float = minf(1.0, t / ataque)
	env = minf(env, trilha.tempo_restante / liberacao)
	env = maxf(env, 0.0)
	return _forma_onda(onda, trilha.fase) * vol * env
