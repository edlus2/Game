extends Node2D

## Cenário do tabuleiro desenhado por código (sem imagens novas),
## no estilo da referência Dokapon: caminho de PEDRAS cinzas
## (paralelepípedos com juntas escuras), casas como medalhões de
## pedra, grama rica com flores, arbustos, lagos e árvores, e uma
## moldura DOURADA ornamentada em volta do tabuleiro inteiro.
## O tabuleiro (casas, herói, roleta) é desenhado por cima deste nó.
## Só o visual muda: grade, casas, grafo e lógica continuam iguais.

# Área de chão desenhada (calculada pelo tamanho do tabuleiro).
var CHAO_RECT := Rect2(0, 0, 1152, 648)

const OURO := Color(0.85, 0.65, 0.22)
const OURO_ESCURO := Color(0.50, 0.34, 0.09)
const OURO_CLARO := Color(1.0, 0.86, 0.45)
const GEMA_ROXA := Color(0.58, 0.32, 0.92)

const PALETAS := {
	"hub": {
		"chao": Color(0.32, 0.60, 0.28), "mancha": Color(0.38, 0.68, 0.33),
		"externa": Color(0.10, 0.28, 0.13),
		"pedra_clara": Color(0.74, 0.74, 0.76), "pedra_media": Color(0.60, 0.60, 0.62),
		"pedra_escura": Color(0.44, 0.44, 0.47), "junta": Color(0.30, 0.30, 0.32),
		"disco_claro": Color(0.80, 0.80, 0.82), "disco_escuro": Color(0.46, 0.46, 0.49),
		"disco_brilho": Color(1, 1, 1, 0.35),
		"deco": [["flor", Color(0.95, 0.6, 0.75)], ["flor", Color(1, 1, 1)], ["flor", Color(0.65, 0.5, 0.9)], ["flor", Color(0.95, 0.8, 0.3)], ["tufo", Color(0.18, 0.42, 0.16)], ["tufo", Color(0.25, 0.5, 0.2)], ["mato", Color(0.22, 0.45, 0.20)], ["arbusto", Color(0.20, 0.45, 0.20)], ["arvore", Color(0.20, 0.45, 0.22)], ["pinheiro", Color(0.12, 0.32, 0.16)], ["cogumelo", Color(0.85, 0.3, 0.25)], ["pedra", Color(0.55, 0.55, 0.58)], ["pedrinha", Color(0.6, 0.6, 0.62)], ["cerca", Color(0.55, 0.38, 0.20)], ["lago", Color(0.25, 0.55, 0.90)]],
	},
	"terra": {
		"chao": Color(0.30, 0.55, 0.25), "mancha": Color(0.36, 0.62, 0.30),
		"externa": Color(0.12, 0.30, 0.14),
		"pedra_clara": Color(0.72, 0.68, 0.60), "pedra_media": Color(0.58, 0.54, 0.47),
		"pedra_escura": Color(0.42, 0.38, 0.33), "junta": Color(0.28, 0.25, 0.21),
		"disco_claro": Color(0.78, 0.74, 0.66), "disco_escuro": Color(0.44, 0.40, 0.35),
		"disco_brilho": Color(1, 1, 1, 0.35),
		"deco": [["flor", Color(0.95, 0.8, 0.3)], ["flor", Color(1, 1, 1)], ["tufo", Color(0.16, 0.4, 0.14)], ["tufo", Color(0.22, 0.48, 0.18)], ["mato", Color(0.20, 0.42, 0.18)], ["arbusto", Color(0.18, 0.42, 0.18)], ["arvore", Color(0.18, 0.42, 0.20)], ["pinheiro", Color(0.12, 0.32, 0.16)], ["cogumelo", Color(0.85, 0.3, 0.25)], ["pedra", Color(0.55, 0.55, 0.58)], ["pedrinha", Color(0.6, 0.6, 0.62)], ["cerca", Color(0.55, 0.38, 0.20)], ["lago", Color(0.25, 0.55, 0.90)]],
	},
	"mar": {
		"chao": Color(0.15, 0.45, 0.65), "mancha": Color(0.20, 0.55, 0.75),
		"externa": Color(0.08, 0.25, 0.45),
		"pedra_clara": Color(0.84, 0.80, 0.66), "pedra_media": Color(0.70, 0.66, 0.52),
		"pedra_escura": Color(0.52, 0.48, 0.38), "junta": Color(0.36, 0.33, 0.26),
		"disco_claro": Color(0.88, 0.84, 0.70), "disco_escuro": Color(0.54, 0.50, 0.40),
		"disco_brilho": Color(1, 1, 1, 0.4),
		"deco": [["onda", Color(0.85, 0.95, 1.0)], ["concha", Color(0.95, 0.75, 0.80)], ["pedra", Color(0.55, 0.55, 0.58)], ["pedrinha", Color(0.6, 0.6, 0.62)], ["estrela", Color(0.95, 0.75, 0.45)], ["brilho", Color(0.9, 0.97, 1.0)], ["lago", Color(0.30, 0.60, 0.95)]],
	},
	"gelo": {
		"chao": Color(0.75, 0.85, 0.92), "mancha": Color(0.85, 0.92, 0.97),
		"externa": Color(0.55, 0.68, 0.80),
		"pedra_clara": Color(0.82, 0.86, 0.92), "pedra_media": Color(0.68, 0.73, 0.82),
		"pedra_escura": Color(0.50, 0.56, 0.68), "junta": Color(0.36, 0.42, 0.55),
		"disco_claro": Color(0.88, 0.91, 0.96), "disco_escuro": Color(0.52, 0.58, 0.70),
		"disco_brilho": Color(1, 1, 1, 0.5),
		"deco": [["floco", Color(0.60, 0.75, 0.98)], ["brilho", Color(0.95, 0.98, 1.0)], ["cristal", Color(0.70, 0.85, 1.0)], ["pedra", Color(0.60, 0.65, 0.75)], ["pedrinha", Color(0.65, 0.7, 0.8)], ["lago", Color(0.55, 0.75, 0.95)], ["pinheiro", Color(0.20, 0.38, 0.30)]],
	},
	"ceu": {
		"chao": Color(0.55, 0.75, 0.95), "mancha": Color(0.65, 0.82, 0.98),
		"externa": Color(0.35, 0.55, 0.85),
		"pedra_clara": Color(0.92, 0.90, 0.82), "pedra_media": Color(0.80, 0.78, 0.68),
		"pedra_escura": Color(0.62, 0.60, 0.50), "junta": Color(0.45, 0.43, 0.36),
		"disco_claro": Color(0.95, 0.93, 0.86), "disco_escuro": Color(0.64, 0.62, 0.52),
		"disco_brilho": Color(1, 1, 1, 0.5),
		"deco": [["nuvem", Color(1, 1, 1)], ["brilho", Color(1.0, 0.95, 0.6)], ["estrela", Color(1.0, 0.9, 0.5)], ["lua", Color(0.95, 0.95, 0.85)]],
	},
	"lava": {
		"chao": Color(0.35, 0.12, 0.10), "mancha": Color(0.45, 0.16, 0.12),
		"externa": Color(0.20, 0.06, 0.06),
		"pedra_clara": Color(0.38, 0.32, 0.34), "pedra_media": Color(0.30, 0.25, 0.27),
		"pedra_escura": Color(0.20, 0.16, 0.18), "junta": Color(0.85, 0.35, 0.10),
		"disco_claro": Color(0.44, 0.38, 0.40), "disco_escuro": Color(0.22, 0.15, 0.17),
		"disco_brilho": Color(1.0, 0.55, 0.15, 0.5),
		"deco": [["brasa", Color(1.0, 0.55, 0.15)], ["brasa", Color(1.0, 0.7, 0.2)], ["fenda", Color(0.15, 0.05, 0.05)], ["pedra", Color(0.25, 0.22, 0.24)], ["rocha", Color(0.18, 0.14, 0.16)], ["pedrinha", Color(0.3, 0.26, 0.28)], ["cristal", Color(0.95, 0.30, 0.10)]],
	},
	"sombras": {
		"chao": Color(0.20, 0.15, 0.32), "mancha": Color(0.26, 0.20, 0.40),
		"externa": Color(0.10, 0.07, 0.20),
		"pedra_clara": Color(0.48, 0.42, 0.58), "pedra_media": Color(0.38, 0.32, 0.46),
		"pedra_escura": Color(0.26, 0.21, 0.33), "junta": Color(0.16, 0.12, 0.22),
		"disco_claro": Color(0.54, 0.48, 0.64), "disco_escuro": Color(0.28, 0.23, 0.36),
		"disco_brilho": Color(0.85, 0.8, 1.0, 0.4),
		"deco": [["cogumelo", Color(0.65, 0.45, 0.90)], ["tufo", Color(0.3, 0.25, 0.5)], ["cristal", Color(0.60, 0.40, 0.90)], ["brilho", Color(0.85, 0.8, 1.0)], ["estrela", Color(0.85, 0.80, 1.0)], ["lua", Color(0.90, 0.88, 0.95)], ["pinheiro", Color(0.12, 0.10, 0.22)]],
	},
}

var _tema: String = "hub"
var _posicoes: Array = []
var _arestas: Array = []
var _paleta: Dictionary = {}
var _manchas: Array = []
var _decoracoes: Array = []
var _segmentos: Array = []
var _pedras: Array = []


# Aplica o tema do tabuleiro e redesenha. Devolve a paleta usada
# (o mundo.gd usa a cor "externa" para o fundo fora do chão).
# posicoes: {id: Vector2} com o centro das casas; arestas: [[a, b]]
# com os pares de casas ligadas (o caminho segue as ligações do grafo).
func aplicar_tema(tema: String, posicoes: Array, arestas: Array = []) -> Dictionary:
	_tema = tema
	_posicoes = posicoes
	_arestas = arestas
	_paleta = PALETAS.get(tema, PALETAS["hub"])
	# O chão cobre o tabuleiro com folga ao redor das casas.
	var minimo := Vector2(1e9, 1e9)
	var maximo := Vector2(-1e9, -1e9)
	for pos in posicoes:
		minimo = Vector2(minf(minimo.x, pos.x), minf(minimo.y, pos.y))
		maximo = Vector2(maxf(maximo.x, pos.x), maxf(maximo.y, pos.y))
	CHAO_RECT = Rect2(minimo - Vector2(55, 55), (maximo - minimo) + Vector2(110, 110))
	_gerar_detalhes()
	queue_redraw()
	return _paleta


func _gerar_detalhes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261205 + abs(_tema.hash())
	_manchas.clear()
	_decoracoes.clear()
	_segmentos.clear()
	_pedras.clear()
	# Trechos do caminho (para desenhar as pedras e as faixas).
	if _arestas.is_empty():
		for i in range(_posicoes.size() - 1):
			_segmentos.append([_posicoes[i], _posicoes[i + 1]])
	else:
		var por_id: Dictionary = {}
		for i in range(_posicoes.size()):
			por_id[i + 1] = _posicoes[i]
		for lig in _arestas:
			_segmentos.append([por_id[lig[0]], por_id[lig[1]]])
	# Paralelepípedos ao longo de cada trecho: pedrinhas redondas de
	# tons variados, desalinhadas de propósito; a junta escura aparece
	# nos vãos entre elas.
	var tons: Array = [_paleta["pedra_clara"], _paleta["pedra_media"], _paleta["pedra_escura"]]
	for seg in _segmentos:
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		var dir := b - a
		var comp := dir.length()
		if comp < 1.0:
			continue
		dir /= comp
		var perp := Vector2(-dir.y, dir.x)
		var passo := 15.0
		var n := int(comp / passo)
		for k in range(n + 1):
			var t := comp * float(k) / maxf(float(n), 1.0)
			var jitter := sin(float(k) * 7.13 + a.x * 0.37 + a.y * 0.11) * 3.0
			var p := a + dir * t + perp * jitter
			var r := 8.0 + 1.2 * sin(float(k) * 3.7 + a.y * 0.23)
			_pedras.append({"pos": p, "r": r, "cor": tons[rng.randi_range(0, tons.size() - 1)]})
	# Manchas no chão (textura): 150 manchas com tamanho variado,
	# para o chão não parecer uma cor chapada.
	for i in range(150):
		_manchas.append({
			"pos": Vector2(rng.randf_range(CHAO_RECT.position.x + 10, CHAO_RECT.end.x - 10), rng.randf_range(CHAO_RECT.position.y + 10, CHAO_RECT.end.y - 10)),
			"r": rng.randf_range(2.0, 7.0),
		})
	# Decorações espalhadas pela tela, longe das casas e da área do
	# dado (embaixo, no centro), para não tapar o tabuleiro.
	var area_dado := Rect2(470, 500, 220, 148)
	var tipos: Array = _paleta["deco"]
	var tentativas := 0
	while _decoracoes.size() < 90 and tentativas < 1000:
		tentativas += 1
		var pos := Vector2(rng.randf_range(15, 1137), rng.randf_range(35, 630))
		if area_dado.has_point(pos):
			continue
		var perto := false
		for casa in _posicoes:
			if pos.distance_to(casa) < 55.0:
				perto = true
				break
		if perto:
			continue
		var escolha: Array = tipos[rng.randi_range(0, tipos.size() - 1)]
		_decoracoes.append({"pos": pos, "tipo": escolha[0], "cor": escolha[1], "esc": rng.randf_range(0.8, 1.3)})


func _draw() -> void:
	if _paleta.is_empty():
		return
	# Chão e manchas.
	draw_rect(CHAO_RECT, _paleta["chao"])
	for m in _manchas:
		draw_circle(m["pos"], m["r"], _paleta["mancha"])
	# Caminho de pedras: faixa da junta escura, pedrinhas por cima
	# e os medalhões das casas nas pontas dos trechos.
	for seg in _segmentos:
		draw_line(seg[0], seg[1], _paleta["junta"], 40.0)
	for p in _pedras:
		draw_circle(p["pos"], p["r"], p["cor"])
		draw_arc(p["pos"] + Vector2(-1, -1), p["r"] - 1.5, PI * 0.8, PI * 1.6, 8, Color(1, 1, 1, 0.18), 1.5)
	# Medalhões de pedra das casas (círculos concêntricos com brilho).
	for i in range(_posicoes.size()):
		var pos: Vector2 = _posicoes[i]
		var v := 1.0 + 0.05 * sin(float(i) * 12.9898)
		draw_circle(pos, 24.0 * v, _paleta["disco_escuro"])
		draw_circle(pos, 21.0 * v, _paleta["pedra_media"])
		draw_circle(pos, 17.5 * v, _paleta["disco_claro"])
		draw_arc(pos, 19.5 * v, PI * 0.85, PI * 1.55, 12, _paleta["disco_brilho"], 2.0)
	# Moldura dourada ornamentada em volta do tabuleiro.
	_desenhar_moldura()
	# Decorações.
	for d in _decoracoes:
		_desenhar_decoracao(d)


# Moldura dourada: borda escura, faixa dourada, filete claro e
# enfeites de canto com gema roxa (como na referência).
func _desenhar_moldura() -> void:
	var r := CHAO_RECT
	draw_rect(r.grow(7), OURO_ESCURO, false, 7.0)
	draw_rect(r.grow(3), OURO, false, 5.0)
	draw_rect(r, OURO_CLARO, false, 2.0)
	var cantos: Array = [
		r.position + Vector2(-3, -3), Vector2(r.end.x + 3, r.position.y - 3),
		Vector2(r.position.x - 3, r.end.y + 3), r.end + Vector2(3, 3),
	]
	for c in cantos:
		draw_circle(c, 8.0, OURO_ESCURO)
		draw_circle(c, 5.0, OURO)
		draw_colored_polygon(PackedVector2Array([
			c + Vector2(0, -3.5), c + Vector2(3.5, 0), c + Vector2(0, 3.5), c + Vector2(-3.5, 0),
		]), GEMA_ROXA)


func _desenhar_decoracao(d: Dictionary) -> void:
	var pos: Vector2 = d["pos"]
	var cor: Color = d["cor"]
	var esc: float = d["esc"]
	match d["tipo"]:
		"flor":
			draw_line(pos, pos + Vector2(0, -7) * esc, Color(0.15, 0.4, 0.15), 2.0)
			var centro := pos + Vector2(0, -9) * esc
			for k in range(5):
				var ang := TAU * k / 5.0 - PI / 2.0
				draw_circle(centro + Vector2(cos(ang), sin(ang)) * 4.0 * esc, 2.6 * esc, cor)
			draw_circle(centro, 2.2 * esc, Color(1.0, 0.75, 0.2))
		"mato":
			draw_circle(pos + Vector2(-5, 0) * esc, 5.0 * esc, cor)
			draw_circle(pos + Vector2(5, -1) * esc, 6.0 * esc, cor)
			draw_circle(pos + Vector2(0, -6) * esc, 5.0 * esc, cor)
		"tufo":
			# Tufo de grama: 5 folhinhas finas saindo da base.
			for k in range(5):
				var ang := -PI / 2.0 + (k - 2) * 0.38
				var ponta := pos + Vector2(cos(ang), sin(ang)) * 13.0 * esc
				draw_line(pos, ponta, cor, 2.2)
		"arbusto":
			# Arbusto redondo com folhas mais claras por cima.
			draw_circle(pos + Vector2(-7, 2) * esc, 8.0 * esc, cor)
			draw_circle(pos + Vector2(7, 2) * esc, 8.0 * esc, cor)
			draw_circle(pos + Vector2(0, -5) * esc, 9.0 * esc, cor)
			draw_circle(pos + Vector2(-3, -2) * esc, 4.0 * esc, cor.lightened(0.25))
			draw_circle(pos + Vector2(4, -3) * esc, 3.5 * esc, cor.lightened(0.25))
		"pinheiro":
			# Pinheiro verde-escuro: tronco e 3 triângulos empilhados.
			draw_rect(Rect2(pos + Vector2(-2, 6) * esc, Vector2(4, 10) * esc), Color(0.30, 0.20, 0.10))
			var verde := cor.darkened(0.1)
			draw_colored_polygon(PackedVector2Array([
				pos + Vector2(-12, 8) * esc, pos + Vector2(12, 8) * esc, pos + Vector2(0, -6) * esc,
			]), verde)
			draw_colored_polygon(PackedVector2Array([
				pos + Vector2(-10, 0) * esc, pos + Vector2(10, 0) * esc, pos + Vector2(0, -13) * esc,
			]), verde.lightened(0.08))
			draw_colored_polygon(PackedVector2Array([
				pos + Vector2(-7, -8) * esc, pos + Vector2(7, -8) * esc, pos + Vector2(0, -20) * esc,
			]), verde.lightened(0.16))
		"brilho":
			# Brilho de 4 pontas (faísca, estrela pequena).
			draw_colored_polygon(PackedVector2Array([
				pos + Vector2(0, -9) * esc, pos + Vector2(2.5, -2.5) * esc,
				pos + Vector2(9, 0) * esc, pos + Vector2(2.5, 2.5) * esc,
				pos + Vector2(0, 9) * esc, pos + Vector2(-2.5, 2.5) * esc,
				pos + Vector2(-9, 0) * esc, pos + Vector2(-2.5, -2.5) * esc,
			]), cor)
		"rocha":
			# Rocha escura de lava com rachadura brilhante.
			draw_colored_polygon(PackedVector2Array([
				pos + Vector2(-11, 7) * esc, pos + Vector2(-7, -9) * esc,
				pos + Vector2(5, -11) * esc, pos + Vector2(12, 5) * esc,
			]), cor)
			draw_polyline(PackedVector2Array([
				pos + Vector2(-6, -4) * esc, pos + Vector2(0, 1) * esc,
				pos + Vector2(6, -3) * esc,
			]), Color(1.0, 0.5, 0.1), 1.8)
		"pedrinha":
			draw_circle(pos, 3.5 * esc, cor)
			draw_circle(pos + Vector2(2, -2) * esc, 1.5 * esc, cor.lightened(0.3))
		"arvore":
			draw_rect(Rect2(pos + Vector2(-2.5, 0) * esc, Vector2(5, 12) * esc), Color(0.35, 0.22, 0.10))
			draw_circle(pos + Vector2(0, -8) * esc, 11.0 * esc, cor)
			draw_circle(pos + Vector2(-7, -2) * esc, 7.0 * esc, cor)
			draw_circle(pos + Vector2(7, -2) * esc, 7.0 * esc, cor)
		"pedra":
			draw_colored_polygon(PackedVector2Array([
				pos + Vector2(-9, 6) * esc, pos + Vector2(-5, -7) * esc,
				pos + Vector2(4, -9) * esc, pos + Vector2(10, 4) * esc,
			]), cor)
		"onda":
			draw_arc(pos, 8.0 * esc, PI, TAU, 12, cor, 2.5)
			draw_arc(pos + Vector2(10, 6) * esc, 6.0 * esc, PI, TAU, 10, cor, 2.0)
		"concha":
			draw_circle(pos, 6.0 * esc, cor)
			draw_line(pos + Vector2(-4, -4) * esc, pos + Vector2(-2, 4) * esc, Color(0.8, 0.6, 0.65), 1.5)
			draw_line(pos + Vector2(0, -5) * esc, pos + Vector2(0, 5) * esc, Color(0.8, 0.6, 0.65), 1.5)
			draw_line(pos + Vector2(4, -4) * esc, pos + Vector2(2, 4) * esc, Color(0.8, 0.6, 0.65), 1.5)
		"floco":
			for k in range(3):
				var ang := PI * k / 3.0
				var dir := Vector2(cos(ang), sin(ang)) * 7.0 * esc
				draw_line(pos - dir, pos + dir, cor, 2.0)
		"cristal":
			draw_colored_polygon(PackedVector2Array([
				pos + Vector2(0, -11) * esc, pos + Vector2(-7, 7) * esc, pos + Vector2(7, 7) * esc,
			]), cor)
		"nuvem":
			draw_circle(pos + Vector2(-8, 2) * esc, 6.0 * esc, cor)
			draw_circle(pos + Vector2(0, -3) * esc, 8.0 * esc, cor)
			draw_circle(pos + Vector2(8, 2) * esc, 6.0 * esc, cor)
		"estrela":
			draw_colored_polygon(_estrela(pos, 9.0 * esc, 3.5 * esc), cor)
		"lua":
			draw_circle(pos + Vector2(-6, -6) * esc, 12.0 * esc, Color(cor.r, cor.g, cor.b, 0.35))
			draw_circle(pos, 9.0 * esc, cor)
		"brasa":
			draw_circle(pos, 5.0 * esc, cor)
			draw_circle(pos, 2.2 * esc, Color(1.0, 0.85, 0.3))
		"fenda":
			var pts := PackedVector2Array([
				pos + Vector2(-10, -4) * esc, pos + Vector2(-3, 2) * esc,
				pos + Vector2(3, -3) * esc, pos + Vector2(10, 3) * esc,
			])
			draw_polyline(pts, cor, 2.5)
		"cogumelo":
			draw_rect(Rect2(pos + Vector2(-2.5, -2) * esc, Vector2(5, 9) * esc), Color(0.95, 0.90, 0.80))
			draw_colored_polygon(PackedVector2Array([
				pos + Vector2(-9, 0) * esc, pos + Vector2(0, -11) * esc, pos + Vector2(9, 0) * esc,
			]), cor)
		"cerca":
			# Cerca de madeira: 2 traves e 3 mourões.
			var madeira := Color(0.55, 0.38, 0.20)
			var madeira_escura := Color(0.42, 0.28, 0.14)
			draw_rect(Rect2(pos + Vector2(-14, -6) * esc, Vector2(28, 2.5) * esc), madeira)
			draw_rect(Rect2(pos + Vector2(-14, 1) * esc, Vector2(28, 2.5) * esc), madeira)
			for k in range(3):
				var x := (-11.0 + k * 11.0) * esc
				draw_rect(Rect2(pos + Vector2(x - 1.5, -10) * esc, Vector2(3, 15) * esc), madeira_escura)
		"lago":
			# Lagoa azul com borda clara (areia/espuma) e brilho.
			var borda := Color(0.85, 0.88, 0.75)
			draw_circle(pos + Vector2(-9, 2) * esc, 14.0 * esc, borda)
			draw_circle(pos + Vector2(9, 0) * esc, 15.0 * esc, borda)
			draw_circle(pos + Vector2(0, -5) * esc, 12.0 * esc, borda)
			draw_circle(pos + Vector2(-8, 2) * esc, 12.0 * esc, cor)
			draw_circle(pos + Vector2(8, 0) * esc, 13.0 * esc, cor)
			draw_circle(pos + Vector2(0, -4) * esc, 10.0 * esc, cor)
			draw_circle(pos + Vector2(0, 0) * esc, 8.0 * esc, Color(cor.r + 0.15, cor.g + 0.15, cor.b, 0.9))
			draw_arc(pos + Vector2(-3, -3) * esc, 7.0 * esc, PI * 1.1, PI * 1.7, 8, Color(1, 1, 1, 0.8), 1.5)


func _estrela(c: Vector2, r_externo: float, r_interno: float) -> PackedVector2Array:
	var pontos := PackedVector2Array()
	for i in range(10):
		var angulo := -PI / 2.0 + i * PI / 5.0
		var raio := r_externo if i % 2 == 0 else r_interno
		pontos.append(c + Vector2(cos(angulo), sin(angulo)) * raio)
	return pontos
