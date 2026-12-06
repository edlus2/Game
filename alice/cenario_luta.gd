extends Node2D

## Arena de batalha desenhada por código, com tema conforme o
## território/mundo da luta. Desenha céu, sol/lua, colinas, chão
## com textura, decorações e a sombra dos lutadores. A cena Luta
## não tem câmera: as coordenadas aqui são as da tela (1152x648).

const LARGURA := 1152.0
const ALTURA := 648.0
const HORIZONTE := 420.0

# Paleta por tema: 3 faixas de céu, astro (sol/lua), colina longe,
# colina perto, chão, mancha do chão e tipo de decoração.
const PALETAS := {
	"vilarejo": {
		"ceu": [Color(0.45, 0.70, 0.95), Color(0.65, 0.85, 1.0), Color(0.85, 0.93, 1.0)],
		"astro": Color(1.0, 0.90, 0.40), "astro_tipo": "sol",
		"colina_longe": Color(0.45, 0.65, 0.45), "colina_perto": Color(0.32, 0.55, 0.32),
		"chao": Color(0.38, 0.62, 0.30), "mancha": Color(0.45, 0.70, 0.36),
		"deco": "arvore",
	},
	"terra": {
		"ceu": [Color(0.50, 0.72, 0.90), Color(0.68, 0.85, 0.95), Color(0.85, 0.92, 0.95)],
		"astro": Color(1.0, 0.88, 0.45), "astro_tipo": "sol",
		"colina_longe": Color(0.35, 0.55, 0.35), "colina_perto": Color(0.25, 0.45, 0.25),
		"chao": Color(0.32, 0.55, 0.26), "mancha": Color(0.38, 0.62, 0.32),
		"deco": "arvore",
	},
	"mar": {
		"ceu": [Color(0.40, 0.68, 0.95), Color(0.60, 0.82, 1.0), Color(0.80, 0.90, 1.0)],
		"astro": Color(1.0, 0.90, 0.40), "astro_tipo": "sol",
		"colina_longe": Color(0.15, 0.45, 0.70), "colina_perto": Color(0.12, 0.38, 0.62),
		"chao": Color(0.88, 0.78, 0.52), "mancha": Color(0.82, 0.70, 0.45),
		"deco": "concha",
	},
	"gelo": {
		"ceu": [Color(0.65, 0.78, 0.92), Color(0.78, 0.86, 0.96), Color(0.90, 0.93, 0.98)],
		"astro": Color(0.95, 0.97, 1.0), "astro_tipo": "sol",
		"colina_longe": Color(0.75, 0.85, 0.93), "colina_perto": Color(0.65, 0.76, 0.88),
		"chao": Color(0.85, 0.90, 0.95), "mancha": Color(0.78, 0.85, 0.92),
		"deco": "cristal",
	},
	"ceu": {
		"ceu": [Color(0.50, 0.72, 0.96), Color(0.68, 0.84, 1.0), Color(0.86, 0.92, 1.0)],
		"astro": Color(1.0, 0.92, 0.45), "astro_tipo": "sol",
		"colina_longe": Color(0.85, 0.88, 0.95), "colina_perto": Color(0.78, 0.82, 0.92),
		"chao": Color(0.92, 0.93, 0.97), "mancha": Color(0.85, 0.87, 0.94),
		"deco": "nuvem",
	},
	"lava": {
		"ceu": [Color(0.30, 0.08, 0.08), Color(0.45, 0.12, 0.08), Color(0.60, 0.20, 0.10)],
		"astro": Color(1.0, 0.45, 0.15), "astro_tipo": "sol",
		"colina_longe": Color(0.25, 0.08, 0.08), "colina_perto": Color(0.18, 0.06, 0.06),
		"chao": Color(0.30, 0.11, 0.10), "mancha": Color(0.40, 0.15, 0.12),
		"deco": "brasa",
	},
	"sombras": {
		"ceu": [Color(0.10, 0.07, 0.20), Color(0.16, 0.11, 0.30), Color(0.24, 0.17, 0.40)],
		"astro": Color(0.90, 0.88, 0.95), "astro_tipo": "lua",
		"colina_longe": Color(0.14, 0.10, 0.26), "colina_perto": Color(0.10, 0.07, 0.20),
		"chao": Color(0.18, 0.13, 0.30), "mancha": Color(0.24, 0.18, 0.38),
		"deco": "cristal",
	},
	"portal": {
		"ceu": [Color(0.12, 0.07, 0.25), Color(0.20, 0.12, 0.38), Color(0.30, 0.18, 0.50)],
		"astro": Color(0.95, 0.80, 0.30), "astro_tipo": "lua",
		"colina_longe": Color(0.16, 0.10, 0.30), "colina_perto": Color(0.12, 0.08, 0.24),
		"chao": Color(0.20, 0.14, 0.34), "mancha": Color(0.26, 0.19, 0.42),
		"deco": "cristal",
	},
}

var _tema: String = "vilarejo"
var _paleta: Dictionary = {}
var _manchas: Array = []
var _estrelas: Array = []
var _decoracoes: Array = []


# Aplica o tema da arena e redesenha.
func aplicar_tema(tema: String) -> void:
	_tema = tema
	_paleta = PALETAS.get(tema, PALETAS["vilarejo"])
	_gerar_detalhes()
	queue_redraw()


func _gerar_detalhes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261206 + abs(_tema.hash())
	_manchas.clear()
	_estrelas.clear()
	_decoracoes.clear()
	for i in range(45):
		_manchas.append({
			"pos": Vector2(rng.randf_range(10, LARGURA - 10), rng.randf_range(HORIZONTE + 12, ALTURA - 10)),
			"r": rng.randf_range(2.0, 5.0),
		})
	# Estrelas no céu (temas escuros).
	if _tema == "sombras" or _tema == "portal":
		for i in range(40):
			_estrelas.append(Vector2(rng.randf_range(10, LARGURA - 10), rng.randf_range(10, 320)))
	# Decorações nas laterais do chão.
	for i in range(4):
		_decoracoes.append({"pos": Vector2(rng.randf_range(50, 190), rng.randf_range(440, 520)), "esc": rng.randf_range(0.9, 1.4)})
	for i in range(4):
		_decoracoes.append({"pos": Vector2(rng.randf_range(960, 1100), rng.randf_range(440, 520)), "esc": rng.randf_range(0.9, 1.4)})


func _draw() -> void:
	if _paleta.is_empty():
		return
	var ceu: Array = _paleta["ceu"]
	# Céu em 3 faixas.
	draw_rect(Rect2(0, 0, LARGURA, 140), ceu[0])
	draw_rect(Rect2(0, 140, LARGURA, 140), ceu[1])
	draw_rect(Rect2(0, 280, LARGURA, 140), ceu[2])
	# Estrelas (temas escuros).
	for pos in _estrelas:
		draw_circle(pos, 2.0, Color(1, 1, 1, 0.85))
	# Sol ou lua.
	var astro_pos := Vector2(950, 90)
	draw_circle(astro_pos, 58.0, Color(_paleta["astro"].r, _paleta["astro"].g, _paleta["astro"].b, 0.25))
	draw_circle(astro_pos, 42.0, _paleta["astro"])
	if _paleta["astro_tipo"] == "lua":
		draw_circle(astro_pos + Vector2(14, -10), 36.0, ceu[0])
	# Portal dourado ao fundo (chefe final).
	if _tema == "portal":
		var centro := Vector2(576, 250)
		draw_arc(centro, 120.0, 0, TAU, 48, Color(0.95, 0.75, 0.25), 10.0)
		draw_arc(centro, 100.0, 0, TAU, 48, Color(0.95, 0.75, 0.25, 0.6), 5.0)
		draw_circle(centro, 88.0, Color(0.35, 0.15, 0.55, 0.85))
		draw_colored_polygon(_estrela(centro, 34.0, 14.0), Color(0.95, 0.80, 0.30))
	# Vulcão ao fundo (lava).
	if _tema == "lava":
		draw_colored_polygon(PackedVector2Array([
			Vector2(380, HORIZONTE), Vector2(576, 170), Vector2(772, HORIZONTE),
		]), Color(0.16, 0.06, 0.06))
		draw_colored_polygon(PackedVector2Array([
			Vector2(545, 205), Vector2(576, 170), Vector2(607, 205), Vector2(592, 215),
			Vector2(576, 205), Vector2(560, 215),
		]), Color(1.0, 0.45, 0.10))
	# Colinas distantes e próximas.
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, HORIZONTE), Vector2(220, 320), Vector2(480, HORIZONTE),
	]), _paleta["colina_longe"])
	draw_colored_polygon(PackedVector2Array([
		Vector2(620, HORIZONTE), Vector2(880, 310), Vector2(1152, HORIZONTE),
	]), _paleta["colina_longe"])
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, HORIZONTE), Vector2(330, 360), Vector2(700, HORIZONTE),
	]), _paleta["colina_perto"])
	draw_colored_polygon(PackedVector2Array([
		Vector2(700, HORIZONTE), Vector2(980, 355), Vector2(1152, HORIZONTE),
	]), _paleta["colina_perto"])
	# Chão com textura e linha do horizonte.
	draw_rect(Rect2(0, HORIZONTE, LARGURA, ALTURA - HORIZONTE), _paleta["chao"])
	for m in _manchas:
		draw_circle(m["pos"], m["r"], _paleta["mancha"])
	draw_line(Vector2(0, HORIZONTE), Vector2(LARGURA, HORIZONTE), Color(0, 0, 0, 0.25), 3.0)
	# Decorações nas laterais.
	for d in _decoracoes:
		_desenhar_decoracao(d)
	# Sombras dos lutadores.
	_elipse(Vector2(280, 500), Vector2(70, 13), Color(0, 0, 0, 0.30))
	_elipse(Vector2(830, 500), Vector2(70, 13), Color(0, 0, 0, 0.30))


func _elipse(pos: Vector2, raio: Vector2, cor: Color) -> void:
	draw_set_transform(pos, 0.0, raio)
	draw_circle(Vector2.ZERO, 1.0, cor)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _desenhar_decoracao(d: Dictionary) -> void:
	var pos: Vector2 = d["pos"]
	var esc: float = d["esc"]
	match _paleta["deco"]:
		"arvore":
			draw_rect(Rect2(pos + Vector2(-4, 0) * esc, Vector2(8, 18) * esc), Color(0.35, 0.22, 0.10))
			draw_circle(pos + Vector2(0, -14) * esc, 20.0 * esc, Color(0.20, 0.45, 0.20))
			draw_circle(pos + Vector2(-13, -4) * esc, 13.0 * esc, Color(0.20, 0.45, 0.20))
			draw_circle(pos + Vector2(13, -4) * esc, 13.0 * esc, Color(0.20, 0.45, 0.20))
		"concha":
			draw_circle(pos, 12.0 * esc, Color(0.95, 0.75, 0.80))
			draw_circle(pos, 6.0 * esc, Color(0.85, 0.65, 0.70))
		"cristal":
			var cor := Color(0.70, 0.85, 1.0) if _tema != "sombras" and _tema != "portal" else Color(0.60, 0.40, 0.90)
			draw_colored_polygon(PackedVector2Array([
				pos + Vector2(0, -26) * esc, pos + Vector2(-14, 12) * esc, pos + Vector2(14, 12) * esc,
			]), cor)
			draw_colored_polygon(PackedVector2Array([
				pos + Vector2(18, -12) * esc, pos + Vector2(10, 12) * esc, pos + Vector2(28, 12) * esc,
			]), cor)
		"nuvem":
			draw_circle(pos + Vector2(-14, 4) * esc, 11.0 * esc, Color(1, 1, 1))
			draw_circle(pos + Vector2(0, -6) * esc, 14.0 * esc, Color(1, 1, 1))
			draw_circle(pos + Vector2(14, 4) * esc, 11.0 * esc, Color(1, 1, 1))
		"brasa":
			draw_circle(pos, 8.0 * esc, Color(1.0, 0.55, 0.15))
			draw_circle(pos, 3.5 * esc, Color(1.0, 0.85, 0.3))
			draw_circle(pos + Vector2(16, 10) * esc, 5.0 * esc, Color(1.0, 0.45, 0.10))


func _estrela(c: Vector2, r_externo: float, r_interno: float) -> PackedVector2Array:
	var pontos := PackedVector2Array()
	for i in range(10):
		var angulo := -PI / 2.0 + i * PI / 5.0
		var raio := r_externo if i % 2 == 0 else r_interno
		pontos.append(c + Vector2(cos(angulo), sin(angulo)) * raio)
	return pontos
