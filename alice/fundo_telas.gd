extends Control
## Fundo desenhado por código para as telas do Alice (menu, modo,
## personagem, intro, loja, vitória): céu em gradiente, sol/lua,
## nuvens, montanhas, castelo ao longe, vila com casinhas, lago,
## árvores, flores e pássaros — estilo ilustrado, combinando com o jogo.
## O fundo de código substitui a imagem fundo_menu.jpg nessas telas
## (o JPG não é mais usado: sem o logo "EM BUSCA DE ALICE" atrás do
## painel). Uso: nó Control com este script, âncoras em tela cheia,
## tema no inspetor ("menu", "verde", "noite", "mercado" ou "dourado").
## Temas: menu = pôr do sol (menu, modo e personagem), noite = intro,
## mercado = loja (vila em dia de mercado), dourado = vitória festiva.

@export var tema := "verde"

const BASE := Vector2(1152, 648)

const PALETAS := {
	"menu": {
		"ceu_topo": Color(0.42, 0.22, 0.48), "ceu_base": Color(1.0, 0.62, 0.38),
		"sol": Color(1.0, 0.82, 0.42), "nuvem": Color(1.0, 0.75, 0.72),
		"montanha_longe": Color(0.58, 0.38, 0.52), "montanha_perto": Color(0.42, 0.28, 0.42),
		"neve": Color(1.0, 0.85, 0.75), "colina": Color(0.42, 0.32, 0.30),
		"chao": Color(0.32, 0.30, 0.22), "lago": Color(0.85, 0.45, 0.45),
		"lago_brilho": Color(1.0, 0.8, 0.55), "mato": Color(0.22, 0.32, 0.16),
		"flor": Color(0.95, 0.6, 0.75), "parede": Color(0.90, 0.72, 0.52),
		"telhado": Color(0.62, 0.22, 0.20), "janela": Color(1.0, 0.85, 0.4),
		"castelo": Color(0.62, 0.50, 0.55), "castelo_telhado": Color(0.55, 0.20, 0.28),
		"bandeira": Color(1.0, 0.75, 0.25), "estrelas": false,
		"confete": false, "mercado": false, "passaros": true,
	},
	"verde": {
		"ceu_topo": Color(0.35, 0.65, 0.95), "ceu_base": Color(0.78, 0.92, 1.0),
		"sol": Color(1.0, 0.9, 0.5), "nuvem": Color(1, 1, 1),
		"montanha_longe": Color(0.45, 0.60, 0.75), "montanha_perto": Color(0.32, 0.50, 0.38),
		"neve": Color(1, 1, 1), "colina": Color(0.38, 0.58, 0.30),
		"chao": Color(0.28, 0.48, 0.24), "lago": Color(0.25, 0.55, 0.85),
		"lago_brilho": Color(0.75, 0.9, 1.0), "mato": Color(0.16, 0.38, 0.16),
		"flor": Color(0.95, 0.8, 0.3), "parede": Color(0.88, 0.78, 0.58),
		"telhado": Color(0.7, 0.3, 0.22), "janela": Color(0.6, 0.8, 1.0),
		"castelo": Color(0.75, 0.72, 0.70), "castelo_telhado": Color(0.45, 0.25, 0.45),
		"bandeira": Color(0.95, 0.3, 0.3), "estrelas": false,
		"confete": false, "mercado": false, "passaros": true,
	},
	"noite": {
		"ceu_topo": Color(0.04, 0.04, 0.16), "ceu_base": Color(0.28, 0.16, 0.42),
		"sol": Color(0.95, 0.95, 0.8), "nuvem": Color(0.35, 0.32, 0.5),
		"montanha_longe": Color(0.14, 0.12, 0.28), "montanha_perto": Color(0.09, 0.10, 0.22),
		"neve": Color(0.75, 0.78, 0.9), "colina": Color(0.10, 0.14, 0.24),
		"chao": Color(0.07, 0.10, 0.20), "lago": Color(0.12, 0.22, 0.45),
		"lago_brilho": Color(0.85, 0.9, 1.0), "mato": Color(0.06, 0.12, 0.14),
		"flor": Color(0.6, 0.5, 0.9), "parede": Color(0.32, 0.28, 0.42),
		"telhado": Color(0.18, 0.12, 0.30), "janela": Color(1.0, 0.8, 0.35),
		"castelo": Color(0.20, 0.18, 0.32), "castelo_telhado": Color(0.12, 0.10, 0.25),
		"bandeira": Color(0.85, 0.6, 0.2), "estrelas": true,
		"confete": false, "mercado": false, "passaros": false,
	},
	"mercado": {
		"ceu_topo": Color(0.30, 0.62, 0.95), "ceu_base": Color(0.80, 0.93, 1.0),
		"sol": Color(1.0, 0.92, 0.55), "nuvem": Color(1, 1, 1),
		"montanha_longe": Color(0.50, 0.62, 0.72), "montanha_perto": Color(0.36, 0.52, 0.40),
		"neve": Color(1, 1, 1), "colina": Color(0.40, 0.60, 0.32),
		"chao": Color(0.42, 0.55, 0.30), "lago": Color(0.25, 0.55, 0.85),
		"lago_brilho": Color(0.75, 0.9, 1.0), "mato": Color(0.20, 0.42, 0.18),
		"flor": Color(0.95, 0.5, 0.6), "parede": Color(0.92, 0.82, 0.62),
		"telhado": Color(0.72, 0.32, 0.22), "janela": Color(0.6, 0.8, 1.0),
		"castelo": Color(0.78, 0.75, 0.72), "castelo_telhado": Color(0.48, 0.28, 0.48),
		"bandeira": Color(0.95, 0.3, 0.3), "estrelas": false,
		"confete": false, "mercado": true, "passaros": true,
	},
	"dourado": {
		"ceu_topo": Color(0.55, 0.65, 0.95), "ceu_base": Color(1.0, 0.85, 0.45),
		"sol": Color(1.0, 0.95, 0.6), "nuvem": Color(1.0, 0.95, 0.85),
		"montanha_longe": Color(0.55, 0.62, 0.40), "montanha_perto": Color(0.38, 0.55, 0.28),
		"neve": Color(1, 1, 1), "colina": Color(0.42, 0.55, 0.28),
		"chao": Color(0.30, 0.48, 0.22), "lago": Color(0.30, 0.60, 0.85),
		"lago_brilho": Color(1.0, 0.95, 0.6), "mato": Color(0.18, 0.38, 0.15),
		"flor": Color(1.0, 0.75, 0.3), "parede": Color(0.92, 0.82, 0.62),
		"telhado": Color(0.78, 0.38, 0.20), "janela": Color(1.0, 0.9, 0.5),
		"castelo": Color(0.80, 0.74, 0.60), "castelo_telhado": Color(0.55, 0.25, 0.35),
		"bandeira": Color(1.0, 0.8, 0.2), "estrelas": false,
		"confete": true, "mercado": false, "passaros": true,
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
	# Céu em gradiente (32 faixas).
	var faixas := 32
	for i in range(faixas):
		var t := float(i) / float(faixas - 1)
		var cor: Color = _paleta["ceu_topo"].lerp(_paleta["ceu_base"], t)
		draw_rect(Rect2(0, i * BASE.y / faixas, BASE.x, BASE.y / faixas + 1), cor)
	# Estrelas (só no tema noite) e lua/sol com brilho.
	if _paleta["estrelas"]:
		_estrelas()
		_lua()
	else:
		_sol()
	_nuvens()
	if _paleta["passaros"]:
		_passaros()
	_montanhas()
	# Colinas e chão.
	draw_circle(Vector2(180, 720), 340, _paleta["colina"])
	draw_circle(Vector2(700, 740), 380, _paleta["colina"])
	draw_circle(Vector2(1050, 720), 300, _paleta["colina"])
	draw_rect(Rect2(0, 540, BASE.x, BASE.y - 540), _paleta["chao"])
	# Castelo ao longe, sobre a colina da direita.
	_castelo(Vector2(905, 468))
	# Lago no canto inferior esquerdo, com brilhos.
	_lago()
	# Caminho de terra do pé da tela até a vila.
	_caminho()
	# Vilazinha na linha do horizonte (e barracas no tema mercado).
	_desenhar_vila()
	if _paleta["mercado"]:
		_barraca(Vector2(120, 560), Color(0.9, 0.35, 0.3), Color(1, 1, 1))
		_barraca(Vector2(880, 560), Color(0.3, 0.55, 0.9), Color(1.0, 0.9, 0.5))
	# Árvores: pinheiros e copas redondas nas bordas.
	_arvores()
	# Confete e fogos (vitória) ou bandeirolas (mercado).
	if _paleta["confete"]:
		_confete()
		_fogos()
		_bandeirolas()
	elif _paleta["mercado"]:
		_bandeirolas()
	# Matinhos e flores no chão.
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261206 + abs(tema.hash())
	for i in range(60):
		var p := Vector2(rng.randf_range(15, BASE.x - 15), rng.randf_range(545, 640))
		if rng.randf() < 0.65:
			_tufo(p, _paleta["mato"], rng.randf_range(0.8, 1.4))
		else:
			_flor(p, _paleta["flor"], rng.randf_range(0.8, 1.2))


func _estrelas() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	for i in range(90):
		var p := Vector2(rng.randf_range(10, BASE.x - 10), rng.randf_range(10, 320))
		var r := rng.randf_range(1.0, 2.5)
		draw_circle(p, r, Color(1, 1, 1, rng.randf_range(0.5, 1.0)))
	# Algumas estrelas de 4 pontas (brilho em cruz).
	for i in range(8):
		var p := Vector2(rng.randf_range(40, BASE.x - 40), rng.randf_range(30, 260))
		var s := rng.randf_range(4.0, 8.0)
		draw_line(p + Vector2(-s, 0), p + Vector2(s, 0), Color(1, 1, 1, 0.9), 1.5)
		draw_line(p + Vector2(0, -s), p + Vector2(0, s), Color(1, 1, 1, 0.9), 1.5)


func _sol() -> void:
	var sol_pos := Vector2(980, 110)
	draw_circle(sol_pos, 70, Color(_paleta["sol"].r, _paleta["sol"].g, _paleta["sol"].b, 0.22))
	draw_circle(sol_pos, 52, Color(_paleta["sol"].r, _paleta["sol"].g, _paleta["sol"].b, 0.35))
	draw_circle(sol_pos, 40, _paleta["sol"])
	# Raios curtos ao redor do sol.
	for k in range(8):
		var ang := TAU * k / 8.0 + 0.3
		var a := sol_pos + Vector2(cos(ang), sin(ang)) * 48
		var b := sol_pos + Vector2(cos(ang), sin(ang)) * 60
		draw_line(a, b, Color(_paleta["sol"].r, _paleta["sol"].g, _paleta["sol"].b, 0.7), 3.0)


func _lua() -> void:
	var lua_pos := Vector2(980, 110)
	draw_circle(lua_pos, 58, Color(0.9, 0.9, 0.8, 0.18))
	draw_circle(lua_pos, 40, _paleta["sol"])
	# Crateras da lua.
	draw_circle(lua_pos + Vector2(-12, -8), 7, Color(0.8, 0.8, 0.7))
	draw_circle(lua_pos + Vector2(10, 6), 5, Color(0.8, 0.8, 0.7))
	draw_circle(lua_pos + Vector2(4, -16), 4, Color(0.82, 0.82, 0.72))


func _nuvens() -> void:
	# Nuvens fofas: 3 círculos juntos, com a base reta.
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242 + abs(tema.hash())
	var nuvens := [Vector2(180, 90), Vector2(480, 60), Vector2(760, 100), Vector2(150, 190), Vector2(620, 170)]
	for i in range(nuvens.size()):
		var c: Vector2 = nuvens[i]
		var s := 0.8 + rng.randf() * 0.5
		var cor: Color = _paleta["nuvem"]
		draw_circle(c + Vector2(-26, 6) * s, 18 * s, Color(cor.r, cor.g, cor.b, 0.85))
		draw_circle(c + Vector2(0, -4) * s, 24 * s, Color(cor.r, cor.g, cor.b, 0.9))
		draw_circle(c + Vector2(26, 6) * s, 18 * s, Color(cor.r, cor.g, cor.b, 0.85))
		draw_rect(Rect2(c.x - 44 * s, c.y + 4 * s, 88 * s, 16 * s), Color(cor.r, cor.g, cor.b, 0.85))


func _passaros() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for i in range(6):
		var p := Vector2(rng.randf_range(80, 1000), rng.randf_range(60, 220))
		var s := rng.randf_range(5.0, 9.0)
		var cor := Color(0.15, 0.12, 0.18, 0.8)
		draw_line(p + Vector2(-s, -s * 0.5), p, cor, 2.0)
		draw_line(p, p + Vector2(s, -s * 0.5), cor, 2.0)


func _montanhas() -> void:
	# Duas fileiras de montanhas; as de trás têm neve no pico.
	var picos_longe := [Vector2(0, 470), Vector2(140, 330), Vector2(300, 460),
		Vector2(430, 350), Vector2(580, 470), Vector2(760, 320), Vector2(940, 460),
		Vector2(1080, 360), Vector2(1152, 460)]
	draw_colored_polygon(PackedVector2Array([Vector2(0, 540)] + picos_longe + [Vector2(1152, 540)]), _paleta["montanha_longe"])
	for pico in [Vector2(140, 330), Vector2(430, 350), Vector2(760, 320), Vector2(1080, 360)]:
		draw_colored_polygon(PackedVector2Array([
			pico, pico + Vector2(-26, 34), pico + Vector2(26, 34)]), _paleta["neve"])
	var picos_perto := [Vector2(0, 520), Vector2(220, 420), Vector2(420, 520),
		Vector2(660, 430), Vector2(880, 520), Vector2(1152, 440), Vector2(1152, 540)]
	draw_colored_polygon(PackedVector2Array([Vector2(0, 540)] + picos_perto + [Vector2(1152, 540)]), _paleta["montanha_perto"])


func _castelo(base: Vector2) -> void:
	# Castelo distante com 3 torres, bandeiras e janelas acesas.
	var cor: Color = _paleta["castelo"]
	var telhado: Color = _paleta["castelo_telhado"]
	var jan: Color = _paleta["janela"]
	# Corpo principal.
	draw_rect(Rect2(base.x - 70, base.y - 60, 140, 60), cor)
	# Ameias do corpo.
	for i in range(5):
		draw_rect(Rect2(base.x - 70 + i * 30, base.y - 70, 16, 12), cor)
	# Torres laterais e central (mais alta).
	for tx in [-62.0, 42.0]:
		draw_rect(Rect2(base.x + tx, base.y - 95, 30, 95), cor)
		draw_colored_polygon(PackedVector2Array([
			Vector2(base.x + tx - 5, base.y - 95), Vector2(base.x + tx + 15, base.y - 128),
			Vector2(base.x + tx + 35, base.y - 95)]), telhado)
		_bandeira(Vector2(base.x + tx + 15, base.y - 128))
	draw_rect(Rect2(base.x - 18, base.y - 118, 36, 118), cor)
	draw_colored_polygon(PackedVector2Array([
		Vector2(base.x - 24, base.y - 118), Vector2(base.x, base.y - 156),
		Vector2(base.x + 24, base.y - 118)]), telhado)
	_bandeira(Vector2(base.x, base.y - 156))
	# Janelas acesas.
	for wx in [-52.0, -8.0, 36.0]:
		draw_rect(Rect2(base.x + wx, base.y - 48, 10, 16), jan)
	draw_rect(Rect2(base.x - 5, base.y - 100, 10, 16), jan)
	# Porta do castelo.
	draw_rect(Rect2(base.x - 12, base.y - 26, 24, 26), Color(0.25, 0.16, 0.12))


func _bandeira(topo: Vector2) -> void:
	draw_line(topo, topo + Vector2(0, -18), Color(0.3, 0.22, 0.16), 2.0)
	draw_colored_polygon(PackedVector2Array([
		topo + Vector2(0, -18), topo + Vector2(20, -13), topo + Vector2(0, -8)]),
		_paleta["bandeira"])


func _lago() -> void:
	# Lago oval no canto inferior esquerdo, com brilhos do céu.
	var c := Vector2(170, 606)
	_desenhar_elipse(c, 250, 34, _paleta["lago"])
	_desenhar_elipse(c + Vector2(0, -4), 220, 26, _paleta["lago"].lightened(0.12))
	for i in range(5):
		var y := 592.0 + i * 7.0
		var comp := 200.0 - i * 26.0
		draw_line(Vector2(c.x - comp, y), Vector2(c.x + comp, y),
			Color(_paleta["lago_brilho"].r, _paleta["lago_brilho"].g, _paleta["lago_brilho"].b, 0.55), 2.0)


func _desenhar_elipse(centro: Vector2, rx: float, ry: float, cor: Color) -> void:
	var pts := PackedVector2Array()
	for k in range(33):
		var ang := TAU * k / 32.0
		pts.append(centro + Vector2(cos(ang) * rx, sin(ang) * ry))
	draw_colored_polygon(pts, cor)


func _caminho() -> void:
	# Caminho de terra claro, do pé da tela até a vila.
	var pts := PackedVector2Array()
	for i in range(13):
		var t := float(i) / 12.0
		var y := 648.0 - t * 108.0
		var x := 576.0 + sin(t * 2.2) * 26.0
		pts.append(Vector2(x - 26 + t * 8, y))
	for i in range(12, -1, -1):
		var t := float(i) / 12.0
		var y := 648.0 - t * 108.0
		var x := 576.0 + sin(t * 2.2) * 26.0
		pts.append(Vector2(x + 26 - t * 8, y))
	draw_colored_polygon(pts, Color(0.85, 0.72, 0.50))
	# Pedrinhas no caminho.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5151
	for i in range(12):
		var t := rng.randf()
		var p := Vector2(576.0 + sin(t * 2.2) * 26.0 + rng.randf_range(-14, 14), 648.0 - t * 104.0)
		draw_circle(p, 3.0, Color(0.7, 0.58, 0.42))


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


func _barraca(pos: Vector2, cor_toldo: Color, cor_toldo2: Color) -> void:
	# Barraca de mercado: balcão, toldo listrado e frutas.
	draw_rect(Rect2(pos.x - 4, pos.y - 52, 8, 52), Color(0.4, 0.26, 0.14))
	draw_rect(Rect2(pos.x + 108, pos.y - 52, 8, 52), Color(0.4, 0.26, 0.14))
	draw_rect(Rect2(pos.x - 14, pos.y - 14, 140, 34), Color(0.55, 0.38, 0.2))
	draw_rect(Rect2(pos.x - 14, pos.y - 14, 140, 8), Color(0.65, 0.46, 0.26))
	# Toldo listrado.
	for i in range(6):
		var c := cor_toldo if i % 2 == 0 else cor_toldo2
		draw_colored_polygon(PackedVector2Array([
			Vector2(pos.x - 18 + i * 24, pos.y - 52), Vector2(pos.x + 6 + i * 24, pos.y - 52),
			Vector2(pos.x + 2 + i * 24, pos.y - 30), Vector2(pos.x - 22 + i * 24, pos.y - 30)]), c)
	# Frutinhas no balcão.
	var frutas := [Color(0.9, 0.2, 0.2), Color(1.0, 0.7, 0.2), Color(0.5, 0.8, 0.3), Color(0.7, 0.3, 0.8)]
	for i in range(10):
		draw_circle(pos + Vector2(4 + i * 12, -22 - (i % 3) * 5), 5, frutas[i % frutas.size()])


func _arvores() -> void:
	# Pinheiros nas bordas e árvores de copa redonda perto da vila.
	var rng := RandomNumberGenerator.new()
	rng.seed = 31337 + abs(tema.hash())
	var pinheiros := [Vector2(40, 545), Vector2(1120, 540), Vector2(60, 620), Vector2(1100, 625), Vector2(430, 552)]
	for p in pinheiros:
		_pinheiro(p, rng.randf_range(0.8, 1.2))
	var redondas := [Vector2(230, 548), Vector2(680, 550), Vector2(1010, 552), Vector2(350, 625), Vector2(830, 628)]
	for p in redondas:
		_arvore_redonda(p, rng.randf_range(0.8, 1.15))


func _pinheiro(base: Vector2, esc: float) -> void:
	var verde := Color(0.14, 0.35, 0.16)
	var verde_claro := Color(0.20, 0.45, 0.20)
	draw_rect(Rect2(base.x - 4 * esc, base.y - 14 * esc, 8 * esc, 14 * esc), Color(0.35, 0.22, 0.12))
	for i in range(3):
		var y := base.y - (14 + i * 20) * esc
		var meia := (34 - i * 8) * esc
		draw_colored_polygon(PackedVector2Array([
			Vector2(base.x - meia, y + 22 * esc), Vector2(base.x, y),
			Vector2(base.x + meia, y + 22 * esc)]),
			verde if i % 2 == 0 else verde_claro)


func _arvore_redonda(base: Vector2, esc: float) -> void:
	draw_rect(Rect2(base.x - 4 * esc, base.y - 22 * esc, 8 * esc, 22 * esc), Color(0.35, 0.22, 0.12))
	draw_circle(base + Vector2(0, -34) * esc, 22 * esc, Color(0.20, 0.45, 0.20))
	draw_circle(base + Vector2(-16, -24) * esc, 15 * esc, Color(0.26, 0.52, 0.24))
	draw_circle(base + Vector2(16, -24) * esc, 15 * esc, Color(0.16, 0.40, 0.18))
	draw_circle(base + Vector2(-8, -44) * esc, 6 * esc, Color(0.35, 0.62, 0.30))


func _confete() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 606
	var cores := [Color(1.0, 0.4, 0.5), Color(1.0, 0.85, 0.3), Color(0.4, 0.7, 1.0),
		Color(0.5, 0.9, 0.4), Color(0.8, 0.5, 1.0), Color(1.0, 0.6, 0.2)]
	for i in range(70):
		var p := Vector2(rng.randf_range(10, BASE.x - 10), rng.randf_range(10, 420))
		var c: Color = cores[rng.randi() % cores.size()]
		if rng.randf() < 0.5:
			draw_circle(p, rng.randf_range(2.0, 4.0), c)
		else:
			draw_rect(Rect2(p, Vector2(5, 3)), c)


func _fogos() -> void:
	# 3 estouros de fogos de artifício no céu.
	var centros := [Vector2(220, 150), Vector2(920, 130), Vector2(560, 90)]
	var cores := [Color(1.0, 0.5, 0.6), Color(0.6, 0.8, 1.0), Color(1.0, 0.85, 0.4)]
	for i in range(centros.size()):
		var c: Vector2 = centros[i]
		for k in range(10):
			var ang := TAU * k / 10.0
			var fim := c + Vector2(cos(ang), sin(ang)) * 34
			draw_line(c, fim, cores[i], 2.5)
			draw_circle(fim, 3.5, cores[i])
		draw_circle(c, 4, Color(1, 1, 1))


func _bandeirolas() -> void:
	# Fio com bandeirinhas coloridas atravessando o topo da tela.
	var cores := [Color(0.95, 0.3, 0.35), Color(1.0, 0.8, 0.25), Color(0.35, 0.65, 0.95),
		Color(0.45, 0.85, 0.4), Color(0.75, 0.45, 0.95)]
	var y0 := 26.0
	var y1 := 66.0
	for x in range(0, 1152, 48):
		var t := float(x) / 1152.0
		var y := y0 + sin(t * PI) * (y1 - y0)
		var y_prox := y0 + sin((float(x + 48) / 1152.0) * PI) * (y1 - y0)
		draw_line(Vector2(x, y), Vector2(x + 48, y_prox), Color(0.25, 0.18, 0.12), 2.0)
		var cor: Color = cores[(x / 48) % cores.size()]
		var meio := Vector2(x + 24, (y + y_prox) / 2.0)
		draw_colored_polygon(PackedVector2Array([
			meio + Vector2(-11, 0), meio + Vector2(11, 0), meio + Vector2(0, 18)]), cor)


func _tufo(pos: Vector2, cor: Color, esc: float) -> void:
	for k in range(5):
		var ang := -PI / 2.0 + (k - 2) * 0.35
		var ponta := pos + Vector2(cos(ang), sin(ang)) * 12.0 * esc
		draw_line(pos, ponta, cor, 2.0)


## Ajusta um TextureRect com a imagem do menu para cobrir a tela toda
## sem faixas e sem distorcer, alinhado no TOPO. Mantido para
## compatibilidade (nenhuma tela usa mais a imagem fundo_menu.jpg).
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
