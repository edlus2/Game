extends Control
const EstiloVisual := preload("res://estilo_visual.gd")
## Tela de conquistas (v6; 3 modos na v23), descrição, requisito
## e recompensa. Desbloqueadas em dourado com ✓; trancadas em
## cinza. Conquistas legadas de modos removidos só aparecem para
## quem já as desbloqueou (sem meta inalcançável na lista).

func _ready() -> void:
	var fundo := EstiloVisual.criar_fundo()
	add_child(fundo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1) # Compacto (v15): 22 conquistas em 648 px.
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	centro.add_child(v)
	v.add_child(EstiloVisual.titulo_tela("CONQUISTAS", 26))
	v.add_child(EstiloVisual.linha_decorativa(420.0))
	var total := Label.new()
	total.name = "TotalConquistas"
	total.text = "Desbloqueadas: %d / %d" % [Jogo.conquistas_desbloqueadas.size(), Jogo.conquistas_visiveis().size()]
	total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	total.add_theme_font_size_override("font_size", 16)
	total.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	v.add_child(total)
	# Barra de progresso das conquistas (v18).
	var centro_barra := CenterContainer.new()
	centro_barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(centro_barra)
	var barra := EstiloVisual.BarraGradiente.new()
	barra.name = "BarraConquistasV18"
	barra.custom_minimum_size = Vector2(440, 13)
	barra.cor_inicio = Color(0.72, 0.48, 0.10)
	barra.cor_meio = Color(1.0, 0.78, 0.18)
	barra.cor_fim = Color(1.0, 0.92, 0.48)
	barra.definir(float(Jogo.conquistas_desbloqueadas.size()), float(maxi(1, Jogo.conquistas_visiveis().size())))
	centro_barra.add_child(barra)
	for id in Jogo.conquistas_visiveis():
		var d: Dictionary = Dados.CONQUISTAS[id]
		var desbloqueada := Jogo.conquistas_desbloqueadas.has(id)
		var l := Label.new()
		l.name = "Conquista_" + id
		var texto := "🏆 %s — %s  (+%d moedas)" % [String(d["nome"]), String(d["descricao"]), int(d["recompensa"])]
		if not desbloqueada:
			texto = "🔒 %s — %s  (+%d moedas)" % [String(d["nome"]), String(d["descricao"]), int(d["recompensa"])]
		l.text = texto
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 13)
		# Sem autowrap: o rótulo mais comprido tem ~560 px e cabe numa
		# linha; com autowrap a coluna ficava estreita, cada conquista
		# ocupava 2 linhas e o botão VOLTAR caía para fora da janela.
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		if desbloqueada:
			l.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
		else:
			l.add_theme_color_override("font_color", Color(0.55, 0.58, 0.65))
		# Linha em pílula alternada (v18), para ler como lista.
		var fundo_linha := StyleBoxFlat.new()
		fundo_linha.bg_color = Color(0.10, 0.14, 0.24, 0.55) if v.get_child_count() % 2 == 0 else Color(0.05, 0.07, 0.13, 0.45)
		fundo_linha.set_corner_radius_all(7)
		fundo_linha.content_margin_left = 14.0
		fundo_linha.content_margin_right = 14.0
		fundo_linha.content_margin_top = 1.0
		fundo_linha.content_margin_bottom = 1.0
		l.add_theme_stylebox_override("normal", fundo_linha)
		v.add_child(l)
	var b_voltar := Button.new()
	b_voltar.text = "VOLTAR"
	EstiloVisual.aplicar_icone(b_voltar, "voltar", 22)
	b_voltar.custom_minimum_size = Vector2(340, 38)
	b_voltar.add_theme_font_size_override("font_size", 17)
	b_voltar.pressed.connect(_ao_voltar)
	v.add_child(b_voltar)

func _ao_voltar() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://menu.tscn")
