class_name FundoSombrio
extends Control
## Fundo desenhado por código: céu noturno, lua, estrelas, névoa e
## silhuetas (árvores, ruínas ou casas conforme o tema).

var tema := "menu"
var semente := 11

func _ready() -> void:
	resized.connect(queue_redraw)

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
	# Estrelas.
	for i in 90:
		var p := Vector2(rng.randf_range(0.0, w), rng.randf_range(0.0, h * 0.55))
		draw_circle(p, rng.randf_range(0.8, 2.0), Color(1, 1, 1, rng.randf_range(0.12, 0.5)))
	# Lua.
	var lua := Vector2(w * 0.78, h * 0.20)
	draw_circle(lua, 46, Color(0.92, 0.85, 0.62, 0.9))
	draw_circle(Vector2(lua.x - 14, lua.y - 8), 38, Color(0.10, 0.09, 0.18, 0.55))
	# Silhueta distante: colinas.
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, h * 0.72), Vector2(w * 0.25, h * 0.58), Vector2(w * 0.55, h * 0.70),
		Vector2(w * 0.8, h * 0.60), Vector2(w, h * 0.70), Vector2(w, h), Vector2(0, h)]),
		Color(0.05, 0.06, 0.12))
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
	# Névoa: faixas claras e baixas.
	for i in 4:
		var y := h * (0.62 + 0.09 * i)
		draw_rect(Rect2(0, y, w, 26), Color(0.65, 0.70, 0.85, 0.05))
