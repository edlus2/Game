class_name Desenhos
## Desenho por código do herói e dos inimigos, reutilizável nas cenas.
## As funções devem ser chamadas de dentro do _draw() do CanvasItem.

static func elipse(c: CanvasItem, centro: Vector2, rx: float, ry: float, cor: Color) -> void:
	var pontos := PackedVector2Array()
	for i in 28:
		var a := TAU * i / 28.0
		pontos.append(centro + Vector2(cos(a) * rx, sin(a) * ry))
	c.draw_colored_polygon(pontos, cor)

static func heroi(c: CanvasItem, p: Vector2, esc: float, tempo: float) -> void:
	var bob := sin(tempo * 6.0) * 1.5 * esc
	var q := p + Vector2(0, bob)
	elipse(c, q + Vector2(0, 26 * esc), 26 * esc, 8 * esc, Color(0, 0, 0, 0.3))
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(q.x, q.y - 66 * esc), Vector2(q.x - 28 * esc, q.y + 22 * esc),
		Vector2(q.x + 28 * esc, q.y + 22 * esc)]), Color(0.16, 0.20, 0.38))
	c.draw_circle(q + Vector2(0, -70 * esc), 18 * esc, Color(0.13, 0.16, 0.30))
	c.draw_circle(q + Vector2(-6 * esc, -70 * esc), 3.2, Color(0.55, 0.85, 0.85))
	c.draw_circle(q + Vector2(6 * esc, -70 * esc), 3.2, Color(0.55, 0.85, 0.85))
	c.draw_line(q + Vector2(22 * esc, -34 * esc), q + Vector2(44 * esc, -62 * esc),
		Color(0.8, 0.85, 0.9), 5.0 * esc)
	c.draw_line(q + Vector2(22 * esc, -34 * esc), q + Vector2(14 * esc, -26 * esc),
		Color(0.55, 0.42, 0.2), 5.0 * esc)

static func inimigo(c: CanvasItem, p: Vector2, tipo: String, esc: float, tempo: float) -> void:
	var dados: Dictionary = Estado.INIMIGOS[tipo]
	var cor: Color = dados["cor"]
	var bob := sin(tempo * 4.0 + p.x) * 2.0 * esc
	var q := p + Vector2(0, bob)
	elipse(c, q + Vector2(0, 26 * esc), 28 * esc, 8 * esc, Color(0, 0, 0, 0.3))
	match tipo:
		"lobo":
			elipse(c, q, 36 * esc, 20 * esc, cor)
			c.draw_circle(q + Vector2(30 * esc, -10 * esc), 14 * esc, cor)
			c.draw_colored_polygon(PackedVector2Array([
				q + Vector2(22 * esc, -20 * esc), q + Vector2(28 * esc, -34 * esc),
				q + Vector2(36 * esc, -18 * esc)]), cor)
			c.draw_circle(q + Vector2(33 * esc, -12 * esc), 3.2, Color(0.95, 0.2, 0.15))
			c.draw_line(q + Vector2(-32 * esc, 0), q + Vector2(-50 * esc, -14 * esc), cor, 5.0 * esc)
		"morto":
			c.draw_rect(Rect2(q - Vector2(16 * esc, 14 * esc), Vector2(32 * esc, 46 * esc)), cor)
			c.draw_circle(q + Vector2(0, -26 * esc), 16 * esc, Color(0.55, 0.68, 0.5))
			c.draw_circle(q + Vector2(-6 * esc, -28 * esc), 3.2, Color(0.95, 0.2, 0.15))
			c.draw_circle(q + Vector2(6 * esc, -28 * esc), 3.2, Color(0.95, 0.2, 0.15))
			c.draw_line(q + Vector2(-16 * esc, 0), q + Vector2(-32 * esc, 10 * esc), cor, 5.0 * esc)
			c.draw_line(q + Vector2(16 * esc, 0), q + Vector2(32 * esc, 10 * esc), cor, 5.0 * esc)
		"aranha":
			c.draw_circle(q, 24 * esc, cor)
			for k in 4:
				var ang := -2.4 + k * 0.5
				c.draw_line(q, q + Vector2(cos(ang), sin(ang)) * 44 * esc, cor, 3.5 * esc)
				c.draw_line(q, q + Vector2(cos(-ang), sin(-ang)) * 44 * esc, cor, 3.5 * esc)
			c.draw_circle(q + Vector2(-8 * esc, -5 * esc), 4, Color(0.95, 0.2, 0.15))
			c.draw_circle(q + Vector2(8 * esc, -5 * esc), 4, Color(0.95, 0.2, 0.15))
		"cultista":
			c.draw_colored_polygon(PackedVector2Array([
				Vector2(q.x, q.y - 72 * esc), Vector2(q.x - 26 * esc, q.y + 26 * esc),
				Vector2(q.x + 26 * esc, q.y + 26 * esc)]), cor)
			c.draw_circle(q + Vector2(0, -72 * esc), 16 * esc, cor)
			c.draw_circle(q + Vector2(-6 * esc, -74 * esc), 3.2, Color(0.7, 0.9, 1.0))
			c.draw_circle(q + Vector2(6 * esc, -74 * esc), 3.2, Color(0.7, 0.9, 1.0))
			c.draw_circle(q + Vector2(26 * esc, -10 * esc), 5, Color(0.6, 0.9, 1.0, 0.9))
		"chefe":
			c.draw_colored_polygon(PackedVector2Array([
				Vector2(q.x, q.y - 96 * esc), Vector2(q.x - 42 * esc, q.y + 30 * esc),
				Vector2(q.x + 42 * esc, q.y + 30 * esc)]), cor)
			c.draw_circle(q + Vector2(0, -102 * esc), 24 * esc, Color(0.35, 0.08, 0.10))
			c.draw_colored_polygon(PackedVector2Array([
				q + Vector2(-20 * esc, -112 * esc), q + Vector2(-42 * esc, -146 * esc),
				q + Vector2(-10 * esc, -118 * esc)]), Color(0.75, 0.65, 0.35))
			c.draw_colored_polygon(PackedVector2Array([
				q + Vector2(20 * esc, -112 * esc), q + Vector2(42 * esc, -146 * esc),
				q + Vector2(10 * esc, -118 * esc)]), Color(0.75, 0.65, 0.35))
			c.draw_circle(q + Vector2(-9 * esc, -104 * esc), 4.5, Color(1.0, 0.5, 0.2))
			c.draw_circle(q + Vector2(9 * esc, -104 * esc), 4.5, Color(1.0, 0.5, 0.2))
			c.draw_line(q + Vector2(26 * esc, -24 * esc), q + Vector2(44 * esc, -62 * esc),
				Color(0.8, 0.85, 0.9), 7.0 * esc)
