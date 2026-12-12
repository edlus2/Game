extends Node
## Sons sintetizados por código (AudioStreamWAV gerado, sem arquivos).
## O volume vem de Jogo.volume (bus Master).
##
## v20 (sons e música): timbres com harmônicos e envelope suave
## (ataque rápido + decaimento exponencial, sem clique no início),
## ruído filtrado nos efeitos de impacto, variação leve de altura
## nos efeitos repetitivos, mais vozes simultâneas, músicas com
## melodia + harmonia + baixo alternado + bateria (bumbo/chimbal)
## em estéreo com largura suave, e ambientes mais ricos (pássaros
## na Planície, lava no Vulcão, gotas na chuva, gaivotas no mar,
## buzina distante na cidade, bipes na estação). Continua tudo
## sintetizado, sem nenhum arquivo de áudio.

var _jogadores: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
## Último som tocado (o teste confere o som certo de cada evento;
## ouvir de verdade só dá no computador do jogador).
var ultimo_tocado: String = ""
var historico_tocados: Array[String] = [] # Últimos efeitos (teste v16).
## Música por mapa (v6): tema atual e o tocador dedicado (volume
## mais baixo que os efeitos, para não abafar nada).
var musica_atual: String = ""
var _tocador_musica: AudioStreamPlayer = null
var _musicas: Dictionary = {}
## Ambiente por mapa (v16): loop suave separado da música; segue o
## volume de efeitos. ambiente_atual ajuda o teste a conferir.
var ambiente_atual: String = ""
var _tocador_ambiente: AudioStreamPlayer = null
var _ambientes: Dictionary = {}
## v20: rodízio de vozes — se todas estiverem tocando, rouba a
## mais antiga (a próxima do rodízio), nunca sempre a primeira.
var _proxima_voz := 0
## Efeitos repetitivos ganham variação leve de altura a cada
## disparo, para a batalha não soar como uma metralhadora de
## amostras idênticas.
const VARIACAO_ALTURA := ["tiro", "tiro_pesado", "tiro_elite", "explosao", "granada", "golpe_robo", "blindagem", "clique", "hover"]

func _ready() -> void:
	# v20: 10 vozes (eram 6) — batalha cheia tem tiro, explosão,
	# captura e poder ao mesmo tempo sem um cortar o outro.
	for i in range(10):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_jogadores.append(p)
	_tocador_musica = AudioStreamPlayer.new()
	_tocador_musica.bus = "Master"
	_tocador_musica.volume_db = -15.0
	add_child(_tocador_musica)
	_tocador_ambiente = AudioStreamPlayer.new()
	_tocador_ambiente.bus = "Master"
	_tocador_ambiente.volume_db = -21.0
	add_child(_tocador_ambiente)
	_streams["clique"] = _gerar_tom([880.0], 0.07, 0.42, false)
	# Hover de botão (v18): blip bem discreto ao passar o mouse.
	_streams["hover"] = _gerar_tom([1320.0], 0.04, 0.13, false)
	_streams["tiro"] = _gerar_tom([220.0], 0.12, 0.52, true)
	_streams["explosao"] = _gerar_tom([90.0], 0.45, 0.85, true)
	_streams["captura"] = _gerar_tom([523.0, 659.0, 784.0], 0.35, 0.55, false)
	_streams["vitoria"] = _gerar_tom([523.0, 659.0, 784.0, 1046.0], 0.7, 0.55, false)
	_streams["derrota"] = _gerar_tom([392.0, 330.0, 262.0], 0.7, 0.55, false)
	_streams["moeda"] = _gerar_tom([988.0, 1319.0], 0.25, 0.5, false)
	_streams["transformar"] = _gerar_tom([330.0, 660.0, 990.0], 0.4, 0.55, false)
	# Sons novos da v4 (todos sintetizados por código, sem arquivos).
	_streams["comprar"] = _gerar_tom([988.0, 1319.0, 1760.0], 0.35, 0.55, false)
	_streams["equipar"] = _gerar_tom([660.0, 880.0], 0.2, 0.55, false)
	_streams["erro"] = _gerar_tom([180.0, 140.0], 0.3, 0.55, true)
	_streams["onda"] = _gerar_tom([330.0, 440.0, 550.0, 660.0], 0.5, 0.55, false)
	_streams["desbloqueio"] = _gerar_tom([659.0, 784.0, 988.0, 1319.0], 0.55, 0.55, false)
	# Sons novos da v5 (todos sintetizados por código, sem arquivos).
	_streams["chefe"] = _gerar_tom([110.0, 98.0, 82.0, 65.0], 0.9, 0.75, true)
	# Poderes mais marcantes (v16): míssil descendo com estrondo,
	# escudo subindo em acorde e reparo em arpejo brilhante.
	_streams["missil"] = _gerar_tom([1560.0, 1180.0, 820.0, 460.0, 180.0], 0.62, 0.72, true)
	_streams["escudo"] = _gerar_tom([392.0, 587.0, 784.0, 1175.0], 0.58, 0.62, false)
	_streams["reparo"] = _gerar_tom([523.0, 659.0, 784.0, 1046.0, 1319.0], 0.62, 0.62, false)
	# Sons novos da v6 (todos sintetizados por código, sem arquivos).
	_streams["conquista"] = _gerar_tom([523.0, 659.0, 784.0, 1046.0, 1319.0], 0.6, 0.55, false)
	_streams["construir"] = _gerar_tom([220.0, 330.0, 440.0], 0.3, 0.55, false)
	# Trovão do Pântano (v15): estrondo grave sintetizado.
	_streams["trovao"] = _gerar_trovao()
	# Efeitos próprios por unidade/evento (v16), todos sintetizados.
	_streams["tiro_pesado"] = _gerar_tom([74.0, 58.0], 0.34, 0.88, true)
	_streams["granada"] = _gerar_tom([118.0, 76.0, 52.0], 0.52, 0.85, true)
	_streams["golpe_robo"] = _gerar_tom([180.0, 96.0, 64.0], 0.28, 0.78, true)
	_streams["cura"] = _gerar_tom([784.0, 988.0, 1175.0], 0.42, 0.46, false)
	_streams["congelar"] = _gerar_tom([1568.0, 1319.0, 1046.0, 784.0], 0.72, 0.56, false)
	_streams["fogo_serpente"] = _gerar_tom([96.0, 128.0, 84.0], 0.55, 0.68, true)
	_streams["bandeira"] = _gerar_tom([659.0, 784.0, 988.0, 1319.0], 0.55, 0.6, false)
	# Sons das tropas novas da v17: estampido seco do Atirador de
	# Elite e clangor metálico da blindagem da Muralha Móvel.
	_streams["tiro_elite"] = _gerar_tom([1480.0, 920.0, 480.0], 0.22, 0.8, true)
	_streams["blindagem"] = _gerar_tom([1240.0, 830.0, 1240.0], 0.18, 0.48, true)
	# Alerta de base sob ataque (v21): dois bipes curtos e discretos.
	_streams["alerta"] = _gerar_tom([1046.0, 784.0, 1046.0], 0.32, 0.42, false)
	# Renascimento (v22): bipe da contagem regressiva (5, 4, 3, 2, 1)
	# e acorde subindo quando a nave volta à base.
	_streams["contagem"] = _gerar_tom([784.0], 0.14, 0.5, false)
	_streams["renascer"] = _gerar_tom([523.0, 784.0, 1046.0], 0.45, 0.55, false)
	# Impacto com mais corpo (v22): baque grave ao tomar dano na
	# nave do jogador e estrondo maior para explosões grandes.
	_streams["baque"] = _gerar_tom([140.0, 90.0], 0.22, 0.7, true)
	_streams["explosao_grande"] = _gerar_tom([64.0, 48.0, 36.0], 0.85, 0.95, true)
	aplicar_volumes()

## Volumes separados (v7): música e efeitos com volume próprio
## (0–100%). O volume geral (bus Master) continua em Jogo.volume.
func aplicar_volumes() -> void:
	if _tocador_musica != null:
		_tocador_musica.volume_db = -80.0 if Jogo.volume_musica <= 0.01 else -15.0 + linear_to_db(Jogo.volume_musica)
	for p in _jogadores:
		p.volume_db = -80.0 if Jogo.volume_efeitos <= 0.01 else linear_to_db(Jogo.volume_efeitos)
	if _tocador_ambiente != null:
		# Ambiente segue o volume de efeitos, 21 dB abaixo dele.
		_tocador_ambiente.volume_db = -80.0 if Jogo.volume_efeitos <= 0.01 else -21.0 + linear_to_db(Jogo.volume_efeitos)

## Tom sintetizado (v20): fase contínua entre as notas (sem clique
## na troca), harmônicos suaves (2º e 3º) para o timbre não ser um
## apito puro, ataque de 5 ms e decaimento exponencial. Com ruído,
## mistura ruído filtrado (passa-baixas) — impacto com corpo, sem
## o chiado áspero do ruído branco puro. Determinístico: a mesma
## chamada gera sempre o mesmo som.
func _gerar_tom(freqs: Array, dur: float, volume: float, ruido: bool) -> AudioStreamWAV:
	var taxa := 22050
	var n := int(taxa * dur)
	var dados := PackedByteArray()
	dados.resize(n * 2)
	var por_nota := maxi(1, n / freqs.size())
	var rng := RandomNumberGenerator.new()
	rng.seed = 20000 + int(float(freqs[0]) * 10.0) + freqs.size() * 131
	var fase := 0.0
	var filtrado := 0.0
	for i in range(n):
		var f: float = freqs[clampi(i / por_nota, 0, freqs.size() - 1)]
		var t := float(i) / taxa
		fase += TAU * f / taxa
		# Harmônicos: fundamental + oitava suave + quinta acima.
		var s := sin(fase) + 0.32 * sin(fase * 2.0) + 0.10 * sin(fase * 3.0)
		s /= 1.42
		if ruido:
			# Filtro mais fechado nos sons graves (explosão) e mais
			# aberto nos agudos (tiro de elite): corpo sem aspereza.
			var abertura := clampf(f / 1600.0, 0.06, 0.55)
			filtrado = lerpf(filtrado, rng.randf_range(-1.0, 1.0), abertura)
			s = s * 0.55 + filtrado * 0.75
		var ataque := minf(1.0, t / 0.005)
		var env := ataque * exp(-2.6 * t / dur)
		# Últimos 8 ms: fade para o loop/eco não estalar.
		var resto := dur - t
		if resto < 0.008:
			env *= resto / 0.008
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
	var filtrado2 := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 15015
	for i in range(n):
		var t := float(i) / taxa
		# Dois filtros em cascata (v20): estrondo mais redondo,
		# com um segundo ronco atrasado, como eco entre morros.
		filtrado = lerpf(filtrado, rng.randf_range(-1.0, 1.0), 0.045)
		filtrado2 = lerpf(filtrado2, filtrado, 0.02)
		var ataque := minf(1.0, t / 0.035)
		var cauda := exp(-t * 2.4)
		var eco := 0.45 * exp(-maxf(0.0, t - 0.45) * 2.0) if t > 0.45 else 0.0
		var grave := sin(TAU * 46.0 * t) * 0.35 * cauda
		var s := (filtrado * 1.5 + filtrado2 * 1.1 + grave) * ataque * (cauda + eco)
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
	historico_tocados.append(nome)
	if historico_tocados.size() > 60:
		historico_tocados.remove_at(0)
	# v20: variação leve de altura nos efeitos repetitivos.
	var altura := randf_range(0.97, 1.03) if nome in VARIACAO_ALTURA else 1.0
	for k in range(_jogadores.size()):
		var p := _jogadores[(_proxima_voz + k) % _jogadores.size()]
		if not p.playing:
			_proxima_voz = (_proxima_voz + k + 1) % _jogadores.size()
			p.stream = _streams[nome]
			p.pitch_scale = altura
			p.play()
			return
	# Todas ocupadas: rouba a voz mais antiga do rodízio.
	var roubada := _jogadores[_proxima_voz]
	_proxima_voz = (_proxima_voz + 1) % _jogadores.size()
	roubada.stream = _streams[nome]
	roubada.pitch_scale = altura
	roubada.play()

## --- Música por mapa (v6) ---

## Toca o tema do mapa (melodia + harmonia + baixo + bateria, em
## loop). Se já é o tema atual, não reinicia (trocar de cena não
## corta a música).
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

## Ambiente do tema do mapa (v16): chuva, vento, cidade distante
## ou zumbido da estação, em loop suave. Tema sem ambiente para.
func tocar_ambiente_tema(tema: String) -> void:
	tocar_ambiente(String(Dados.AMBIENTES.get(tema, "")))

func tocar_ambiente(nome: String) -> void:
	if nome == "":
		parar_ambiente()
		return
	if ambiente_atual == nome and _tocador_ambiente != null and _tocador_ambiente.playing:
		return
	ambiente_atual = nome
	if _tocador_ambiente == null:
		return
	if not _ambientes.has(nome):
		_ambientes[nome] = _gerar_ambiente(nome)
	_tocador_ambiente.stream = _ambientes[nome]
	_tocador_ambiente.play()

func parar_ambiente() -> void:
	ambiente_atual = ""
	if _tocador_ambiente != null:
		_tocador_ambiente.stop()

## Loop ambiente de 4 s em estéreo (v20) com crossfade nas pontas
## para não estalar. Além das camadas de ruído filtrado de cada
## mapa, entram detalhes determinísticos: pássaros (Planície/
## Selva), borbulhas de lava (Vulcão), gotas na chuva, gaivotas
## no mar, buzina distante na cidade e bipes na estação.
func _gerar_ambiente(nome: String) -> AudioStreamWAV:
	var taxa := 22050
	var dur := 4.0
	var n := int(taxa * dur)
	var esq: Array[float] = []
	var dir: Array[float] = []
	esq.resize(n)
	dir.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 16000 + nome.hash()
	var filtrado := 0.0
	var filtrado_lento := 0.0
	var filtrado_dir := 0.0
	for i in range(n):
		var t := float(i) / taxa
		var ruido := rng.randf_range(-1.0, 1.0)
		var ruido_dir := rng.randf_range(-1.0, 1.0)
		var s := 0.0
		var s_dir := 0.0
		match nome:
			"chuva":
				filtrado = lerpf(filtrado, ruido, 0.22)
				filtrado_dir = lerpf(filtrado_dir, ruido_dir, 0.22)
				# Gotas: estalinhos curtos determinísticos por cima.
				var gota := 0.0
				var ciclo := fmod(t * 7.0 + sin(t * 13.7) * 0.6, 1.0)
				if ciclo < 0.012:
					gota = sin(TAU * 1900.0 * t) * 0.10 * (1.0 - ciclo / 0.012)
				s = filtrado * 0.34 + ruido * 0.08 + gota
				s_dir = filtrado_dir * 0.34 + ruido_dir * 0.08
			"vento":
				filtrado = lerpf(filtrado, ruido, 0.025)
				filtrado_dir = lerpf(filtrado_dir, ruido_dir, 0.025)
				var rajada := 0.55 + 0.45 * sin(TAU * 0.18 * t) * sin(TAU * 0.07 * t + 1.3)
				# Assobio fino nas rajadas fortes.
				var assobio := sin(TAU * (740.0 + 160.0 * sin(TAU * 0.11 * t)) * t) * 0.035 * rajada
				s = filtrado * 1.15 * rajada + assobio
				s_dir = filtrado_dir * 1.15 * (0.55 + 0.45 * sin(TAU * 0.16 * t + 0.8))
			"cidade":
				filtrado = lerpf(filtrado, ruido, 0.045)
				filtrado_lento = lerpf(filtrado_lento, ruido, 0.008)
				filtrado_dir = lerpf(filtrado_dir, ruido_dir, 0.045)
				var sirene := sin(TAU * (620.0 + 90.0 * sin(TAU * 0.22 * t)) * t) * 0.025
				# Buzina distante uma vez por loop (1,1 s a 1,55 s).
				var buzina := 0.0
				if t > 1.1 and t < 1.55:
					var env_b := sin(PI * (t - 1.1) / 0.45)
					buzina = (sin(TAU * 370.0 * t) + 0.6 * sin(TAU * 466.0 * t)) * 0.045 * env_b
				s = filtrado * 0.55 + filtrado_lento * 0.45 + sirene + buzina
				s_dir = filtrado_dir * 0.55 + filtrado_lento * 0.40 + sirene * 0.7
			"mar":
				# Ondas do mar da Ilha (v17): ruído filtrado que
				# sobe e desce como a arrebentação na praia.
				filtrado = lerpf(filtrado, ruido, 0.035)
				filtrado_lento = lerpf(filtrado_lento, ruido, 0.010)
				filtrado_dir = lerpf(filtrado_dir, ruido_dir, 0.035)
				var onda := 0.45 + 0.55 * pow(0.5 + 0.5 * sin(TAU * 0.25 * t), 2.0)
				# Gaivota: grito curto descendente 1x por loop.
				var gaivota := 0.0
				if t > 2.3 and t < 2.62:
					var tg := t - 2.3
					gaivota = sin(TAU * (1500.0 - 700.0 * tg) * tg) * 0.05 * sin(PI * tg / 0.32)
				s = (filtrado * 0.85 + filtrado_lento * 0.55) * onda + gaivota
				s_dir = (filtrado_dir * 0.85 + filtrado_lento * 0.50) * onda
			"estacao":
				s = sin(TAU * 55.0 * t) * 0.20 + sin(TAU * 110.0 * t) * 0.10 + sin(TAU * 220.0 * t) * 0.035
				filtrado = lerpf(filtrado, ruido, 0.012)
				s += filtrado * 0.10
				# Bipe de computador a cada 2 s, alternando o lado.
				var bipe := 0.0
				var tb := fmod(t, 2.0)
				if tb < 0.09:
					bipe = sin(TAU * 1244.0 * t) * 0.05 * sin(PI * tb / 0.09)
				s_dir = s * 0.92
				if int(t / 2.0) % 2 == 0:
					s += bipe
				else:
					s_dir += bipe
			"passaros":
				# Planície (v20): brisa leve + trinados de pássaros.
				filtrado = lerpf(filtrado, ruido, 0.03)
				filtrado_dir = lerpf(filtrado_dir, ruido_dir, 0.03)
				var brisa := 0.5 + 0.5 * sin(TAU * 0.14 * t + 0.5)
				s = filtrado * 0.55 * brisa
				s_dir = filtrado_dir * 0.55 * (0.5 + 0.5 * sin(TAU * 0.12 * t))
				# Trinados determinísticos: 3 frases por loop.
				for inicio_v in [0.4, 1.7, 2.9]:
					var inicio: float = inicio_v
					var tt: float = t - inicio
					if tt > 0.0 and tt < 0.42:
						var frase := sin(TAU * (2400.0 + 700.0 * sin(TAU * 9.0 * tt)) * tt)
						var env_p := sin(PI * tt / 0.42) * (0.55 + 0.45 * sin(TAU * 14.0 * tt))
						if inicio < 1.0:
							s += frase * 0.055 * env_p
						elif inicio < 2.0:
							s_dir += frase * 0.055 * env_p
						else:
							s += frase * 0.04 * env_p
							s_dir += frase * 0.04 * env_p
			"lava":
				# Vulcão (v20): ronco grave + borbulhas estourando.
				filtrado = lerpf(filtrado, ruido, 0.016)
				filtrado_dir = lerpf(filtrado_dir, ruido_dir, 0.016)
				var ronco := sin(TAU * 38.0 * t) * 0.16 + sin(TAU * 57.0 * t) * 0.08
				var borbulha := 0.0
				var ciclo_l := fmod(t * 3.0 + sin(t * 5.3) * 0.8, 1.0)
				if ciclo_l < 0.05:
					borbulha = sin(TAU * (180.0 + 260.0 * ciclo_l / 0.05) * t) * 0.14 * sin(PI * ciclo_l / 0.05)
				s = filtrado * 0.9 + ronco + borbulha
				s_dir = filtrado_dir * 0.9 + ronco * 0.9
			_:
				s = 0.0
				s_dir = 0.0
		esq[i] = clampf(s, -0.85, 0.85)
		dir[i] = clampf(s_dir, -0.85, 0.85)
	# Crossfade de 0,35 s entre o fim e o começo: loop sem clique.
	var fade := int(taxa * 0.35)
	for i in range(fade):
		var a := float(i) / float(fade)
		var idx_fim := n - fade + i
		esq[idx_fim] = esq[idx_fim] * (1.0 - a) + esq[i] * a
		esq[i] = esq[idx_fim]
		dir[idx_fim] = dir[idx_fim] * (1.0 - a) + dir[i] * a
		dir[i] = dir[idx_fim]
	var dados := PackedByteArray()
	dados.resize(n * 4)
	for i in range(n):
		dados.encode_s16(i * 4, int(clampf(esq[i], -1.0, 1.0) * 32767.0))
		dados.encode_s16(i * 4 + 2, int(clampf(dir[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = taxa
	wav.stereo = true
	wav.data = dados
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	return wav

## Gera o loop do tema (v20): melodia com harmônicos e vibrato
## leve, harmonia uma quinta acima bem baixinha, baixo alternando
## fundamental/quinta a cada nota e bateria sintetizada (bumbo no
## tempo forte, chimbal nos contratempos; temas com "tambor"
## ganham bumbo mais presente). Estéreo: melodia no centro,
## harmonia um pouco para a direita, chimbal para a esquerda.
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
	dados.resize(n_total * 4)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21000 + tema.hash()
	var indice_nota := 0
	var inicio_nota := 0.0
	var fase_mel := 0.0
	var fase_har := 0.0
	var fase_baixo := 0.0
	var chimbal_filtrado := 0.0
	for i in range(n_total):
		var t := float(i) / taxa
		while indice_nota < notas.size() - 1 and t >= inicio_nota + float(notas[indice_nota][1]):
			inicio_nota += float(notas[indice_nota][1])
			indice_nota += 1
		var nota: Array = notas[clampi(indice_nota, 0, notas.size() - 1)]
		var freq := float(nota[0])
		var dur := float(nota[1])
		var t_nota := t - inicio_nota
		var esq := 0.0
		var dir := 0.0
		if freq > 0.0:
			# Vibrato leve que entra depois do ataque.
			var vibrato := 1.0 + 0.004 * sin(TAU * 5.2 * t_nota) * clampf(t_nota / 0.25, 0.0, 1.0)
			fase_mel += TAU * freq * vibrato / taxa
			fase_har += TAU * freq * 1.5 * vibrato / taxa
			# Baixo alterna fundamental e quinta a cada nota.
			var freq_baixo := freq * (0.5 if indice_nota % 2 == 0 else 0.75)
			fase_baixo += TAU * freq_baixo / taxa
			var env := minf(1.0, t_nota / 0.04) * (1.0 - 0.45 * (t_nota / dur))
			var melodia := (sin(fase_mel) + 0.28 * sin(fase_mel * 2.0) + 0.08 * sin(fase_mel * 3.0)) / 1.36
			var harmonia := sin(fase_har) * 0.16
			var baixo := (sin(fase_baixo) + 0.18 * sin(fase_baixo * 2.0)) * 0.30
			esq += (melodia * 0.46 + harmonia * 0.6 + baixo) * env
			dir += (melodia * 0.46 + harmonia + baixo) * env
		# Bateria: bumbo no início das notas pares (grave que cai
		# de altura) e chimbal curto nas ímpares. Sem tambor, bem
		# mais discreto — só marca o pulso.
		var forca_bumbo := 0.65 if tambor else 0.22
		if indice_nota % 2 == 0 and t_nota < 0.16:
			var bumbo := sin(TAU * (95.0 - 45.0 * t_nota / 0.16) * t_nota) * exp(-t_nota * 22.0) * forca_bumbo
			esq += bumbo
			dir += bumbo
		elif indice_nota % 2 == 1 and t_nota < 0.05:
			chimbal_filtrado = lerpf(chimbal_filtrado, rng.randf_range(-1.0, 1.0), 0.65)
			var chimbal := chimbal_filtrado * exp(-t_nota * 90.0) * (0.16 if tambor else 0.05)
			esq += chimbal
			dir += chimbal * 0.6
		dados.encode_s16(i * 4, int(clampf(esq, -1.0, 1.0) * 32767.0))
		dados.encode_s16(i * 4 + 2, int(clampf(dir, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = taxa
	wav.stereo = true
	wav.data = dados
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n_total
	return wav
