extends Node3D
## Menu principal: fundo 3D vivo (terreno + câmera orbitando + nave
## patrulhando + bases decorativas) e botões.

var _camera: Camera3D
var _angulo := 0.0
var _painel_config: PanelContainer

func _ready() -> void:
	Terreno.definir_tema("planicie")
	Terreno.definir_bases(Terreno.POS_BASES)
	add_child(Efeitos.criar_ambiente("planicie"))
	var luz := Efeitos.criar_luz()
	luz.shadow_enabled = Jogo.qualidade > 0
	add_child(luz)
	var t := Terreno.construir()
	add_child(t["malha"])
	add_child(t["corpo"])
	add_child(t["chao"])
	for dados_base in [[0, Terreno.POS_BASE_JOGADOR], [1, Terreno.POS_BASE_INIMIGO], [2, Terreno.POS_NEUTRA_ESQ]]:
		var b := Base.new()
		var p: Vector2 = dados_base[1]
		add_child(b)
		b.configurar(dados_base[0], dados_base[0] != 2, Vector3(p.x, Terreno.altura(p.x, p.y), p.y))
	var nave := Nave.new()
	nave.dono = 0
	nave.e_jogador = false
	add_child(nave)
	nave.global_position = Vector3(-50, Terreno.altura(-50, -10) + 7.0, -10)
	nave.definir_patrulha([Vector3(-50, 0, -10), Vector3(50, 0, -10), Vector3(50, 0, 10), Vector3(-50, 0, 10)])
	_camera = Camera3D.new()
	_camera.fov = 55.0
	_camera.current = true
	add_child(_camera)
	_construir_ui()

func _process(delta: float) -> void:
	_angulo += delta * 0.05
	var centro := Vector3(0, 2, 0)
	# Órbita em elipse: o mapa é mais largo (160) que fundo (60).
	_camera.global_position = centro + Vector3(sin(_angulo) * 70.0, 30.0, cos(_angulo) * 30.0)
	_camera.look_at(centro, Vector3.UP)

func _construir_ui() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(centro)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	centro.add_child(v)
	var titulo := Label.new()
	titulo.text = "AIRMECH 3D"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 72)
	titulo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	titulo.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	titulo.add_theme_constant_override("shadow_offset_x", 3)
	titulo.add_theme_constant_override("shadow_offset_y", 3)
	v.add_child(titulo)
	var subt := Label.new()
	subt.text = "Domine as bases. Comande a nave."
	subt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subt.add_theme_font_size_override("font_size", 20)
	v.add_child(subt)
	var botoes: Array = [
		["JOGAR", _ao_jogar],
		["HANGAR / TROPAS", _ao_hangar],
		["LOJA", _ao_loja],
		["CONFIGURAÇÕES", _ao_config],
		["SAIR", _ao_sair],
	]
	for par in botoes:
		var b := Button.new()
		b.text = String(par[0])
		b.custom_minimum_size = Vector2(340, 52)
		b.add_theme_font_size_override("font_size", 20)
		var acao: Callable = par[1]
		b.pressed.connect(acao)
		v.add_child(b)
	var moedas := Label.new()
	moedas.name = "RotuloMoedas"
	moedas.text = "MOEDAS: %d" % Jogo.moedas
	moedas.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	moedas.add_theme_font_size_override("font_size", 20)
	moedas.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	v.add_child(moedas)
	var rodape := Label.new()
	rodape.text = "Godot 4.6  •  v3  •  RTS / Tower Offense 3D"
	rodape.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rodape.add_theme_font_size_override("font_size", 14)
	rodape.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	v.add_child(rodape)
	_painel_config = ConfigUI.construir()
	_painel_config.visible = false
	ui.add_child(_painel_config)

func _ao_jogar() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://modos.tscn")

func _ao_hangar() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://hangar.tscn")

func _ao_loja() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://loja.tscn")

func _ao_config() -> void:
	Sons.tocar("clique")
	_painel_config.visible = true

func _ao_sair() -> void:
	get_tree().quit()
