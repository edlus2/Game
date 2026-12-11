extends Control
const EstiloVisual := preload("res://estilo_visual.gd")
## Tela de conquistas (v6, compacta na v11): as 18 conquistas,
## descrição, requisito e recompensa. Desbloqueadas em dourado com ✓;
## trancadas em cinza, com o que falta. Tudo lido de
## Dados.CONQUISTAS + Jogo.conquistas_desbloqueadas (persistido).

func _ready() -> void:
	var fundo := EstiloVisual.criar_fundo()
	add_child(fundo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3) # Compacto (v11): 18 conquistas em 648 px.
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	centro.add_child(v)
	var titulo := Label.new()
	titulo.text = "CONQUISTAS"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 30)
	titulo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	v.add_child(titulo)
	var total := Label.new()
	total.name = "TotalConquistas"
	total.text = "Desbloqueadas: %d / %d" % [Jogo.conquistas_desbloqueadas.size(), Dados.ORDEM_CONQUISTAS.size()]
	total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	total.add_theme_font_size_override("font_size", 18)
	total.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	v.add_child(total)
	for id in Dados.ORDEM_CONQUISTAS:
		var d: Dictionary = Dados.CONQUISTAS[id]
		var desbloqueada := Jogo.conquistas_desbloqueadas.has(id)
		var l := Label.new()
		l.name = "Conquista_" + id
		var texto := "🏆 %s — %s  (+%d moedas)" % [String(d["nome"]), String(d["descricao"]), int(d["recompensa"])]
		if not desbloqueada:
			texto = "🔒 %s — %s  (+%d moedas)" % [String(d["nome"]), String(d["descricao"]), int(d["recompensa"])]
		l.text = texto
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 15)
		# Sem autowrap: o rótulo mais comprido tem ~560 px e cabe numa
		# linha; com autowrap a coluna ficava estreita, cada conquista
		# ocupava 2 linhas e o botão VOLTAR caía para fora da janela.
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		if desbloqueada:
			l.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
		else:
			l.add_theme_color_override("font_color", Color(0.55, 0.58, 0.65))
		v.add_child(l)
	var b_voltar := Button.new()
	b_voltar.text = "VOLTAR"
	EstiloVisual.aplicar_icone(b_voltar, "voltar", 22)
	b_voltar.custom_minimum_size = Vector2(340, 44)
	b_voltar.add_theme_font_size_override("font_size", 19)
	b_voltar.pressed.connect(_ao_voltar)
	v.add_child(b_voltar)

func _ao_voltar() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://menu.tscn")
