extends Control
## Menu inicial do SOMBRIO: INICIAR JOGO, COMO JOGAR, SAIR e som.

var E
var S
var b_som: Button

func _ready() -> void:
	E = get_node_or_null("/root/Estado")
	S = get_node_or_null("/root/Sons")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := FundoSombrio.new()
	fundo.tema = "menu"
	fundo.mostrar_heroi = true
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)

	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	centro.add_child(vbox)

	var titulo := Estilo.rotulo("SOMBRIO", 96, Estilo.DOURADO)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(titulo)
	var sub := Estilo.rotulo("Um conto de brumas, brasas e um vigia solitário", 22, Estilo.TEXTO_FRACO)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(sub)
	var espaco := Control.new()
	espaco.custom_minimum_size = Vector2(0, 18)
	vbox.add_child(espaco)

	var b_iniciar := Estilo.botao("INICIAR JOGO", 26)
	b_iniciar.pressed.connect(iniciar_jogo)
	vbox.add_child(b_iniciar)
	var b_como := Estilo.botao("COMO JOGAR", 26)
	b_como.pressed.connect(_ao_como_jogar)
	vbox.add_child(b_como)
	var b_mapa := Estilo.botao("MAPA-MÚNDI", 26)
	b_mapa.pressed.connect(_ao_mapa_mundi)
	vbox.add_child(b_mapa)
	var b_sair := Estilo.botao("SAIR", 26)
	b_sair.pressed.connect(_ao_sair)
	vbox.add_child(b_sair)

	b_som = Estilo.botao("SOM: LIGADO", 18)
	b_som.custom_minimum_size = Vector2(220, 44)
	b_som.pressed.connect(_ao_som)
	vbox.add_child(b_som)
	_atualizar_som()

	var rodape := Estilo.rotulo("v3.0  •  Godot 4.6  •  mapa-múndi: arte pintada + fallback por código", 15, Estilo.TEXTO_FRACO)
	rodape.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(rodape)

	if S != null:
		S.iniciar_musica()

func iniciar_jogo() -> void:
	if S != null:
		S.tocar("clique")
	if E != null:
		E.novo_jogo()
	get_tree().change_scene_to_file("res://exploracao.tscn")

func _ao_como_jogar() -> void:
	if S != null:
		S.tocar("clique")
	get_tree().change_scene_to_file("res://como_jogar.tscn")

func _ao_mapa_mundi() -> void:
	if S != null:
		S.tocar("clique")
	get_tree().change_scene_to_file("res://mapa_mundi.tscn")

func _ao_sair() -> void:
	if S != null:
		S.tocar("clique")
	get_tree().quit()

func _ao_som() -> void:
	if S == null:
		return
	var ligado: bool = S.alternar_som()
	if E != null:
		E.som_ligado = ligado
	_atualizar_som()

func _atualizar_som() -> void:
	if b_som == null:
		return
	var ligado := true
	if S != null:
		ligado = not S.mudo
	b_som.text = "SOM: LIGADO" if ligado else "SOM: DESLIGADO"
