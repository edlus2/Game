extends RefCounted
## Ícones desenhados por código para os botões do Alice (luta e bolsa).
## Gera ImageTexture sem depender de arquivos externos nem de emoji
## (a fonte do Godot pode não ter os glifos). Uso:
##   const Icones := preload("res://icones.gd")
##   $BtnAtacar.icon = Icones.espada(64)
## Os desenhos são feitos numa grade 64x64 e reduzidos com vizinho
## mais próximo quando outro tamanho é pedido, para não borrar.

const PRATA := Color(0.88, 0.88, 0.93)
const PRATA_ESCURO := Color(0.6, 0.62, 0.68)
const OURO := Color(0.95, 0.8, 0.3)
const MARROM := Color(0.5, 0.32, 0.16)
const MARROM_ESCURO := Color(0.3, 0.19, 0.09)
const AZUL_ESCUDO := Color(0.3, 0.5, 0.9)
const AZUL_CLARO := Color(0.6, 0.75, 1.0)
const BRANCO := Color(0.95, 0.95, 0.95)
const LARANJA := Color(1.0, 0.55, 0.1)
const AMARELO := Color(1.0, 0.85, 0.2)
const VERMELHO := Color(0.85, 0.15, 0.2)
const VIOLETA := Color(0.7, 0.5, 1.0)
const CORTICA := Color(0.6, 0.45, 0.25)


static func _img() -> Image:
	var im := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	im.fill(Color(0, 0, 0, 0))
	return im


static func _ret(im: Image, x0: int, y0: int, x1: int, y1: int, cor: Color) -> void:
	for y in range(maxi(y0, 0), mini(y1, im.get_height() - 1) + 1):
		for x in range(maxi(x0, 0), mini(x1, im.get_width() - 1) + 1):
			im.set_pixel(x, y, cor)


static func _circ(im: Image, cx: int, cy: int, r: int, cor: Color) -> void:
	for y in range(cy - r, cy + r + 1):
		for x in range(cx - r, cx + r + 1):
			if (x - cx) * (x - cx) + (y - cy) * (y - cy) <= r * r:
				if x >= 0 and y >= 0 and x < im.get_width() and y < im.get_height():
					im.set_pixel(x, y, cor)


static func _linha(im: Image, a: Vector2i, b: Vector2i, cor: Color, grossura: int = 3) -> void:
	# Bresenham com espessura (quadradinho em cada passo).
	var dx := absi(b.x - a.x)
	var dy := -absi(b.y - a.y)
	var sx := 1 if a.x < b.x else -1
	var sy := 1 if a.y < b.y else -1
	var erro := dx + dy
	var p := a
	var metade := grossura / 2
	while true:
		_ret(im, p.x - metade, p.y - metade, p.x + metade, p.y + metade, cor)
		if p == b:
			break
		var e2 := 2 * erro
		if e2 >= dy:
			erro += dy
			p.x += sx
		if e2 <= dx:
			erro += dx
			p.y += sy


static func _tri(im: Image, a: Vector2i, b: Vector2i, c: Vector2i, cor: Color) -> void:
	# Preenche o triângulo por coordenadas baricêntricas.
	var minx := mini(a.x, mini(b.x, c.x))
	var maxx := maxi(a.x, maxi(b.x, c.x))
	var miny := mini(a.y, mini(b.y, c.y))
	var maxy := maxi(a.y, maxi(b.y, c.y))
	var d := float((b.y - c.y) * (a.x - c.x) + (c.x - b.x) * (a.y - c.y))
	if d == 0.0:
		return
	for y in range(miny, maxy + 1):
		for x in range(minx, maxx + 1):
			var w0 := float((b.y - c.y) * (x - c.x) + (c.x - b.x) * (y - c.y)) / d
			var w1 := float((c.y - a.y) * (x - c.x) + (a.x - c.x) * (y - c.y)) / d
			var w2 := 1.0 - w0 - w1
			if w0 >= 0.0 and w1 >= 0.0 and w2 >= 0.0:
				if x >= 0 and y >= 0 and x < im.get_width() and y < im.get_height():
					im.set_pixel(x, y, cor)


static func _poligono(im: Image, pontos: Array, cor: Color) -> void:
	# Preenche polígono convexo por varredura de linhas.
	var miny := 1000000
	var maxy := -1000000
	for p in pontos:
		miny = mini(miny, p.y)
		maxy = maxi(maxy, p.y)
	for y in range(miny, maxy + 1):
		var xs: Array[float] = []
		for i in range(pontos.size()):
			var a: Vector2i = pontos[i]
			var b: Vector2i = pontos[(i + 1) % pontos.size()]
			if (a.y <= y and b.y > y) or (b.y <= y and a.y > y):
				var t := float(y - a.y) / float(b.y - a.y)
				xs.append(a.x + t * (b.x - a.x))
		xs.sort()
		for k in range(0, xs.size() - 1, 2):
			_ret(im, int(xs[k]), y, int(xs[k + 1]), y, cor)


static func _tex(im: Image, tam: int) -> ImageTexture:
	if tam != 64:
		im.resize(tam, tam, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(im)


## Espada na diagonal (lâmina para cima e para a direita).
static func espada(tam: int = 64) -> ImageTexture:
	var im := _img()
	_linha(im, Vector2i(16, 48), Vector2i(50, 14), PRATA, 7)
	_tri(im, Vector2i(45, 13), Vector2i(51, 19), Vector2i(58, 6), PRATA)
	_linha(im, Vector2i(18, 34), Vector2i(30, 46), OURO, 5)
	_linha(im, Vector2i(24, 40), Vector2i(12, 52), MARROM, 6)
	_circ(im, 11, 53, 3, OURO)
	return _tex(im, tam)


## Escudo com borda dourada e tachão no meio.
static func escudo(tam: int = 64) -> ImageTexture:
	var im := _img()
	_poligono(im, [Vector2i(14, 8), Vector2i(50, 8), Vector2i(50, 30), Vector2i(32, 56), Vector2i(14, 30)], OURO)
	_poligono(im, [Vector2i(18, 12), Vector2i(46, 12), Vector2i(46, 29), Vector2i(32, 51), Vector2i(18, 29)], AZUL_ESCUDO)
	_linha(im, Vector2i(32, 14), Vector2i(32, 48), AZUL_CLARO, 3)
	_circ(im, 32, 26, 5, OURO)
	return _tex(im, tam)


## Bota correndo (linhas de movimento atrás) — fugir.
static func bota(tam: int = 64) -> ImageTexture:
	var im := _img()
	_linha(im, Vector2i(6, 18), Vector2i(18, 18), BRANCO, 3)
	_linha(im, Vector2i(6, 28), Vector2i(16, 28), BRANCO, 3)
	_linha(im, Vector2i(6, 38), Vector2i(18, 38), BRANCO, 3)
	_ret(im, 28, 6, 42, 36, MARROM)
	_ret(im, 27, 8, 43, 13, MARROM_ESCURO)
	_poligono(im, [Vector2i(28, 34), Vector2i(50, 34), Vector2i(56, 40), Vector2i(56, 48), Vector2i(24, 48), Vector2i(24, 34)], MARROM)
	_ret(im, 24, 48, 56, 52, MARROM_ESCURO)
	return _tex(im, tam)


## Frasco de poção com rolha (líquido na cor pedida: vermelho = HP, azul = MP).
static func pocao(tam: int = 64, liquido: Color = VERMELHO) -> ImageTexture:
	var im := _img()
	_ret(im, 27, 4, 37, 10, CORTICA)
	_ret(im, 28, 10, 36, 26, liquido.darkened(0.3))
	_circ(im, 32, 40, 15, liquido)
	_circ(im, 26, 33, 3, Color(1, 1, 1, 0.75))
	return _tex(im, tam)


## Chama (bola de fogo).
static func fogo(tam: int = 64) -> ImageTexture:
	var im := _img()
	_circ(im, 32, 42, 15, LARANJA)
	_tri(im, Vector2i(20, 42), Vector2i(44, 42), Vector2i(32, 8), LARANJA)
	_circ(im, 32, 46, 8, AMARELO)
	_tri(im, Vector2i(26, 46), Vector2i(38, 46), Vector2i(32, 26), AMARELO)
	return _tex(im, tam)


## Estrela de 4 pontas (magia).
static func magia(tam: int = 64) -> ImageTexture:
	var im := _img()
	_poligono(im, [Vector2i(32, 6), Vector2i(38, 26), Vector2i(58, 32), Vector2i(38, 38), Vector2i(32, 58), Vector2i(26, 38), Vector2i(6, 32), Vector2i(26, 26)], VIOLETA)
	_circ(im, 32, 32, 4, BRANCO)
	return _tex(im, tam)


## Seta para a esquerda (voltar).
static func voltar(tam: int = 64) -> ImageTexture:
	var im := _img()
	_ret(im, 24, 28, 54, 36, BRANCO)
	_tri(im, Vector2i(8, 32), Vector2i(24, 20), Vector2i(24, 44), BRANCO)
	return _tex(im, tam)


## Mochila/bolsa (botão BOLSA do mapa).
static func mochila(tam: int = 64) -> ImageTexture:
	var im := _img()
	_ret(im, 28, 10, 36, 18, MARROM_ESCURO)
	_ret(im, 16, 18, 48, 56, MARROM)
	_ret(im, 16, 18, 48, 32, MARROM_ESCURO)
	_ret(im, 22, 20, 24, 30, MARROM)
	_ret(im, 40, 20, 42, 30, MARROM)
	_ret(im, 24, 38, 40, 52, Color(0.78, 0.62, 0.38))
	_circ(im, 32, 42, 2, MARROM_ESCURO)
	return _tex(im, tam)
