extends Control
const EstiloVisual := preload("res://estilo_visual.gd")
## Intervalo do torneio / liga (v9): entre as rodadas, mostra o
## placar (rodada vencida, vitórias) e o próximo adversário/mapa,
## com botões CONTINUAR (próxima rodada) e DESISTIR. Desistir ou
## fechar o jogo encerra o torneio sem prêmio (sessão só).

func _ready() -> void:
	var fundo := EstiloVisual.criar_fundo()
	add_child(fundo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var v := VBoxContainer.new()
	# Compacto: título 44 + 5 linhas 20 + 2 botões 46 + 7
	# separações de 8 px = ~336 px, cabe em 648 px.
	v.add_theme_constant_override("separation", 8)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	centro.add_child(v)
	var titulo := Label.new()
	titulo.text = "🏆 TORNEIO"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 44)
	titulo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	v.add_child(titulo)
	# Rodada vencida: a batalha acabou de ser vencida, então a
	# rodada atual já conta como vitória.
	var rodada_vencida := maxi(1, Jogo.torneio_rodada)
	var total := Dados.TORNEIO_RODADAS.size()
	var linhas: Array = [
		"Você venceu a rodada %d de %d!" % [rodada_vencida, total],
		"Vitórias: %d de %d" % [rodada_vencida, total],
		"Moedas: %d" % Jogo.moedas,
	]
	var proxima := rodada_vencida + 1
	if proxima <= total:
		var rodada: Dictionary = Dados.TORNEIO_RODADAS[proxima - 1]
		var mapa_nome := String(Dados.MAPAS[String(rodada["mapa"])]["nome"])
		var dif_nome := String(Dados.DIFICULDADES[String(rodada["dificuldade"])]["nome"])
		linhas.append("Próxima rodada: %d — %s (%s)" % [proxima, mapa_nome, dif_nome])
		linhas.append("Vença as 5 rodadas e ganhe +%d moedas!" % Dados.TORNEIO_PREMIO)
	else:
		linhas.append("Última rodada vencida! O prêmio já entrou.")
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
	Jogo.proxima_rodada_torneio()
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_desistir() -> void:
	Sons.tocar("clique")
	Jogo.encerrar_torneio()
	Jogo.estado = Jogo.Estado.MENU
	get_tree().change_scene_to_file("res://menu.tscn")
