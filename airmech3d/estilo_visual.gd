extends RefCounted
## Estilo visual compartilhado da v13/v14: tema global de botões/painéis,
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


## Barra em degradê (v14): energia, HP do chefe e estatísticas.
## `pulsar_cheia` faz o brilho respirar quando o valor está no máximo.
class BarraGradiente:
	extends Control
	var valor := 0.0
	var valor_maximo := 100.0
	var cor_inicio := Color(1.0, 0.48, 0.10)
	var cor_meio := Color(1.0, 0.78, 0.18)
	var cor_fim := Color(0.45, 1.0, 0.35)
	var pulsar_cheia := false
	var _tempo := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(120.0, 18.0)

	func definir(novo_valor: float, novo_maximo: float) -> void:
		valor = novo_valor
		valor_maximo = maxf(0.001, novo_maximo)
		queue_redraw()

	func fracao() -> float:
		return clampf(valor / valor_maximo, 0.0, 1.0)

	func _process(delta: float) -> void:
		_tempo += delta
		if pulsar_cheia and fracao() >= 0.999:
			queue_redraw()

	func _cor_em(t: float) -> Color:
		if t < 0.5:
			return cor_inicio.lerp(cor_meio, t * 2.0)
		return cor_meio.lerp(cor_fim, (t - 0.5) * 2.0)

	func _draw() -> void:
		var fundo := Rect2(Vector2.ZERO, size)
		draw_rect(fundo, Color(0.03, 0.05, 0.09, 0.96))
		var interno := fundo.grow(-2.0)
		if interno.size.x <= 0.0 or interno.size.y <= 0.0:
			return
		var largura := interno.size.x * fracao()
		var segmentos := 36
		for i in range(segmentos):
			var t0 := float(i) / float(segmentos)
			var x0 := interno.position.x + interno.size.x * t0
			var x1 := interno.position.x + interno.size.x * float(i + 1) / float(segmentos)
			if x0 >= interno.position.x + largura:
				break
			x1 = minf(x1, interno.position.x + largura)
			var cor := _cor_em(t0)
			if pulsar_cheia and fracao() >= 0.999:
				cor = cor.lerp(Color.WHITE, 0.18 + 0.20 * (0.5 + 0.5 * sin(_tempo * 5.0)))
			draw_rect(Rect2(x0, interno.position.y, maxf(1.0, x1 - x0 + 0.5), interno.size.y), cor)
			# Brilho na metade superior, como vidro.
			draw_rect(Rect2(x0, interno.position.y, maxf(1.0, x1 - x0 + 0.5), interno.size.y * 0.38), Color(1, 1, 1, 0.20))
		# Marcas de 25% e moldura dourada.
		for i in range(1, 4):
			var x := interno.position.x + interno.size.x * float(i) / 4.0
			draw_line(Vector2(x, interno.position.y + 2.0), Vector2(x, interno.position.y + interno.size.y - 2.0), Color(0, 0, 0, 0.28), 1.0)
		draw_rect(fundo, Color(0.92, 0.72, 0.28), false, 2.0)
		if pulsar_cheia and fracao() >= 0.999:
			var alpha := 0.35 + 0.35 * (0.5 + 0.5 * sin(_tempo * 5.0))
			draw_rect(fundo.grow(1.5), Color(1.0, 0.88, 0.35, alpha), false, 2.0)

## Confete de vitória (v14): retângulos coloridos caindo e girando.
class Confete:
	extends Control
	var _pecas: Array = []
	var _tempo := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)
		var rng := RandomNumberGenerator.new()
		rng.seed = 14014
		var cores := [Color(1, 0.82, 0.25), Color(0.30, 0.75, 1), Color(0.35, 0.95, 0.45), Color(1, 0.38, 0.45), Color(0.75, 0.45, 1), Color.WHITE]
		for i in range(150):
			_pecas.append({
				"x": rng.randf(), "y": rng.randf() * 1.25 - 0.25,
				"vel": rng.randf_range(0.10, 0.24), "lado": rng.randf_range(-0.025, 0.025),
				"rot": rng.randf() * TAU, "giro": rng.randf_range(-4.5, 4.5),
				"tam": rng.randf_range(5.0, 11.0), "cor": cores[i % cores.size()],
				"fase": rng.randf() * TAU,
			})
		set_meta("pecas", _pecas.size())

	func _process(delta: float) -> void:
		_tempo += delta
		for peca in _pecas:
			peca["y"] = float(peca["y"]) + float(peca["vel"]) * delta
			peca["x"] = fposmod(float(peca["x"]) + float(peca["lado"]) * delta + sin(_tempo * 2.0 + float(peca["fase"])) * 0.0007, 1.0)
			peca["rot"] = float(peca["rot"]) + float(peca["giro"]) * delta
			if float(peca["y"]) > 1.08:
				peca["y"] = -0.08
		queue_redraw()

	func _draw() -> void:
		for peca in _pecas:
			var centro := Vector2(float(peca["x"]) * size.x, float(peca["y"]) * size.y)
			var tam := float(peca["tam"])
			var rot := float(peca["rot"])
			var eixo_x := Vector2(cos(rot), sin(rot)) * tam * 0.5
			var eixo_y := Vector2(-sin(rot), cos(rot)) * tam * 0.28 * (0.35 + 0.65 * absf(sin(_tempo * 3.0 + float(peca["fase"]))))
			draw_colored_polygon(PackedVector2Array([centro - eixo_x - eixo_y, centro + eixo_x - eixo_y, centro + eixo_x + eixo_y, centro - eixo_x + eixo_y]), peca["cor"])

## Troféu animado da vitória (v14): raios girando, brilho e quique.
class TrofeuAnimado:
	extends Control
	var _tempo := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(180.0, 108.0)

	func _process(delta: float) -> void:
		_tempo += delta
		queue_redraw()

	func _draw() -> void:
		var centro := Vector2(size.x * 0.5, size.y * 0.56 + sin(_tempo * 2.2) * 2.0)
		# Raios de brilho girando atrás da taça.
		for i in range(12):
			var ang := _tempo * 0.55 + TAU * float(i) / 12.0
			var dir := Vector2(cos(ang), sin(ang))
			var largura := 0.10 + 0.035 * sin(_tempo * 3.0 + float(i))
			var p1 := centro + dir.rotated(-largura) * 24.0
			var p2 := centro + dir.rotated(largura) * 24.0
			var p3 := centro + dir * minf(size.x, size.y) * 0.52
			draw_colored_polygon(PackedVector2Array([p1, p2, p3]), Color(1.0, 0.82, 0.25, 0.10))
		draw_circle(centro, 48.0, Color(1.0, 0.82, 0.25, 0.10 + 0.04 * sin(_tempo * 3.0)))
		var ouro := Color(1.0, 0.78, 0.20)
		var ouro_claro := Color(1.0, 0.92, 0.48)
		var ouro_escuro := Color(0.72, 0.48, 0.10)
		# Alças.
		draw_arc(centro + Vector2(-34, -12), 20.0, PI * 0.45, PI * 1.55, 24, ouro, 7.0, true)
		draw_arc(centro + Vector2(34, -12), 20.0, -PI * 0.55, PI * 0.55, 24, ouro, 7.0, true)
		# Taça.
		draw_colored_polygon(PackedVector2Array([
			centro + Vector2(-38, -42), centro + Vector2(38, -42),
			centro + Vector2(27, 8), centro + Vector2(10, 24),
			centro + Vector2(-10, 24), centro + Vector2(-27, 8)]), ouro)
		draw_colored_polygon(PackedVector2Array([
			centro + Vector2(-38, -42), centro + Vector2(-8, -42),
			centro + Vector2(-14, 10), centro + Vector2(-27, 8)]), ouro_claro)
		draw_rect(Rect2(centro + Vector2(-40, -48), Vector2(80, 9)), ouro_claro)
		draw_rect(Rect2(centro + Vector2(-8, 24), Vector2(16, 20)), ouro_escuro)
		draw_rect(Rect2(centro + Vector2(-30, 44), Vector2(60, 10)), ouro)
		draw_rect(Rect2(centro + Vector2(-36, 54), Vector2(72, 8)), ouro_escuro)
		# Estrela no centro + brilho que atravessa a taça.
		var estrela := PackedVector2Array()
		for i in range(10):
			var ang := -PI * 0.5 + TAU * float(i) / 10.0
			var raio := 15.0 if i % 2 == 0 else 6.5
			estrela.append(centro + Vector2(cos(ang), sin(ang)) * raio + Vector2(0, -14))
		draw_colored_polygon(estrela, Color(1.0, 0.96, 0.72))
		var brilho_x := fposmod(_tempo * 55.0, 105.0) - 52.0
		draw_line(centro + Vector2(brilho_x, -42), centro + Vector2(brilho_x - 18, 18), Color(1, 1, 1, 0.30), 7.0, true)

## Visual próprio do empate do torneio versus (v14): metade azul,
## metade vermelha, bandeiras e balança equilibrada balançando.
class EmpateVersus:
	extends Control
	var _tempo := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(420.0, 118.0)

	func _process(delta: float) -> void:
		_tempo += delta
		queue_redraw()

	func _draw() -> void:
		var meio := size.x * 0.5
		draw_rect(Rect2(0, 0, meio, size.y), Color(0.08, 0.28, 0.78, 0.30))
		draw_rect(Rect2(meio, 0, meio, size.y), Color(0.78, 0.12, 0.12, 0.30))
		draw_line(Vector2(meio, 4), Vector2(meio, size.y - 4), Color(1, 0.86, 0.35, 0.85), 3.0, true)
		var centro := Vector2(meio, size.y * 0.34)
		var inclinacao := sin(_tempo * 1.8) * 0.055
		var dir := Vector2(cos(inclinacao), sin(inclinacao))
		var esquerda := centro - dir * 118.0
		var direita := centro + dir * 118.0
		draw_line(esquerda, direita, Color(1, 0.86, 0.35), 6.0, true)
		draw_line(centro, centro + Vector2(0, 46), Color(1, 0.86, 0.35), 7.0, true)
		draw_rect(Rect2(centro + Vector2(-34, 46), Vector2(68, 9)), Color(1, 0.86, 0.35))
		draw_circle(centro, 11.0, Color(1, 0.92, 0.50))
		for dados in [[esquerda, Color(0.35, 0.72, 1.0)], [direita, Color(1.0, 0.38, 0.34)]]:
			var topo: Vector2 = dados[0]
			var cor: Color = dados[1]
			draw_line(topo, topo + Vector2(-30, 34), Color.WHITE, 2.0, true)
			draw_line(topo, topo + Vector2(30, 34), Color.WHITE, 2.0, true)
			draw_arc(topo + Vector2(0, 34), 32.0, 0.0, PI, 24, cor, 8.0, true)
			draw_circle(topo + Vector2(0, 22), 13.0, cor)
		# Bandeiras dos dois lados.
		for dados in [[Vector2(42, 18), Color(0.25, 0.55, 1.0), 1.0], [Vector2(size.x - 42, 18), Color(0.92, 0.22, 0.20), -1.0]]:
			var base: Vector2 = dados[0]
			var cor: Color = dados[1]
			var sinal := float(dados[2])
			draw_line(base, base + Vector2(0, 78), Color.WHITE, 4.0, true)
			var onda := sin(_tempo * 4.0 + base.x) * 4.0
			draw_colored_polygon(PackedVector2Array([
				base, base + Vector2(sinal * 58, 8 + onda), base + Vector2(sinal * 58, 34 + onda), base + Vector2(0, 30)]), cor)

static func _ponto_em_poligono(p: Vector2, pontos: Array) -> bool:
	var dentro := false
	var j := pontos.size() - 1
	for i in range(pontos.size()):
		var a: Vector2 = pontos[i]
		var b: Vector2 = pontos[j]
		if (a.y > p.y) != (b.y > p.y):
			var x_corte := a.x + (p.y - a.y) * (b.x - a.x) / maxf(0.0001, b.y - a.y)
			if p.x < x_corte:
				dentro = not dentro
		j = i
	return dentro

static func _poligono_img(img: Image, pontos: Array, cor: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	for y in range(h):
		for x in range(w):
			var p := Vector2((float(x) + 0.5) / w, (float(y) + 0.5) / h)
			if _ponto_em_poligono(p, pontos):
				img.set_pixel(x, y, cor)

static func _elipse_img(img: Image, centro: Vector2, raio: Vector2, cor: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	for y in range(h):
		for x in range(w):
			var p := Vector2((float(x) + 0.5) / w, (float(y) + 0.5) / h)
			var q := Vector2((p.x - centro.x) / raio.x, (p.y - centro.y) / raio.y)
			if q.length() <= 1.0:
				img.set_pixel(x, y, cor)

static func _linha_img(img: Image, a: Vector2, b: Vector2, espessura: float, cor: Color) -> void:
	var passos := maxi(2, int(a.distance_to(b) * 90.0))
	for i in range(passos + 1):
		var p := a.lerp(b, float(i) / float(passos))
		_elipse_img(img, p, Vector2(espessura, espessura * img.get_width() / maxf(1.0, img.get_height())), cor)

## Retrato da nave equipada (v14): silhueta por nave, cor/efeito da
## skin atual, tudo desenhado por código. Skins animadas mudam com
## `tempo` (o HUD pede uma nova textura algumas vezes por segundo).
static func retrato_nave(nave_id: String, skin_id: String, tempo: float = 0.0) -> Texture2D:
	var animada := skin_id in ["neon", "camuflagem", "galaxia", "fogo", "gelo", "arco_iris"]
	var balde := int(tempo * 3.0) % 12 if animada else 0
	var chave := "retrato_%s_%s_%d" % [nave_id, skin_id, balde]
	if _icones.has(chave):
		return _icones[chave]
	var img := Image.create(128, 80, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.03, 0.06, 0.12, 0.92))
	# Estrelas/fundo do retrato.
	for i in range(42):
		var x := (i * 37 + 11) % 128
		var y := (i * 23 + 7) % 80
		img.set_pixel(x, y, Color(1, 0.96, 0.85, 0.55))
	var cor := Color(0.25, 0.55, 1.0)
	if Dados.SKINS.has(skin_id):
		cor = Dados.SKINS[skin_id]["cor"]
	if skin_id == "neon":
		cor = Color.from_hsv(0.52 + 0.17 * (0.5 + 0.5 * sin(tempo * 2.4)), 0.92, 1.0)
	elif skin_id == "arco_iris":
		cor = Color.from_hsv(fposmod(tempo * 0.14, 1.0), 0.88, 1.0)
	elif skin_id == "fogo":
		cor = Color(0.85, 0.16, 0.04).lerp(Color(1.0, 0.55, 0.10), 0.5 + 0.5 * sin(tempo * 5.0))
	elif skin_id == "gelo":
		cor = Color(0.45, 0.78, 1.0).lerp(Color(0.78, 0.94, 1.0), 0.5 + 0.5 * sin(tempo * 1.8))
	var escuro := Color(0.08, 0.11, 0.17)
	var claro := cor.lightened(0.35)
	var vidro := Color(0.45, 0.90, 1.0)
	# Proporções por nave: [comprimento, altura, asa, cauda, canhões].
	var proporcoes := {
		"falcao": [0.78, 0.30, 0.46, 0.24, 1], "trovao": [0.88, 0.22, 0.36, 0.20, 1],
		"tita": [0.72, 0.44, 0.42, 0.28, 2], "vespa": [0.82, 0.20, 0.55, 0.16, 1],
		"colosso": [0.76, 0.52, 0.50, 0.34, 2], "fenix": [0.84, 0.28, 0.58, 0.30, 1],
		"sentinela": [0.74, 0.42, 0.40, 0.26, 2], "relampago": [0.94, 0.18, 0.34, 0.18, 1],
		"fortaleza": [0.80, 0.56, 0.46, 0.36, 2], "libelula": [0.86, 0.18, 0.66, 0.14, 2],
		"mamute": [0.78, 0.50, 0.44, 0.32, 2],
	}
	var pr: Array = proporcoes.get(nave_id, proporcoes["falcao"])
	var comp := float(pr[0])
	var alt := float(pr[1]) * 1.55
	var asa := float(pr[2])
	var cauda := float(pr[3])
	var x0 := 0.5 - comp * 0.5
	var x1 := 0.5 + comp * 0.5
	# Chama do motor.
	_poligono_img(img, [Vector2(x0 + 0.03, 0.42), Vector2(x0 - 0.10, 0.52), Vector2(x0 + 0.03, 0.62)], Color(0.35, 0.82, 1.0, 0.85))
	_poligono_img(img, [Vector2(x0 + 0.03, 0.47), Vector2(x0 - 0.055, 0.52), Vector2(x0 + 0.03, 0.57)], Color(1, 0.88, 0.45))
	# Asa e cauda.
	_poligono_img(img, [Vector2(0.42, 0.55), Vector2(0.20, 0.55 + asa * 0.52), Vector2(0.56, 0.61)], cor.darkened(0.28))
	_poligono_img(img, [Vector2(x0 + 0.08, 0.47), Vector2(x0 + 0.03, 0.47 - cauda), Vector2(x0 + 0.26, 0.44)], cor.darkened(0.18))
	# Fuselagem afunilada com contorno escuro.
	var fuselagem := [
		Vector2(x0 + 0.02, 0.52 - alt * 0.30), Vector2(0.34, 0.52 - alt * 0.52),
		Vector2(0.62, 0.52 - alt * 0.38), Vector2(x1, 0.52),
		Vector2(0.62, 0.52 + alt * 0.38), Vector2(0.34, 0.52 + alt * 0.52),
		Vector2(x0 + 0.02, 0.52 + alt * 0.30)]
	var contorno: Array = []
	for ponto in fuselagem:
		contorno.append(Vector2(0.5, 0.52) + (ponto - Vector2(0.5, 0.52)) * Vector2(1.03, 1.22))
	_poligono_img(img, contorno, escuro)
	_poligono_img(img, fuselagem, cor)
	_poligono_img(img, [
		Vector2(x0 + 0.06, 0.52 - alt * 0.24), Vector2(0.36, 0.52 - alt * 0.44),
		Vector2(0.64, 0.52 - alt * 0.30), Vector2(x1 - 0.06, 0.505), Vector2(0.38, 0.505)], claro)
	_elipse_img(img, Vector2(0.60, 0.45), Vector2(0.10, 0.085), vidro)
	_elipse_img(img, Vector2(0.63, 0.435), Vector2(0.035, 0.025), Color.WHITE)
	# Canhões.
	var canhoes := int(pr[4])
	for i in range(canhoes):
		var y := 0.58 if canhoes == 1 else (0.40 if i == 0 else 0.64)
		_linha_img(img, Vector2(0.72, y), Vector2(0.96, y), 0.018, escuro)
		_elipse_img(img, Vector2(0.96, y), Vector2(0.022, 0.035), Color(1, 0.82, 0.30))
	# Efeitos das skins animadas por cima da silhueta.
	if skin_id == "camuflagem":
		for i in range(16):
			var cx := 0.18 + fmod(float(i * 29 + balde * 7), 68.0) / 100.0
			var cy := 0.30 + fmod(float(i * 17), 42.0) / 100.0
			_elipse_img(img, Vector2(cx, cy), Vector2(0.055, 0.075), Color(0.16, 0.32, 0.14, 0.85) if i % 2 == 0 else Color(0.42, 0.36, 0.18, 0.85))
	elif skin_id == "galaxia":
		for i in range(34):
			var cx := 0.14 + fmod(float(i * 31 + balde * 5), 76.0) / 100.0
			var cy := 0.26 + fmod(float(i * 19), 52.0) / 100.0
			_elipse_img(img, Vector2(cx, cy), Vector2(0.012, 0.020), Color(1, 0.95, 0.80))
		_elipse_img(img, Vector2(0.48, 0.50), Vector2(0.20, 0.16), Color(0.55, 0.25, 0.95, 0.35))
	elif skin_id == "neon":
		_linha_img(img, Vector2(x0 + 0.03, 0.64), Vector2(x1 - 0.04, 0.55), 0.014, Color.from_hsv(0.86 - 0.17 * (0.5 + 0.5 * sin(tempo * 2.4)), 0.9, 1.0))
	elif skin_id == "fogo":
		# Chamas subindo pela fuselagem (v17).
		for i in range(12):
			var fx := 0.20 + fmod(float(i * 23 + balde * 9), 62.0) / 100.0
			var fy := 0.46 - fmod(float(i * 13 + balde * 6), 26.0) / 100.0
			_poligono_img(img, [Vector2(fx - 0.035, fy + 0.10), Vector2(fx, fy - 0.09), Vector2(fx + 0.035, fy + 0.10)], Color(1.0, 0.45, 0.08, 0.92) if i % 2 == 0 else Color(1.0, 0.72, 0.18, 0.92))
	elif skin_id == "gelo":
		# Cristais brilhando sobre a nave (v17).
		for i in range(9):
			var gx := 0.20 + fmod(float(i * 27), 62.0) / 100.0
			var gy := 0.34 + fmod(float(i * 17 + balde * 3), 24.0) / 100.0
			_poligono_img(img, [Vector2(gx - 0.03, gy + 0.09), Vector2(gx, gy - 0.11), Vector2(gx + 0.03, gy + 0.09)], Color(0.75, 0.94, 1.0, 0.95))
	elif skin_id == "arco_iris":
		# Faixas do espectro atravessando a fuselagem (v17).
		for i in range(6):
			var ry := 0.36 + 0.055 * float(i)
			_linha_img(img, Vector2(x0 + 0.05, ry + 0.10), Vector2(x1 - 0.05, ry), 0.016, Color.from_hsv(fposmod(tempo * 0.14 + float(i) / 6.0, 1.0), 0.9, 1.0))
	# Moldura.
	for x in range(128):
		img.set_pixel(x, 0, Color(0.92, 0.72, 0.28))
		img.set_pixel(x, 79, Color(0.92, 0.72, 0.28))
	for y in range(80):
		img.set_pixel(0, y, Color(0.92, 0.72, 0.28))
		img.set_pixel(127, y, Color(0.92, 0.72, 0.28))
	var tex := ImageTexture.create_from_image(img)
	_icones[chave] = tex
	return tex

## Miniatura de tropa para o botão do deck (v14): desenho próprio
## de cada uma das 19 tropas, na cor azul do jogador.
static func miniatura_tropa(tipo: String) -> Texture2D:
	var chave := "miniatura_tropa_" + tipo
	if _icones.has(chave):
		return _icones[chave]
	var img := Image.create(64, 48, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.04, 0.07, 0.13, 0.92))
	var azul := Color(0.25, 0.55, 1.0)
	var azul_claro := Color(0.45, 0.78, 1.0)
	var escuro := Color(0.10, 0.13, 0.19)
	var ouro := Color(1.0, 0.82, 0.30)
	var branco := Color(0.95, 0.97, 1.0)
	var verde := Color(0.25, 0.90, 0.40)
	var vermelho := Color(0.92, 0.20, 0.20)
	var laranja := Color(1.0, 0.48, 0.12)
	# Chão.
	_retangulo_img(img, 0.04, 0.86, 0.92, 0.07, Color(0.18, 0.34, 0.20))
	var infantaria := tipo in ["soldado", "atirador", "fogueteiro", "engenheiro", "lanca_misseis", "lanca_chamas", "medico", "lanca_granadas", "atirador_elite"]
	if infantaria:
		var corpo := branco if tipo == "medico" else azul
		_elipse_img(img, Vector2(0.42, 0.24), Vector2(0.13, 0.17), escuro)
		_poligono_img(img, [Vector2(0.28, 0.20), Vector2(0.56, 0.20), Vector2(0.50, 0.08), Vector2(0.34, 0.08)], azul)
		_retangulo_img(img, 0.29, 0.38, 0.27, 0.34, corpo)
		_linha_img(img, Vector2(0.36, 0.72), Vector2(0.28, 0.92), 0.035, escuro)
		_linha_img(img, Vector2(0.50, 0.72), Vector2(0.60, 0.92), 0.035, escuro)
		_linha_img(img, Vector2(0.54, 0.46), Vector2(0.72, 0.58), 0.032, corpo)
		match tipo:
			"soldado":
				_linha_img(img, Vector2(0.62, 0.54), Vector2(0.94, 0.46), 0.028, escuro)
			"atirador":
				_linha_img(img, Vector2(0.58, 0.50), Vector2(0.98, 0.34), 0.022, escuro)
				_elipse_img(img, Vector2(0.72, 0.39), Vector2(0.045, 0.06), ouro)
			"fogueteiro":
				_retangulo_img(img, 0.18, 0.28, 0.16, 0.42, escuro)
				_linha_img(img, Vector2(0.34, 0.34), Vector2(0.88, 0.24), 0.055, escuro)
				_poligono_img(img, [Vector2(0.88, 0.17), Vector2(0.99, 0.24), Vector2(0.88, 0.31)], laranja)
			"engenheiro":
				_retangulo_img(img, 0.13, 0.40, 0.17, 0.30, verde)
				_linha_img(img, Vector2(0.64, 0.56), Vector2(0.88, 0.42), 0.035, ouro)
				_elipse_img(img, Vector2(0.90, 0.40), Vector2(0.06, 0.08), ouro)
			"lanca_misseis":
				for dy in [-0.08, 0.08]:
					_linha_img(img, Vector2(0.24, 0.42 + dy), Vector2(0.82, 0.30 + dy), 0.045, escuro)
					_poligono_img(img, [Vector2(0.82, 0.23 + dy), Vector2(0.96, 0.30 + dy), Vector2(0.82, 0.37 + dy)], vermelho)
			"lanca_chamas":
				_retangulo_img(img, 0.14, 0.34, 0.18, 0.40, laranja)
				_linha_img(img, Vector2(0.60, 0.54), Vector2(0.84, 0.50), 0.035, escuro)
				_poligono_img(img, [Vector2(0.84, 0.42), Vector2(1.0, 0.52), Vector2(0.84, 0.64)], laranja)
				_poligono_img(img, [Vector2(0.86, 0.47), Vector2(0.96, 0.53), Vector2(0.86, 0.59)], ouro)
			"medico":
				_retangulo_img(img, 0.37, 0.44, 0.11, 0.24, vermelho)
				_retangulo_img(img, 0.31, 0.50, 0.23, 0.10, vermelho)
				_retangulo_img(img, 0.12, 0.42, 0.17, 0.30, branco)
			"atirador_elite":
				# Rifle longuíssimo com mira e capa (v17).
				_linha_img(img, Vector2(0.52, 0.52), Vector2(1.0, 0.30), 0.024, escuro)
				_elipse_img(img, Vector2(0.70, 0.40), Vector2(0.05, 0.065), Color(0.35, 0.95, 1.0))
				_poligono_img(img, [Vector2(0.28, 0.34), Vector2(0.16, 0.86), Vector2(0.40, 0.86)], Color(0.16, 0.30, 0.18))
				_retangulo_img(img, 0.30, 0.40, 0.24, 0.07, ouro)
			"lanca_granadas":
				# Tubo grosso inclinado, tambor e granada voando (v15).
				_linha_img(img, Vector2(0.52, 0.58), Vector2(0.90, 0.34), 0.075, escuro)
				_elipse_img(img, Vector2(0.58, 0.66), Vector2(0.11, 0.14), verde.darkened(0.25))
				_elipse_img(img, Vector2(0.95, 0.24), Vector2(0.055, 0.07), verde)
				for gx in [0.32, 0.42, 0.52]:
					_elipse_img(img, Vector2(gx, 0.76), Vector2(0.04, 0.05), verde)
	elif tipo == "muralha_movel":
		# Muralha Móvel (v17): parede blindada com rebites e lagartas.
		_retangulo_img(img, 0.08, 0.74, 0.84, 0.16, escuro)
		for i in range(4):
			_elipse_img(img, Vector2(0.20 + 0.20 * float(i), 0.82), Vector2(0.07, 0.09), azul_claro)
		_poligono_img(img, [Vector2(0.16, 0.74), Vector2(0.24, 0.14), Vector2(0.76, 0.14), Vector2(0.84, 0.74)], azul)
		_retangulo_img(img, 0.44, 0.20, 0.12, 0.48, escuro)
		for px in [0.30, 0.66]:
			for py in [0.28, 0.46, 0.64]:
				_elipse_img(img, Vector2(px, py), Vector2(0.035, 0.045), branco)
		_elipse_img(img, Vector2(0.30, 0.20), Vector2(0.05, 0.065), ouro)
		_elipse_img(img, Vector2(0.70, 0.20), Vector2(0.05, 0.065), ouro)
	elif tipo == "robo_assalto":
		# Robô de Assalto (v15): torso largo, visor, núcleo e punhos.
		_retangulo_img(img, 0.30, 0.30, 0.38, 0.42, azul)
		_retangulo_img(img, 0.36, 0.12, 0.26, 0.20, escuro)
		_retangulo_img(img, 0.39, 0.19, 0.20, 0.05, Color(0.30, 0.95, 1.0))
		_elipse_img(img, Vector2(0.49, 0.50), Vector2(0.08, 0.10), laranja)
		_elipse_img(img, Vector2(0.24, 0.34), Vector2(0.11, 0.13), azul_claro)
		_elipse_img(img, Vector2(0.74, 0.34), Vector2(0.11, 0.13), azul_claro)
		_linha_img(img, Vector2(0.24, 0.44), Vector2(0.16, 0.72), 0.07, escuro)
		_linha_img(img, Vector2(0.74, 0.44), Vector2(0.86, 0.68), 0.07, escuro)
		_retangulo_img(img, 0.08, 0.68, 0.16, 0.16, azul)
		_retangulo_img(img, 0.78, 0.62, 0.16, 0.16, azul)
		_linha_img(img, Vector2(0.40, 0.72), Vector2(0.34, 0.94), 0.07, escuro)
		_linha_img(img, Vector2(0.58, 0.72), Vector2(0.66, 0.94), 0.07, escuro)
	elif tipo in ["tanque", "tanque_pesado", "cerco", "artilharia", "antiaerea"]:
		var pesado := tipo == "tanque_pesado"
		_retangulo_img(img, 0.10, 0.68, 0.72, 0.20, escuro)
		for i in range(4):
			_elipse_img(img, Vector2(0.20 + 0.17 * float(i), 0.78), Vector2(0.065, 0.085), azul_claro)
		_poligono_img(img, [Vector2(0.14, 0.68), Vector2(0.24, 0.50), Vector2(0.72, 0.50), Vector2(0.84, 0.68)], azul)
		match tipo:
			"tanque", "tanque_pesado":
				_elipse_img(img, Vector2(0.46, 0.42), Vector2(0.24 if pesado else 0.19, 0.16), azul_claro)
				_linha_img(img, Vector2(0.60, 0.40), Vector2(0.98, 0.36), 0.045 if pesado else 0.032, escuro)
				if pesado:
					_retangulo_img(img, 0.18, 0.30, 0.20, 0.22, azul)
			"cerco":
				_retangulo_img(img, 0.24, 0.34, 0.30, 0.28, escuro)
				_linha_img(img, Vector2(0.48, 0.44), Vector2(0.99, 0.20), 0.075, escuro)
				_elipse_img(img, Vector2(0.97, 0.20), Vector2(0.05, 0.07), ouro)
			"artilharia":
				_linha_img(img, Vector2(0.38, 0.58), Vector2(0.94, 0.24), 0.038, escuro)
				_elipse_img(img, Vector2(0.34, 0.62), Vector2(0.13, 0.17), azul_claro)
			"antiaerea":
				_elipse_img(img, Vector2(0.44, 0.46), Vector2(0.20, 0.15), azul_claro)
				for dx in [-0.10, 0.02, 0.14]:
					_linha_img(img, Vector2(0.44 + dx, 0.42), Vector2(0.68 + dx, 0.10), 0.028, escuro)
				_elipse_img(img, Vector2(0.30, 0.34), Vector2(0.055, 0.07), Color(0.35, 0.90, 1.0))
	elif tipo == "drone":
		_elipse_img(img, Vector2(0.50, 0.50), Vector2(0.20, 0.18), azul)
		_elipse_img(img, Vector2(0.66, 0.50), Vector2(0.07, 0.09), ouro)
		for p in [Vector2(0.18, 0.28), Vector2(0.82, 0.28), Vector2(0.18, 0.72), Vector2(0.82, 0.72)]:
			_linha_img(img, Vector2(0.50, 0.50), p, 0.025, escuro)
			_elipse_img(img, p, Vector2(0.15, 0.055), azul_claro)
	elif tipo == "bombardeiro":
		_poligono_img(img, [Vector2(0.08, 0.50), Vector2(0.38, 0.34), Vector2(0.94, 0.48), Vector2(0.72, 0.64), Vector2(0.24, 0.64)], azul)
		_poligono_img(img, [Vector2(0.40, 0.52), Vector2(0.24, 0.88), Vector2(0.58, 0.62)], azul.darkened(0.2))
		_elipse_img(img, Vector2(0.68, 0.43), Vector2(0.12, 0.10), Color(0.45, 0.90, 1.0))
		for cx in [0.34, 0.58]:
			_elipse_img(img, Vector2(cx, 0.70), Vector2(0.07, 0.09), escuro)
		_elipse_img(img, Vector2(0.48, 0.80), Vector2(0.08, 0.10), vermelho)
	elif tipo == "caca":
		_poligono_img(img, [Vector2(0.06, 0.54), Vector2(0.42, 0.38), Vector2(0.98, 0.50), Vector2(0.44, 0.64)], azul)
		_poligono_img(img, [Vector2(0.36, 0.54), Vector2(0.18, 0.90), Vector2(0.58, 0.62)], azul.darkened(0.2))
		_poligono_img(img, [Vector2(0.14, 0.48), Vector2(0.08, 0.20), Vector2(0.32, 0.42)], azul_claro)
		_elipse_img(img, Vector2(0.62, 0.45), Vector2(0.13, 0.09), Color(0.45, 0.90, 1.0))
		_poligono_img(img, [Vector2(0.04, 0.48), Vector2(-0.02, 0.54), Vector2(0.04, 0.60)], Color(0.35, 0.82, 1.0))
	var tex := ImageTexture.create_from_image(img)
	_icones[chave] = tex
	return tex

static func _retangulo_img(img: Image, x: float, y: float, w: float, h: float, cor: Color) -> void:
	var largura := img.get_width()
	var altura := img.get_height()
	var x0 := clampi(int(round(x * largura)), 0, largura - 1)
	var y0 := clampi(int(round(y * altura)), 0, altura - 1)
	var x1 := clampi(int(round((x + w) * largura)), x0 + 1, largura)
	var y1 := clampi(int(round((y + h) * altura)), y0 + 1, altura)
	img.fill_rect(Rect2i(x0, y0, x1 - x0, y1 - y0), cor)
