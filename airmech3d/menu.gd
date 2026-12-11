extends Node3D
## Menu principal: fundo 3D vivo (terreno + câmera orbitando + nave
## patrulhando + bases decorativas) e botões.

var _camera: Camera3D
var _angulo := 0.0
var _clima_menu: Node3D = null

func _ready() -> void:
	# O fundo usa o tema do último mapa jogado (v6: o clima do mapa
	# também aparece aqui, e toca o tema musical dele).
	var tema_menu := String(Dados.MAPAS.get(Jogo.mapa_id, Dados.MAPAS["mapa1"])["tema"])
	Terreno.definir_tema(tema_menu)
	Terreno.definir_bases(Terreno.POS_BASES)
	add_child(Efeitos.criar_ambiente(tema_menu))
	if Jogo.qualidade > 0:
		var clima := Efeitos.criar_clima(tema_menu)
		# Preso à câmera (que orbita): o clima acompanha a vista.
		add_child(clima)
		_clima_menu = clima
	Sons.tocar_musica(tema_menu)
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
	# O clima acompanha a câmera (caixa de emissão sobre o mapa).
	if _clima_menu != null and is_instance_valid(_clima_menu):
		_clima_menu.global_position = Vector3(_camera.global_position.x, 16.0, 0)

func _construir_ui() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(centro)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	centro.add_child(v)
	var titulo := Label.new()
	titulo.text = "AIRMECH 3D"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 60)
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
		["COMO JOGAR", _ao_tutorial],
		["ESTATÍSTICAS", _ao_estatisticas],
		["CONQUISTAS", _ao_conquistas],
		["OPÇÕES", _ao_opcoes],
		["SAIR", _ao_sair],
	]
	for par in botoes:
		var b := Button.new()
		b.text = String(par[0])
		b.custom_minimum_size = Vector2(340, 42)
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
	# Patente e XP (v8): abaixo das moedas, com a barra de progresso.
	var prog_pat := Jogo.progresso_patente()
	var rot_patente := Label.new()
	rot_patente.name = "RotuloPatente"
	if int(prog_pat["xp_proximo"]) < 0:
		rot_patente.text = "PATENTE: %s  •  %d XP" % [String(prog_pat["nome"]), int(prog_pat["xp_atual"])]
	else:
		rot_patente.text = "PATENTE: %s  •  %d/%d XP" % [String(prog_pat["nome"]), int(prog_pat["xp_atual"]), int(prog_pat["xp_proximo"])]
	rot_patente.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rot_patente.add_theme_font_size_override("font_size", 16)
	rot_patente.add_theme_color_override("font_color", Color(0.7, 0.85, 1.0))
	v.add_child(rot_patente)
	var rodape := Label.new()
	rodape.text = "Godot 4.6  •  v11  •  RTS / Tower Offense 3D"
	rodape.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rodape.add_theme_font_size_override("font_size", 14)
	rodape.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	v.add_child(rodape)
	_construir_missoes(ui)
	_construir_desafio(ui)

## Painel de missões diárias (v4), no canto inferior esquerdo: as 3
## missões do dia com progresso (ex.: 1/2), recompensa e o que já
## foi resgatado (✓).
func _construir_missoes(ui: CanvasLayer) -> void:
	Jogo.verificar_missoes_dia()
	var painel := PanelContainer.new()
	painel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	painel.offset_left = 12
	painel.offset_top = -140
	painel.offset_right = 400
	painel.offset_bottom = -12
	ui.add_child(painel)
	var margem := MarginContainer.new()
	margem.add_theme_constant_override("margin_left", 12)
	margem.add_theme_constant_override("margin_right", 12)
	margem.add_theme_constant_override("margin_top", 8)
	margem.add_theme_constant_override("margin_bottom", 8)
	painel.add_child(margem)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	margem.add_child(v)
	var titulo := Label.new()
	titulo.name = "TituloMissoes"
	titulo.text = "MISSÕES DIÁRIAS"
	titulo.add_theme_font_size_override("font_size", 16)
	titulo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	v.add_child(titulo)
	for id in Dados.ORDEM_MISSOES:
		var d: Dictionary = Dados.MISSOES[id]
		var prog := Jogo.progresso_missao(id)
		var meta := int(d["meta"])
		var feita := Jogo.missao_resgatada(id)
		var l := Label.new()
		l.name = "Missao_" + id
		l.text = "%s — %d/%d  (+%d)%s" % [String(d["nome"]), mini(prog, meta), meta, int(d["recompensa"]), "  ✓" if feita else ""]
		l.add_theme_font_size_override("font_size", 14)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if feita:
			l.add_theme_color_override("font_color", Color(0.5, 0.95, 0.5))
		v.add_child(l)

## Desafio semanal (v7), no canto inferior direito: o desafio da
## semana com progresso (ex.: 2/5), recompensa e o que já foi
## resgatado (✓). Fica do lado oposto ao painel de missões.
func _construir_desafio(ui: CanvasLayer) -> void:
	var info := Jogo.desafio_info()
	if info.is_empty():
		return
	var painel := PanelContainer.new()
	painel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	painel.offset_left = -412
	painel.offset_right = -12
	painel.offset_top = -96
	painel.offset_bottom = -12
	ui.add_child(painel)
	var margem := MarginContainer.new()
	margem.add_theme_constant_override("margin_left", 12)
	margem.add_theme_constant_override("margin_right", 12)
	margem.add_theme_constant_override("margin_top", 8)
	margem.add_theme_constant_override("margin_bottom", 8)
	painel.add_child(margem)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	margem.add_child(v)
	var titulo := Label.new()
	titulo.name = "TituloDesafio"
	titulo.text = "DESAFIO SEMANAL"
	titulo.add_theme_font_size_override("font_size", 16)
	titulo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	v.add_child(titulo)
	var l := Label.new()
	l.name = "DesafioSemanal"
	var meta := int(info["meta"])
	l.text = "%s — %d/%d  (+%d)%s" % [String(info["nome"]), mini(Jogo.desafio_progresso, meta), meta, int(info["recompensa"]), "  ✓" if Jogo.desafio_resgatado else ""]
	l.add_theme_font_size_override("font_size", 14)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if Jogo.desafio_resgatado:
		l.add_theme_color_override("font_color", Color(0.5, 0.95, 0.5))
	v.add_child(l)

func _ao_jogar() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://modos.tscn")

func _ao_hangar() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://hangar.tscn")

func _ao_loja() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://loja.tscn")

func _ao_tutorial() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://tutorial.tscn")

func _ao_estatisticas() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://estatisticas.tscn")

func _ao_conquistas() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://conquistas.tscn")

func _ao_opcoes() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://opcoes.tscn")

func _ao_sair() -> void:
	get_tree().quit()
