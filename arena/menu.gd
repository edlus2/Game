extends Control
## Menu inicial do Arena: título, INICIAR JOGO, COMO JOGAR e SAIR.

var painel_como: CenterContainer

class FundoMenu extends Control:
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.07, 0.14))
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for i in 70:
			var p := Vector2(rng.randf_range(0.0, size.x), rng.randf_range(0.0, size.y))
			draw_circle(p, 1.5, Color(1, 1, 1, 0.22))
		draw_rect(Rect2(0, size.y - 150.0, size.x, 150.0), Color(0.09, 0.15, 0.09))
		# fortaleza azul (jogador)
		draw_rect(Rect2(90, size.y - 130.0, 100, 80), Color(0.15, 0.45, 0.85))
		draw_rect(Rect2(90, size.y - 130.0, 100, 12), Color(0.1, 0.3, 0.65))
		# fortaleza laranja (inimigo)
		draw_rect(Rect2(size.x - 190.0, size.y - 130.0, 100, 80), Color(0.9, 0.45, 0.1))
		draw_rect(Rect2(size.x - 190.0, size.y - 130.0, 100, 12), Color(0.65, 0.3, 0.05))
		# nave no céu
		var cx := size.x * 0.5
		var cy := 150.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(cx + 60, cy),
			Vector2(cx - 40, cy + 26),
			Vector2(cx - 20, cy),
			Vector2(cx - 40, cy - 26)]), Color(0.25, 0.75, 1.0))
		draw_circle(Vector2(cx + 18, cy), 10, Color(0.85, 1.0, 1.0))

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := FundoMenu.new()
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)

	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	centro.add_child(vbox)

	var titulo := _rotulo("ARENA", 110, Color(0.45, 0.9, 1.0))
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(titulo)
	var subtitulo := _rotulo("Voe. Pouse. Domine.", 30, Color(0.9, 0.85, 0.6))
	subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(subtitulo)
	var espaco := Control.new()
	espaco.custom_minimum_size = Vector2(0, 20)
	vbox.add_child(espaco)

	var b_iniciar := _botao("INICIAR JOGO")
	b_iniciar.pressed.connect(iniciar_jogo)
	vbox.add_child(b_iniciar)
	var b_como := _botao("COMO JOGAR")
	b_como.pressed.connect(_mostrar_como)
	vbox.add_child(b_como)
	var b_sair := _botao("SAIR")
	b_sair.pressed.connect(_on_sair)
	vbox.add_child(b_sair)

	_criar_painel_como()

func _rotulo(texto: String, tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	return l

func _botao(texto: String) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(360, 62)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 28)
	return b

func _criar_painel_como() -> void:
	painel_como = CenterContainer.new()
	painel_como.set_anchors_preset(Control.PRESET_FULL_RECT)
	painel_como.visible = false
	add_child(painel_como)
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.14, 0.98)
	sb.border_color = Color(0.85, 0.7, 0.25)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 32
	sb.content_margin_right = 32
	sb.content_margin_top = 24
	sb.content_margin_bottom = 24
	pc.add_theme_stylebox_override("panel", sb)
	painel_como.add_child(pc)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	pc.add_child(vbox)
	var titulo := _rotulo("COMO JOGAR", 34, Color(0.9, 0.8, 0.35))
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(titulo)
	var texto := Label.new()
	texto.text = "OBJETIVO\nDestrua a fortaleza laranja do inimigo antes que ele destrua a sua (azul).\n\nCONTROLES\nWASD ou setas — mover\nESPAÇO — transformar Nave / Mech\nF — pegar / soltar unidade\n\nCOMO JOGAR\n• Em MODO NAVE você voa rápido e carrega 1 unidade, mas não captura nem atira.\n• Em MODO MECH você anda no chão, captura postos e atira sozinho.\n• Fique parado 5 segundos sobre um posto em modo Mech para capturá-lo.\n• Postos capturados produzem tanques (1 a cada 8 s, até 3). Sua fortaleza produz 1 a cada 10 s (até 4).\n• Pegue um tanque com F perto da sua fortaleza e solte-o onde quiser.\n• Fortalezas atiram de volta. Destrua a fortaleza inimiga para vencer!"
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.custom_minimum_size = Vector2(700, 0)
	texto.add_theme_font_size_override("font_size", 20)
	texto.add_theme_color_override("font_color", Color(0.92, 0.92, 0.92))
	vbox.add_child(texto)
	var fechar := _botao("FECHAR")
	fechar.pressed.connect(_esconder_como)
	vbox.add_child(fechar)

func iniciar_jogo() -> void:
	get_tree().change_scene_to_file("res://arena.tscn")

func _mostrar_como() -> void:
	painel_como.visible = true

func _esconder_como() -> void:
	painel_como.visible = false

func _on_sair() -> void:
	get_tree().quit()
