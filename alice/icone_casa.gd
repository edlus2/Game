extends Control

## Sprites das casas do tabuleiro, desenhados por código.
## tipo: "casa" (vila/INÍCIO), "bau", "loja", "portal" (aberto),
## "portal_trancado", "portal_final", "coroa" (chefe), "coracao" (cura),
## "pocao", "estrela" (surpresa), "seta" (saída), "espada" (não usado
## no tabuleiro novo — casa de batalha fica vazia, só o caminho).
## "cadeado" é o desenho antigo de porta trancada (mantido de reserva).
## As casas de batalha não têm ícone: o mundo.gd esconde o nó.
## O número da casa fica no Label da casa, acima do sprite.
##
## textura_png: se preenchido com uma textura (PNG em
## res://img/sprites/), o sprite PNG é desenhado no lugar do desenho
## por código. O mundo.gd prefere o PNG quando o arquivo existe.

var tipo: String = "espada":
	set(v):
		tipo = v
		queue_redraw()

var textura_png: Texture2D = null:
	set(v):
		textura_png = v
		queue_redraw()

func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	# PNG primeiro: se o Edlu colocou o sprite na pasta
	# img/sprites, ele aparece no lugar do desenho por código.
	if textura_png != null:
		draw_texture_rect(textura_png, Rect2(Vector2(-6, -2), Vector2(56, 56)), false)
		return
	# Centro do sprite (um pouco abaixo do número da casa, que fica
	# no topo). O sprite é maior que a casa (44x44) de propósito,
	# como os sprites do mapa de referência.
	var c := Vector2(size.x * 0.5, size.y * 0.62)
	match tipo:
		"espada":
			# Duas espadas cruzadas (reserva — batalha fica vazia).
			var aco := Color(0.85, 0.87, 0.90)
			draw_line(c + Vector2(-11, 11), c + Vector2(11, -11), aco, 3.5)
			draw_line(c + Vector2(11, 11), c + Vector2(-11, -11), aco, 3.5)
			draw_line(c + Vector2(-13, 7), c + Vector2(-7, 13), aco, 3.0)
			draw_line(c + Vector2(13, 7), c + Vector2(7, 13), aco, 3.0)
		"bau":
			# Baú marrom com faixa dourada e cadeado.
			var marrom := Color(0.55, 0.35, 0.15)
			var marrom_escuro := Color(0.42, 0.26, 0.10)
			var dourado := Color(0.95, 0.75, 0.20)
			draw_rect(Rect2(c + Vector2(-14, -2), Vector2(28, 18)), marrom)
			draw_rect(Rect2(c + Vector2(-14, -10), Vector2(28, 8)), marrom_escuro)
			draw_line(c + Vector2(-14, -10), c + Vector2(14, -10), Color(0.65, 0.45, 0.20), 2.0)
			draw_rect(Rect2(c + Vector2(-2, -10), Vector2(4, 26)), dourado)
			draw_rect(Rect2(c + Vector2(-4, -4), Vector2(8, 8)), Color(0.75, 0.55, 0.10))
			draw_circle(c + Vector2(0, 0), 2.0, Color(0.25, 0.15, 0.05))
			draw_rect(Rect2(c + Vector2(-12, 16), Vector2(5, 3)), Color(0.30, 0.18, 0.07))
			draw_rect(Rect2(c + Vector2(7, 16), Vector2(5, 3)), Color(0.30, 0.18, 0.07))
		"coracao":
			var vermelho := Color(0.90, 0.20, 0.25)
			draw_circle(c + Vector2(-5, -4), 5.5, vermelho)
			draw_circle(c + Vector2(5, -4), 5.5, vermelho)
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(-10, -2), c + Vector2(10, -2), c + Vector2(0, 12),
			]), vermelho)
			draw_circle(c + Vector2(-4, -5), 2.0, Color(1, 0.6, 0.65))
		"pocao":
			# Frasco com rolha e líquido roxo.
			draw_rect(Rect2(c + Vector2(-3, -14), Vector2(6, 7)), Color(0.55, 0.35, 0.15))
			draw_circle(c + Vector2(0, 4), 8.0, Color(0.60, 0.40, 0.90))
			draw_circle(c + Vector2(0, 6), 5.0, Color(0.75, 0.55, 1.0))
			draw_circle(c + Vector2(-3, 1), 2.0, Color(1, 1, 1))
		"estrela":
			draw_colored_polygon(_estrela(c, 13.0, 5.5), Color(0.98, 0.85, 0.25))
			draw_colored_polygon(_estrela(c, 7.0, 3.0), Color(1.0, 0.95, 0.60))
		"coroa":
			# Coroa dourada com joias vermelhas.
			var ouro := Color(0.95, 0.75, 0.20)
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(-12, 10), c + Vector2(-12, -2), c + Vector2(-6, 4),
				c + Vector2(0, -10), c + Vector2(6, 4), c + Vector2(12, -2),
				c + Vector2(12, 10),
			]), ouro)
			draw_rect(Rect2(c + Vector2(-12, 10), Vector2(24, 3)), Color(0.80, 0.60, 0.10))
			draw_circle(c + Vector2(-6, 3), 2.0, Color(0.85, 0.15, 0.20))
			draw_circle(c + Vector2(0, -1), 2.0, Color(0.85, 0.15, 0.20))
			draw_circle(c + Vector2(6, 3), 2.0, Color(0.85, 0.15, 0.20))
		"seta":
			# Seta para a esquerda (saída de volta ao mapa central).
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(-12, 0), c + Vector2(-2, -8), c + Vector2(-2, -3),
				c + Vector2(12, -3), c + Vector2(12, 3), c + Vector2(-2, 3),
				c + Vector2(-2, 8),
			]), Color(0.55, 0.65, 0.80))
		"casa":
			# Casinha do INÍCIO: paredes creme, telhado vermelho,
			# chaminé, porta e janelas.
			var creme := Color(0.98, 0.90, 0.75)
			var telhado := Color(0.75, 0.20, 0.15)
			draw_rect(Rect2(c + Vector2(8, -19), Vector2(5, 13)), Color(0.45, 0.42, 0.40))
			draw_rect(Rect2(c + Vector2(-14, -2), Vector2(28, 22)), creme)
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(-18, -2), c + Vector2(18, -2), c + Vector2(0, -20),
			]), telhado)
			draw_rect(Rect2(c + Vector2(-18, -2), Vector2(36, 2)), Color(0.60, 0.15, 0.12))
			draw_rect(Rect2(c + Vector2(-4, 6), Vector2(8, 14)), Color(0.45, 0.28, 0.12))
			draw_circle(c + Vector2(2, 13), 1.2, Color(0.95, 0.75, 0.20))
			draw_rect(Rect2(c + Vector2(-11, 2), Vector2(6, 6)), Color(0.60, 0.80, 1.0))
			draw_rect(Rect2(c + Vector2(5, 2), Vector2(6, 6)), Color(0.60, 0.80, 1.0))
		"loja":
			# Lojinha com toldo listrado vermelho/branco e balcão.
			var vermelho := Color(0.80, 0.20, 0.20)
			var creme := Color(0.98, 0.90, 0.75)
			draw_rect(Rect2(c + Vector2(-13, -6), Vector2(26, 20)), creme)
			for i in range(4):
				var x := -18.0 + i * 9.0
				var cor := vermelho if i % 2 == 0 else Color(1, 1, 1)
				draw_rect(Rect2(c + Vector2(x, -15), Vector2(9, 9)), cor)
			for i in range(4):
				var x := -13.5 + i * 9.0
				draw_circle(c + Vector2(x, -6), 4.5, vermelho if i % 2 == 0 else Color(1, 1, 1))
			draw_rect(Rect2(c + Vector2(-11, 6), Vector2(22, 8)), Color(0.55, 0.35, 0.15))
			draw_rect(Rect2(c + Vector2(-9, -2), Vector2(5, 5)), Color(0.60, 0.80, 1.0))
			draw_rect(Rect2(c + Vector2(4, -2), Vector2(5, 5)), Color(0.60, 0.80, 1.0))
		"portal":
			_desenhar_portal(c, false, Color(0.30, 0.60, 1.0), Color(0.55, 0.80, 1.0), Color(0.85, 0.95, 1.0))
		"portal_trancado":
			# Portal trancado: arco cinza apagado e cadeado dourado.
			_desenhar_portal(c, true, Color(0.20, 0.20, 0.25), Color(0.30, 0.30, 0.35), Color(0.40, 0.40, 0.45))
			draw_arc(c + Vector2(0, 4), 6.0, PI, TAU, 12, Color(0.75, 0.55, 0.10), 3.0)
			draw_rect(Rect2(c + Vector2(-8, 4), Vector2(16, 12)), Color(0.85, 0.65, 0.15))
			draw_circle(c + Vector2(0, 10), 2.2, Color(0.25, 0.15, 0.05))
		"portal_final":
			# Portal Final: redemoinho roxo com estrela dourada.
			_desenhar_portal(c, false, Color(0.55, 0.30, 0.90), Color(0.75, 0.50, 1.0), Color(0.90, 0.75, 1.0))
			draw_colored_polygon(_estrela(c + Vector2(0, -25), 5.0, 2.0), Color(0.95, 0.75, 0.20))
		"cadeado":
			# Cadeado da porta trancada (desenho antigo, de reserva).
			var branco := Color(1, 1, 1)
			draw_arc(c + Vector2(0, -2), 7.0, PI, TAU, 16, branco, 3.0)
			draw_rect(Rect2(c + Vector2(-9, -2), Vector2(18, 13)), branco)
			draw_circle(c + Vector2(0, 4), 2.2, Color(0.2, 0.2, 0.3))


# Arco de pedra com redemoinho brilhante dentro.
# trancado: arco cinza apagado, sem brilho; senão o redemoinho gira
# em azul (ou roxo, no Portal Final).
func _desenhar_portal(c: Vector2, trancado: bool, cor1: Color, cor2: Color, cor3: Color) -> void:
	var pedra := Color(0.55, 0.55, 0.60) if not trancado else Color(0.32, 0.32, 0.38)
	var pedra_escura := Color(0.40, 0.40, 0.45) if not trancado else Color(0.22, 0.22, 0.26)
	# Base e pilares.
	draw_rect(Rect2(c + Vector2(-19, 18), Vector2(38, 4)), pedra_escura)
	draw_rect(Rect2(c + Vector2(-17, -14), Vector2(7, 32)), pedra)
	draw_rect(Rect2(c + Vector2(10, -14), Vector2(7, 32)), pedra)
	draw_rect(Rect2(c + Vector2(-17, -14), Vector2(7, 4)), pedra_escura)
	draw_rect(Rect2(c + Vector2(10, -14), Vector2(7, 4)), pedra_escura)
	# Arco no topo.
	draw_arc(c + Vector2(0, 0), 15.0, PI, TAU, 20, pedra, 7.0)
	draw_rect(Rect2(c + Vector2(-3, -21), Vector2(6, 7)), pedra_escura)
	# Redemoinho dentro do arco (espiral de arcos).
	draw_arc(c + Vector2(0, 2), 10.0, PI * 0.15, PI * 1.35, 16, cor1, 3.0)
	draw_arc(c + Vector2(0, 2), 6.5, PI * 0.6, PI * 1.8, 12, cor2, 2.5)
	draw_arc(c + Vector2(0, 2), 3.0, PI * 1.1, PI * 2.2, 8, cor3, 2.0)
	if not trancado:
		# Faíscas de brilho ao redor.
		draw_circle(c + Vector2(-13, -12), 1.8, Color(1, 1, 1))
		draw_circle(c + Vector2(14, -8), 1.5, cor3)
		draw_circle(c + Vector2(12, 12), 1.8, Color(1, 1, 1))


func _estrela(c: Vector2, r_externo: float, r_interno: float) -> PackedVector2Array:
	var pontos := PackedVector2Array()
	for i in range(10):
		var angulo := -PI / 2.0 + i * PI / 5.0
		var raio := r_externo if i % 2 == 0 else r_interno
		pontos.append(c + Vector2(cos(angulo), sin(angulo)) * raio)
	return pontos
