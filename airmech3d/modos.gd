extends Control
## Seleção de modos (v2): Campanha com 3 mapas (desbloqueio
## sequencial: vencer o anterior abre o próximo), Batalha Rápida
## (Mapa 1 — Planície) e Sobrevivência (em breve, desativada).

func _ready() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0.06, 0.08, 0.14)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	centro.add_child(v)
	var titulo := Label.new()
	titulo.text = "ESCOLHER MODO"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 36)
	titulo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	v.add_child(titulo)
	for id in Dados.ORDEM_MAPAS:
		var d: Dictionary = Dados.MAPAS[id]
		var nome: String = String(d["nome"]).to_upper()
		var numero := int(id.trim_prefix("mapa"))
		if Jogo.mapa_desbloqueado(id):
			v.add_child(_botao("CAMPANHA  —  MAPA %d: %s" % [numero, nome], true, func() -> void: _ao_campanha(id)))
		else:
			var anterior: String = Dados.ORDEM_MAPAS[numero - 2]
			var nome_ant: String = String(Dados.MAPAS[anterior]["nome"])
			v.add_child(_botao("🔒  MAPA %d: %s  —  Vença o mapa %s" % [numero, nome, nome_ant], false, Callable()))
	v.add_child(_botao("BATALHA RÁPIDA  —  MAPA 1: PLANÍCIE", true, _ao_rapida))
	v.add_child(_botao("SOBREVIVÊNCIA  (Em breve)", false, Callable()))
	v.add_child(_botao("VOLTAR", true, _ao_voltar))

func _botao(texto: String, habilitado: bool, acao: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(520, 54)
	b.add_theme_font_size_override("font_size", 18)
	b.disabled = not habilitado
	if habilitado and acao.is_valid():
		b.pressed.connect(acao)
	return b

func _ao_campanha(id: String) -> void:
	Sons.tocar("clique")
	Jogo.iniciar_partida("campanha", id)
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_rapida() -> void:
	Sons.tocar("clique")
	Jogo.iniciar_partida("rapida", "mapa1")
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_voltar() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://menu.tscn")
