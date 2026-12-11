class_name ConfigUI
const EstiloVisual := preload("res://estilo_visual.gd")
## Painel de configurações reutilizável (menu e pausa da batalha):
## volume (slider, funcional) + qualidade gráfica (3 botões, funcional).

static func construir() -> PanelContainer:
	var painel := PanelContainer.new()
	EstiloVisual.aplicar_moldura(painel)
	painel.set_anchors_preset(Control.PRESET_CENTER)
	painel.custom_minimum_size = Vector2(400, 280)
	painel.offset_left = -200
	painel.offset_right = 200
	painel.offset_top = -140
	painel.offset_bottom = 140
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	painel.add_child(v)
	var titulo := Label.new()
	titulo.text = "CONFIGURAÇÕES"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 22)
	v.add_child(titulo)
	var rot_vol := Label.new()
	rot_vol.text = "Volume"
	v.add_child(rot_vol)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = Jogo.volume
	slider.custom_minimum_size = Vector2(0, 28)
	v.add_child(slider)
	var rot_vol_valor := Label.new()
	rot_vol_valor.text = "Volume: %d%%" % int(Jogo.volume * 100.0)
	v.add_child(rot_vol_valor)
	slider.value_changed.connect(func(valor: float) -> void:
		Jogo.volume = valor
		Jogo.aplicar_volume()
		Jogo.salvar_config()
		rot_vol_valor.text = "Volume: %d%%" % int(valor * 100.0)
	)
	var rot_q := Label.new()
	rot_q.text = "Qualidade gráfica"
	v.add_child(rot_q)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	v.add_child(h)
	var grupo := ButtonGroup.new()
	var nomes := ["Baixa", "Média", "Alta"]
	for i in range(3):
		var b := Button.new()
		b.text = nomes[i]
		b.toggle_mode = true
		b.button_group = grupo
		b.button_pressed = (Jogo.qualidade == i)
		b.custom_minimum_size = Vector2(110, 40)
		var nivel := i
		b.pressed.connect(func() -> void:
			Jogo.qualidade = nivel
			Jogo.aplicar_qualidade()
			Jogo.salvar_config()
		)
		h.add_child(b)
	var fechar := Button.new()
	fechar.text = "FECHAR"
	fechar.custom_minimum_size = Vector2(0, 44)
	fechar.pressed.connect(func() -> void: painel.hide())
	v.add_child(fechar)
	return painel
