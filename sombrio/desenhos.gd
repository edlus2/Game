class_name Desenhos
## Desenho por código do herói e dos inimigos, reutilizável nas cenas.
## Agora em pixel art (PixelArt): mapas de pixels, não formas geométricas.
## `pose`: "normal" | "ataque" | "defesa" | "parry".

static func elipse(c: CanvasItem, centro: Vector2, rx: float, ry: float, cor: Color) -> void:
	var pontos := PackedVector2Array()
	for i in 28:
		var a := TAU * i / 28.0
		pontos.append(centro + Vector2(cos(a) * rx, sin(a) * ry))
	c.draw_colored_polygon(pontos, cor)

static func heroi(c: CanvasItem, p: Vector2, esc: float, tempo: float, pose := "normal") -> void:
	var px := 3.0 * esc
	var tam := PixelArt.tamanho(PixelArt.HEROI_LUTA)
	var bob := sin(tempo * 6.0) * 1.5 * esc
	var origem := Vector2(p.x - tam.x * px / 2.0, p.y - tam.y * px / 2.0 + 10.0 * esc + bob)
	if pose == "ataque":
		origem += Vector2(8.0 * esc, 0)
	elipse(c, p + Vector2(0, 32 * esc), 26 * esc, 7 * esc, Color(0, 0, 0, 0.35))
	PixelArt.desenhar(c, PixelArt.HEROI_LUTA, origem, px)
	if pose == "ataque":
		# Arco do golpe da espada, à frente do herói.
		var centro_arco := origem + Vector2(tam.x * px + 6 * esc, tam.y * px * 0.30)
		c.draw_arc(centro_arco, 30 * esc, -1.4, 1.1, 14, Color(1, 1, 1, 0.9), 3.5 * esc)
		c.draw_arc(centro_arco, 20 * esc, -1.2, 0.9, 12, Color(0.75, 0.85, 1.0, 0.7), 2.5 * esc)
	elif pose == "defesa":
		# Escudo erguido à frente do herói.
		var esc_px := 3.0 * esc
		PixelArt.desenhar(c, PixelArt.ESCUDO, origem + Vector2(tam.x * px * 0.55, tam.y * px * 0.42), esc_px)
	elif pose == "parry":
		# Anel dourado do parry perfeito ao redor do herói.
		var centro := origem + Vector2(tam.x * px / 2.0, tam.y * px / 2.0)
		c.draw_arc(centro, 58 * esc, 0, TAU, 32, Color(1.0, 0.85, 0.4, 0.9), 4.0 * esc)
		c.draw_arc(centro, 48 * esc, 0, TAU, 32, Color(1.0, 0.95, 0.6, 0.6), 2.0 * esc)

static func mapa_inimigo(tipo: String) -> Array:
	match tipo:
		"lobo":
			return PixelArt.LOBO_LUTA
		"morto":
			return PixelArt.MORTO_LUTA
		"aranha":
			return PixelArt.ARANHA_LUTA
		"cultista":
			return PixelArt.CULTISTA_LUTA
		"chefe":
			return PixelArt.CHEFE_LUTA
	return PixelArt.LOBO_LUTA

static func inimigo(c: CanvasItem, p: Vector2, tipo: String, esc: float, tempo: float, pose := "normal") -> void:
	var mapa := mapa_inimigo(tipo)
	var px := 3.0 * esc
	var tam := PixelArt.tamanho(mapa)
	var bob := sin(tempo * 4.0 + p.x) * 2.0 * esc
	var origem := Vector2(p.x - tam.x * px / 2.0, p.y - tam.y * px / 2.0 + 10.0 * esc + bob)
	if pose == "ataque":
		origem += Vector2(-8.0 * esc, 0)
	elipse(c, p + Vector2(0, 32 * esc), 30 * esc, 7 * esc, Color(0, 0, 0, 0.35))
	PixelArt.desenhar(c, mapa, origem, px)
	if pose == "ataque":
		# Arco do golpe do inimigo, à frente dele (lado do herói).
		var centro_arco := origem + Vector2(-6 * esc, tam.y * px * 0.35)
		var cor_golpe := Color(1.0, 0.45, 0.3, 0.9) if tipo == "chefe" else Color(1, 1, 1, 0.85)
		c.draw_arc(centro_arco, 30 * esc, PI - 1.2, PI + 1.2, 14, cor_golpe, 3.5 * esc)
		c.draw_arc(centro_arco, 20 * esc, PI - 1.0, PI + 1.0, 12, Color(1, 1, 1, 0.6), 2.5 * esc)
