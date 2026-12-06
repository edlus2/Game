extends Control

## Placa dourada do título do tabuleiro ("Mapa dos Mundos"), com
## gema roxa no topo — igual à placa da referência Dokapon.
## Uso: nó Control com este script; o texto vai na variável `texto`
## (o mundo.gd preenche com o nome do tabuleiro atual).

var texto: String = "Mapa dos Mundos":
	set(v):
		texto = v
		if _rotulo != null:
			_rotulo.text = texto

var _rotulo: Label = null
var _fundo: StyleBoxFlat = null


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_fundo = StyleBoxFlat.new()
	_fundo.bg_color = Color(0.85, 0.65, 0.22)
	_fundo.border_color = Color(0.42, 0.28, 0.07)
	_fundo.set_border_width_all(3)
	_fundo.set_corner_radius_all(10)
	_fundo.shadow_color = Color(0, 0, 0, 0.45)
	_fundo.shadow_size = 5
	_fundo.shadow_offset = Vector2(0, 3)
	_rotulo = Label.new()
	_rotulo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rotulo.add_theme_font_size_override("font_size", 24)
	_rotulo.add_theme_color_override("font_color", Color(0.28, 0.16, 0.05))
	_rotulo.add_theme_color_override("font_outline_color", Color(1.0, 0.90, 0.60))
	_rotulo.add_theme_constant_override("outline_size", 2)
	_rotulo.text = texto
	add_child(_rotulo)
	queue_redraw()


func _draw() -> void:
	if _fundo == null:
		return
	var r := Rect2(Vector2(8, 8), size - Vector2(16, 12))
	draw_style_box(_fundo, r)
	# Filete dourado claro por dentro da borda.
	draw_rect(r.grow(-5), Color(0.95, 0.78, 0.35), false, 2.0)
	# Enfeites dourados nas pontas da placa.
	var cy := r.get_center().y
	for x in [r.position.x + 4.0, r.end.x - 4.0]:
		draw_circle(Vector2(x, cy), 6.0, Color(0.50, 0.34, 0.09))
		draw_circle(Vector2(x, cy), 3.5, Color(1.0, 0.86, 0.45))
	# Gema roxa no topo, no meio da placa.
	var g := Vector2(size.x * 0.5, 6.0)
	draw_colored_polygon(PackedVector2Array([
		g + Vector2(0, -7), g + Vector2(6, 0), g + Vector2(0, 7), g + Vector2(-6, 0),
	]), Color(0.58, 0.32, 0.92))
	draw_colored_polygon(PackedVector2Array([
		g + Vector2(0, -7), g + Vector2(6, 0), g + Vector2(0, 0),
	]), Color(0.78, 0.58, 1.0))
