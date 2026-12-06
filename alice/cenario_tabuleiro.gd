extends Node2D

## Cenário do tabuleiro desenhado por código (sem imagens novas).
## Pinta o chão temático, o caminho com bordas ligando as casas em
## ordem e decorações do tema ao redor do tabuleiro. O tabuleiro
## (casas, herói, roleta) é desenhado por cima deste nó.

# Área de chão desenhada (calculada pelo tamanho do tabuleiro).
var CHAO_RECT := Rect2(0, 0, 1152, 648)

const PALETAS := {
	"hub": {
		"chao": Color(0.35, 0.62, 0.30), "mancha": Color(0.42, 0.70, 0.36),
		"caminho": Color(0.88, 0.72, 0.38), "borda": Color(0.55, 0.42, 0.20),
		"externa": Color(0.16, 0.35, 0.18),
		"deco": [["flor", Color(0.95, 0.6, 0.75)], ["flor", Color(1, 1, 1)], ["tufo", Color(0.18, 0.42, 0.16)], ["tufo", Color(0.25, 0.5, 0.2)], ["mato", Color(0.22, 0.45, 0.20)], ["arbusto", Color(0.20, 0.45, 0.20)], ["arvore", Color(0.20, 0.45, 0.22)], ["pedra", Color(0.55, 0.55, 0.58)], ["pedrinha", Color(0.6, 0.6, 0.62)], ["cerca", Color(0.55, 0.38, 0.20)], ["lago", Color(0.25, 0.55, 0.90)]],
	},
	"terra": {
		"chao": Color(0.30, 0.55, 0.25), "mancha": Color(0.36, 0.62, 0.30),
		"caminho": Color(0.78, 0.62, 0.35), "borda": Color(0.50, 0.38, 0.18),
		"externa": Color(0.12, 0.30, 0.14),
		"deco": [["flor", Color(0.95, 0.8, 0.3)], ["tufo", Color(0.16, 0.4, 0.14)], ["tufo", Color(0.22, 0.48, 0.18)], ["mato", Color(0.20, 0.42, 0.18)], ["arbusto", Color(0.18, 0.42, 0.18)], ["arvore", Color(0.18, 0.42, 0.20)], ["cogumelo", Color(0.85, 0.3, 0.25)], ["pedra", Color(0.55, 0.55, 0.58)], ["pedrinha", Color(0.6, 0.6, 0.62)], ["cerca", Color(0.55, 0.38, 0.20)], ["lago", Color(0.25, 0.55, 0.90)]],
	},
	"mar": {
		"chao": Color(0.15, 0.45, 0.65), "mancha": Color(0.20, 0.55, 0.75),
		"caminho": Color(0.92, 0.82, 0.55), "borda": Color(0.60, 0.50, 0.30),
		"externa": Color(0.08, 0.25, 0.45),
		"deco": [["onda", Color(0.85, 0.95, 1.0)], ["concha", Color(0.95, 0.75, 0.80)], ["pedra", Color(0.55, 0.55, 0.58)], ["pedrinha", Color(0.6, 0.6, 0.62)], ["estrela", Color(0.95, 0.75, 0.45)], ["brilho", Color(0.9, 0.97, 1.0)], ["lago", Color(0.30, 0.60, 0.95)]],
	},
	"gelo": {
		"chao": Color(0.75, 0.85, 0.92), "mancha": Color(0.85, 0.92, 0.97),
		"caminho": Color(0.62, 0.72, 0.86), "borda": Color(0.42, 0.52, 0.68),
		"externa": Color(0.55, 0.68, 0.80),
		"deco": [["floco", Color(0.60, 0.75, 0.98)], ["brilho", Color(0.95, 0.98, 1.0)], ["cristal", Color(0.70, 0.85, 1.0)], ["pedra", Color(0.60, 0.65, 0.75)], ["pedrinha", Color(0.65, 0.7, 0.8)], ["lago", Color(0.55, 0.75, 0.95)]],
	},
	"ceu": {
		"chao": Color(0.55, 0.75, 0.95), "mancha": Color(0.65, 0.82, 0.98),
		"caminho": Color(0.95, 0.90, 0.70), "borda": Color(0.70, 0.65, 0.45),
		"externa": Color(0.35, 0.55, 0.85),
		"deco": [["nuvem", Color(1, 1, 1)], ["brilho", Color(1.0, 0.95, 0.6)], ["estrela", Color(1.0, 0.9, 0.5)], ["lua", Color(0.95, 0.95, 0.85)]],
	},
	"lava": {
		"chao": Color(0.35, 0.12, 0.10), "mancha": Color(0.45, 0.16, 0.12),
		"caminho": Color(0.28, 0.12, 0.11), "borda": Color(0.90, 0.35, 0.10),
		"externa": Color(0.20, 0.06, 0.06),
		"deco": [["brasa", Color(1.0, 0.55, 0.15)], ["brasa", Color(1.0, 0.7, 0.2)], ["fenda", Color(0.15, 0.05, 0.05)], ["pedra", Color(0.25, 0.22, 0.24)], ["rocha", Color(0.18, 0.14, 0.16)], ["pedrinha", Color(0.3, 0.26, 0.28)], ["cristal", Color(0.95, 0.30, 0.10)]],
	},
	"sombras": {
		"chao": Color(0.20, 0.15, 0.32), "mancha": Color(0.26, 0.20, 0.40),
		"caminho": Color(0.38, 0.30, 0.52), "borda": Color(0.60, 0.40, 0.80),
		"externa": Color(0.10, 0.07, 0.20),
		"deco": [["cogumelo", Color(0.65, 0.45, 0.90)], ["tufo", Color(0.3, 0.25, 0.5)], ["cristal", Color(0.60, 0.40, 0.90)], ["brilho", Color(0.85, 0.8, 1.0)], ["estrela", Color(0.85, 0.80, 1.0)], ["lua", Color(0.90, 0.88, 0.95)]],
	},
}

var _tema: String = "hub"
var _posicoes: Array = []
var _arestas: Array = []
var _paleta: Dictionary = {}
var _manchas: Array = []
var _decoracoes: Array = []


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
	# Manchas no chão (textura): 120 manchas com tamanho variado,
	# para o chão não parecer uma cor chapada.
	for i in range(120):
		_manchas.append({
			"pos": Vector2(rng.randf_range(CHAO_RECT.position.x + 10, CHAO_RECT.end.x - 10), rng.randf_range(CHAO_RECT.position.y + 10, CHAO_RECT.end.y - 10)),
			"r": rng.randf_range(2.0, 7.0),
		})
	# Decorações espalhadas pela tela, longe das casas e da área do
	# dado (embaixo, no centro), para não tapar o tabuleiro.
	var area_dado := Rect2(470, 500, 220, 148)
	var tipos: Array = _paleta["deco"]
	var tentativas := 0
	while _decoracoes.size() < 70 and tentativas < 800:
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
	# Caminho com borda ligando as casas conforme as ligações do grafo.
	# Sem arestas (tabuleiro antigo), liga as casas em ordem.
	var ligacoes: Array = _arestas
	if ligacoes.is_empty():
		for i in range(_posicoes.size() - 1):
			ligacoes.append([_posicoes[i], _posicoes[i + 1]])
		for i in range(_posicoes.size()):
			var pos: Vector2 = _posicoes[i]
			# Disco com leve variação de tamanho (o caminho fica
			# menos "carimbado" e mais orgânico).
			var v0 := 1.0 + 0.07 * sin(float(i) * 12.9898)
			draw_circle(pos, 23.0 * v0, _paleta["borda"])
			draw_circle(pos, 17.0 * v0, _paleta["caminho"])
	else:
		var por_id: Dictionary = {}
		for i in range(_posicoes.size()):
			por_id[i + 1] = _posicoes[i]
		for lig in ligacoes:
			var a: Vector2 = por_id[lig[0]]
			var b: Vector2 = por_id[lig[1]]
			draw_line(a, b, _paleta["borda"], 46.0)
			draw_line(a, b, _paleta["caminho"], 34.0)
		for i in range(_posicoes.size()):
			var pos: Vector2 = _posicoes[i]
			var v := 1.0 + 0.07 * sin(float(i) * 12.9898)
			draw_circle(pos, 23.0 * v, _paleta["borda"])
			draw_circle(pos, 17.0 * v, _paleta["caminho"])
	# Moldura do chão.
	draw_rect(CHAO_RECT, _paleta["borda"], false, 6.0)
	# Decorações.
	for d in _decoracoes:
		_desenhar_decoracao(d)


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
			# Lagoa: mancha azul com brilho.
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
