extends Control
## Fundo desenhado por código para as telas do Alice (menu, modo,
## personagem, intro, loja, vitória). Fica POR BAIXO da imagem do menu
## (fundo_menu.jpg): se o JPG carregar, ele cobre tudo; se falhar,
## este desenho aparece e a tela nunca mais fica cinza lisa.
## Uso: nó Control com este script, âncoras em tela cheia, tema no
## inspetor ("menu", "verde", "noite" ou "dourado").

@export var tema := "verde"

const BASE := Vector2(1152, 648)

const PALETAS := {
	"menu": {
		"ceu_topo": Color(0.45, 0.25, 0.45), "ceu_base": Color(0.95, 0.55, 0.35),
		"sol": Color(1.0, 0.85, 0.45), "colina_longe": Color(0.55, 0.35, 0.45),
		"colina_perto": Color(0.35, 0.45, 0.25), "chao": Color(0.25, 0.38, 0.20),
		"mato": Color(0.18, 0.32, 0.16), "flor": Color(0.95, 0.6, 0.75),
		"parede": Color(0.85, 0.75, 0.55), "telhado": Color(0.65, 0.25, 0.20),
		"janela": Color(1.0, 0.85, 0.4), "estrelas": false,
	},
	"verde": {
		"ceu_topo": Color(0.35, 0.65, 0.95), "ceu_base": Color(0.75, 0.9, 1.0),
		"sol": Color(1.0, 0.9, 0.5), "colina_longe": Color(0.45, 0.65, 0.4),
		"colina_perto": Color(0.3, 0.55, 0.28), "chao": Color(0.22, 0.45, 0.22),
		"mato": Color(0.16, 0.38, 0.16), "flor": Color(0.95, 0.8, 0.3),
		"parede": Color(0.88, 0.78, 0.58), "telhado": Color(0.7, 0.3, 0.22),
		"janela": Color(0.6, 0.8, 1.0), "estrelas": false,
	},
	"noite": {
		"ceu_topo": Color(0.05, 0.05, 0.18), "ceu_base": Color(0.25, 0.15, 0.4),
		"sol": Color(0.95, 0.95, 0.8), "colina_longe": Color(0.12, 0.10, 0.25),
		"colina_perto": Color(0.08, 0.12, 0.22), "chao": Color(0.06, 0.09, 0.18),
		"mato": Color(0.05, 0.10, 0.12), "flor": Color(0.6, 0.5, 0.9),
		"parede": Color(0.3, 0.26, 0.4), "telhado": Color(0.18, 0.12, 0.3),
		"janela": Color(1.0, 0.8, 0.35), "estrelas": true,
	},
	"dourado": {
		"ceu_topo": Color(0.55, 0.65, 0.95), "ceu_base": Color(1.0, 0.85, 0.45),
		"sol": Color(1.0, 0.95, 0.6), "colina_longe": Color(0.5, 0.6, 0.35),
		"colina_perto": Color(0.35, 0.55, 0.25), "chao": Color(0.25, 0.45, 0.2),
		"mato": Color(0.18, 0.38, 0.15), "flor": Color(1.0, 0.75, 0.3),
		"parede": Color(0.9, 0.8, 0.6), "telhado": Color(0.75, 0.35, 0.2),
		"janela": Color(1.0, 0.9, 0.5), "estrelas": false,
	},
}

var _paleta: Dictionary = {}


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_paleta = PALETAS.get(tema, PALETAS["verde"])
	set_anchors_preset(PRESET_FULL_RECT)
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	if _paleta.is_empty():
		_paleta = PALETAS.get(tema, PALETAS["verde"])
	var escala := Vector2(size.x / BASE.x, size.y / BASE.y)
	draw_set_transform(Vector2.ZERO, 0.0, escala)
	# Céu em gradiente (24 faixas).
	var faixas := 24
	for i in range(faixas):
		var t := float(i) / float(faixas - 1)
		var cor: Color = _paleta["ceu_topo"].lerp(_paleta["ceu_base"], t)
		draw_rect(Rect2(0, i * BASE.y / faixas, BASE.x, BASE.y / faixas + 1), cor)
	# Estrelas (só no tema noite).
	if _paleta["estrelas"]:
		var rng_e := RandomNumberGenerator.new()
		rng_e.seed = 777
		for i in range(70):
			var p := Vector2(rng_e.randf_range(10, BASE.x - 10), rng_e.randf_range(10, 300))
			var r := rng_e.randf_range(1.0, 2.5)
			draw_circle(p, r, Color(1, 1, 1, rng_e.randf_range(0.5, 1.0)))
	# Sol / lua com brilho.
	var sol_pos := Vector2(980, 110)
	draw_circle(sol_pos, 62, Color(_paleta["sol"].r, _paleta["sol"].g, _paleta["sol"].b, 0.25))
	draw_circle(sol_pos, 42, _paleta["sol"])
	# Colinas ao fundo e perto.
	draw_circle(Vector2(180, 700), 340, _paleta["colina_longe"])
	draw_circle(Vector2(700, 720), 380, _paleta["colina_longe"])
	draw_circle(Vector2(1050, 700), 300, _paleta["colina_longe"])
	draw_circle(Vector2(350, 760), 330, _paleta["colina_perto"])
	draw_circle(Vector2(900, 770), 350, _paleta["colina_perto"])
	# Chão.
	draw_rect(Rect2(0, 540, BASE.x, BASE.y - 540), _paleta["chao"])
	# Vilazinha na linha do horizonte.
	_desenhar_vila()
	# Matinhos e flores no chão.
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261206 + abs(tema.hash())
	for i in range(46):
		var p := Vector2(rng.randf_range(15, BASE.x - 15), rng.randf_range(545, 640))
		if rng.randf() < 0.7:
			_tufo(p, _paleta["mato"], rng.randf_range(0.8, 1.4))
		else:
			_flor(p, _paleta["flor"], rng.randf_range(0.8, 1.2))


func _desenhar_vila() -> void:
	# 5 casinhas com telhado, porta e janelas, espalhadas no horizonte.
	var xs := [90.0, 300.0, 520.0, 760.0, 990.0]
	var larguras := [86.0, 70.0, 96.0, 76.0, 88.0]
	for i in range(xs.size()):
		var x: float = xs[i]
		var w: float = larguras[i]
		var h := 62.0 + (i % 2) * 10.0
		var y := 540.0 - h
		# Parede e telhado.
		draw_rect(Rect2(x, y, w, h), _paleta["parede"])
		draw_colored_polygon(PackedVector2Array([
			Vector2(x - 8, y), Vector2(x + w / 2.0, y - 34), Vector2(x + w + 8, y),
		]), _paleta["telhado"])
		# Porta e janelas.
		draw_rect(Rect2(x + w / 2.0 - 9, y + h - 30, 18, 30), Color(0.3, 0.2, 0.12))
		draw_rect(Rect2(x + 10, y + 14, 16, 16), _paleta["janela"])
		draw_rect(Rect2(x + w - 26, y + 14, 16, 16), _paleta["janela"])
		# Chaminé com fumacinha.
		draw_rect(Rect2(x + w - 24, y - 30, 10, 26), Color(0.5, 0.45, 0.4))
		draw_circle(Vector2(x + w - 19, y - 38), 5, Color(1, 1, 1, 0.5))
		draw_circle(Vector2(x + w - 15, y - 48), 6, Color(1, 1, 1, 0.35))


func _tufo(pos: Vector2, cor: Color, esc: float) -> void:
	for k in range(5):
		var ang := -PI / 2.0 + (k - 2) * 0.35
		var ponta := pos + Vector2(cos(ang), sin(ang)) * 12.0 * esc
		draw_line(pos, ponta, cor, 2.0)


## Ajusta um TextureRect com a imagem do menu para cobrir a tela toda
## sem faixas e sem distorcer, alinhado no TOPO: a imagem (955x691) é
## mais "quadrada" que uma tela 16:9, então sobra altura — o excesso é
## cortado embaixo (grama/caminho), nunca em cima, onde está o logo
## "EM BUSCA DE ALICE". Chamar no _ready e quando a janela mudar de
## tamanho. Se a textura falhar, não faz nada (fica o fundo desenhado).
static func ajustar_fundo_coberto(tr: TextureRect) -> void:
	var tex := tr.texture
	if tex == null:
		return
	var vp := tr.get_viewport_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		return
	var s := maxf(vp.x / tex.get_width(), vp.y / tex.get_height())
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.set_anchors_preset(Control.PRESET_TOP_LEFT)
	tr.size = tex.get_size() * s
	tr.position = Vector2((vp.x - tr.size.x) * 0.5, 0.0)


func _flor(pos: Vector2, cor: Color, esc: float) -> void:
	draw_line(pos, pos + Vector2(0, -8) * esc, Color(0.15, 0.4, 0.15), 2.0)
	var centro := pos + Vector2(0, -10) * esc
	for k in range(5):
		var ang := TAU * k / 5.0 - PI / 2.0
		draw_circle(centro + Vector2(cos(ang), sin(ang)) * 4.0 * esc, 2.6 * esc, cor)
	draw_circle(centro, 2.2 * esc, Color(1.0, 0.75, 0.2))
