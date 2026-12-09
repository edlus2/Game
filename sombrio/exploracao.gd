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
		if not (area in E.areas_visitadas):
			E.areas_visitadas.append(area)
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
		"pedras": [Vector2(480, 190), Vector2(820, 480)],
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

	# Botão MAPA no canto inferior direito (fora da barra do topo, que
	# já está cheia com HP/MP/nível/moedas/poções/área/som).
	var b_mapa := Estilo.botao("MAPA", 16)
	b_mapa.anchor_left = 1.0
	b_mapa.anchor_right = 1.0
	b_mapa.anchor_top = 1.0
	b_mapa.anchor_bottom = 1.0
	b_mapa.offset_left = -132
	b_mapa.offset_right = -16
	b_mapa.offset_top = -122
	b_mapa.offset_bottom = -78
	b_mapa.custom_minimum_size = Vector2(116, 44)
	b_mapa.pressed.connect(_ao_mapa)
	camada.add_child(b_mapa)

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

func _ao_mapa() -> void:
	if E != null:
		E.area_atual = area
		E.pos_antes_luta = pos_jogador
	if S != null:
		S.tocar("clique")
	get_tree().change_scene_to_file("res://mapa_mundi.tscn")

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
	_desenhar_chao(dados)
	_desenhar_decor(dados)
	# Poço.
	var poco: Vector2 = dados["poco"]
	if poco.x > 0:
		Desenhos.elipse(self, poco + Vector2(0, 8), 26, 7, Color(0, 0, 0, 0.3))
		PixelArt.desenhar(self, PixelArt.POCO, poco + Vector2(-28, -34), 4.0)
	# Casas.
	for casa in dados["casas"]:
		var c: Vector2 = casa
		Desenhos.elipse(self, c + Vector2(54, 82), 56, 10, Color(0, 0, 0, 0.3))
		PixelArt.desenhar(self, PixelArt.CASA, c, 6.0)
	# Árvores.
	for arv in dados["arvores"]:
		_desenhar_arvore(arv)
	# Pedras com luz e sombra.
	for ped in dados["pedras"]:
		draw_circle(ped, 18, Color(0.32, 0.32, 0.35))
		draw_circle(ped + Vector2(6, -5), 10, Color(0.42, 0.42, 0.46))
		draw_circle(ped + Vector2(-4, 6), 7, Color(0.26, 0.26, 0.29))
		draw_circle(ped + Vector2(5, -8), 3, Color(0.55, 0.55, 0.60))
	# Pilares da cripta.
	if area == "masmorra":
		for ob in dados["obstaculos"]:
			var r: Rect2 = ob
			if r.size.x == 36:
				draw_rect(r, Color(0.30, 0.28, 0.30))
				draw_rect(Rect2(r.position - Vector2(3, 6), Vector2(r.size.x + 6, 10)), Color(0.38, 0.36, 0.38))
				draw_rect(Rect2(r.position - Vector2(3, 0), Vector2(r.size.x + 6, 8)), Color(0.42, 0.40, 0.42))
				for ly in 3:
					draw_line(Vector2(r.position.x, r.position.y + 24 + ly * 24),
						Vector2(r.end.x, r.position.y + 24 + ly * 24), Color(0, 0, 0, 0.25), 2.0)
			# Tochas com brilho tremendo.
			for tx in [Vector2(560, 120), Vector2(560, 560), Vector2(1020, 120), Vector2(1020, 520)]:
				_desenhar_tocha(tx)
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
	# Névoa e poeira por cima do cenário.
	_desenhar_nevoa()
	# Vinheta suave nas bordas do mapa.
	for i in 3:
		var m := 14.0 * float(i + 1)
		draw_rect(Rect2(m, 72 + m, 1152 - 2 * m, 576 - 2 * m), Color(0, 0, 0, 0.05), false, 28.0)

# Hash determinístico 0..1 a partir de coordenadas (o chão é igual a cada quadro).
func _hash01(x: int, y: int, semente: int) -> float:
	var v := sin(float(x) * 12.9898 + float(y) * 78.233 + float(semente) * 37.719) * 43758.5453
	return v - floor(v)

func _desenhar_chao(dados: Dictionary) -> void:
	var tam := 48.0
	var base_a: Color = dados["chao_a"]
	var base_b: Color = dados["chao_b"]
	for x in range(0, 1152, int(tam)):
		for y in range(72, 648, int(tam)):
			var h1 := _hash01(int(x / tam), int(y / tam), 7)
			draw_rect(Rect2(x, y, tam, tam), base_a.lerp(base_b, h1))
			# Manchas e pedrinhas de variação dentro de cada ladrilho.
			for k in 3:
				var hx := _hash01(int(x / tam) * 3 + k, int(y / tam), 21)
				var hy := _hash01(int(x / tam), int(y / tam) * 3 + k, 33)
				var tom := Color(0, 0, 0, 0.10) if k % 2 == 0 else Color(1, 1, 1, 0.05)
				draw_rect(Rect2(x + hx * (tam - 8), y + hy * (tam - 8), 6, 6), tom)
	# Caminho: lajes com juntas, pedrinhas e variação por laje.
	for cam in dados["caminho"]:
		var r: Rect2 = cam
		var cor_caminho := Color(0.32, 0.27, 0.18) if area != "masmorra" else Color(0.22, 0.20, 0.20)
		draw_rect(r, cor_caminho)
		var jx := r.position.x
		while jx < r.end.x:
			draw_line(Vector2(jx, r.position.y), Vector2(jx, r.end.y), Color(0, 0, 0, 0.18), 2.0)
			jx += 46.0
		draw_line(Vector2(r.position.x, r.get_center().y), Vector2(r.end.x, r.get_center().y), Color(0, 0, 0, 0.15), 2.0)
		for k in 10:
			var px := r.position.x + _hash01(k, 3, 55) * r.size.x
			var py := r.position.y + _hash01(k, 9, 57) * r.size.y
			var tom := Color(0, 0, 0, 0.12) if k % 2 == 0 else Color(1, 1, 1, 0.06)
			draw_rect(Rect2(px, py, 5, 5), tom)

func _ponto_decor_livre(p: Vector2, dados: Dictionary) -> bool:
	for cam in dados["caminho"]:
		if (cam as Rect2).grow(12).has_point(p):
			return false
	for ob in dados["obstaculos"]:
		if (ob as Rect2).grow(12).has_point(p):
			return false
	for casa in dados["casas"]:
		if Rect2(casa, Vector2(120, 90)).grow(12).has_point(p):
			return false
	for s in dados["saidas"]:
		if (s["ret"] as Rect2).grow(20).has_point(p):
			return false
	var poco: Vector2 = dados["poco"]
	if poco.x > 0 and p.distance_to(poco) < 60.0:
		return false
	if p.distance_to(pos_jogador) < 60.0:
		return false
	return true

func _desenhar_decor(dados: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 101 if area == "vilarejo" else (202 if area == "floresta" else 303)
	# Moitas de grama (ou mato seco na cripta).
	for i in 26:
		var p := Vector2(rng.randf_range(40, 1112), rng.randf_range(100, 620))
		if not _ponto_decor_livre(p, dados):
			continue
		var cor := Color(0.20, 0.38, 0.18) if area != "masmorra" else Color(0.25, 0.22, 0.20)
		for k in 3:
			var ox := -6.0 + k * 6.0
			draw_line(p + Vector2(ox, 0), p + Vector2(ox + 2, -10 - rng.randf_range(0, 5)), cor, 2.0)
	if area == "vilarejo":
		# Flores do vale.
		for i in 14:
			var p := Vector2(rng.randf_range(40, 1112), rng.randf_range(100, 620))
			if not _ponto_decor_livre(p, dados):
				continue
			var cor_flor: Color = [Color(0.85, 0.5, 0.65), Color(0.95, 0.85, 0.4), Color(0.7, 0.6, 0.9)][i % 3]
			draw_line(p, p + Vector2(0, 8), Color(0.2, 0.4, 0.18), 2.0)
			draw_circle(p, 3, cor_flor)
			draw_circle(p + Vector2(-3, 2), 2, cor_flor)
			draw_circle(p + Vector2(3, 2), 2, cor_flor)
	if area == "floresta":
		# Cogumelos.
		for i in 8:
			var p := Vector2(rng.randf_range(40, 1112), rng.randf_range(100, 620))
			if not _ponto_decor_livre(p, dados):
				continue
			PixelArt.desenhar(self, PixelArt.COGUMELO, p - Vector2(16, 16), 4.0)
		# Tronco caído com anéis.
		draw_rect(Rect2(170, 588, 130, 18), Color(0.25, 0.18, 0.12))
		draw_rect(Rect2(170, 588, 130, 5), Color(0.32, 0.24, 0.16))
		draw_circle(Vector2(300, 597), 8, Color(0.45, 0.35, 0.22))
		draw_circle(Vector2(300, 597), 4, Color(0.32, 0.24, 0.16))
	if area == "masmorra":
		# Ossos e entulho da cripta.
		for i in 8:
			var p := Vector2(rng.randf_range(40, 1112), rng.randf_range(100, 620))
			if not _ponto_decor_livre(p, dados):
				continue
			draw_line(p, p + Vector2(10, 3), Color(0.85, 0.83, 0.75), 2.0)
			draw_line(p + Vector2(2, 5), p + Vector2(12, 8), Color(0.85, 0.83, 0.75), 2.0)
			draw_circle(p + Vector2(16, 4), 3, Color(0.85, 0.83, 0.75))

func _desenhar_tocha(p: Vector2) -> void:
	var brilho := 0.5 + 0.2 * sin(tempo * 7.0 + p.x)
	draw_circle(p, 30, Color(1.0, 0.6, 0.2, 0.10 * brilho))
	draw_circle(p, 14, Color(1.0, 0.65, 0.25, 0.25 * brilho))
	PixelArt.desenhar(self, PixelArt.TOCHA, p + Vector2(-16, -44), 4.0)

func _desenhar_nevoa() -> void:
	# Faixas de névoa deslizando sobre o mapa.
	for i in 3:
		var y := 150.0 + 160.0 * i + sin(tempo * 0.3 + float(i) * 2.0) * 8.0
		var desl := fmod(tempo * (6.0 + float(i) * 3.0), 300.0)
		draw_rect(Rect2(desl - 150, y, 300, 22), Color(0.7, 0.75, 0.9, 0.03))
		draw_rect(Rect2(desl + 500, y + 30, 260, 18), Color(0.7, 0.75, 0.9, 0.025))
	# Poeira dourada (brasas na cripta, pólen na floresta).
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var n := 22 if area != "vilarejo" else 10
	for i in n:
		var bx := rng.randf_range(30, 1120)
		var by := rng.randf_range(90, 630)
		var px := bx + sin(tempo * 0.5 + float(i) * 1.3) * 14.0
		var py := fmod(by + tempo * 5.0, 560.0) + 80.0
		var cor := Color(1.0, 0.85, 0.4, 0.35) if area == "masmorra" else Color(0.8, 0.95, 0.6, 0.30)
		draw_circle(Vector2(px, py), 1.8, cor)

func _desenhar_arvore(p: Vector2) -> void:
	Desenhos.elipse(self, p + Vector2(0, 4), 22, 7, Color(0, 0, 0, 0.3))
	PixelArt.desenhar(self, PixelArt.PINHEIRO, p + Vector2(-24, -52), 4.0)

func _desenhar_portal(ret: Rect2, texto: String) -> void:
	var centro := ret.get_center()
	var pulso := 0.5 + 0.3 * sin(tempo * 3.0)
	_elipse(centro, ret.size.x * 0.7, ret.size.y * 0.7, Color(0.45, 0.75, 0.85, 0.12 * pulso))
	draw_arc(centro, ret.size.y * 0.45, 0, TAU, 24, Color(0.55, 0.85, 0.95, 0.7 * pulso), 3.0)
	draw_rect(Rect2(ret.position.x - 4, ret.position.y, 8, ret.size.y), Color(0.30, 0.26, 0.20))
	draw_rect(Rect2(ret.end.x - 4, ret.position.y, 8, ret.size.y), Color(0.30, 0.26, 0.20))
	# Runas douradas flutuando dentro do portal.
	for k in 3:
		var ry := centro.y - 20 + k * 18 + sin(tempo * 2.0 + float(k) * 2.0) * 4.0
		draw_rect(Rect2(centro.x - 3, ry, 6, 6), Color(0.85, 0.68, 0.32, 0.8))
	var f := ThemeDB.fallback_font
	draw_string(f, centro + Vector2(-34, ret.size.y * 0.5 + 16), "►", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.75, 0.9, 1.0))

func _desenhar_npc(p: Vector2) -> void:
	Desenhos.elipse(self, p + Vector2(0, 10), 14, 4, Color(0, 0, 0, 0.3))
	PixelArt.desenhar(self, PixelArt.MIRA_MAPA, p + Vector2(-18, -48), 3.0)

func _desenhar_heroi(p: Vector2) -> void:
	var bob := sin(tempo * 6.0) * 1.5
	Desenhos.elipse(self, p + Vector2(0, 12), 14, 4, Color(0, 0, 0, 0.3))
	PixelArt.desenhar(self, PixelArt.HEROI_MAPA, p + Vector2(-24, -46 + bob), 3.0)

func _desenhar_inimigo(p: Vector2, tipo: String) -> void:
	var escala := 1.0
	if tipo == "chefe":
		escala = 1.9
	var mapa: Array = PixelArt.LOBO_MAPA
	match tipo:
		"lobo":
			mapa = PixelArt.LOBO_MAPA
		"morto":
			mapa = PixelArt.MORTO_MAPA
		"aranha":
			mapa = PixelArt.ARANHA_MAPA
		"cultista":
			mapa = PixelArt.CULTISTA_MAPA
		"chefe":
			mapa = PixelArt.CHEFE_MAPA
	var px := 3.0 * escala
	var tam := PixelArt.tamanho(mapa)
	var bob := sin(tempo * 4.0 + p.x) * 2.0
	var c := p + Vector2(0, bob)
	# Sombra no chão.
	Desenhos.elipse(self, c + Vector2(0, 14 * escala), 16 * escala, 5 * escala, Color(0, 0, 0, 0.3))
	# Marca de perigo acima da cabeça.
	draw_circle(c + Vector2(0, -tam.y * px - 8 * escala), 4, Color(0.9, 0.25, 0.2, 0.7 + 0.3 * sin(tempo * 5.0)))
	PixelArt.desenhar(self, mapa, Vector2(c.x - tam.x * px / 2.0, c.y - tam.y * px + 12 * escala), px)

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
	# Rastro de fagulhas entre o herói e a luz-guia.
	for k in 2:
		var t := (float(k) + 1.0) / 3.0
		var tp := pos_jogador.lerp(alvo, t) + Vector2(0, -30 + sin(tempo * 3.0 + float(k)) * 4.0)
		draw_circle(tp, 3.0 - float(k), Color(1.0, 0.85, 0.4, 0.25))

func _elipse(centro: Vector2, rx: float, ry: float, cor: Color) -> void:
	var pontos := PackedVector2Array()
	for i in 28:
		var a := TAU * i / 28.0
		pontos.append(centro + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pontos, cor)
