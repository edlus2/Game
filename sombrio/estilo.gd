class_name Estilo
## Helpers de visual do SOMBRIO: botões, rótulos e painéis no estilo
## sombrio com dourado. Tudo por código, sem arquivos de arte.

const DOURADO := Color(0.85, 0.68, 0.32)
const DOURADO_ESCURO := Color(0.55, 0.42, 0.16)
const TEXTO := Color(0.92, 0.88, 0.78)
const TEXTO_FRACO := Color(0.65, 0.62, 0.55)
const VERMELHO := Color(0.75, 0.25, 0.22)
const VERDE := Color(0.45, 0.75, 0.45)

static func rotulo(texto: String, tamanho: int, cor: Color = TEXTO) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	return l

static func botao(texto: String, tamanho := 24) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(340, 58)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", tamanho)
	b.add_theme_color_override("font_color", TEXTO)
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.75))
	b.add_theme_color_override("font_pressed_color", DOURADO)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.09, 0.10, 0.18, 0.95)
	normal.border_color = DOURADO_ESCURO
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(6)
	normal.content_margin_left = 16
	normal.content_margin_right = 16
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.16, 0.15, 0.26, 0.98)
	hover.border_color = DOURADO
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.05, 0.05, 0.10, 0.98)
	pressed.border_color = DOURADO
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b

static func painel() -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.13, 0.94)
	sb.border_color = DOURADO_ESCURO
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 22
	sb.content_margin_bottom = 22
	p.add_theme_stylebox_override("panel", sb)
	return p

static func barra(cor_preench: Color) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.min_value = 0
	pb.max_value = 100
	pb.value = 100
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(220, 18)
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color(0.05, 0.05, 0.09)
	fundo.set_corner_radius_all(4)
	var preench := StyleBoxFlat.new()
	preench.bg_color = cor_preench
	preench.set_corner_radius_all(4)
	pb.add_theme_stylebox_override("background", fundo)
	pb.add_theme_stylebox_override("fill", preench)
	return pb
