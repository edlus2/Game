extends Node2D
## Cena principal do jogo Arena.
## Mapa: fortaleza azul (jogador, oeste), fortaleza laranja (inimigo, leste)
## e 3 postos neutros (centro, norte, sul). Destruir a fortaleza inimiga = vitória.

const LARGURA := 1280.0
const ALTURA := 720.0

var jogador: AirMech
var inimigo: AirMech
var fortaleza_jogador: Base
var fortaleza_inimiga: Base
var posto_centro: Base
var posto_norte: Base
var posto_sul: Base

var tempo := 0.0
var fim_de_jogo := false
var vitoria := false
var total_tiros := 0
var total_tanques_produzidos := 0

var manchas: Array = []
var arvores: Array = []

var hp_bar: ProgressBar
var hp_label: Label
var modo_label: Label
var carga_label: Label
var bases_label: Label
var unidades_label: Label
var tempo_label: Label
var fort_label: Label
var overlay: CenterContainer
var titulo_fim: Label
var sub_fim: Label

func _ready() -> void:
	Entrada.configurar()
	add_to_group("arena")
	_gerar_decoracao()
	fortaleza_jogador = _criar_base("fortaleza", 1, Vector2(130, 360))
	fortaleza_inimiga = _criar_base("fortaleza", 2, Vector2(1150, 360))
	posto_centro = _criar_base("posto", 0, Vector2(640, 360))
	posto_norte = _criar_base("posto", 0, Vector2(640, 150))
	posto_sul = _criar_base("posto", 0, Vector2(640, 570))
	jogador = _criar_airmech(1, Vector2(250, 360), false)
	inimigo = _criar_airmech(2, Vector2(1030, 360), true)
	_criar_hud()
	_criar_overlay_fim()

func _gerar_decoracao() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261206
	var pontos_chave: Array[Vector2] = [
		Vector2(130, 360), Vector2(1150, 360),
		Vector2(640, 360), Vector2(640, 150), Vector2(640, 570),
		Vector2(250, 360), Vector2(1030, 360)]
	for i in 46:
		var p := Vector2(rng.randf_range(20, 1260), rng.randf_range(20, 700))
		var cor := Color(0.10, 0.17, 0.10) if i % 2 == 0 else Color(0.17, 0.24, 0.13)
		manchas.append([p, rng.randf_range(18, 60), cor])
	var tentativas := 0
	while arvores.size() < 26 and tentativas < 300:
		tentativas += 1
		var p := Vector2(rng.randf_range(50, 1230), rng.randf_range(50, 670))
		var ok := true
		for c in pontos_chave:
			if p.distance_to(c) < 120.0:
				ok = false
		if ok:
			arvores.append(p)

func _draw() -> void:
	draw_rect(Rect2(0, 0, LARGURA, ALTURA), Color(0.13, 0.20, 0.12))
	for m in manchas:
		draw_circle(m[0], m[1], m[2])
	for a in arvores:
		draw_circle(a + Vector2(2, 3), 13, Color(0, 0, 0, 0.25))
		draw_circle(a, 12, Color(0.08, 0.28, 0.10))
		draw_circle(a + Vector2(-4, -3), 6, Color(0.12, 0.38, 0.13))
	draw_rect(Rect2(0, 0, LARGURA, ALTURA), Color(0.35, 0.32, 0.25), false, 6.0)
	var y := 40.0
	while y < ALTURA - 40:
		draw_line(Vector2(640, y), Vector2(640, y + 18), Color(1, 1, 1, 0.12), 3.0)
		y += 40.0

func _criar_base(tipo: String, dono: int, pos: Vector2) -> Base:
	var b := Base.new()
	b.tipo = tipo
	b.dono = dono
	b.position = pos
	add_child(b)
	return b

func _criar_airmech(dono: int, pos: Vector2, eh_inimigo: bool) -> AirMech:
	var a := AirMech.new()
	a.dono = dono
	a.position = pos
	a.eh_inimigo = eh_inimigo
	add_child(a)
	return a

func criar_tanque(dono: int, pos: Vector2) -> Tanque:
	var t := Tanque.new()
	t.dono = dono
	t.position = pos
	add_child(t)
	total_tanques_produzidos += 1
	return t

func criar_projetil(pos: Vector2, dir: Vector2, dono: int, dano: int, vel: float, pode_ar: bool) -> void:
	var p := Projetil.new()
	p.position = pos
	p.direcao = dir.normalized()
	p.dono = dono
	p.dano = dano
	p.velocidade = vel
	p.pode_atingir_ar = pode_ar
	add_child(p)
	total_tiros += 1

func tentar_pegar_soltar(am: AirMech) -> void:
	if am.carregando != null:
		var t := am.carregando
		am.carregando = null
		t.position = am.position + Vector2(46, 0).rotated(am.angulo)
		t.position.x = clampf(t.position.x, 40.0, 1240.0)
		t.position.y = clampf(t.position.y, 40.0, 680.0)
		t.set_carregado(false)
		return
	# Pegar: só perto da própria fortaleza ou de um posto próprio.
	var perto_base := false
	for b in get_tree().get_nodes_in_group("fortalezas"):
		if int(b.get("dono")) == am.dono and am.position.distance_to(b.position) < 160.0:
			perto_base = true
	if not perto_base:
		for b in get_tree().get_nodes_in_group("postos"):
			if int(b.get("dono")) == am.dono and am.position.distance_to(b.position) < 160.0:
				perto_base = true
	if not perto_base:
		return
	var melhor: Tanque = null
	var melhor_d := 120.0
	for n in get_tree().get_nodes_in_group("tanques"):
		var t := n as Tanque
		if t == null or t.dono != am.dono or t.sendo_carregado:
			continue
		var d := am.position.distance_to(t.position)
		if d < melhor_d:
			melhor_d = d
			melhor = t
	if melhor != null:
		melhor.set_carregado(true)
		am.carregando = melhor

func fortaleza_destruida(b: Base) -> void:
	if fim_de_jogo:
		return
	fim_de_jogo = true
	vitoria = b.dono == 2
	titulo_fim.text = "VITÓRIA!" if vitoria else "DERROTA"
	titulo_fim.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2) if vitoria else Color(1.0, 0.35, 0.25))
	sub_fim.text = "Você destruiu a fortaleza inimiga!" if vitoria else "Sua fortaleza foi destruída."
	_atualizar_hud()
	overlay.visible = true
	get_tree().paused = true

func contar_tanques(dono: int) -> int:
	var n := 0
	for t in get_tree().get_nodes_in_group("tanques"):
		if int(t.get("dono")) == dono:
			n += 1
	return n

func contar_bases(dono: int) -> int:
	var n := 0
	for b in get_tree().get_nodes_in_group("fortalezas"):
		if int(b.get("dono")) == dono and b.get("destruida") != true:
			n += 1
	for b in get_tree().get_nodes_in_group("postos"):
		if int(b.get("dono")) == dono:
			n += 1
	return n

func _process(delta: float) -> void:
	if fim_de_jogo:
		return
	tempo += delta
	_atualizar_hud()

func _atualizar_hud() -> void:
	if jogador == null or fortaleza_jogador == null or fortaleza_inimiga == null:
		return
	hp_bar.value = jogador.hp
	hp_label.text = "HP %d" % jogador.hp
	modo_label.text = "MODO: " + ("NAVE" if jogador.modo == "nave" else "MECH")
	carga_label.text = "CARGA: TANQUE" if jogador.carregando != null else "CARGA: —"
	bases_label.text = "BASES %d x %d" % [contar_bases(1), contar_bases(2)]
	unidades_label.text = "UNIDADES %d x %d" % [contar_tanques(1), contar_tanques(2)]
	var m := int(tempo) / 60
	var s := int(tempo) % 60
	tempo_label.text = "%02d:%02d" % [m, s]
	fort_label.text = "FORTALEZAS %d x %d" % [fortaleza_jogador.hp, fortaleza_inimiga.hp]

func reiniciar() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func ir_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://menu.tscn")

func _rotulo(texto: String, tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l

func _criar_hud() -> void:
	var camada := CanvasLayer.new()
	add_child(camada)
	var hud := Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(hud)
	var barra := ColorRect.new()
	barra.color = Color(0, 0, 0, 0.55)
	barra.set_anchors_preset(Control.PRESET_TOP_WIDE)
	barra.offset_bottom = 46
	hud.add_child(barra)
	var hbox := HBoxContainer.new()
	hbox.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hbox.offset_left = 12
	hbox.offset_right = -12
	hbox.offset_top = 6
	hbox.offset_bottom = 40
	hbox.add_theme_constant_override("separation", 18)
	hud.add_child(hbox)
	hp_bar = ProgressBar.new()
	hp_bar.min_value = 0
	hp_bar.max_value = 100
	hp_bar.value = 100
	hp_bar.show_percentage = false
	hp_bar.custom_minimum_size = Vector2(150, 22)
	hp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb_fundo := StyleBoxFlat.new()
	sb_fundo.bg_color = Color(0.1, 0.1, 0.1)
	sb_fundo.set_corner_radius_all(4)
	hp_bar.add_theme_stylebox_override("background", sb_fundo)
	var sb_fill := StyleBoxFlat.new()
	sb_fill.bg_color = Color(0.3, 0.85, 0.3)
	sb_fill.set_corner_radius_all(4)
	hp_bar.add_theme_stylebox_override("fill", sb_fill)
	hbox.add_child(hp_bar)
	hp_label = _rotulo("HP 100", 20, Color(1, 1, 1))
	hbox.add_child(hp_label)
	modo_label = _rotulo("MODO: NAVE", 20, Color(0.5, 0.9, 1.0))
	hbox.add_child(modo_label)
	carga_label = _rotulo("CARGA: —", 20, Color(1, 1, 1))
	hbox.add_child(carga_label)
	bases_label = _rotulo("BASES 1 x 1", 20, Color(1, 1, 1))
	hbox.add_child(bases_label)
	unidades_label = _rotulo("UNIDADES 0 x 0", 20, Color(1, 1, 1))
	hbox.add_child(unidades_label)
	fort_label = _rotulo("FORTALEZAS 300 x 300", 20, Color(1, 0.9, 0.5))
	hbox.add_child(fort_label)
	tempo_label = _rotulo("00:00", 20, Color(1, 1, 1))
	hbox.add_child(tempo_label)

func _criar_overlay_fim() -> void:
	var camada := CanvasLayer.new()
	add_child(camada)
	overlay = CenterContainer.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.visible = false
	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	camada.add_child(overlay)
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.07, 0.12, 0.98)
	sb.border_color = Color(0.85, 0.7, 0.25)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 48
	sb.content_margin_right = 48
	sb.content_margin_top = 32
	sb.content_margin_bottom = 32
	pc.add_theme_stylebox_override("panel", sb)
	overlay.add_child(pc)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	pc.add_child(vbox)
	titulo_fim = _rotulo("VITÓRIA!", 64, Color(1.0, 0.85, 0.2))
	titulo_fim.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(titulo_fim)
	sub_fim = _rotulo("", 22, Color(0.92, 0.92, 0.92))
	sub_fim.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(sub_fim)
	var b_novo := Button.new()
	b_novo.text = "JOGAR DE NOVO"
	b_novo.custom_minimum_size = Vector2(320, 56)
	b_novo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b_novo.add_theme_font_size_override("font_size", 26)
	b_novo.pressed.connect(reiniciar)
	vbox.add_child(b_novo)
	var b_menu := Button.new()
	b_menu.text = "MENU INICIAL"
	b_menu.custom_minimum_size = Vector2(320, 56)
	b_menu.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b_menu.add_theme_font_size_override("font_size", 26)
	b_menu.pressed.connect(ir_menu)
	vbox.add_child(b_menu)
