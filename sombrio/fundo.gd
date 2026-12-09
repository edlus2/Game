class_name FundoSombrio
extends Control
## Fundo desenhado por código: céu noturno, lua com crateras, estrelas que
## piscam, raios de luz com poeira flutuando, silhuetas (castelo, árvores,
## ruínas) e névoa. No menu, o Kael em pixel art observa a paisagem.

var tema := "menu"
var semente := 11
var mostrar_heroi := false
var tempo := 0.0

func _ready() -> void:
	resized.connect(queue_redraw)

func _process(delta: float) -> void:
	tempo += delta
	queue_redraw()

func _draw() -> void:
	var w := size.x
	var h := size.y
	# Céu em faixas (gradiente manual).
	var topo := Color(0.03, 0.04, 0.10)
	var base := Color(0.10, 0.09, 0.18)
	if tema == "masmorra":
		topo = Color(0.05, 0.03, 0.04)
		base = Color(0.14, 0.08, 0.07)
	var faixas := 24
	for i in faixas:
		var c := topo.lerp(base, float(i) / faixas)
		draw_rect(Rect2(0, h * i / faixas, w, h / faixas + 1.0), c)
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	# Estrelas que piscam.
	for i in 90:
		var p := Vector2(rng.randf_range(0.0, w), rng.randf_range(0.0, h * 0.55))
		var brilho := 0.12 + 0.38 * absf(sin(tempo * 1.4 + float(i) * 1.7))
		draw_circle(p, rng.randf_range(0.8, 2.0), Color(1, 1, 1, brilho))
	# Lua com crateras.
	var lua := Vector2(w * 0.78, h * 0.20)
	draw_circle(lua + Vector2(-6, 8), 48, Color(0.85, 0.78, 0.55, 0.25))
	draw_circle(lua, 46, Color(0.92, 0.85, 0.62, 0.95))
	draw_circle(lua + Vector2(-12, -8), 8, Color(0.78, 0.70, 0.48, 0.8))
	draw_circle(lua + Vector2(10, 10), 6, Color(0.78, 0.70, 0.48, 0.8))
	draw_circle(lua + Vector2(14, -14), 4, Color(0.78, 0.70, 0.48, 0.7))
	draw_circle(Vector2(lua.x - 14, lua.y - 8), 38, Color(0.05, 0.05, 0.11, 0.9))
	# Raios de luz (god rays) descendo do topo, balançando de leve.
	if tema != "masmorra":
		for i in 4:
			var bx := w * (0.12 + 0.20 * i) + sin(tempo * 0.25 + float(i) * 2.0) * 14.0
			var larg := 34.0 + 14.0 * float(i % 2)
			draw_colored_polygon(PackedVector2Array([
				Vector2(bx, 0), Vector2(bx + larg, 0),
				Vector2(bx + larg + 150, h), Vector2(bx + 150, h)]),
				Color(0.95, 0.85, 0.55, 0.045))
	# Silhueta distante: colinas.
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, h * 0.72), Vector2(w * 0.25, h * 0.58), Vector2(w * 0.55, h * 0.70),
		Vector2(w * 0.8, h * 0.60), Vector2(w, h * 0.70), Vector2(w, h), Vector2(0, h)]),
		Color(0.05, 0.06, 0.12))
	# Castelo no horizonte (só no menu): torres com ameias e janelas acesas.
	if tema == "menu":
		var cx := w * 0.10
		var base_y := h * 0.72
		var cor_castelo := Color(0.04, 0.05, 0.10)
		draw_rect(Rect2(cx, base_y - 90, 150, 90), cor_castelo)
		for t in 3:
			var tx := cx + 8.0 + t * 52.0
			var alt := 130.0 if t == 1 else 104.0
			draw_rect(Rect2(tx, base_y - alt, 34, alt), cor_castelo)
			for k in 3:
				draw_rect(Rect2(tx + 2 + k * 11, base_y - alt - 10, 8, 10), cor_castelo)
		for j in 4:
			var jx := cx + 22.0 + j * 34.0
			draw_rect(Rect2(jx, base_y - 62, 7, 12), Color(0.95, 0.75, 0.3, 0.75))
	# Árvores / ruínas na base.
	for i in 14:
		var x := rng.randf_range(0.0, w)
		var alt := rng.randf_range(50.0, 130.0)
		var larg := rng.randf_range(26.0, 60.0)
		if tema == "masmorra":
			draw_rect(Rect2(x, h - alt, larg * 0.5, alt), Color(0.08, 0.06, 0.08))
			draw_rect(Rect2(x - 4, h - alt - 10, larg * 0.5 + 8, 10), Color(0.08, 0.06, 0.08))
		else:
			draw_colored_polygon(PackedVector2Array([
				Vector2(x, h - alt), Vector2(x - larg * 0.5, h),
				Vector2(x + larg * 0.5, h)]), Color(0.04, 0.07, 0.06))
			draw_rect(Rect2(x - 3, h - 26, 6, 26), Color(0.04, 0.05, 0.05))
	# Poeira dourada flutuando nos raios de luz.
	if tema != "masmorra":
		var rng_poeira := RandomNumberGenerator.new()
		rng_poeira.seed = semente + 500
		for i in 26:
			var bx := rng_poeira.randf_range(0.0, w)
			var by := rng_poeira.randf_range(0.0, h * 0.8)
			var px := bx + sin(tempo * 0.4 + float(i)) * 12.0
			var py := fmod(by + tempo * 7.0, h * 0.85)
			draw_circle(Vector2(px, py), rng_poeira.randf_range(1.0, 2.2),
				Color(1.0, 0.85, 0.5, rng_poeira.randf_range(0.15, 0.4)))
	# Kael em pixel art no menu, com a luz-guia ao lado da espada.
	if mostrar_heroi and tema == "menu":
		var px_heroi := 8.0
		var tam := PixelArt.tamanho(PixelArt.HEROI_LUTA)
		var origem := Vector2(w - tam.x * px_heroi - 70, h - tam.y * px_heroi - 40)
		Desenhos.elipse(self, origem + Vector2(tam.x * px_heroi / 2.0, tam.y * px_heroi + 4),
			70, 14, Color(0, 0, 0, 0.4))
		PixelArt.desenhar(self, PixelArt.HEROI_LUTA, origem + Vector2(0, sin(tempo * 1.2) * 2.0), px_heroi)
		var wisp := origem + Vector2(tam.x * px_heroi + 26, 30 + sin(tempo * 3.0) * 6.0)
		draw_circle(wisp, 26, Color(1.0, 0.85, 0.4, 0.10))
		draw_circle(wisp, 14, Color(1.0, 0.85, 0.4, 0.25))
		draw_circle(wisp, 7, Color(1.0, 0.92, 0.55))
	# Névoa: faixas claras e baixas, deslizando devagar.
	for i in 4:
		var y := h * (0.62 + 0.09 * i)
		var desl := fmod(tempo * (4.0 + float(i) * 2.0), 240.0) - 120.0
		draw_rect(Rect2(desl, y, w, 26), Color(0.65, 0.70, 0.85, 0.05))
		draw_rect(Rect2(desl + w * 0.5, y + 8, w * 0.5, 18), Color(0.65, 0.70, 0.85, 0.04))
	# Vinheta suave nas bordas.
	for i in 3:
		var m := 14.0 * float(i + 1)
		draw_rect(Rect2(m, m, w - 2 * m, h - 2 * m), Color(0, 0, 0, 0.05), false, 28.0)
