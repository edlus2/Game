extends Control
## Tela COMO JOGAR: objetivo, controles, combate e a luz-guia.

var S

func _ready() -> void:
	S = get_node_or_null("/root/Sons")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := FundoSombrio.new()
	fundo.tema = "menu"
	fundo.semente = 23
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)

	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var painel := Estilo.painel()
	painel.custom_minimum_size = Vector2(760, 0)
	centro.add_child(painel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	painel.add_child(vbox)

	var titulo := Estilo.rotulo("COMO JOGAR", 36, Estilo.DOURADO)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(titulo)

	var texto := (
		"A névoa tomou a Cripta das Brasas Frias e o Senhor das Brumas\n"
		+ "aguarda no fundo dela. Você é Kael, o Vigia: atravesse a vila,\n"
		+ "a Floresta do Sussurro e a cripta, e derrote-o.\n\n"
		+ "MOVER:  WASD ou setas do teclado\n"
		+ "LUZ-GUIA:  a luzinha dourada flutua na direção do objetivo\n"
		+ "LUTA:  encoste num inimigo para lutar\n\n"
		+ "NA LUTA (por turnos, em vista lateral):\n"
		+ "• ATACAR — golpe de espada\n"
		+ "• GOLPE RÚNICO — golpe forte, custa 5 de MP\n"
		+ "• DEFENDER — metade do dano e +3 de MP\n"
		+ "• POÇÃO — recupera 25 de HP\n"
		+ "• PARRY — no aviso do ataque inimigo, aperte ESPAÇO\n"
		+ "  (ou o botão PARRY) para anular o golpe e contra-atacar!\n\n"
		+ "Vença lutas para ganhar XP e moedas. Ao subir de nível,\n"
		+ "seu HP máximo e seu ataque aumentam."
	)
	var corpo := Estilo.rotulo(texto, 17)
	vbox.add_child(corpo)

	var b_voltar := Estilo.botao("VOLTAR", 24)
	b_voltar.pressed.connect(_ao_voltar)
	vbox.add_child(b_voltar)

func _ao_voltar() -> void:
	if S != null:
		S.tocar("clique")
	get_tree().change_scene_to_file("res://menu.tscn")
