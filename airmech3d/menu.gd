extends Node3D
const EstiloVisual := preload("res://estilo_visual.gd")
const FundoMenu := preload("res://fundo_menu.gd")
## Menu principal: fundo 3D vivo (terreno + câmera orbitando + nave
## patrulhando + bases decorativas) e botões.

var _camera: Camera3D
var _angulo := 0.0
var _clima_menu: Node3D = null
var _titulo_menu: Label = null
var _tempo_titulo := 0.0

func _ready() -> void:
	# O fundo usa o tema do último mapa jogado (v6: o clima do mapa
	# também aparece aqui, e toca o tema musical dele).
	var tema_menu := String(Dados.MAPAS.get(Jogo.mapa_id, Dados.MAPAS["mapa1"])["tema"])
	Terreno.definir_tema(tema_menu)
	Terreno.definir_bases(Terreno.POS_BASES)
	add_child(Efeitos.criar_ambiente(tema_menu, Jogo.qualidade))
	var clima := Efeitos.criar_clima(tema_menu, Jogo.qualidade)
	# Preso à câmera (que orbita): o clima acompanha a vista.
	# Qualidade Baixa reduz as partículas (v15), sem sumir de vez.
	add_child(clima)
	_clima_menu = clima
	Sons.tocar_musica(tema_menu)
	var luz := Efeitos.criar_luz(tema_menu, Jogo.qualidade)
	add_child(luz)
	# Fundo animado v13/v14: nuvens, estrelas e silhueta do mapa.
	var fundo_animado = FundoMenu.new()
	fundo_animado.tema = tema_menu
	add_child(fundo_animado)
	var t := Terreno.construir()
	add_child(t["malha"])
	add_child(t["corpo"])
	add_child(t["chao"])
	add_child(t["agua"])
	add_child(t["marcacoes"])
	add_child(Terreno.decoracoes(14 if Jogo.qualidade == 0 else (26 if Jogo.qualidade == 1 else 34)))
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
	_tempo_titulo += delta
	if _titulo_menu != null and is_instance_valid(_titulo_menu):
		var brilho := 0.82 + 0.18 * sin(_tempo_titulo * 2.4)
		_titulo_menu.add_theme_color_override("font_color", Color(1.0, 0.78 + 0.14 * brilho, 0.22 + 0.20 * brilho))
		_titulo_menu.add_theme_color_override("font_shadow_color", Color(0.95, 0.55, 0.08, 0.35 + 0.30 * brilho))
		_titulo_menu.add_theme_constant_override("shadow_offset_x", 0)
		_titulo_menu.add_theme_constant_override("shadow_offset_y", 0)
	var centro := Vector3(0, 2, 0)
	# Órbita em elipse: o mapa é mais largo (160) que fundo (60).
	_camera.global_position = centro + Vector3(sin(_angulo) * 70.0, 30.0, cos(_angulo) * 30.0)
	_camera.look_at_from_position(_camera.global_position, centro, Vector3.UP)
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
	v.add_theme_constant_override("separation", 7)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	centro.add_child(v)
	# Título com presença (v18): maior, espaçado e com linha decorativa.
	var titulo := Label.new()
	titulo.name = "TituloAirMech"
	_titulo_menu = titulo
	titulo.text = "AIRMECH 3D"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_override("font", EstiloVisual.fonte_espacada(5))
	titulo.add_theme_font_size_override("font_size", 62)
	titulo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	titulo.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	titulo.add_theme_constant_override("shadow_offset_x", 3)
	titulo.add_theme_constant_override("shadow_offset_y", 3)
	v.add_child(titulo)
	var subt := Label.new()
	subt.text = "Três modos: Livre, Labirinto e Onda."
	subt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subt.add_theme_font_override("font", EstiloVisual.fonte_espacada(1))
	subt.add_theme_font_size_override("font_size", 19)
	subt.add_theme_color_override("font_color", Color(0.90, 0.94, 1.0))
	subt.add_theme_color_override("font_shadow_color", Color(0.02, 0.08, 0.14, 0.95))
	subt.add_theme_constant_override("shadow_offset_x", 2)
	subt.add_theme_constant_override("shadow_offset_y", 2)
	v.add_child(subt)
	v.add_child(EstiloVisual.linha_decorativa(460.0))
	# Botões (v18): JOGAR primário e maior, SAIR em vermelho discreto.
	var botoes: Array = [
		["JOGAR", _ao_jogar, "jogar", "primario"],
		["HANGAR / TROPAS", _ao_hangar, "hangar", "secundario"],
		["LOJA", _ao_loja, "loja", "secundario"],
		["COMO JOGAR", _ao_tutorial, "tutorial", "secundario"],
		["PROGRESSO E RECORDES", _ao_progresso, "conquistas", "secundario"],
		["ESTATÍSTICAS", _ao_estatisticas, "estatisticas", "secundario"],
		["CONQUISTAS", _ao_conquistas, "conquistas", "secundario"],
		["OPÇÕES", _ao_opcoes, "opcoes", "secundario"],
		["SAIR", _ao_sair, "sair", "perigo"],
	]
	var indice_botao := 0
	for par in botoes:
		var b := Button.new()
		var principal := String(par[0]) == "JOGAR"
		b.text = String(par[0])
		b.custom_minimum_size = Vector2(392, 54) if principal else Vector2(360, 40)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.add_theme_font_override("font", EstiloVisual.fonte_espacada(1))
		b.add_theme_font_size_override("font_size", 24 if principal else 19)
		EstiloVisual.aplicar_icone(b, String(par[2]), 30 if principal else 25)
		EstiloVisual.aplicar_variante(b, String(par[3]))
		var acao: Callable = par[1]
		b.pressed.connect(acao)
		v.add_child(b)
		# Entrada em cascata (v18): fade rápido, um botão depois do outro.
		b.modulate.a = 0.0
		var tween := create_tween()
		tween.tween_interval(0.05 * float(indice_botao))
		tween.tween_property(b, "modulate:a", 1.0, 0.28)
		indice_botao += 1
	_construir_perfil(ui)
	# Rodapé discreto no centro inferior, entre os painéis dos cantos.
	var rodape := Label.new()
	rodape.text = "v23  •  LIVRE  •  LABIRINTO  •  ONDA  •  Godot 4.6"
	rodape.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rodape.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	rodape.offset_left = -220
	rodape.offset_right = 220
	rodape.offset_top = -30
	rodape.offset_bottom = -8
	rodape.add_theme_font_size_override("font_size", 13)
	rodape.add_theme_color_override("font_color", Color(0.78, 0.84, 0.95, 0.9))
	rodape.add_theme_color_override("font_shadow_color", Color(0.02, 0.08, 0.14, 0.95))
	rodape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(rodape)
	_construir_missoes(ui)
	_construir_desafio(ui)

## Cartão de perfil (v18), no canto superior direito: retrato da
## nave equipada, moedas, patente e barra de XP.
func _construir_perfil(ui: CanvasLayer) -> void:
	var painel := PanelContainer.new()
	painel.name = "CartaoPerfilV18"
	EstiloVisual.aplicar_moldura(painel)
	painel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	painel.offset_left = -344
	painel.offset_right = -12
	painel.offset_top = 12
	painel.offset_bottom = 118
	ui.add_child(painel)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	painel.add_child(h)
	var retrato := TextureRect.new()
	retrato.name = "RetratoPerfilV18"
	retrato.custom_minimum_size = Vector2(92, 58)
	retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	retrato.texture = EstiloVisual.retrato_nave(Jogo.nave_equipada, Jogo.skin_equipada)
	h.add_child(retrato)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 3)
	h.add_child(v)
	var linha_moedas := HBoxContainer.new()
	linha_moedas.add_theme_constant_override("separation", 6)
	v.add_child(linha_moedas)
	var icone_moeda := TextureRect.new()
	icone_moeda.custom_minimum_size = Vector2(22, 22)
	icone_moeda.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone_moeda.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icone_moeda.texture = EstiloVisual.icone("moeda", 26)
	linha_moedas.add_child(icone_moeda)
	var moedas := Label.new()
	moedas.name = "RotuloMoedas"
	moedas.text = "MOEDAS: %d" % Jogo.moedas
	moedas.add_theme_font_override("font", EstiloVisual.fonte_espacada(1))
	moedas.add_theme_font_size_override("font_size", 18)
	moedas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	moedas.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	linha_moedas.add_child(moedas)
	# Patente e XP (v8), agora com barra de progresso no cartão.
	var prog_pat := Jogo.progresso_patente()
	var rot_patente := Label.new()
	rot_patente.name = "RotuloPatente"
	if int(prog_pat["xp_proximo"]) < 0:
		rot_patente.text = "PATENTE: %s  •  %d XP" % [String(prog_pat["nome"]), int(prog_pat["xp_atual"])]
	else:
		rot_patente.text = "PATENTE: %s  •  %d/%d XP" % [String(prog_pat["nome"]), int(prog_pat["xp_atual"]), int(prog_pat["xp_proximo"])]
	rot_patente.add_theme_font_size_override("font_size", 13)
	rot_patente.add_theme_color_override("font_color", Color(0.70, 0.85, 1.0))
	v.add_child(rot_patente)
	var barra_xp := EstiloVisual.BarraGradiente.new()
	barra_xp.name = "BarraXpPerfilV18"
	barra_xp.custom_minimum_size = Vector2(0, 12)
	barra_xp.cor_inicio = Color(0.20, 0.55, 1.0)
	barra_xp.cor_meio = Color(0.35, 0.85, 1.0)
	barra_xp.cor_fim = Color(1.0, 0.82, 0.30)
	if int(prog_pat["xp_proximo"]) < 0:
		barra_xp.definir(1.0, 1.0)
	else:
		barra_xp.definir(float(prog_pat["xp_atual"]), float(maxi(1, int(prog_pat["xp_proximo"]))))
	v.add_child(barra_xp)

## Painel de missões diárias (v4; barras de progresso na v22), no
## canto inferior esquerdo: as 3 missões do dia com progresso
## (ex.: 1/2), recompensa e o que já foi resgatado (✓).
func _construir_missoes(ui: CanvasLayer) -> void:
	Jogo.verificar_missoes_dia()
	var painel := PanelContainer.new()
	painel.name = "PainelMissoesDiarias"
	EstiloVisual.aplicar_moldura(painel)
	painel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	painel.offset_left = 12
	painel.offset_top = -236
	painel.offset_right = 366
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
	var titulo := EstiloVisual.cabecalho_secao("MISSÕES DIÁRIAS — RENOVAM AMANHÃ", 15)
	titulo.name = "TituloMissoes"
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
		l.tooltip_text = String(d["descricao"])
		if feita:
			l.add_theme_color_override("font_color", Color(0.5, 0.95, 0.5))
		v.add_child(l)
		# Barra de progresso da missão (v22).
		var barra := EstiloVisual.BarraGradiente.new()
		barra.name = "BarraMissao_" + id
		barra.custom_minimum_size = Vector2(0, 8)
		barra.cor_inicio = Color(0.20, 0.55, 1.0)
		barra.cor_meio = Color(0.35, 0.85, 1.0)
		barra.cor_fim = Color(0.45, 1.0, 0.45)
		barra.definir(float(mini(prog, meta)), float(maxi(1, meta)))
		v.add_child(barra)

## Desafio semanal (v7; barra de progresso na v22), no canto
## inferior direito: o desafio da semana com progresso (ex.: 2/5),
## recompensa e o que já foi resgatado (✓). Fica do lado oposto
## ao painel de missões.
func _construir_desafio(ui: CanvasLayer) -> void:
	var info := Jogo.desafio_info()
	if info.is_empty():
		return
	var painel := PanelContainer.new()
	painel.name = "PainelDesafioSemanal"
	EstiloVisual.aplicar_moldura(painel)
	painel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	painel.offset_left = -378
	painel.offset_right = -12
	painel.offset_top = -148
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
	var titulo := EstiloVisual.cabecalho_secao("DESAFIO SEMANAL — TROCA NA SEGUNDA", 15)
	titulo.name = "TituloDesafio"
	v.add_child(titulo)
	var l := Label.new()
	l.name = "DesafioSemanal"
	var meta := int(info["meta"])
	l.text = "%s — %d/%d  (+%d)%s" % [String(info["nome"]), mini(Jogo.desafio_progresso, meta), meta, int(info["recompensa"]), "  ✓" if Jogo.desafio_resgatado else ""]
	l.add_theme_font_size_override("font_size", 14)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.tooltip_text = String(info.get("descricao", ""))
	if Jogo.desafio_resgatado:
		l.add_theme_color_override("font_color", Color(0.5, 0.95, 0.5))
	v.add_child(l)
	# Barra de progresso do desafio (v22) + descrição visível.
	var barra_d := EstiloVisual.BarraGradiente.new()
	barra_d.name = "BarraDesafioSemanalV22"
	barra_d.custom_minimum_size = Vector2(0, 9)
	barra_d.cor_inicio = Color(1.0, 0.55, 0.15)
	barra_d.cor_meio = Color(1.0, 0.80, 0.20)
	barra_d.cor_fim = Color(0.45, 1.0, 0.45)
	barra_d.definir(float(mini(Jogo.desafio_progresso, meta)), float(maxi(1, meta)))
	v.add_child(barra_d)
	var desc := Label.new()
	desc.name = "DescricaoDesafioV22"
	desc.text = String(info.get("descricao", ""))
	desc.add_theme_font_size_override("font_size", 12)
	desc.add_theme_color_override("font_color", EstiloVisual.COR_TEXTO_SEC)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(desc)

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

func _ao_progresso() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://progresso.tscn")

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
