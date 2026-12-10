class_name Hud
extends CanvasLayer
## HUD da batalha: barra superior (energia/bases/pausa), cartas do deck
## com custo e cooldown, minimapa 2D e painel de pausa.

class Minimapa extends Control:
	var batalha: Batalha = null
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.08, 0.12, 0.85))
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.85, 0.7, 0.3), false, 2.0)
		if batalha == null:
			return
		var escala := size.x / Terreno.TAMANHO
		for b in batalha.bases:
			if b == null or not is_instance_valid(b):
				continue
			draw_circle(_para_mapa(b.global_position, escala), 6.0, Dados.CORES_DONO[b.dono])
		for u in batalha.todas_unidades():
			if u == null or not is_instance_valid(u):
				continue
			draw_circle(_para_mapa(u.global_position, escala), 3.0, Dados.CORES_DONO[int(u.get("dono"))])
	func _para_mapa(p: Vector3, escala: float) -> Vector2:
		return Vector2((p.x + Terreno.TAMANHO * 0.5) * escala, (p.z + Terreno.TAMANHO * 0.5) * escala)

var batalha: Batalha = null
var _barra_energia: ProgressBar
var _rotulo_energia: Label
var _rotulo_bases: Label
var _cartoes: Array[Button] = []
var _rotulo_captura: Label
var _painel_pausa: Control
var _painel_config: PanelContainer
var _minimapa: Minimapa

func setup(ref: Batalha) -> void:
	batalha = ref
	_construir_topo()
	_construir_deck()
	_construir_minimapa()
	_construir_rotulo_captura()
	_construir_pausa()

func _construir_topo() -> void:
	var painel := PanelContainer.new()
	painel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	painel.offset_bottom = 52
	add_child(painel)
	var margem := MarginContainer.new()
	margem.add_theme_constant_override("margin_left", 12)
	margem.add_theme_constant_override("margin_right", 12)
	margem.add_theme_constant_override("margin_top", 8)
	margem.add_theme_constant_override("margin_bottom", 8)
	painel.add_child(margem)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	margem.add_child(h)
	var rot := Label.new()
	rot.text = "ENERGIA"
	rot.add_theme_font_size_override("font_size", 18)
	h.add_child(rot)
	_barra_energia = ProgressBar.new()
	_barra_energia.min_value = 0
	_barra_energia.max_value = Jogo.ENERGIA_MAX
	_barra_energia.value = Jogo.energia
	_barra_energia.custom_minimum_size = Vector2(280, 26)
	_barra_energia.show_percentage = false
	var fundo_barra := StyleBoxFlat.new()
	fundo_barra.bg_color = Color(0.08, 0.1, 0.14)
	_barra_energia.add_theme_stylebox_override("background", fundo_barra)
	var enche_barra := StyleBoxFlat.new()
	enche_barra.bg_color = Color(1.0, 0.8, 0.15)
	_barra_energia.add_theme_stylebox_override("fill", enche_barra)
	h.add_child(_barra_energia)
	_rotulo_energia = Label.new()
	_rotulo_energia.text = str(int(Jogo.energia))
	_rotulo_energia.add_theme_font_size_override("font_size", 18)
	h.add_child(_rotulo_energia)
	_rotulo_bases = Label.new()
	_rotulo_bases.text = "BASES  1 x 1"
	_rotulo_bases.add_theme_font_size_override("font_size", 18)
	h.add_child(_rotulo_bases)
	var espaco := Control.new()
	espaco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(espaco)
	var b_pausa := Button.new()
	b_pausa.text = "PAUSA"
	b_pausa.custom_minimum_size = Vector2(120, 36)
	b_pausa.pressed.connect(_ao_clicar_pausa)
	h.add_child(b_pausa)

func _construir_deck() -> void:
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	h.offset_left = -280
	h.offset_right = 280
	h.offset_top = -108
	h.offset_bottom = -12
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 10)
	add_child(h)
	for i in range(Jogo.deck.size()):
		var b := Button.new()
		b.custom_minimum_size = Vector2(170, 86)
		b.add_theme_font_size_override("font_size", 15)
		var idx := i
		b.pressed.connect(func() -> void: _ao_clicar_carta(idx))
		h.add_child(b)
		_cartoes.append(b)

func _construir_minimapa() -> void:
	var painel := PanelContainer.new()
	painel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	painel.offset_left = -196
	painel.offset_right = -12
	painel.offset_top = 62
	painel.offset_bottom = 246
	add_child(painel)
	_minimapa = Minimapa.new()
	_minimapa.custom_minimum_size = Vector2(172, 172)
	_minimapa.batalha = batalha
	painel.add_child(_minimapa)

func _construir_rotulo_captura() -> void:
	_rotulo_captura = Label.new()
	_rotulo_captura.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_rotulo_captura.offset_top = 62
	_rotulo_captura.offset_left = -220
	_rotulo_captura.offset_right = 220
	_rotulo_captura.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rotulo_captura.add_theme_font_size_override("font_size", 20)
	_rotulo_captura.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	_rotulo_captura.visible = false
	add_child(_rotulo_captura)

func _construir_pausa() -> void:
	_painel_pausa = Control.new()
	_painel_pausa.set_anchors_preset(Control.PRESET_FULL_RECT)
	_painel_pausa.visible = false
	add_child(_painel_pausa)
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.55)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_painel_pausa.add_child(fundo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_painel_pausa.add_child(centro)
	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(380, 320)
	centro.add_child(painel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	painel.add_child(v)
	var titulo := Label.new()
	titulo.text = "PAUSADO"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 28)
	v.add_child(titulo)
	var b_cont := Button.new()
	b_cont.text = "CONTINUAR"
	b_cont.custom_minimum_size = Vector2(0, 48)
	b_cont.pressed.connect(_ao_clicar_pausa)
	v.add_child(b_cont)
	var b_conf := Button.new()
	b_conf.text = "CONFIGURAÇÕES"
	b_conf.custom_minimum_size = Vector2(0, 48)
	b_conf.pressed.connect(func() -> void: _painel_config.visible = true)
	v.add_child(b_conf)
	var b_sair := Button.new()
	b_sair.text = "SAIR PARA O MENU"
	b_sair.custom_minimum_size = Vector2(0, 48)
	b_sair.pressed.connect(_ao_clicar_sair)
	v.add_child(b_sair)
	_painel_config = ConfigUI.construir()
	_painel_config.visible = false
	_painel_pausa.add_child(_painel_config)

func atualizar() -> void:
	if batalha == null:
		return
	_barra_energia.value = Jogo.energia
	_rotulo_energia.text = str(int(Jogo.energia))
	_rotulo_bases.text = "BASES  %d x %d" % [Jogo.bases_jogador, Jogo.bases_inimigo]
	for i in range(_cartoes.size()):
		if i >= Jogo.deck.size():
			continue
		var id: String = Jogo.deck[i]
		var d: Dictionary = Dados.TROPAS[id]
		var cd := float(Jogo.cooldowns.get(id, 0.0))
		var custo := int(d["custo"])
		var b := _cartoes[i]
		var estado := "Pronto"
		if cd > 0.0:
			estado = "(%ds)" % int(ceil(cd))
		elif Jogo.energia < custo:
			estado = "Sem energia"
		b.text = "%s\n$%d  -  tecla %d\n%s" % [String(d["nome"]).to_upper(), custo, i + 1, estado]
		b.disabled = cd > 0.0 or Jogo.energia < custo
	var mostrando := false
	for base in batalha.bases:
		if base != null and is_instance_valid(base) and base.capturando_por >= 0 and base.progresso_captura > 0.05:
			var quem := "Voce" if base.capturando_por == 0 else "Inimigo"
			_rotulo_captura.text = "Capturando base... %s %d%%" % [quem, int(base.progresso_captura / Base.TEMPO_CAPTURA * 100.0)]
			mostrando = true
			break
	_rotulo_captura.visible = mostrando
	if _minimapa != null:
		_minimapa.queue_redraw()

func mostrar_pausa(mostrar: bool) -> void:
	_painel_pausa.visible = mostrar
	if not mostrar and _painel_config != null:
		_painel_config.visible = false

func _ao_clicar_pausa() -> void:
	Sons.tocar("clique")
	if batalha != null:
		batalha.alternar_pausa()

func _ao_clicar_carta(idx: int) -> void:
	if batalha != null:
		batalha.invocar_tropa(idx)

func _ao_clicar_sair() -> void:
	Sons.tocar("clique")
	if batalha != null:
		batalha.sair_para_menu()
