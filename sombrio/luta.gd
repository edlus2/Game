extends Control
## Luta por turnos em vista lateral: atacar, golpe rúnico, defender,
## poção e PARRY no tempo certo (ESPAÇO ou botão) durante o aviso do inimigo.

var E
var S
var tipo := "lobo"
var id_instancia := ""
var eh_chefe := false
var ini_hp := 30
var ini_hp_max := 30
var ini_ataque := 6
var ini_nome := "Inimigo"
var estado_turno := "menu"
var defendendo := false
var parry_ok := false
var parry_acertado := false
var pesado := false
var tempo := 0.0

var heroi_draw: Control
var inimigo_draw: Control
var hud_ini_hp: ProgressBar
var hud_hp: ProgressBar
var hud_mp: ProgressBar
var lab_ini: Label
var lab_hp: Label
var lab_mp: Label
var lab_log: Label
var lab_aviso: Label
var b_atacar: Button
var b_runico: Button
var b_defender: Button
var b_pocao: Button
var b_parry: Button

class LutadorDraw extends Control:
	var papel := "heroi"
	var tipo_inimigo := "lobo"
	var tempo_anim := 0.0
	var escala := 1.0
	func _process(delta: float) -> void:
		tempo_anim += delta
		queue_redraw()
	func _draw() -> void:
		var centro := size * 0.5 + Vector2(0, 20)
		if papel == "heroi":
			Desenhos.heroi(self, centro, escala, tempo_anim)
		else:
			Desenhos.inimigo(self, centro, tipo_inimigo, escala, tempo_anim)

func _ready() -> void:
	E = get_node_or_null("/root/Estado")
	S = get_node_or_null("/root/Sons")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if E != null and not E.inimigo_atual.is_empty():
		tipo = E.inimigo_atual["tipo"]
		id_instancia = E.inimigo_atual["id"]
		eh_chefe = tipo == "chefe"
	var dados: Dictionary = Estado.INIMIGOS[tipo]
	ini_nome = dados["nome"]
	ini_hp_max = dados["hp"]
	ini_hp = ini_hp_max
	ini_ataque = dados["ataque"]

	var fundo := FundoSombrio.new()
	fundo.tema = "masmorra" if (E != null and E.area_atual == "masmorra") else "menu"
	fundo.semente = 47
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)

	# Chão da arena.
	var chao := ColorRect.new()
	chao.color = Color(0.10, 0.09, 0.12, 0.85)
	chao.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	chao.offset_top = -170
	add_child(chao)

	# Lutadores.
	heroi_draw = LutadorDraw.new()
	heroi_draw.papel = "heroi"
	heroi_draw.escala = 1.0
	heroi_draw.position = Vector2(180, 300)
	heroi_draw.size = Vector2(220, 220)
	add_child(heroi_draw)
	inimigo_draw = LutadorDraw.new()
	inimigo_draw.papel = "inimigo"
	inimigo_draw.tipo_inimigo = tipo
	inimigo_draw.escala = 1.9 if eh_chefe else 1.4
	inimigo_draw.position = Vector2(760, 280)
	inimigo_draw.size = Vector2(220, 240)
	add_child(inimigo_draw)

	# HUD do inimigo (topo).
	lab_ini = Estilo.rotulo(ini_nome, 26, Color(0.95, 0.6, 0.5))
	lab_ini.anchor_left = 0.5
	lab_ini.anchor_right = 0.5
	lab_ini.offset_left = -200
	lab_ini.offset_right = 200
	lab_ini.offset_top = 16
	lab_ini.offset_bottom = 48
	lab_ini.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(lab_ini)
	hud_ini_hp = Estilo.barra(Color(0.75, 0.25, 0.22))
	hud_ini_hp.anchor_left = 0.5
	hud_ini_hp.anchor_right = 0.5
	hud_ini_hp.offset_left = -200
	hud_ini_hp.offset_right = 200
	hud_ini_hp.offset_top = 52
	hud_ini_hp.offset_bottom = 70
	hud_ini_hp.max_value = ini_hp_max
	hud_ini_hp.value = ini_hp
	add_child(hud_ini_hp)

	# HUD do herói (canto superior esquerdo, sem cobrir os botões).
	var painel_heroi := Estilo.painel()
	painel_heroi.offset_left = 16
	painel_heroi.offset_top = 16
	painel_heroi.offset_right = 296
	painel_heroi.offset_bottom = 140
	add_child(painel_heroi)
	var vh := VBoxContainer.new()
	vh.add_theme_constant_override("separation", 6)
	painel_heroi.add_child(vh)
	vh.add_child(Estilo.rotulo("Kael, o Vigia", 20, Estilo.DOURADO))
	lab_hp = Estilo.rotulo("HP", 15)
	vh.add_child(lab_hp)
	hud_hp = Estilo.barra(Color(0.75, 0.25, 0.22))
	hud_hp.custom_minimum_size = Vector2(230, 16)
	vh.add_child(hud_hp)
	lab_mp = Estilo.rotulo("MP", 15)
	vh.add_child(lab_mp)
	hud_mp = Estilo.barra(Color(0.25, 0.45, 0.85))
	hud_mp.custom_minimum_size = Vector2(230, 16)
	vh.add_child(hud_mp)

	# Log da luta.
	lab_log = Estilo.rotulo("", 19)
	lab_log.anchor_left = 0.5
	lab_log.anchor_right = 0.5
	lab_log.anchor_top = 1.0
	lab_log.anchor_bottom = 1.0
	lab_log.offset_left = -320
	lab_log.offset_right = 320
	lab_log.offset_top = -190
	lab_log.offset_bottom = -130
	lab_log.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(lab_log)

	# Aviso de parry.
	lab_aviso = Estilo.rotulo("", 30, Color(1.0, 0.85, 0.4))
	lab_aviso.anchor_left = 0.5
	lab_aviso.anchor_right = 0.5
	lab_aviso.offset_left = -320
	lab_aviso.offset_right = 320
	lab_aviso.offset_top = 84
	lab_aviso.offset_bottom = 124
	lab_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(lab_aviso)

	# Botões de ação.
	var botoes := HBoxContainer.new()
	botoes.anchor_left = 0.5
	botoes.anchor_right = 0.5
	botoes.anchor_top = 1.0
	botoes.anchor_bottom = 1.0
	botoes.offset_left = -330
	botoes.offset_right = 330
	botoes.offset_top = -96
	botoes.offset_bottom = -16
	botoes.add_theme_constant_override("separation", 10)
	botoes.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(botoes)
	b_atacar = Estilo.botao("ATACAR", 20)
	b_atacar.custom_minimum_size = Vector2(150, 56)
	b_atacar.pressed.connect(_ao_atacar)
	botoes.add_child(b_atacar)
	b_runico = Estilo.botao("GOLPE RÚNICO (5 MP)", 16)
	b_runico.custom_minimum_size = Vector2(190, 56)
	b_runico.pressed.connect(_ao_runico)
	botoes.add_child(b_runico)
	b_defender = Estilo.botao("DEFENDER", 18)
	b_defender.custom_minimum_size = Vector2(150, 56)
	b_defender.pressed.connect(_ao_defender)
	botoes.add_child(b_defender)
	b_pocao = Estilo.botao("POÇÃO (3)", 18)
	b_pocao.custom_minimum_size = Vector2(150, 56)
	b_pocao.pressed.connect(_ao_pocao)
	botoes.add_child(b_pocao)
	b_parry = Estilo.botao("⚔ PARRY! (ESPAÇO)", 20)
	b_parry.custom_minimum_size = Vector2(240, 64)
	b_parry.anchor_left = 0.5
	b_parry.anchor_right = 0.5
	b_parry.anchor_top = 1.0
	b_parry.anchor_bottom = 1.0
	b_parry.offset_left = -120
	b_parry.offset_right = 120
	b_parry.offset_top = -500
	b_parry.offset_bottom = -436
	b_parry.visible = false
	b_parry.pressed.connect(_tentar_parry)
	add_child(b_parry)

	_log("%s apareceu! %s" % [ini_nome, dados["descricao"]])
	_atualizar_hud()

func _process(delta: float) -> void:
	tempo += delta

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_SPACE:
			_tentar_parry()

func _tentar_parry() -> void:
	if estado_turno != "aviso":
		return
	parry_ok = true
	parry_acertado = true
	b_parry.visible = false
	lab_aviso.text = "PARRY!"
	if S != null:
		S.tocar("parry")

func _log(texto: String) -> void:
	lab_log.text = texto

func _atualizar_hud() -> void:
	if E == null:
		return
	hud_hp.max_value = E.hp_max
	hud_hp.value = E.hp
	lab_hp.text = "HP  %d / %d" % [E.hp, E.hp_max]
	hud_mp.max_value = E.mp_max
	hud_mp.value = E.mp
	lab_mp.text = "MP  %d / %d" % [E.mp, E.mp_max]
	hud_ini_hp.max_value = ini_hp_max
	hud_ini_hp.value = ini_hp
	lab_ini.text = "%s   •   HP %d / %d" % [ini_nome, ini_hp, ini_hp_max]
	b_pocao.text = "POÇÃO (%d)" % E.pocoes
	b_runico.disabled = E.mp < 5

func _travar_botoes(travar: bool) -> void:
	b_atacar.disabled = travar
	b_runico.disabled = travar or (E != null and E.mp < 5)
	b_defender.disabled = travar
	b_pocao.disabled = travar

func _dano_inimigo(quant: int) -> int:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var crit := rng.randf() < 0.15
	var dano := quant + rng.randi_range(0, 4)
	if crit:
		dano *= 2
	ini_hp = maxi(0, ini_hp - dano)
	if E != null:
		E.dano_causado += dano
	if S != null:
		S.tocar("golpe")
	_log("Kael acertou %d de dano%s!" % [dano, " — CRÍTICO!" if crit else ""])
	_atualizar_hud()
	return dano

func _ao_atacar() -> void:
	if estado_turno != "menu":
		return
	estado_turno = "anim"
	_travar_botoes(true)
	_animar_ataque(heroi_draw, 60.0)
	await get_tree().create_timer(0.35).timeout
	if not is_inside_tree():
		return
	_dano_inimigo(E.ataque if E != null else 10)
	await get_tree().create_timer(0.55).timeout
	if not is_inside_tree():
		return
	if ini_hp <= 0:
		_vitoria_luta()
	else:
		_turno_inimigo()

func _ao_runico() -> void:
	if estado_turno != "menu" or E == null or E.mp < 5:
		return
	E.mp -= 5
	estado_turno = "anim"
	_travar_botoes(true)
	_animar_ataque(heroi_draw, 60.0)
	await get_tree().create_timer(0.35).timeout
	if not is_inside_tree():
		return
	_dano_inimigo((E.ataque * 2) + 5)
	_log(lab_log.text + "  (golpe rúnico!)")
	await get_tree().create_timer(0.55).timeout
	if not is_inside_tree():
		return
	if ini_hp <= 0:
		_vitoria_luta()
	else:
		_turno_inimigo()

func _ao_defender() -> void:
	if estado_turno != "menu":
		return
	defendendo = true
	if E != null:
		E.mp = mini(E.mp_max, E.mp + 3)
	_log("Kael ergue o escudo. Dano reduzido à metade. (+3 MP)")
	_atualizar_hud()
	estado_turno = "anim"
	_travar_botoes(true)
	_turno_inimigo()

func _ao_pocao() -> void:
	if estado_turno != "menu" or E == null:
		return
	if E.pocoes <= 0:
		_log("Sem poções! Derrote inimigos para ganhar mais.")
		return
	E.pocoes -= 1
	E.hp = mini(E.hp_max, E.hp + 25)
	if S != null:
		S.tocar("cura")
	_log("Kael bebeu uma poção e recuperou 25 de HP.")
	_atualizar_hud()
	estado_turno = "anim"
	_travar_botoes(true)
	_turno_inimigo()

func _turno_inimigo() -> void:
	if ini_hp <= 0:
		_vitoria_luta()
		return
	estado_turno = "aviso"
	parry_ok = false
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	pesado = eh_chefe and rng.randf() < 0.35
	if pesado:
		lab_aviso.text = "ATAQUE PESADO! Prepare o PARRY!"
	else:
		lab_aviso.text = "Ele vai atacar... PARRY com ESPAÇO!"
	b_parry.visible = true
	await get_tree().create_timer(0.9).timeout
	if not is_inside_tree():
		return
	b_parry.visible = false
	lab_aviso.text = ""
	if estado_turno != "aviso":
		return
	_animar_ataque(inimigo_draw, -60.0)
	await get_tree().create_timer(0.3).timeout
	if not is_inside_tree():
		return
	if parry_ok:
		var contra := int((E.ataque if E != null else 10) * 1.5)
		ini_hp = maxi(0, ini_hp - contra)
		if E != null:
			E.dano_causado += contra
		_log("PARRY PERFEITO! Contra-ataque de %d de dano!" % contra)
		if S != null:
			S.tocar("parry")
		_atualizar_hud()
		await get_tree().create_timer(0.6).timeout
		if not is_inside_tree():
			return
		if ini_hp <= 0:
			_vitoria_luta()
			return
	else:
		var dano := ini_ataque
		if pesado:
			dano *= 2
		if defendendo:
			dano = maxi(1, dano / 2)
		if E != null:
			E.hp = maxi(0, E.hp - dano)
		if S != null:
			S.tocar("dano")
		_log("%s acertou %d de dano em Kael%s." % [ini_nome, dano, " (pesado!)" if pesado else ""])
		_atualizar_hud()
		await get_tree().create_timer(0.6).timeout
		if not is_inside_tree():
			return
		if E != null and E.hp <= 0:
			_derrota()
			return
	defendendo = false
	estado_turno = "menu"
	_travar_botoes(false)
	_atualizar_hud()

func _animar_ataque(no: Control, dx: float) -> void:
	var tw := create_tween()
	tw.tween_property(no, "position:x", no.position.x + dx, 0.15)
	tw.tween_property(no, "position:x", no.position.x, 0.2)

func _vitoria_luta() -> void:
	estado_turno = "fim"
	_travar_botoes(true)
	var subiu := false
	var moedas_antes := 0
	if E != null:
		moedas_antes = E.moedas
		subiu = E.registrar_vitoria(id_instancia, tipo)
		var ganho: int = E.moedas - moedas_antes
		_log("Vitória! +%d XP, +%d moedas.%s" % [
			(Estado.INIMIGOS[tipo] as Dictionary)["xp"], ganho,
			"  SUBIU DE NÍVEL! Nv %d" % E.nivel if subiu else ""])
	if S != null:
		S.tocar("moeda")
		S.tocar("vitoria")
	_atualizar_hud()
	await get_tree().create_timer(1.6).timeout
	if not is_inside_tree():
		return
	if eh_chefe:
		get_tree().change_scene_to_file("res://vitoria.tscn")
	else:
		get_tree().change_scene_to_file("res://exploracao.tscn")

func _derrota() -> void:
	estado_turno = "fim"
	_travar_botoes(true)
	_log("Kael caiu... A névoa venceu desta vez.")
	if S != null:
		S.tocar("derrota")
	await get_tree().create_timer(1.4).timeout
	if not is_inside_tree():
		return
	get_tree().change_scene_to_file("res://derrota.tscn")

# --- helpers de teste ---
func _debug_ini_hp(v: int) -> void:
	ini_hp = v
	_atualizar_hud()

func _debug_jogador_hp(v: int) -> void:
	if E != null:
		E.hp = v
		_atualizar_hud()
