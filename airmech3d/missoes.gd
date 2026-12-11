extends Control
const EstiloVisual := preload("res://estilo_visual.gd")
## Missões da História (v12; 10 capítulos em duas colunas na v15): lista dos capítulos jogáveis, cada
## um com objetivo próprio e diálogo antes/depois. Os capítulos
## desbloqueiam em sequência; a primeira vitória paga +150 moedas,
## repetir paga +30. Capítulo trancado mostra o que falta vencer.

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
	titulo.text = "MISSÕES DA HISTÓRIA"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 28)
	titulo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	v.add_child(titulo)
	var subt := Label.new()
	subt.text = "10 capítulos do Comandante Azul contra a General Vermelha.\nPrimeira vitória: +%d moedas  •  repetir: +%d moedas" % [Dados.MISSAO_RECOMPENSA_PRIMEIRA, Dados.MISSAO_RECOMPENSA_REPETIR]
	subt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subt.add_theme_font_size_override("font_size", 14)
	subt.add_theme_color_override("font_color", Color(0.85, 0.85, 0.9))
	v.add_child(subt)
	var grade := GridContainer.new()
	grade.columns = 2
	grade.add_theme_constant_override("h_separation", 12)
	grade.add_theme_constant_override("v_separation", 8)
	v.add_child(grade)
	for i in range(Dados.MISSOES_HISTORIA.size()):
		var capitulo := i + 1
		var info: Dictionary = Dados.MISSOES_HISTORIA[i]
		var nome_mapa := String(Dados.MAPAS[String(info["mapa"])]["nome"])
		var b := Button.new()
		b.custom_minimum_size = Vector2(545, 66)
		b.clip_text = true
		EstiloVisual.aplicar_icone(b, "mapa", 24)
		b.add_theme_font_size_override("font_size", 13)
		if Jogo.missao_capitulo_desbloqueado(capitulo):
			var marca := "✓ " if Jogo.missao_capitulo_concluido(capitulo) else ""
			var premio := Dados.MISSAO_RECOMPENSA_REPETIR if Jogo.missao_capitulo_concluido(capitulo) else Dados.MISSAO_RECOMPENSA_PRIMEIRA
			var objetivo_curto := String(info["objetivo"]).replace("Capture todas as bases neutras antes de destruir a base inimiga", "Capture todas as neutras antes da base inimiga")
			b.text = "%sCAPÍTULO %d — %s  (%s)\nObjetivo: %s  •  +%d moedas" % [marca, capitulo, String(info["nome"]), nome_mapa, objetivo_curto, premio]
			var cap: int = capitulo
			b.pressed.connect(func() -> void: _ao_capitulo(cap))
		else:
			b.text = "🔒  CAPÍTULO %d — %s\nVença o Capítulo %d para desbloquear" % [capitulo, String(info["nome"]), capitulo - 1]
			b.disabled = true
		grade.add_child(b)
	var voltar := Button.new()
	voltar.text = "VOLTAR"
	voltar.custom_minimum_size = Vector2(520, 40)
	voltar.add_theme_font_size_override("font_size", 17)
	voltar.pressed.connect(_ao_voltar)
	v.add_child(voltar)

func _ao_capitulo(capitulo: int) -> void:
	Sons.tocar("clique")
	Jogo.iniciar_missao(capitulo)
	# Diálogo do capítulo antes da batalha (tela de história).
	Jogo.historia_modo = "missao_antes"
	get_tree().change_scene_to_file("res://historia.tscn")

func _ao_voltar() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://modos.tscn")
