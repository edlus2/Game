extends Control
## Tela de derrota: Kael caiu. Voltar ao início ou ao menu.

var E
var S

func _ready() -> void:
	E = get_node_or_null("/root/Estado")
	S = get_node_or_null("/root/Sons")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := FundoSombrio.new()
	fundo.tema = "masmorra"
	fundo.semente = 91
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)

	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var painel := Estilo.painel()
	painel.custom_minimum_size = Vector2(640, 0)
	centro.add_child(painel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	painel.add_child(vbox)

	var titulo := Estilo.rotulo("DERROTA", 56, Estilo.VERMELHO)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(titulo)
	var sub := Estilo.rotulo("Kael caiu... mas a névoa não venceu a história.\nO Vigia sempre se levanta.", 20, Estilo.TEXTO)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(sub)

	var linhas := "Nível: %d   •   Lutas vencidas: %d   •   Tempo: %s"
	if E != null:
		linhas = linhas % [E.nivel, E.lutas_vencidas, E.tempo_formatado()]
	var stats := Estilo.rotulo(linhas, 18, Estilo.TEXTO_FRACO)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(stats)

	var b_novo := Estilo.botao("VOLTAR AO INÍCIO", 22)
	b_novo.pressed.connect(_ao_inicio)
	vbox.add_child(b_novo)
	var b_menu := Estilo.botao("VOLTAR AO MENU", 22)
	b_menu.pressed.connect(_ao_menu)
	vbox.add_child(b_menu)

func _ao_inicio() -> void:
	if S != null:
		S.tocar("clique")
	if E != null:
		E.novo_jogo()
	get_tree().change_scene_to_file("res://exploracao.tscn")

func _ao_menu() -> void:
	if S != null:
		S.tocar("clique")
	get_tree().change_scene_to_file("res://menu.tscn")
