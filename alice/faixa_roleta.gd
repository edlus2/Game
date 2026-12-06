extends Control

## Faixa de madeira com acabamento dourado e o texto "ROLETA",
## como a faixa acima do dado na referência Dokapon.
## Uso: nó Control com este script, logo acima do dado.

var texto: String = "ROLETA":
	set(v):
		texto = v
		if _rotulo != null:
			_rotulo.text = texto

var _rotulo: Label = null


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_rotulo = Label.new()
	_rotulo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rotulo.add_theme_font_size_override("font_size", 20)
	_rotulo.add_theme_color_override("font_color", Color(1.0, 0.95, 0.80))
	_rotulo.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.02))
	_rotulo.add_theme_constant_override("outline_size", 4)
	_rotulo.text = texto
	add_child(_rotulo)
	queue_redraw()


func _draw() -> void:
	var cx := size.x * 0.5
	var cy := size.y * 0.5
	var h := size.y * 0.5 - 2.0
	# Faixa de madeira com pontas (hexágono alongado).
	var pts := PackedVector2Array([
		Vector2(16, cy - h), Vector2(size.x - 16, cy - h),
		Vector2(size.x - 2, cy), Vector2(size.x - 16, cy + h),
		Vector2(16, cy + h), Vector2(2, cy),
	])
	draw_colored_polygon(pts, Color(0.42, 0.26, 0.10))
	var pts2 := PackedVector2Array([
		Vector2(20, cy - h + 3), Vector2(size.x - 20, cy - h + 3),
		Vector2(size.x - 6, cy), Vector2(size.x - 20, cy + h - 3),
		Vector2(20, cy + h - 3), Vector2(6, cy),
	])
	draw_colored_polygon(pts2, Color(0.62, 0.40, 0.18))
	# Filete dourado contornando a faixa.
	var pts3 := PackedVector2Array([
		Vector2(24, cy - h + 6), Vector2(size.x - 24, cy - h + 6),
		Vector2(size.x - 10, cy), Vector2(size.x - 24, cy + h - 6),
		Vector2(24, cy + h - 6), Vector2(10, cy),
	])
	draw_polyline(pts3 + PackedVector2Array([pts3[0]]), Color(0.95, 0.78, 0.35), 1.5)
