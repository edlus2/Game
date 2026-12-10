extends Control
## Seleção de modos: Campanha (Mapa 1 jogável, Mapa 2 em breve),
## Batalha Rápida e Sobrevivência (em breve, botão desativado).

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
	v.add_child(_botao("CAMPANHA  —  MAPA 1: PLANÍCIE", true, _ao_campanha_mapa1))
	v.add_child(_botao("CAMPANHA  —  MAPA 2: DESERTO  (Em breve)", false, Callable()))
	v.add_child(_botao("BATALHA RÁPIDA", true, _ao_rapida))
	v.add_child(_botao("SOBREVIVÊNCIA  (Em breve)", false, Callable()))
	v.add_child(_botao("VOLTAR", true, _ao_voltar))

func _botao(texto: String, habilitado: bool, acao: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(460, 54)
	b.add_theme_font_size_override("font_size", 18)
	b.disabled = not habilitado
	if habilitado and acao.is_valid():
		b.pressed.connect(acao)
	return b

func _ao_campanha_mapa1() -> void:
	Sons.tocar("clique")
	Jogo.iniciar_partida("campanha_mapa1", "Planície")
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_rapida() -> void:
	Sons.tocar("clique")
	Jogo.iniciar_partida("rapida", "Planície")
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_voltar() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://menu.tscn")
