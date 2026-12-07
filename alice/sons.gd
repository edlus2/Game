extends Node
# Gerenciador de sons do Alice — tudo sintetizado por código em runtime.
# NÃO há arquivos de áudio (.wav/.mp3/.ogg): cada efeito é uma sequência
# de segmentos (frequência inicial/final, duração, forma de onda e
# volume) gerados com AudioStreamGenerator. É um autoload ("Sons"),
# então o som continua tocando mesmo quando a cena muda, e qualquer
# script pode chamar Sons.tocar("clique").
# O mudo é só em memória nesta versão (não salva em arquivo).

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


# Uma voz: um player com gerador próprio e sua fila de segmentos.
class Voz:
	var playback: AudioStreamGeneratorPlayback
	var fila: Array = []
	var atual: Dictionary = {}
	var tempo: float = 0.0
	var fase: float = 0.0


var mudo := false
var _vozes: Array[Voz] = []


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


func _process(_delta: float) -> void:
	for voz in _vozes:
		var disponiveis: int = voz.playback.get_frames_available()
		for i in range(disponiveis):
			var a: float = _amostra(voz)
			voz.playback.push_frame(Vector2(a, a))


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


# Liga/desliga o som; mutar no meio de um efeito corta a fila.
# Devolve o novo estado (true = mudo).
func alternar_mudo() -> bool:
	mudo = not mudo
	if mudo:
		for voz in _vozes:
			voz.fila.clear()
			voz.atual = {}
	return mudo


func esta_mudo() -> bool:
	return mudo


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
	var s := 0.0
	match int(seg["onda"]):
		ONDA_SENO:
			s = sin(TAU * voz.fase)
		ONDA_QUADRADA:
			s = 0.6 if sin(TAU * voz.fase) >= 0.0 else -0.6
		ONDA_TRIANGULO:
			s = asin(sin(TAU * voz.fase)) * 2.0 / PI
		ONDA_RUIDO:
			s = randf() * 2.0 - 1.0
		ONDA_SERRA:
			s = 2.0 * (voz.fase - floor(voz.fase + 0.5))
	var ataque := 0.008
	var liberacao: float = minf(0.06, dur * 0.4)
	var env: float = minf(1.0, t / ataque)
	env = minf(env, (dur - t) / liberacao)
	env = maxf(env, 0.0)
	return clampf(s * float(seg["vol"]) * env, -1.0, 1.0)
