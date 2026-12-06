extends Control

## Ícone desenhado por código para a casa do tabuleiro.
## tipo: "espada" (luta), "bau", "coracao" (cura), "pocao",
## "estrela" (surpresa), "coroa" (chefe), "seta" (saída),
## "casa" (vila), "loja", "portal", "portal_final".
## O número da casa fica no Label da casa, acima do ícone.

var tipo: String = "espada":
	set(v):
		tipo = v
		queue_redraw()

func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	# Centro do ícone (um pouco abaixo do número da casa).
	var c := Vector2(size.x * 0.5, size.y * 0.60)
	var branco := Color(1, 1, 1)
	match tipo:
		"espada":
			# Duas espadas cruzadas.
			draw_line(c + Vector2(-11, 11), c + Vector2(11, -11), branco, 3.5)
			draw_line(c + Vector2(11, 11), c + Vector2(-11, -11), branco, 3.5)
			draw_line(c + Vector2(-13, 7), c + Vector2(-7, 13), branco, 3.0)
			draw_line(c + Vector2(13, 7), c + Vector2(7, 13), branco, 3.0)
		"bau":
			# Baú com tampa e fecho.
			draw_rect(Rect2(c + Vector2(-11, -1), Vector2(22, 13)), branco)
			draw_rect(Rect2(c + Vector2(-11, -6), Vector2(22, 6)), branco)
			draw_rect(Rect2(c + Vector2(-2, -1), Vector2(4, 7)), Color(0.35, 0.22, 0.08))
		"coracao":
			draw_circle(c + Vector2(-5, -4), 5.5, branco)
			draw_circle(c + Vector2(5, -4), 5.5, branco)
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(-10, -2), c + Vector2(10, -2), c + Vector2(0, 12),
			]), branco)
		"pocao":
			# Frasco com gargalo.
			draw_rect(Rect2(c + Vector2(-3, -13), Vector2(6, 7)), branco)
			draw_circle(c + Vector2(0, 4), 8.0, branco)
			draw_circle(c + Vector2(-2, 5), 2.5, Color(0.55, 0.40, 0.90))
		"estrela":
			draw_colored_polygon(_estrela(c, 13.0, 5.5), branco)
		"coroa":
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(-11, 11), c + Vector2(-11, -4), c + Vector2(-5, 3),
				c + Vector2(0, -10), c + Vector2(5, 3), c + Vector2(11, -4),
				c + Vector2(11, 11),
			]), branco)
		"seta":
			# Seta para a esquerda (saída de volta ao mapa central).
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(-12, 0), c + Vector2(-2, -8), c + Vector2(-2, -3),
				c + Vector2(12, -3), c + Vector2(12, 3), c + Vector2(-2, 3),
				c + Vector2(-2, 8),
			]), branco)
		"casa":
			# Casinha da vila.
			draw_rect(Rect2(c + Vector2(-9, -1), Vector2(18, 13)), branco)
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(-12, 0), c + Vector2(12, 0), c + Vector2(0, -12),
			]), branco)
		"loja":
			# Toldo da loja + balcão.
			draw_rect(Rect2(c + Vector2(-12, -9), Vector2(24, 6)), branco)
			draw_line(c + Vector2(-4, -9), c + Vector2(-4, -3), Color(0.15, 0.60, 0.60), 2.0)
			draw_line(c + Vector2(4, -9), c + Vector2(4, -3), Color(0.15, 0.60, 0.60), 2.0)
			draw_rect(Rect2(c + Vector2(-9, 1), Vector2(18, 11)), branco)
		"portal":
			draw_arc(c, 11.0, 0, TAU, 24, branco, 4.0)
			draw_arc(c, 6.0, 0, TAU, 16, branco, 2.5)
		"cadeado":
			# Cadeado da porta trancada: arco em cima e corpo embaixo.
			draw_arc(c + Vector2(0, -2), 7.0, PI, TAU, 16, branco, 3.0)
			draw_rect(Rect2(c + Vector2(-9, -2), Vector2(18, 13)), branco)
			draw_circle(c + Vector2(0, 4), 2.2, Color(0.2, 0.2, 0.3))
		"portal_final":
			draw_arc(c, 12.0, 0, TAU, 24, branco, 4.0)
			draw_colored_polygon(_estrela(c, 6.5, 2.5), branco)


func _estrela(c: Vector2, r_externo: float, r_interno: float) -> PackedVector2Array:
	var pontos := PackedVector2Array()
	for i in range(10):
		var angulo := -PI / 2.0 + i * PI / 5.0
		var raio := r_externo if i % 2 == 0 else r_interno
		pontos.append(c + Vector2(cos(angulo), sin(angulo)) * raio)
	return pontos
