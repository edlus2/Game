extends Control
## Tela de vitória: o Senhor das Brumas caiu. Estatísticas da campanha.

var E
var S

func _ready() -> void:
	E = get_node_or_null("/root/Estado")
	S = get_node_or_null("/root/Sons")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := FundoSombrio.new()
	fundo.tema = "menu"
	fundo.semente = 71
	fundo.mostrar_heroi = true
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

	var titulo := Estilo.rotulo("VITÓRIA", 56, Estilo.DOURADO)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(titulo)
	var sub := Estilo.rotulo("O Senhor das Brumas se desfez em névoa.\nA Cripta das Brasas Frias volta a silenciar.", 20, Estilo.TEXTO)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(sub)

	var estrelas := Estilo.rotulo("★  ★  ★", 34, Estilo.DOURADO)
	estrelas.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(estrelas)

	var linhas := "Nível final: %d\nLutas vencidas: %d\nDano causado: %d\nMoedas: %d\nTempo: %s"
	if E != null:
		linhas = linhas % [E.nivel, E.lutas_vencidas, E.dano_causado, E.moedas, E.tempo_formatado()]
	var stats := Estilo.rotulo(linhas, 20)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(stats)

	var b_novo := Estilo.botao("JOGAR NOVAMENTE", 22)
	b_novo.pressed.connect(_ao_novo)
	vbox.add_child(b_novo)
	var b_menu := Estilo.botao("VOLTAR AO MENU", 22)
	b_menu.pressed.connect(_ao_menu)
	vbox.add_child(b_menu)

func _ao_novo() -> void:
	if S != null:
		S.tocar("clique")
	if E != null:
		E.novo_jogo()
	get_tree().change_scene_to_file("res://exploracao.tscn")

func _ao_menu() -> void:
	if S != null:
		S.tocar("clique")
	get_tree().change_scene_to_file("res://menu.tscn")
