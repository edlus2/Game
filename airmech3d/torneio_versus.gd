extends Control
const EstiloVisual := preload("res://estilo_visual.gd")
## Intervalo do torneio versus 2P (v11): entre as partidas da
## melhor de 3, mostra o placar (ex.: "P1 1 × 0 P2 — partida 2 de
## até 3"), com botões CONTINUAR (próxima partida) e DESISTIR.
## Empate não conta ponto e a partida se repete. Desistir ou fechar
## o jogo encerra o torneio sem prêmio (sessão só).

func _ready() -> void:
	var fundo := EstiloVisual.criar_fundo()
	add_child(fundo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	centro.add_child(v)
	var titulo := Label.new()
	titulo.text = "🏆 TORNEIO VERSUS 2P"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 44)
	titulo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	v.add_child(titulo)
	if Jogo.torneio_versus_empate:
		# Empate com visual próprio (v14): azul × vermelho e a
		# balança equilibrada. Textos e botões continuam os mesmos.
		var empate := EstiloVisual.EmpateVersus.new()
		empate.name = "EmpateVersusV14"
		empate.set_meta("empate", true)
		v.add_child(empate)
	var p1 := Jogo.torneio_versus_placar_p1
	var p2 := Jogo.torneio_versus_placar_p2
	var linhas: Array = []
	if Jogo.torneio_versus_empate:
		linhas.append("Empate! As duas bases caíram juntas — ninguém marca ponto.")
	elif Jogo.ultimo_resultado == "vitoria":
		linhas.append("Jogador 1 venceu a partida!")
	else:
		linhas.append("Jogador 2 venceu a partida!")
	linhas.append("Placar: P1 %d × %d P2" % [p1, p2])
	linhas.append("Próxima: partida %d de até 3 — quem vencer 2 é campeão!" % Jogo.partida_torneio_versus())
	linhas.append("Campeão ganha +%d moedas para a conta." % Dados.TORNEIO_VERSUS_PREMIO)
	for linha in linhas:
		var l := Label.new()
		l.text = String(linha)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 20)
		v.add_child(l)
	var b_continuar := Button.new()
	b_continuar.text = "CONTINUAR"
	EstiloVisual.aplicar_icone(b_continuar, "avancar", 22)
	b_continuar.custom_minimum_size = Vector2(380, 46)
	b_continuar.add_theme_font_size_override("font_size", 20)
	b_continuar.pressed.connect(_ao_continuar)
	v.add_child(b_continuar)
	var b_desistir := Button.new()
	b_desistir.text = "DESISTIR DO TORNEIO"
	EstiloVisual.aplicar_icone(b_desistir, "sair", 20)
	b_desistir.custom_minimum_size = Vector2(380, 46)
	b_desistir.add_theme_font_size_override("font_size", 20)
	b_desistir.pressed.connect(_ao_desistir)
	v.add_child(b_desistir)
	var aviso := Label.new()
	aviso.text = "Desistir ou fechar o jogo encerra o torneio sem prêmio."
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso.add_theme_font_size_override("font_size", 16)
	aviso.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	v.add_child(aviso)

func _ao_continuar() -> void:
	Sons.tocar("clique")
	Jogo.proxima_partida_torneio_versus()
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_desistir() -> void:
	Sons.tocar("clique")
	Jogo.encerrar_torneio_versus()
	Jogo.estado = Jogo.Estado.MENU
	get_tree().change_scene_to_file("res://menu.tscn")
