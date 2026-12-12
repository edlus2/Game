extends Control
const EstiloVisual := preload("res://estilo_visual.gd")
## Estatísticas locais (v5): partidas, vitórias, derrotas, melhor
## onda no Sobrevivência, moedas totais, bases capturadas e o
## recorde (melhor onda + maior sequência de vitórias). Tudo lido
## de Jogo.estatisticas (persistido no config, nunca zerado).

func _ready() -> void:
	var fundo := EstiloVisual.criar_fundo()
	add_child(fundo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	centro.add_child(v)
	v.add_child(EstiloVisual.titulo_tela("ESTATÍSTICAS", 32))
	v.add_child(EstiloVisual.linha_decorativa(440.0))
	# Cartão com os números (v18).
	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(560, 0)
	EstiloVisual.aplicar_cartao(painel)
	v.add_child(painel)
	var cartao := VBoxContainer.new()
	cartao.add_theme_constant_override("separation", 10)
	painel.add_child(cartao)
	var e: Dictionary = Jogo.estatisticas
	var partidas := int(e.get("partidas", 0))
	var vitorias := int(e.get("vitorias", 0))
	var derrotas := int(e.get("derrotas", 0))
	var pct := 0.0
	if partidas > 0:
		pct = 100.0 * float(vitorias) / float(partidas)
	var linhas: Array = [
		"Partidas jogadas: %d" % partidas,
		"Vitórias: %d  •  Derrotas: %d  (%.0f%% de vitórias)" % [vitorias, derrotas, pct],
		"Recorde do modo Onda: %d ondas" % Jogo.onda_recorde,
		"Vitórias no Livre: %d  •  Fases do Labirinto: %d/9" % [int(e.get("vitorias_livre", 0)), Jogo.fases_labirinto_vencidas_qtd()],
		"Moedas totais ganhas: %d" % int(e.get("moedas_totais", 0)),
		"Bases neutras capturadas: %d" % int(e.get("bases_capturadas", 0)),
	]
	for linha in linhas:
		var l := Label.new()
		l.name = "Estat_" + String(linha).split(":")[0].replace(" ", "_")
		l.text = String(linha)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 19)
		cartao.add_child(l)
	var recorde := Label.new()
	recorde.name = "Recorde"
	recorde.text = "★ RECORDE DO ONDA: %d ondas  •  sequência de %d vitórias" % [Jogo.onda_recorde, int(e.get("melhor_sequencia", 0))]
	recorde.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	recorde.add_theme_font_size_override("font_size", 20)
	recorde.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	cartao.add_child(recorde)
	var b_voltar := Button.new()
	b_voltar.text = "VOLTAR"
	EstiloVisual.aplicar_icone(b_voltar, "voltar", 22)
	b_voltar.custom_minimum_size = Vector2(340, 50)
	b_voltar.add_theme_font_size_override("font_size", 19)
	b_voltar.pressed.connect(_ao_voltar)
	v.add_child(b_voltar)

func _ao_voltar() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://menu.tscn")
