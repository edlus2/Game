extends Node2D
## Exploração top-down do SOMBRIO: 3 áreas ligadas (vila, floresta, cripta),
## luz-guia (wisp) apontando o objetivo, inimigos no mapa e saídas.

const LIMITES := Rect2(16, 76, 1120, 556)
const VELOCIDADE := 210.0

var E
var S
var area := "vilarejo"
var pos_jogador := Vector2(576, 420)
var tempo := 0.0
var trava_luta := false
var banner_t := 0.0

var hud_hp: ProgressBar
var hud_mp: ProgressBar
var lab_hp: Label
var lab_mp: Label
var lab_nivel: Label
var lab_moedas: Label
var lab_pocoes: Label
var lab_area: Label
var lab_objetivo: Label
var lab_fala: Label
var lab_banner: Label
var b_som: Button

var AREAS := {}

func _ready() -> void:
	E = get_node_or_null("/root/Estado")
	S = get_node_or_null("/root/Sons")
	if E != null:
		area = E.area_atual
		pos_jogador = E.pos_antes_luta
	_definir_areas()
	_criar_hud()
	_mostrar_banner()
	if S != null:
		S.iniciar_musica()

func _definir_areas() -> void:
	AREAS["vilarejo"] = {
		"nome": "Vila do Vale Cinzento",
		"objetivo": "Siga a luz-guia até a floresta, a leste.",
		"chao_a": Color(0.13, 0.16, 0.11), "chao_b": Color(0.11, 0.14, 0.10),
		"caminho": [Rect2(500, 300, 620, 70)],
		"arvores": [Vector2(120, 160), Vector2(220, 130), Vector2(90, 480), Vector2(300, 540),
			Vector2(1010, 150), Vector2(950, 520), Vector2(700, 130), Vector2(420, 540)],
		"pedras": [Vector2(380, 200), Vector2(820, 480)],
		"casas": [Vector2(150, 220), Vector2(330, 150), Vector2(820, 170)],
		"poco": Vector2(576, 300),
		"obstaculos": [Rect2(150, 220, 120, 90), Rect2(330, 150, 120, 90),
			Rect2(820, 170, 120, 90), Rect2(556, 280, 40, 40)],
		"saidas": [{"ret": Rect2(1090, 300, 46, 90), "destino": "floresta",
			"entrada": Vector2(80, 345), "texto": "Floresta do Sussurro"}],
		"inimigos": [{"id": "vila_lobo", "tipo": "lobo", "pos": Vector2(700, 500)}],
		"npc": {"pos": Vector2(520, 340),
			"fala": "Anciã Mira: A cripta fica além da floresta, Vigia. Siga a luz."},
	}
	AREAS["floresta"] = {
		"nome": "Floresta do Sussurro",
		"objetivo": "Atravesse a floresta até a cripta, a nordeste.",
		"chao_a": Color(0.08, 0.14, 0.09), "chao_b": Color(0.07, 0.12, 0.08),
		"caminho": [Rect2(60, 320, 1040, 60), Rect2(980, 120, 60, 260)],
		"arvores": [Vector2(140, 150), Vector2(260, 220), Vector2(420, 140), Vector2(560, 220),
			Vector2(760, 140), Vector2(900, 240), Vector2(180, 480), Vector2(360, 520),
			Vector2(560, 480), Vector2(760, 540), Vector2(920, 500), Vector2(1020, 300)],
		"pedras": [Vector2(480, 340), Vector2(680, 420), Vector2(240, 360)],
		"casas": [], "poco": Vector2(-999, -999),
		"obstaculos": [Rect2(460, 320, 40, 30), Rect2(660, 400, 40, 30), Rect2(220, 340, 40, 30)],
		"saidas": [{"ret": Rect2(1090, 90, 46, 90), "destino": "masmorra",
			"entrada": Vector2(576, 560), "texto": "Cripta das Brasas Frias"},
			{"ret": Rect2(16, 300, 46, 90), "destino": "vilarejo",
			"entrada": Vector2(1040, 345), "texto": "Vila do Vale Cinzento"}],
		"inimigos": [{"id": "flor_lobo", "tipo": "lobo", "pos": Vector2(400, 420)},
			{"id": "flor_morto", "tipo": "morto", "pos": Vector2(700, 300)},
			{"id": "flor_aranha", "tipo": "aranha", "pos": Vector2(900, 420)}],
		"npc": null,
	}
	AREAS["masmorra"] = {
		"nome": "Cripta das Brasas Frias",
		"objetivo": "Derrote o Senhor das Brumas no fundo da cripta.",
		"chao_a": Color(0.16, 0.15, 0.16), "chao_b": Color(0.13, 0.12, 0.13),
		"caminho": [Rect2(500, 280, 620, 70)],
		"arvores": [],
		"pedras": [Vector2(300, 180), Vector2(300, 500)],
		"casas": [],
		"poco": Vector2(-999, -999),
		"obstaculos": [Rect2(280, 160, 40, 40), Rect2(280, 480, 40, 40),
			Rect2(480, 150, 36, 90), Rect2(480, 420, 36, 90)],
		"saidas": [{"ret": Rect2(500, 580, 120, 48), "destino": "floresta",
			"entrada": Vector2(1040, 150), "texto": "Floresta do Sussurro"}],
		"inimigos": [{"id": "crip_cultista", "tipo": "cultista", "pos": Vector2(640, 220)},
			{"id": "crip_morto", "tipo": "morto", "pos": Vector2(760, 450)},
			{"id": "chefe", "tipo": "chefe", "pos": Vector2(980, 315)}],
		"npc": null,
	}

func _criar_hud() -> void:
	var camada := CanvasLayer.new()
	add_child(camada)
	var topo := PanelContainer.new()
	topo.set_anchors_preset(Control.PRESET_TOP_WIDE)
	topo.custom_minimum_size = Vector2(0, 64)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.11, 0.95)
	sb.border_color = Estilo.DOURADO_ESCURO
	sb.border_width_bottom = 2
	topo.add_theme_stylebox_override("panel", sb)
	camada.add_child(topo)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	topo.add_child(h)

	var v_hp := VBoxContainer.new()
	lab_hp = Estilo.rotulo("HP", 14, Estilo.TEXTO_FRACO)
	v_hp.add_child(lab_hp)
	hud_hp = Estilo.barra(Color(0.75, 0.25, 0.22))
	v_hp.add_child(hud_hp)
	h.add_child(v_hp)
	var v_mp := VBoxContainer.new()
	lab_mp = Estilo.rotulo("MP", 14, Estilo.TEXTO_FRACO)
	v_mp.add_child(lab_mp)
	hud_mp = Estilo.barra(Color(0.25, 0.45, 0.85))
	v_mp.add_child(hud_mp)
	h.add_child(v_mp)
	lab_nivel = Estilo.rotulo("Nv 1", 18)
	h.add_child(lab_nivel)
	lab_moedas = Estilo.rotulo("0 moedas", 18, Estilo.DOURADO)
	h.add_child(lab_moedas)
	lab_pocoes = Estilo.rotulo("Poções: 3", 18)
	h.add_child(lab_pocoes)
	lab_area = Estilo.rotulo("", 20, Estilo.DOURADO)
	h.add_child(lab_area)
	b_som = Estilo.botao("SOM", 15)
	b_som.custom_minimum_size = Vector2(90, 36)
	b_som.pressed.connect(_ao_som)
	h.add_child(b_som)
	_atualizar_som()

	lab_objetivo = Estilo.rotulo("", 17, Color(0.75, 0.85, 0.75))
	lab_objetivo.anchor_right = 1.0
	lab_objetivo.offset_top = 72
	lab_objetivo.offset_bottom = 96
	lab_objetivo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	camada.add_child(lab_objetivo)

	lab_fala = Estilo.rotulo("", 18, Color(0.95, 0.9, 0.7))
	lab_fala.anchor_top = 1.0
	lab_fala.anchor_right = 1.0
	lab_fala.anchor_bottom = 1.0
	lab_fala.offset_top = -52
	lab_fala.offset_bottom = -24
	lab_fala.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	camada.add_child(lab_fala)

	var dica := Estilo.rotulo("WASD ou setas para mover  •  encoste num inimigo para lutar", 14, Estilo.TEXTO_FRACO)
	dica.anchor_top = 1.0
	dica.anchor_right = 1.0
	dica.anchor_bottom = 1.0
	dica.offset_top = -24
	dica.offset_bottom = -4
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	camada.add_child(dica)

	lab_banner = Estilo.rotulo("", 44, Estilo.DOURADO)
	lab_banner.set_anchors_preset(Control.PRESET_FULL_RECT)
	lab_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	camada.add_child(lab_banner)

func _ao_som() -> void:
	if S == null:
		return
	var ligado: bool = S.alternar_som()
	if E != null:
		E.som_ligado = ligado
	_atualizar_som()

func _atualizar_som() -> void:
	if b_som == null or S == null:
		return
	b_som.text = "SOM: ON" if not S.mudo else "SOM: OFF"

func _mostrar_banner() -> void:
	var dados: Dictionary = AREAS[area]
	lab_banner.text = dados["nome"]
	banner_t = 2.2

func _process(delta: float) -> void:
	tempo += delta
	if banner_t > 0.0:
		banner_t -= delta
		lab_banner.modulate.a = clampf(banner_t, 0.0, 1.0)
	else:
		lab_banner.modulate.a = 0.0
	_mover(delta)
	_checar_saidas()
	_checar_inimigos()
	_checar_npc()
	_atualizar_hud()
	queue_redraw()

func _mover(delta: float) -> void:
	var dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		dir.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		dir.y += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir.x += 1
	if dir == Vector2.ZERO:
		return
	dir = dir.normalized()
	var novo := pos_jogador + dir * VELOCIDADE * delta
	# Move em X e em Y separadamente para deslizar nas paredes.
	var tx := Vector2(novo.x, pos_jogador.y)
	if _pos_livre(tx):
		pos_jogador.x = novo.x
	var ty := Vector2(pos_jogador.x, novo.y)
	if _pos_livre(ty):
		pos_jogador.y = novo.y

func _pos_livre(p: Vector2) -> bool:
	if not LIMITES.has_point(p):
		return false
	var r := Rect2(p - Vector2(14, 14), Vector2(28, 28))
	for ob in (AREAS[area] as Dictionary)["obstaculos"]:
		if (ob as Rect2).intersects(r):
			return false
	return true

func _checar_saidas() -> void:
	if trava_luta:
		return
	for s in (AREAS[area] as Dictionary)["saidas"]:
		var ret: Rect2 = s["ret"]
		if ret.has_point(pos_jogador):
			area = s["destino"]
			pos_jogador = s["entrada"]
			if E != null:
				E.area_atual = area
				E.pos_antes_luta = pos_jogador
			_mostrar_banner()
			if S != null:
				S.tocar("clique")
			return

func _checar_inimigos() -> void:
	if trava_luta:
		return
	for ini in _inimigos_vivos():
		var p := _pos_inimigo(ini)
		if pos_jogador.distance_to(p) < 40.0:
			trava_luta = true
			if E != null:
				E.iniciar_luta(ini["id"], ini["tipo"], area, pos_jogador)
			if S != null:
				S.tocar("golpe")
			get_tree().change_scene_to_file("res://luta.tscn")
			return

func _inimigos_vivos() -> Array:
	var vivos := []
	for ini in (AREAS[area] as Dictionary)["inimigos"]:
		if E == null or not (ini["id"] in E.derrotados):
			vivos.append(ini)
	return vivos

func _pos_inimigo(ini: Dictionary) -> Vector2:
	var base: Vector2 = ini["pos"]
	var fase := float(ini["id"].hash() % 100) / 10.0
	return base + Vector2(sin(tempo * 0.7 + fase) * 14.0, cos(tempo * 0.5 + fase) * 10.0)

func _objetivo_pos() -> Vector2:
	var dados: Dictionary = AREAS[area]
	if area == "masmorra":
		for ini in dados["inimigos"]:
			if ini["id"] == "chefe" and (E == null or not ("chefe" in E.derrotados)):
				return _pos_inimigo(ini)
		return Vector2(576, 315)
	for s in dados["saidas"]:
		if s["destino"] != "vilarejo" and s["destino"] != "floresta" or area == "vilarejo":
			return (s["ret"] as Rect2).get_center()
	return (dados["saidas"][0]["ret"] as Rect2).get_center()

func _checar_npc() -> void:
	var dados: Dictionary = AREAS[area]
	var npc = dados["npc"]
	if npc == null:
		lab_fala.text = ""
		return
	if pos_jogador.distance_to(npc["pos"]) < 90.0:
		lab_fala.text = npc["fala"]
	else:
		lab_fala.text = ""

func _atualizar_hud() -> void:
	if E == null:
		return
	hud_hp.max_value = E.hp_max
	hud_hp.value = E.hp
	lab_hp.text = "HP  %d / %d" % [E.hp, E.hp_max]
	hud_mp.max_value = E.mp_max
	hud_mp.value = E.mp
	lab_mp.text = "MP  %d / %d" % [E.mp, E.mp_max]
	lab_nivel.text = "Nv %d  •  XP %d/%d" % [E.nivel, E.xp, E.xp_proximo()]
	lab_moedas.text = "%d moedas" % E.moedas
	lab_pocoes.text = "Poções: %d" % E.pocoes
	lab_area.text = (AREAS[area] as Dictionary)["nome"]
	lab_objetivo.text = (AREAS[area] as Dictionary)["objetivo"]

# ---------- desenho ----------

func _draw() -> void:
	var dados: Dictionary = AREAS[area]
	# Chão em xadrez sutil.
	var tam := 48.0
	for x in range(0, 1152, int(tam)):
		for y in range(72, 648, int(tam)):
			var c: Color = dados["chao_a"] if (int(x / tam) + int(y / tam)) % 2 == 0 else dados["chao_b"]
			draw_rect(Rect2(x, y, tam, tam), c)
	# Caminho de terra.
	for cam in dados["caminho"]:
		draw_rect(cam, Color(0.32, 0.27, 0.18) if area != "masmorra" else Color(0.22, 0.20, 0.20))
	# Poço.
	var poco: Vector2 = dados["poco"]
	if poco.x > 0:
		draw_circle(poco, 20, Color(0.25, 0.25, 0.28))
		draw_circle(poco, 14, Color(0.05, 0.07, 0.10))
		draw_rect(Rect2(poco.x - 24, poco.y - 34, 48, 8), Color(0.35, 0.28, 0.18))
	# Casas.
	for casa in dados["casas"]:
		var c: Vector2 = casa
		draw_rect(Rect2(c, Vector2(120, 90)), Color(0.30, 0.24, 0.18))
		draw_colored_polygon(PackedVector2Array([c + Vector2(-8, 0), c + Vector2(60, -34), c + Vector2(128, 0)]), Color(0.45, 0.22, 0.14))
		draw_rect(Rect2(c + Vector2(48, 44), Vector2(24, 46)), Color(0.12, 0.08, 0.05))
		draw_rect(Rect2(c + Vector2(18, 22), Vector2(20, 20)), Color(0.85, 0.70, 0.30, 0.8))
	# Árvores.
	for arv in dados["arvores"]:
		_desenhar_arvore(arv)
	# Pedras.
	for ped in dados["pedras"]:
		draw_circle(ped, 18, Color(0.35, 0.35, 0.38))
		draw_circle(ped + Vector2(6, -4), 10, Color(0.42, 0.42, 0.46))
	# Pilares da cripta.
	if area == "masmorra":
		for ob in dados["obstaculos"]:
			var r: Rect2 = ob
			if r.size.x == 36:
				draw_rect(r, Color(0.30, 0.28, 0.30))
				draw_rect(Rect2(r.position - Vector2(3, 6), Vector2(r.size.x + 6, 10)), Color(0.38, 0.36, 0.38))
		# Tochas com brilho tremendo.
		for tx in [Vector2(560, 120), Vector2(560, 560), Vector2(1020, 120), Vector2(1020, 520)]:
			var brilho := 0.5 + 0.2 * sin(tempo * 7.0 + tx.x)
			draw_circle(tx, 26, Color(1.0, 0.6, 0.2, 0.10 * brilho))
			draw_circle(tx, 12, Color(1.0, 0.65, 0.25, 0.25 * brilho))
			draw_circle(tx, 5, Color(1.0, 0.8, 0.35))
	# Saídas (portais).
	for s in dados["saidas"]:
		_desenhar_portal(s["ret"], s["texto"])
	# NPC.
	var npc = dados["npc"]
	if npc != null:
		_desenhar_npc(npc["pos"])
	# Inimigos.
	for ini in _inimigos_vivos():
		_desenhar_inimigo(_pos_inimigo(ini), ini["tipo"])
	# Herói.
	_desenhar_heroi(pos_jogador)
	# Luz-guia (wisp).
	_desenhar_wisp()

func _desenhar_arvore(p: Vector2) -> void:
	draw_rect(Rect2(p.x - 4, p.y, 8, 18), Color(0.25, 0.16, 0.10))
	draw_colored_polygon(PackedVector2Array([
		Vector2(p.x, p.y - 46), Vector2(p.x - 26, p.y + 4), Vector2(p.x + 26, p.y + 4)]),
		Color(0.08, 0.20, 0.10))
	draw_colored_polygon(PackedVector2Array([
		Vector2(p.x, p.y - 62), Vector2(p.x - 18, p.y - 22), Vector2(p.x + 18, p.y - 22)]),
		Color(0.10, 0.26, 0.12))

func _desenhar_portal(ret: Rect2, texto: String) -> void:
	var centro := ret.get_center()
	var pulso := 0.5 + 0.3 * sin(tempo * 3.0)
	_elipse(centro, ret.size.x * 0.7, ret.size.y * 0.7, Color(0.45, 0.75, 0.85, 0.12 * pulso))
	draw_arc(centro, ret.size.y * 0.45, 0, TAU, 24, Color(0.55, 0.85, 0.95, 0.7 * pulso), 3.0)
	draw_rect(Rect2(ret.position.x - 4, ret.position.y, 8, ret.size.y), Color(0.30, 0.26, 0.20))
	draw_rect(Rect2(ret.end.x - 4, ret.position.y, 8, ret.size.y), Color(0.30, 0.26, 0.20))
	var f := ThemeDB.fallback_font
	draw_string(f, centro + Vector2(-34, ret.size.y * 0.5 + 16), "►", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.75, 0.9, 1.0))

func _desenhar_npc(p: Vector2) -> void:
	draw_colored_polygon(PackedVector2Array([
		Vector2(p.x, p.y - 34), Vector2(p.x - 14, p.y + 12), Vector2(p.x + 14, p.y + 12)]),
		Color(0.45, 0.38, 0.55))
	draw_circle(p + Vector2(0, -38), 9, Color(0.85, 0.75, 0.65))
	draw_circle(p + Vector2(-3, -39), 1.5, Color(0.1, 0.1, 0.1))
	draw_circle(p + Vector2(3, -39), 1.5, Color(0.1, 0.1, 0.1))

func _desenhar_heroi(p: Vector2) -> void:
	var bob := sin(tempo * 6.0) * 1.5
	var c := p + Vector2(0, bob)
	# Manto.
	draw_colored_polygon(PackedVector2Array([
		Vector2(c.x, c.y - 36), Vector2(c.x - 15, c.y + 12), Vector2(c.x + 15, c.y + 12)]),
		Color(0.16, 0.20, 0.38))
	# Capuz e rosto.
	draw_circle(c + Vector2(0, -38), 10, Color(0.13, 0.16, 0.30))
	draw_circle(c + Vector2(-3.5, -38), 1.8, Color(0.55, 0.85, 0.85))
	draw_circle(c + Vector2(3.5, -38), 1.8, Color(0.55, 0.85, 0.85))
	# Espada.
	draw_line(c + Vector2(12, -18), c + Vector2(24, -34), Color(0.8, 0.85, 0.9), 3.0)
	# Sombra.
	_elipse(c + Vector2(0, 14), 14, 4, Color(0, 0, 0, 0.3))

func _desenhar_inimigo(p: Vector2, tipo: String) -> void:
	var escala := 1.0
	if tipo == "chefe":
		escala = 1.9
	var cor: Color = (Estado.INIMIGOS[tipo] as Dictionary)["cor"]
	var bob := sin(tempo * 4.0 + p.x) * 2.0
	var c := p + Vector2(0, bob)
	# Marca de perigo.
	draw_circle(c + Vector2(0, -52 * escala), 4, Color(0.9, 0.25, 0.2, 0.7 + 0.3 * sin(tempo * 5.0)))
	match tipo:
		"lobo":
			_elipse(c, 20 * escala, 11 * escala, cor)
			draw_circle(c + Vector2(16 * escala, -6 * escala), 8 * escala, cor)
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(12 * escala, -12 * escala), c + Vector2(16 * escala, -20 * escala),
				c + Vector2(20 * escala, -11 * escala)]), cor)
			draw_circle(c + Vector2(18 * escala, -7 * escala), 1.8, Color(0.95, 0.2, 0.15))
			draw_line(c + Vector2(-18 * escala, 0), c + Vector2(-28 * escala, -8 * escala), cor, 3.0)
		"morto":
			draw_rect(Rect2(c - Vector2(9 * escala, 8 * escala), Vector2(18 * escala, 26 * escala)), cor)
			draw_circle(c + Vector2(0, -14 * escala), 9 * escala, Color(0.55, 0.68, 0.5))
			draw_circle(c + Vector2(-3 * escala, -15 * escala), 1.8, Color(0.95, 0.2, 0.15))
			draw_circle(c + Vector2(3 * escala, -15 * escala), 1.8, Color(0.95, 0.2, 0.15))
			draw_line(c + Vector2(-9 * escala, 0), c + Vector2(-18 * escala, 6 * escala), cor, 3.0)
			draw_line(c + Vector2(9 * escala, 0), c + Vector2(18 * escala, 6 * escala), cor, 3.0)
		"aranha":
			draw_circle(c, 13 * escala, cor)
			for k in 4:
				var ang := -2.4 + k * 0.5
				draw_line(c, c + Vector2(cos(ang), sin(ang)) * 24 * escala, cor, 2.0)
				draw_line(c, c + Vector2(cos(-ang), sin(-ang)) * 24 * escala, cor, 2.0)
			draw_circle(c + Vector2(-4 * escala, -3 * escala), 2.2, Color(0.95, 0.2, 0.15))
			draw_circle(c + Vector2(4 * escala, -3 * escala), 2.2, Color(0.95, 0.2, 0.15))
		"cultista":
			draw_colored_polygon(PackedVector2Array([
				Vector2(c.x, c.y - 40 * escala), Vector2(c.x - 14 * escala, c.y + 14 * escala),
				Vector2(c.x + 14 * escala, c.y + 14 * escala)]), cor)
			draw_circle(c + Vector2(0, -40 * escala), 9 * escala, cor)
			draw_circle(c + Vector2(-3 * escala, -41 * escala), 1.8, Color(0.7, 0.9, 1.0))
			draw_circle(c + Vector2(3 * escala, -41 * escala), 1.8, Color(0.7, 0.9, 1.0))
			draw_circle(c + Vector2(14 * escala, -6 * escala), 3, Color(0.6, 0.9, 1.0, 0.9))
		"chefe":
			draw_colored_polygon(PackedVector2Array([
				Vector2(c.x, c.y - 58 * escala), Vector2(c.x - 24 * escala, c.y + 18 * escala),
				Vector2(c.x + 24 * escala, c.y + 18 * escala)]), cor)
			draw_circle(c + Vector2(0, -62 * escala), 14 * escala, Color(0.35, 0.08, 0.10))
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(-12 * escala, -68 * escala), c + Vector2(-24 * escala, -88 * escala),
				c + Vector2(-6 * escala, -72 * escala)]), Color(0.75, 0.65, 0.35))
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(12 * escala, -68 * escala), c + Vector2(24 * escala, -88 * escala),
				c + Vector2(6 * escala, -72 * escala)]), Color(0.75, 0.65, 0.35))
			draw_circle(c + Vector2(-5 * escala, -63 * escala), 2.5, Color(1.0, 0.5, 0.2))
			draw_circle(c + Vector2(5 * escala, -63 * escala), 2.5, Color(1.0, 0.5, 0.2))
			draw_line(c + Vector2(20 * escala, -20 * escala), c + Vector2(34 * escala, -48 * escala), Color(0.8, 0.85, 0.9), 4.0)
	_elipse(c + Vector2(0, 16 * escala), 16 * escala, 5 * escala, Color(0, 0, 0, 0.3))

func _desenhar_wisp() -> void:
	var obj := _objetivo_pos()
	var dir := (obj - pos_jogador)
	if dir.length() > 1.0:
		dir = dir.normalized()
	var alvo := pos_jogador + dir * 64.0 + Vector2(0, -30 + sin(tempo * 3.0) * 6.0)
	var brilho := 0.7 + 0.3 * sin(tempo * 4.0)
	draw_circle(alvo, 22, Color(1.0, 0.85, 0.4, 0.10 * brilho))
	draw_circle(alvo, 12, Color(1.0, 0.85, 0.4, 0.25 * brilho))
	draw_circle(alvo, 6, Color(1.0, 0.92, 0.55))
	draw_circle(alvo + Vector2(-2, -2), 2, Color(1, 1, 1))
	# Linha fraca na direção do objetivo.
	draw_line(alvo, alvo + dir * 26.0, Color(1.0, 0.85, 0.4, 0.35), 2.0)

func _elipse(centro: Vector2, rx: float, ry: float, cor: Color) -> void:
	var pontos := PackedVector2Array()
	for i in 28:
		var a := TAU * i / 28.0
		pontos.append(centro + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pontos, cor)
