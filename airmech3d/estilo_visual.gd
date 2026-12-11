extends RefCounted
## Estilo visual compartilhado da v13: tema global de botões/painéis,
## moldura dourada dupla, fundos em degradê e ícones desenhados por
## código (ImageTexture), sem nenhum arquivo binário.
##
## Os textos, tamanhos e ligações dos botões continuam exatamente os
## mesmos — aqui só muda a aparência (hover com brilho, foco, painel).

static var _icones: Dictionary = {}

## Moldura dupla dourada (estilo Alice): fundo escuro translúcido,
## borda externa dourada grossa e uma linha interna fina.
class MolduraDourada:
	extends StyleBox
	var cor_fundo := Color(0.04, 0.06, 0.11, 0.92)
	var cor_ouro := Color(0.92, 0.72, 0.28)
	var cor_ouro_claro := Color(1.0, 0.88, 0.45)

	func _init() -> void:
		content_margin_left = 6.0
		content_margin_right = 6.0
		content_margin_top = 5.0
		content_margin_bottom = 5.0

	func _draw(to_canvas_item: RID, rect: Rect2) -> void:
		RenderingServer.canvas_item_add_rect(to_canvas_item, rect, cor_fundo)
		# Borda externa.
		RenderingServer.canvas_item_add_rect(to_canvas_item, Rect2(rect.position, Vector2(rect.size.x, 3.0)), cor_ouro)
		RenderingServer.canvas_item_add_rect(to_canvas_item, Rect2(rect.position + Vector2(0, rect.size.y - 3.0), Vector2(rect.size.x, 3.0)), cor_ouro)
		RenderingServer.canvas_item_add_rect(to_canvas_item, Rect2(rect.position, Vector2(3.0, rect.size.y)), cor_ouro)
		RenderingServer.canvas_item_add_rect(to_canvas_item, Rect2(rect.position + Vector2(rect.size.x - 3.0, 0), Vector2(3.0, rect.size.y)), cor_ouro)
		# Linha interna fina.
		var interno := rect.grow(-6.0)
		if interno.size.x > 4.0 and interno.size.y > 4.0:
			RenderingServer.canvas_item_add_rect(to_canvas_item, Rect2(interno.position, Vector2(interno.size.x, 1.0)), cor_ouro_claro)
			RenderingServer.canvas_item_add_rect(to_canvas_item, Rect2(interno.position + Vector2(0, interno.size.y - 1.0), Vector2(interno.size.x, 1.0)), cor_ouro_claro)
			RenderingServer.canvas_item_add_rect(to_canvas_item, Rect2(interno.position, Vector2(1.0, interno.size.y)), cor_ouro_claro)
			RenderingServer.canvas_item_add_rect(to_canvas_item, Rect2(interno.position + Vector2(interno.size.x - 1.0, 0), Vector2(1.0, interno.size.y)), cor_ouro_claro)
		# Cantos reforçados.
		for canto in [rect.position, rect.position + Vector2(rect.size.x - 9.0, 0.0), rect.position + Vector2(0.0, rect.size.y - 9.0), rect.position + rect.size - Vector2(9.0, 9.0)]:
			RenderingServer.canvas_item_add_rect(to_canvas_item, Rect2(canto, Vector2(9.0, 9.0)), cor_ouro_claro)

	func _get_minimum_size() -> Vector2:
		return Vector2(18.0, 16.0)

## Fundo de tela em degradê com estrelas/pontos e silhueta de montanhas
## no rodapé. Substitui o ColorRect chapado das telas 2D.
class FundoGradiente:
	extends Control
	var cor_topo := Color(0.03, 0.05, 0.12)
	var cor_base := Color(0.10, 0.16, 0.28)
	var cor_brilho := Color(0.15, 0.45, 0.75, 0.20)

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var faixas := 56
		for i in range(faixas):
			var t := float(i) / float(maxi(1, faixas - 1))
			var y := size.y * float(i) / float(faixas)
			var h := size.y / float(faixas) + 1.0
			draw_rect(Rect2(0.0, y, size.x, h), cor_topo.lerp(cor_base, t))
		# Halo suave atrás do centro da tela.
		for i in range(7):
			var raio := minf(size.x, size.y) * (0.52 - 0.055 * float(i))
			draw_circle(Vector2(size.x * 0.5, size.y * 0.42), raio, Color(cor_brilho, cor_brilho.a * 0.32))
		# Pontos/estrelas determinísticos (não piscam nem mudam de lugar).
		for i in range(90):
			var x := fmod(float(i * 173 + 41), maxf(1.0, size.x))
			var y := fmod(float(i * 97 + 23), maxf(1.0, size.y * 0.72))
			var r := 1.0 + float(i % 3) * 0.55
			draw_circle(Vector2(x, y), r, Color(1.0, 0.95, 0.8, 0.28 + 0.12 * float(i % 4)))
		# Silhueta de montanhas/bases no rodapé.
		var pontos := PackedVector2Array()
		pontos.append(Vector2(0.0, size.y))
		var picos := [0.86, 0.74, 0.82, 0.68, 0.80, 0.72, 0.84, 0.76, 0.88]
		for i in range(picos.size()):
			pontos.append(Vector2(size.x * float(i) / float(picos.size() - 1), size.y * float(picos[i])))
		pontos.append(Vector2(size.x, size.y))
		draw_colored_polygon(pontos, Color(0.02, 0.04, 0.08, 0.72))
		draw_polyline(pontos, Color(0.92, 0.72, 0.28, 0.35), 2.0, true)

static func criar_fundo() -> Control:
	var fundo := FundoGradiente.new()
	fundo.name = "FundoGradienteV13"
	return fundo

static func moldura_dourada() -> StyleBox:
	return MolduraDourada.new()

static func aplicar_moldura(painel: PanelContainer) -> void:
	if painel != null:
		painel.add_theme_stylebox_override("panel", moldura_dourada())

static func _estilo_botao(fundo: Color, borda: Color, largura_borda: int, brilho: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fundo
	s.border_color = borda
	s.set_border_width_all(largura_borda)
	s.set_corner_radius_all(7)
	s.content_margin_left = 10.0
	s.content_margin_right = 10.0
	s.content_margin_top = 0.0
	s.content_margin_bottom = 0.0
	if brilho > 0.0:
		s.shadow_color = Color(1.0, 0.78, 0.25, brilho)
		s.shadow_size = 9
		s.shadow_offset = Vector2.ZERO
	return s

## Tema global aplicado na janela pelo autoload Jogo. Vale para menu,
## modos, loja, HUD e demais telas sem mudar layout nem textos.
static func criar_tema_global() -> Theme:
	var tema := Theme.new()
	tema.set_stylebox("normal", "Button", _estilo_botao(Color(0.07, 0.11, 0.20, 0.96), Color(0.55, 0.43, 0.18), 1, 0.0))
	tema.set_stylebox("hover", "Button", _estilo_botao(Color(0.16, 0.25, 0.42, 0.98), Color(1.0, 0.82, 0.32), 2, 0.55))
	tema.set_stylebox("pressed", "Button", _estilo_botao(Color(0.28, 0.38, 0.18, 0.98), Color(1.0, 0.88, 0.42), 2, 0.35))
	tema.set_stylebox("disabled", "Button", _estilo_botao(Color(0.05, 0.06, 0.09, 0.88), Color(0.28, 0.28, 0.32), 1, 0.0))
	tema.set_stylebox("focus", "Button", _estilo_botao(Color(0, 0, 0, 0), Color(0.35, 0.85, 1.0), 2, 0.35))
	tema.set_color("font_color", "Button", Color(0.94, 0.96, 1.0))
	tema.set_color("font_hover_color", "Button", Color(1.0, 0.92, 0.62))
	tema.set_color("font_pressed_color", "Button", Color(1.0, 0.96, 0.75))
	tema.set_color("font_disabled_color", "Button", Color(0.52, 0.55, 0.62))
	tema.set_color("font_focus_color", "Button", Color(1.0, 0.95, 0.75))
	tema.set_constant("h_separation", "Button", 8)
	tema.set_stylebox("panel", "PanelContainer", moldura_dourada())
	# Barras de progresso arredondadas (energia/chefe já têm cores próprias).
	var barra_fundo := StyleBoxFlat.new()
	barra_fundo.bg_color = Color(0.04, 0.06, 0.10, 0.95)
	barra_fundo.border_color = Color(0.72, 0.56, 0.22)
	barra_fundo.set_border_width_all(1)
	barra_fundo.set_corner_radius_all(6)
	tema.set_stylebox("background", "ProgressBar", barra_fundo)
	var barra_cheia := StyleBoxFlat.new()
	barra_cheia.bg_color = Color(1.0, 0.78, 0.18)
	barra_cheia.set_corner_radius_all(6)
	tema.set_stylebox("fill", "ProgressBar", barra_cheia)
	return tema

## Aplica hover/brilho num botão específico (útil quando o tema global
## ainda não entrou ou para destacar um botão principal).
static func estilizar_botao(botao: Button, destaque: bool = false) -> void:
	if botao == null:
		return
	botao.add_theme_stylebox_override("normal", _estilo_botao(Color(0.10, 0.20, 0.16, 0.98) if destaque else Color(0.07, 0.11, 0.20, 0.96), Color(1.0, 0.80, 0.30) if destaque else Color(0.55, 0.43, 0.18), 2 if destaque else 1, 0.28 if destaque else 0.0))
	botao.add_theme_stylebox_override("hover", _estilo_botao(Color(0.18, 0.34, 0.24, 0.98) if destaque else Color(0.16, 0.25, 0.42, 0.98), Color(1.0, 0.86, 0.38), 2, 0.65))
	botao.add_theme_stylebox_override("pressed", _estilo_botao(Color(0.30, 0.42, 0.20, 0.98), Color(1.0, 0.90, 0.45), 2, 0.4))
	botao.add_theme_stylebox_override("disabled", _estilo_botao(Color(0.05, 0.06, 0.09, 0.88), Color(0.28, 0.28, 0.32), 1, 0.0))
	botao.add_theme_stylebox_override("focus", _estilo_botao(Color(0, 0, 0, 0), Color(0.35, 0.85, 1.0), 2, 0.35))
	botao.add_theme_color_override("font_hover_color", Color(1.0, 0.92, 0.62))

static func aplicar_icone(botao: Button, tipo: String, tamanho: int = 24) -> void:
	if botao == null:
		return
	botao.icon = icone(tipo, tamanho)
	botao.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	botao.expand_icon = false
	botao.add_theme_constant_override("h_separation", 8)

static func icone(tipo: String, tamanho: int = 24) -> Texture2D:
	var chave := "%s_%d" % [tipo, tamanho]
	if _icones.has(chave):
		return _icones[chave]
	var img := Image.create(tamanho, tamanho, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var ouro := Color(1.0, 0.82, 0.30)
	var ciano := Color(0.35, 0.85, 1.0)
	var branco := Color(0.95, 0.97, 1.0)
	var verde := Color(0.35, 0.95, 0.45)
	var vermelho := Color(1.0, 0.38, 0.30)
	var escuro := Color(0.08, 0.12, 0.20)
	match tipo:
		"jogar", "play":
			_triangulo(img, ouro)
		"voltar":
			_seta(img, branco, -1)
		"avancar":
			_seta(img, ouro, 1)
		"loja":
			_retangulo(img, 0.18, 0.34, 0.64, 0.42, ouro)
			_retangulo(img, 0.28, 0.20, 0.44, 0.14, ciano)
			_circulo(img, 0.34, 0.84, 0.09, branco)
			_circulo(img, 0.68, 0.84, 0.09, branco)
		"conquistas", "trofeu":
			_retangulo(img, 0.30, 0.16, 0.40, 0.42, ouro)
			_retangulo(img, 0.18, 0.22, 0.14, 0.24, ouro)
			_retangulo(img, 0.68, 0.22, 0.14, 0.24, ouro)
			_retangulo(img, 0.45, 0.58, 0.10, 0.18, ouro)
			_retangulo(img, 0.30, 0.76, 0.40, 0.10, ouro)
		"opcoes", "engrenagem":
			_circulo(img, 0.5, 0.5, 0.34, ciano)
			_circulo(img, 0.5, 0.5, 0.16, escuro)
			for i in range(8):
				var a := TAU * float(i) / 8.0
				_circulo(img, 0.5 + cos(a) * 0.39, 0.5 + sin(a) * 0.39, 0.09, ciano)
		"hangar", "nave":
			_triangulo(img, ciano)
			_retangulo(img, 0.12, 0.58, 0.76, 0.14, ouro)
			_circulo(img, 0.5, 0.42, 0.12, branco)
		"tutorial", "livro":
			_retangulo(img, 0.20, 0.16, 0.60, 0.68, branco)
			_retangulo(img, 0.47, 0.16, 0.06, 0.68, ciano)
			_retangulo(img, 0.27, 0.32, 0.14, 0.07, escuro)
			_retangulo(img, 0.59, 0.32, 0.14, 0.07, escuro)
		"estatisticas":
			_retangulo(img, 0.16, 0.58, 0.16, 0.28, ciano)
			_retangulo(img, 0.42, 0.38, 0.16, 0.48, ouro)
			_retangulo(img, 0.68, 0.18, 0.16, 0.68, verde)
		"sair":
			_retangulo(img, 0.20, 0.14, 0.48, 0.72, branco)
			_retangulo(img, 0.28, 0.22, 0.32, 0.56, escuro)
			_seta(img, vermelho, 1)
		"mapa":
			_retangulo(img, 0.14, 0.22, 0.72, 0.56, verde)
			_retangulo(img, 0.36, 0.22, 0.05, 0.56, branco)
			_retangulo(img, 0.62, 0.22, 0.05, 0.56, branco)
			_circulo(img, 0.68, 0.38, 0.10, vermelho)
		"onda", "sobrevivencia":
			for i in range(3):
				_retangulo(img, 0.14, 0.28 + 0.20 * float(i), 0.72, 0.09, ciano if i != 1 else ouro)
		"chefe", "caveira":
			_circulo(img, 0.5, 0.42, 0.34, branco)
			_retangulo(img, 0.36, 0.66, 0.28, 0.20, branco)
			_circulo(img, 0.38, 0.42, 0.09, escuro)
			_circulo(img, 0.62, 0.42, 0.09, escuro)
		"escudo", "defesa":
			_retangulo(img, 0.24, 0.14, 0.52, 0.52, ciano)
			_triangulo_invertido(img, ciano)
			_circulo(img, 0.5, 0.42, 0.13, ouro)
		"missil":
			_retangulo(img, 0.42, 0.18, 0.16, 0.52, branco)
			_triangulo(img, vermelho)
			_retangulo(img, 0.28, 0.62, 0.16, 0.20, ouro)
			_retangulo(img, 0.56, 0.62, 0.16, 0.20, ouro)
		"reparo":
			_retangulo(img, 0.42, 0.16, 0.16, 0.68, verde)
			_retangulo(img, 0.16, 0.42, 0.68, 0.16, verde)
		"transformar":
			_seta(img, ciano, 1)
			_retangulo(img, 0.18, 0.68, 0.64, 0.10, ouro)
		"pausa":
			_retangulo(img, 0.28, 0.18, 0.16, 0.64, branco)
			_retangulo(img, 0.56, 0.18, 0.16, 0.64, branco)
		"tropa", "soldado":
			_circulo(img, 0.5, 0.30, 0.20, ouro)
			_retangulo(img, 0.28, 0.52, 0.44, 0.34, verde)
		"tanque":
			_retangulo(img, 0.14, 0.56, 0.72, 0.24, verde)
			_retangulo(img, 0.34, 0.36, 0.34, 0.22, ouro)
			_retangulo(img, 0.62, 0.42, 0.30, 0.09, branco)
		"editor":
			_retangulo(img, 0.16, 0.16, 0.68, 0.68, ciano)
			_retangulo(img, 0.28, 0.28, 0.18, 0.18, ouro)
			_retangulo(img, 0.54, 0.54, 0.18, 0.18, verde)
		_:
			_circulo(img, 0.5, 0.5, 0.34, ouro)
			_circulo(img, 0.5, 0.5, 0.16, escuro)
	var tex := ImageTexture.create_from_image(img)
	_icones[chave] = tex
	return tex

static func _retangulo(img: Image, x: float, y: float, w: float, h: float, cor: Color) -> void:
	var tamanho := img.get_width()
	var x0 := clampi(int(round(x * tamanho)), 0, tamanho - 1)
	var y0 := clampi(int(round(y * tamanho)), 0, tamanho - 1)
	var x1 := clampi(int(round((x + w) * tamanho)), x0 + 1, tamanho)
	var y1 := clampi(int(round((y + h) * tamanho)), y0 + 1, tamanho)
	img.fill_rect(Rect2i(x0, y0, x1 - x0, y1 - y0), cor)

static func _circulo(img: Image, cx: float, cy: float, raio: float, cor: Color) -> void:
	var tamanho := img.get_width()
	for y in range(tamanho):
		for x in range(tamanho):
			var p := Vector2((float(x) + 0.5) / tamanho, (float(y) + 0.5) / tamanho)
			if p.distance_to(Vector2(cx, cy)) <= raio:
				img.set_pixel(x, y, cor)

static func _triangulo(img: Image, cor: Color) -> void:
	var tamanho := img.get_width()
	for y in range(tamanho):
		for x in range(tamanho):
			var px := (float(x) + 0.5) / tamanho
			var py := (float(y) + 0.5) / tamanho
			if px >= 0.24 and px <= 0.82:
				var meia := 0.34 * (1.0 - (px - 0.24) / 0.58)
				if absf(py - 0.5) <= meia:
					img.set_pixel(x, y, cor)

static func _triangulo_invertido(img: Image, cor: Color) -> void:
	var tamanho := img.get_width()
	for y in range(tamanho):
		for x in range(tamanho):
			var px := (float(x) + 0.5) / tamanho
			var py := (float(y) + 0.5) / tamanho
			if py >= 0.58 and py <= 0.90:
				var meia := 0.26 * (1.0 - (py - 0.58) / 0.32)
				if absf(px - 0.5) <= meia:
					img.set_pixel(x, y, cor)

static func _seta(img: Image, cor: Color, direcao: int) -> void:
	_retangulo(img, 0.24, 0.43, 0.52, 0.14, cor)
	var tamanho := img.get_width()
	for y in range(tamanho):
		for x in range(tamanho):
			var px := (float(x) + 0.5) / tamanho
			var py := (float(y) + 0.5) / tamanho
			var dentro := false
			if direcao > 0:
				dentro = px >= 0.58 and px <= 0.88 and absf(py - 0.5) <= 0.30 * (1.0 - (px - 0.58) / 0.30)
			else:
				dentro = px <= 0.42 and px >= 0.12 and absf(py - 0.5) <= 0.30 * (1.0 - (0.42 - px) / 0.30)
			if dentro:
				img.set_pixel(x, y, cor)
