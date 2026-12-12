class_name Hud
extends CanvasLayer
const EstiloVisual := preload("res://estilo_visual.gd")
## HUD da batalha: barra superior (energia/bases/pausa), cartas do deck
## com custo e cooldown, minimapa 2D e painel de pausa.

class Minimapa extends Control:
	var batalha: Batalha = null
	func _draw() -> void:
		for i in range(24):
			var t := float(i) / 23.0
			draw_rect(Rect2(0, size.y * float(i) / 24.0, size.x, size.y / 24.0 + 1.0), Color(0.07, 0.11, 0.19, 0.94).lerp(Color(0.03, 0.05, 0.10, 0.94), t))
		# Grade tática + estradas entre bases (v13).
		for i in range(1, 8):
			var x := size.x * float(i) / 8.0
			draw_line(Vector2(x, 0), Vector2(x, size.y), Color(0.35, 0.55, 0.75, 0.16), 1.0)
		for i in range(1, 4):
			var y := size.y * float(i) / 4.0
			draw_line(Vector2(0, y), Vector2(size.x, y), Color(0.35, 0.55, 0.75, 0.16), 1.0)
		for estrada in Terreno.ESTRADAS:
			var a: Vector2 = estrada[0]
			var b_estrada: Vector2 = estrada[1]
			draw_line(_para_mapa(Vector3(a.x, 0, a.y)), _para_mapa(Vector3(b_estrada.x, 0, b_estrada.y)), Color(0.85, 0.70, 0.38, 0.42), 3.0, true)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.92, 0.72, 0.28), false, 2.0)
		draw_rect(Rect2(Vector2(4, 4), size - Vector2(8, 8)), Color(1.0, 0.88, 0.45, 0.45), false, 1.0)
		if batalha == null:
			return
		for b in batalha.bases:
			if b == null or not is_instance_valid(b):
				continue
			var centro_base := _para_mapa(b.global_position)
			draw_circle(centro_base, 8.0, Color(Dados.CORES_DONO[b.dono], 0.35))
			draw_arc(centro_base, 8.0, 0.0, TAU, 24, Dados.CORES_DONO[b.dono], 2.0, true)
			draw_circle(centro_base, 5.5, Dados.CORES_DONO[b.dono])
			draw_circle(centro_base, 2.0, Color.WHITE)
		# Alertas (v21): anel vermelho pulsante + "!" na base do
		# jogador sob ataque e losango roxo no chefe vivo.
		var pulso := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 180.0)
		for b in batalha.bases_jogador_ameacadas:
			if b == null or not is_instance_valid(b):
				continue
			var centro_alerta := _para_mapa(b.global_position)
			draw_arc(centro_alerta, 11.0 + 3.0 * pulso, 0.0, TAU, 28, Color(1.0, 0.16, 0.10, 0.55 + 0.45 * pulso), 3.0, true)
			draw_string(ThemeDB.fallback_font, centro_alerta + Vector2(-2, -12), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1.0, 0.25, 0.15))
		var chefe_mapa: Nave = batalha.chefe
		if chefe_mapa != null and is_instance_valid(chefe_mapa) and not chefe_mapa.esta_morto():
			var pos_chefe := _para_mapa(chefe_mapa.global_position)
			draw_colored_polygon(PackedVector2Array([pos_chefe + Vector2(0, -8), pos_chefe + Vector2(6, 0), pos_chefe + Vector2(0, 8), pos_chefe + Vector2(-6, 0)]), Color(0.85, 0.25, 1.0))
			draw_arc(pos_chefe, 10.0, 0.0, TAU, 24, Color(0.85, 0.25, 1.0, 0.7), 2.0, true)
		for u in batalha.todas_unidades():
			if u == null or not is_instance_valid(u):
				continue
			var pos_u := _para_mapa(u.global_position)
			draw_circle(pos_u, 3.6, Color(0.02, 0.03, 0.05, 0.85))
			draw_circle(pos_u, 2.8, Dados.CORES_DONO[int(u.get("dono"))])
	func _para_mapa(p: Vector3) -> Vector2:
		var ex := size.x / Terreno.LARGURA
		var ey := size.y / Terreno.PROFUNDIDADE
		return Vector2((p.x + Terreno.LARGURA * 0.5) * ex, (p.z + Terreno.PROFUNDIDADE * 0.5) * ey)
	# Mini-mapa clicável (v8): clicar move a câmera para aquele
	# ponto do mapa. O clique é consumido aqui: não dispara tropa
	# nem poder (o deck fica embaixo, no centro da tela).
	func _gui_input(evento: InputEvent) -> void:
		if evento is InputEventMouseButton:
			var ev := evento as InputEventMouseButton
			if ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
				if batalha != null and size.x > 0.0:
					var x_mundo := (ev.position.x / size.x) * Terreno.LARGURA - Terreno.LARGURA * 0.5
					batalha.focar_camera_mundo(x_mundo)

var batalha: Batalha = null
var _barra_energia: Control # BarraGradiente v14.
var _retrato_nave: TextureRect = null
var _tempo_retrato := 0.0
var _ids_cartoes: Array[String] = []
var _rotulo_energia: Label
var _rotulo_energia_p2: Label = null # Energia do P2 no versus (v7).
var _rotulo_bases: Label
var _cartoes: Array[Button] = []
var _rotulo_captura: Label
var _rotulo_onda: Label
var _rotulo_dificuldade: Label
var _botao_transformar: Button
var _botao_transformar2: Button = null # Cooperativo (v6): P2.
var _botao_torreta: Button
var _rotulo_p2: Label = null # Dica dos controles do P2 (v6).
var _botoes_poderes: Dictionary = {}
var _painel_chefe: PanelContainer
var _barra_chefe: Control # BarraGradiente v14.
var _rotulo_chefe: Label
var _rotulo_dica: Label
var _rotulo_colina: Label = null # Rei da Colina (v8): tempo de cada lado.
var _rotulo_bandeira: Label = null # Captura a Bandeira (v16): placar + seta.
var _combo_treino: OptionButton = null # Treino (v8): tipo do inimigo de teste.
var _recargas_cartoes: Array = [] # Overlay de cooldown das cartas (v18).
var _recargas_poderes: Dictionary = {}
var _caixa_pausa: PanelContainer = null
var _painel_pausa: Control
var _painel_config: PanelContainer
var _minimapa: Minimapa
# v19: HUD espaçado (textos 10x/s, mini-mapa 5x/s) e confirmação
# em dois cliques para sair de partida em andamento.
var _tempo_hud := 1.0
var _tempo_minimapa := 1.0
var _confirmar_sair := false
# Alertas e leitura da batalha (v21).
var _rotulo_alerta: Label = null
var _alerta_ativo := false
var _alerta_som_tempo := 0.0
var _setas_objetivo: Array[Label] = []
var _rotulo_chefe_hp: Label = null
var _botao_sair_pausa: Button = null
# Contagem de renascimento (v22): grande no centro da tela.
var _rotulo_renascimento: Label = null
var _vinheta_dano: ColorRect = null # Clarão vermelho ao tomar dano (v22).
var _tempo_vinheta := 0.0

func setup(ref: Batalha) -> void:
	batalha = ref
	_construir_topo()
	_construir_deck()
	_construir_poderes()
	_construir_barra_chefe()
	_construir_dica()
	_construir_colina()
	_construir_bandeira()
	_construir_treino()
	_construir_minimapa()
	_construir_rotulo_captura()
	_construir_rotulo_onda()
	_construir_alerta()
	_construir_renascimento()
	_construir_pausa()
	_aplicar_tema_v13(self)

## O CanvasLayer não herda o tema global da janela: aplica o estilo
## v13 (botões com brilho + moldura dourada) em tudo que já existe.
func _aplicar_tema_v13(no: Node) -> void:
	# Só preenche quem ainda não tem variante/painel próprio (v18):
	# transformar primário, sair em perigo etc. ficam como estão.
	if no is Button and not no.has_meta("variante_ui"):
		EstiloVisual.estilizar_botao(no as Button)
	elif no is PanelContainer and not no.has_meta("painel_ui"):
		EstiloVisual.aplicar_moldura(no as PanelContainer)
	for filho in no.get_children():
		_aplicar_tema_v13(filho)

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
	h.add_theme_constant_override("separation", 12)
	margem.add_child(h)
	# Retrato da nave equipada com a skin atual (v14).
	_retrato_nave = TextureRect.new()
	_retrato_nave.name = "RetratoNaveEquipadaV14"
	_retrato_nave.custom_minimum_size = Vector2(76, 36)
	_retrato_nave.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_retrato_nave.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_retrato_nave.texture = EstiloVisual.retrato_nave(Jogo.nave_equipada, Jogo.skin_equipada)
	_retrato_nave.set_meta("nave", Jogo.nave_equipada)
	_retrato_nave.set_meta("skin", Jogo.skin_equipada)
	h.add_child(_retrato_nave)
	var rot := Label.new()
	rot.text = "ENERGIA"
	rot.add_theme_font_override("font", EstiloVisual.fonte_espacada(1))
	rot.add_theme_font_size_override("font_size", 17)
	rot.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	h.add_child(rot)
	_barra_energia = EstiloVisual.BarraGradiente.new()
	_barra_energia.name = "BarraEnergiaGradienteV14"
	_barra_energia.custom_minimum_size = Vector2(240, 26)
	if Jogo.acess_alto_contraste:
		# v21: energia em cores puras, para ler de longe.
		_barra_energia.cor_inicio = Color(1.0, 0.25, 0.0)
		_barra_energia.cor_meio = Color(1.0, 0.90, 0.0)
		_barra_energia.cor_fim = Color(0.0, 1.0, 0.30)
	else:
		_barra_energia.cor_inicio = Color(1.0, 0.45, 0.08)
		_barra_energia.cor_meio = Color(1.0, 0.80, 0.15)
		_barra_energia.cor_fim = Color(0.45, 1.0, 0.35)
	_barra_energia.pulsar_cheia = true
	_barra_energia.set_meta("degrade", true)
	_barra_energia.set_meta("pulsa_cheia", true)
	_barra_energia.definir(Jogo.energia, Jogo.energia_max())
	h.add_child(_barra_energia)
	_rotulo_energia = Label.new()
	_rotulo_energia.text = str(int(Jogo.energia))
	_rotulo_energia.add_theme_font_size_override("font_size", EstiloVisual.tamanho_texto(18))
	h.add_child(_rotulo_energia)
	# Versus (v7): a energia do P2 aparece ao lado da do P1.
	if Jogo.versus:
		_rotulo_energia_p2 = Label.new()
		_rotulo_energia_p2.name = "RotuloEnergiaP2"
		_rotulo_energia_p2.text = "P2: %d" % int(Jogo.energia_p2)
		_rotulo_energia_p2.add_theme_font_size_override("font_size", 18)
		_rotulo_energia_p2.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35))
		h.add_child(_rotulo_energia_p2)
	_rotulo_bases = Label.new()
	_rotulo_bases.text = "BASES  1 x 1"
	_rotulo_bases.add_theme_font_size_override("font_size", EstiloVisual.tamanho_texto(18))
	h.add_child(_rotulo_bases)
	_rotulo_dificuldade = Label.new()
	_rotulo_dificuldade.text = Jogo.nome_dificuldade().to_upper()
	_rotulo_dificuldade.add_theme_font_size_override("font_size", 16)
	_rotulo_dificuldade.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	h.add_child(_rotulo_dificuldade)
	var espaco := Control.new()
	espaco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(espaco)
	var b_pausa := Button.new()
	b_pausa.text = "PAUSA"
	EstiloVisual.aplicar_icone(b_pausa, "pausa", 20)
	b_pausa.custom_minimum_size = Vector2(120, 36)
	b_pausa.pressed.connect(_ao_clicar_pausa)
	h.add_child(b_pausa)

func _construir_deck() -> void:
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	h.offset_left = -360
	h.offset_right = 360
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
		# v19: dica com descrição e números da tropa ao passar o mouse.
		var d_carta: Dictionary = Dados.TROPAS[Jogo.deck[i]]
		b.tooltip_text = "%s\n%s\nCusto $%d • Vida %d • Dano %d • Alcance %.0f" % [String(d_carta["nome"]), String(d_carta["descricao"]), int(d_carta["custo"]), int(d_carta["hp"]), int(d_carta["dano"]), float(d_carta["alcance"])]
		b.pressed.connect(func() -> void: _ao_clicar_carta(idx))
		h.add_child(b)
		_cartoes.append(b)
		_recargas_cartoes.append(_criar_overlay_recarga(b))
	# Transformação nave <-> mech (tecla remapeável do P1) — também clicável.
	_botao_transformar = Button.new()
	_botao_transformar.custom_minimum_size = Vector2(170, 86)
	EstiloVisual.aplicar_icone(_botao_transformar, "transformar", 24)
	_botao_transformar.add_theme_font_size_override("font_size", 15)
	EstiloVisual.aplicar_variante(_botao_transformar, "primario")
	_botao_transformar.pressed.connect(_ao_clicar_transformar)
	h.add_child(_botao_transformar)
	# Cooperativo e versus (v6/v7): segundo botão de transformar, para o P2.
	if Jogo.dois_jogadores or Jogo.versus:
		_botao_transformar2 = Button.new()
		_botao_transformar2.custom_minimum_size = Vector2(170, 86)
		EstiloVisual.aplicar_icone(_botao_transformar2, "transformar", 24)
		_botao_transformar2.add_theme_font_size_override("font_size", 15)
		EstiloVisual.aplicar_variante(_botao_transformar2, "perigo")
		_botao_transformar2.pressed.connect(_ao_clicar_transformar2)
		h.add_child(_botao_transformar2)
		# Dica dos controles do P2, abaixo da barra superior.
		_rotulo_p2 = Label.new()
		_rotulo_p2.text = "P2: SETAS • ENTER transforma • 7/8/9 tropas • , . / poderes"
		_rotulo_p2.set_anchors_preset(Control.PRESET_TOP_LEFT)
		_rotulo_p2.offset_left = 12
		_rotulo_p2.offset_top = 60
		_rotulo_p2.add_theme_font_size_override("font_size", 14)
		_rotulo_p2.add_theme_color_override("font_color", Color(0.4, 0.95, 0.5))
		EstiloVisual.rotulo_pilula(_rotulo_p2)
		add_child(_rotulo_p2)

## Poderes especiais (v5, Q/E/F): segunda fileira acima do deck,
## com custo de energia e cooldown visíveis no próprio botão.
## A torreta (v6) fica na mesma fileira, como 4º botão.
func _construir_poderes() -> void:
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	h.offset_left = -355
	h.offset_right = 355
	h.offset_top = -196
	h.offset_bottom = -116
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 10)
	add_child(h)
	for id in Dados.ORDEM_PODERES:
		var d: Dictionary = Dados.PODERES[id]
		var b := Button.new()
		b.custom_minimum_size = Vector2(170, 72)
		b.add_theme_font_size_override("font_size", 14)
		EstiloVisual.aplicar_icone(b, "missil" if id == "missil" else ("escudo" if id == "escudo" else "reparo"), 24)
		b.tooltip_text = "%s\n%s\nCusto: %d de energia • Recarga: %ds" % [String(d["nome"]), String(d["descricao"]), int(d["energia"]), int(d["cd"])]
		var pid: String = id
		b.pressed.connect(func() -> void: _ao_clicar_poder(pid))
		h.add_child(b)
		_botoes_poderes[id] = b
		_recargas_poderes[id] = _criar_overlay_recarga(b)
	_botao_torreta = Button.new()
	_botao_torreta.custom_minimum_size = Vector2(170, 72)
	EstiloVisual.aplicar_icone(_botao_torreta, "escudo", 24)
	_botao_torreta.add_theme_font_size_override("font_size", 14)
	_botao_torreta.tooltip_text = "Torreta defensiva\nAtira sozinha em inimigos perto da sua base.\nCusto: %d de energia • Máx. %d por base" % [Dados.TORRETA_CUSTO, Dados.TORRETA_MAX_POR_BASE]
	_botao_torreta.pressed.connect(_ao_clicar_torreta)
	h.add_child(_botao_torreta)

## Barra de HP grande do chefe (v5): só aparece na onda do chefe.
## O nome é do tipo do chefe (v8: Destruidor, Rainha, Titã).
func _construir_barra_chefe() -> void:
	_painel_chefe = PanelContainer.new()
	_painel_chefe.set_anchors_preset(Control.PRESET_CENTER_TOP)
	# v21: barra do chefe maior e mais clara, com HP em números.
	_painel_chefe.offset_left = -310
	_painel_chefe.offset_right = 310
	_painel_chefe.offset_top = 54
	_painel_chefe.offset_bottom = 154
	_painel_chefe.visible = false
	add_child(_painel_chefe)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	_painel_chefe.add_child(v)
	var linha_chefe := HBoxContainer.new()
	linha_chefe.alignment = BoxContainer.ALIGNMENT_CENTER
	linha_chefe.add_theme_constant_override("separation", 8)
	v.add_child(linha_chefe)
	var caveira := TextureRect.new()
	caveira.name = "IconeCaveiraChefeV14"
	caveira.custom_minimum_size = Vector2(26, 26)
	caveira.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	caveira.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	caveira.texture = EstiloVisual.icone("caveira", 32)
	linha_chefe.add_child(caveira)
	var rot := Label.new()
	rot.name = "RotuloChefe"
	rot.text = "☠  DESTRUIDOR"
	rot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rot.add_theme_font_size_override("font_size", EstiloVisual.tamanho_texto(18))
	rot.add_theme_color_override("font_color", Color(1.0, 0.45, 0.3))
	linha_chefe.add_child(rot)
	_rotulo_chefe = rot
	_barra_chefe = EstiloVisual.BarraGradiente.new()
	_barra_chefe.name = "BarraChefeGradienteV14"
	_barra_chefe.custom_minimum_size = Vector2(580, 22)
	_barra_chefe.cor_inicio = Color(0.55, 0.05, 0.18)
	_barra_chefe.cor_meio = Color(0.92, 0.16, 0.24)
	_barra_chefe.cor_fim = Color(1.0, 0.52, 0.18)
	_barra_chefe.set_meta("degrade", true)
	_barra_chefe.definir(100.0, 100.0)
	v.add_child(_barra_chefe)
	_rotulo_chefe_hp = Label.new()
	_rotulo_chefe_hp.name = "RotuloChefeHpV21"
	_rotulo_chefe_hp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rotulo_chefe_hp.add_theme_font_size_override("font_size", EstiloVisual.tamanho_texto(14))
	_rotulo_chefe_hp.add_theme_color_override("font_color", Color(1.0, 0.80, 0.65))
	v.add_child(_rotulo_chefe_hp)

## Dicas da primeira batalha (v5): texto pequeno no topo, que some sozinho.
func _construir_dica() -> void:
	_rotulo_dica = Label.new()
	_rotulo_dica.name = "RotuloDica"
	_rotulo_dica.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_rotulo_dica.offset_top = 232
	_rotulo_dica.offset_left = -400
	_rotulo_dica.offset_right = 400
	_rotulo_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rotulo_dica.add_theme_font_size_override("font_size", 17)
	_rotulo_dica.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	_rotulo_dica.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_rotulo_dica.add_theme_constant_override("shadow_offset_x", 2)
	_rotulo_dica.add_theme_constant_override("shadow_offset_y", 2)
	_rotulo_dica.visible = false
	EstiloVisual.rotulo_pilula(_rotulo_dica)
	add_child(_rotulo_dica)

func mostrar_dica(texto: String) -> void:
	if _rotulo_dica == null:
		return
	_rotulo_dica.text = texto
	_rotulo_dica.visible = true

func ocultar_dica() -> void:
	if _rotulo_dica != null:
		_rotulo_dica.visible = false

## Rei da Colina (v8): tempo acumulado de cada lado no topo.
func _construir_colina() -> void:
	_rotulo_colina = Label.new()
	_rotulo_colina.name = "RotuloColina"
	_rotulo_colina.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_rotulo_colina.offset_top = 148
	_rotulo_colina.offset_left = -260
	_rotulo_colina.offset_right = 260
	_rotulo_colina.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rotulo_colina.add_theme_font_size_override("font_size", 20)
	_rotulo_colina.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	_rotulo_colina.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_rotulo_colina.add_theme_constant_override("shadow_offset_x", 2)
	_rotulo_colina.add_theme_constant_override("shadow_offset_y", 2)
	_rotulo_colina.visible = Jogo.colina_batalha()
	EstiloVisual.rotulo_pilula(_rotulo_colina)
	add_child(_rotulo_colina)

## Captura a Bandeira (v16): placar e seta para a bandeira
## inimiga, logo abaixo do indicador de onda.
func _construir_bandeira() -> void:
	_rotulo_bandeira = Label.new()
	_rotulo_bandeira.name = "RotuloBandeiraV16"
	_rotulo_bandeira.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_rotulo_bandeira.offset_top = 140
	_rotulo_bandeira.offset_left = -360
	_rotulo_bandeira.offset_right = 360
	_rotulo_bandeira.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rotulo_bandeira.add_theme_font_size_override("font_size", 19)
	_rotulo_bandeira.add_theme_color_override("font_color", Color(0.65, 0.9, 1.0))
	_rotulo_bandeira.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_rotulo_bandeira.add_theme_constant_override("shadow_offset_x", 2)
	_rotulo_bandeira.add_theme_constant_override("shadow_offset_y", 2)
	_rotulo_bandeira.visible = Jogo.modo == "bandeira"
	EstiloVisual.rotulo_pilula(_rotulo_bandeira)
	add_child(_rotulo_bandeira)

## Treino / sandbox (v8; completo na v22): painel no canto
## superior esquerdo para invocar tropa inimiga ou aliada,
## qualquer um dos 7 chefes, trocar a nave na hora, curar,
## ficar invulnerável, limpar os invocados, resetar e sair.
var _combo_chefe_treino: OptionButton
var _rotulo_nave_treino: Label

func _construir_treino() -> void:
	if Jogo.modo != "treino":
		return
	var painel := PanelContainer.new()
	painel.name = "PainelTreino"
	painel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	painel.offset_left = 12
	painel.offset_top = 92
	painel.offset_right = 312
	add_child(painel)
	var margem := MarginContainer.new()
	margem.add_theme_constant_override("margin_left", 10)
	margem.add_theme_constant_override("margin_right", 10)
	margem.add_theme_constant_override("margin_top", 8)
	margem.add_theme_constant_override("margin_bottom", 8)
	painel.add_child(margem)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	margem.add_child(v)
	v.add_child(EstiloVisual.cabecalho_secao("TREINO — SANDBOX", 15))
	var dica := Label.new()
	dica.text = "Sem derrota. Energia infinita, sem cooldown."
	dica.add_theme_font_size_override("font_size", 13)
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(dica)
	_combo_treino = OptionButton.new()
	_combo_treino.name = "ComboTreino"
	for id in Dados.ORDEM_TODAS_TROPAS:
		_combo_treino.add_item(String(Dados.TROPAS[id]["nome"]))
	v.add_child(_combo_treino)
	var linha_invocar := HBoxContainer.new()
	linha_invocar.add_theme_constant_override("separation", 6)
	v.add_child(linha_invocar)
	var b_invocar := Button.new()
	b_invocar.name = "BotaoInvocarTeste"
	b_invocar.text = "INVOCAR INIMIGO"
	b_invocar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_invocar.custom_minimum_size = Vector2(0, 34)
	b_invocar.add_theme_font_size_override("font_size", 14)
	EstiloVisual.aplicar_variante(b_invocar, "perigo")
	b_invocar.pressed.connect(_ao_invocar_teste)
	linha_invocar.add_child(b_invocar)
	var b_aliado := Button.new()
	b_aliado.name = "BotaoInvocarAliadoTreinoV22"
	b_aliado.text = "INVOCAR ALIADO"
	b_aliado.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_aliado.custom_minimum_size = Vector2(0, 34)
	b_aliado.add_theme_font_size_override("font_size", 14)
	EstiloVisual.aplicar_variante(b_aliado, "primario")
	b_aliado.pressed.connect(_ao_invocar_aliado_teste)
	linha_invocar.add_child(b_aliado)
	_combo_chefe_treino = OptionButton.new()
	_combo_chefe_treino.name = "ComboChefeTreinoV22"
	for id in Dados.ORDEM_CHEFES:
		_combo_chefe_treino.add_item(String(Dados.CHEFES[id]["nome"]))
	v.add_child(_combo_chefe_treino)
	var b_chefe := Button.new()
	b_chefe.name = "BotaoInvocarChefeTreinoV22"
	b_chefe.text = "INVOCAR CHEFE"
	b_chefe.custom_minimum_size = Vector2(0, 34)
	b_chefe.add_theme_font_size_override("font_size", 15)
	EstiloVisual.aplicar_variante(b_chefe, "perigo")
	EstiloVisual.aplicar_icone(b_chefe, "chefe", 20)
	b_chefe.pressed.connect(_ao_invocar_chefe_teste)
	v.add_child(b_chefe)
	_rotulo_nave_treino = Label.new()
	_rotulo_nave_treino.name = "RotuloNaveTreinoV22"
	_rotulo_nave_treino.text = "Sua nave: %s" % String(Dados.NAVES.get(Jogo.nave_equipada, {}).get("nome", Jogo.nave_equipada))
	_rotulo_nave_treino.add_theme_font_size_override("font_size", 14)
	_rotulo_nave_treino.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_rotulo_nave_treino)
	var b_trocar := Button.new()
	b_trocar.name = "BotaoTrocarNaveTreinoV22"
	b_trocar.text = "TROCAR NAVE ▸"
	b_trocar.custom_minimum_size = Vector2(0, 34)
	b_trocar.add_theme_font_size_override("font_size", 15)
	b_trocar.tooltip_text = "Testa a próxima das 13 naves (não muda a equipada)"
	b_trocar.pressed.connect(_ao_trocar_nave_teste)
	v.add_child(b_trocar)
	var linha_vida := HBoxContainer.new()
	linha_vida.add_theme_constant_override("separation", 6)
	v.add_child(linha_vida)
	var b_curar := Button.new()
	b_curar.name = "BotaoCurarTreinoV22"
	b_curar.text = "CURAR NAVE"
	b_curar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_curar.custom_minimum_size = Vector2(0, 32)
	b_curar.add_theme_font_size_override("font_size", 14)
	b_curar.pressed.connect(func() -> void:
		if batalha != null:
			batalha.curar_jogador_treino())
	linha_vida.add_child(b_curar)
	var chk_inv := CheckButton.new()
	chk_inv.name = "CheckInvulneravelTreinoV22"
	chk_inv.text = "Invulnerável"
	chk_inv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chk_inv.custom_minimum_size = Vector2(0, 32)
	chk_inv.add_theme_font_size_override("font_size", 14)
	chk_inv.toggled.connect(func(ligado: bool) -> void:
		if batalha != null:
			batalha.definir_invulneravel_treino(ligado))
	linha_vida.add_child(chk_inv)
	var b_limpar := Button.new()
	b_limpar.name = "BotaoLimparTreinoV22"
	b_limpar.text = "LIMPAR INVOCADOS"
	b_limpar.custom_minimum_size = Vector2(0, 32)
	b_limpar.add_theme_font_size_override("font_size", 14)
	b_limpar.pressed.connect(func() -> void:
		if batalha != null:
			batalha.limpar_testes_treino())
	v.add_child(b_limpar)
	var b_reset := Button.new()
	b_reset.name = "BotaoResetTreino"
	b_reset.text = "RESETAR MAPA"
	b_reset.custom_minimum_size = Vector2(0, 34)
	EstiloVisual.aplicar_icone(b_reset, "opcoes", 20)
	b_reset.pressed.connect(_ao_resetar_treino)
	v.add_child(b_reset)
	var b_sair := Button.new()
	b_sair.name = "BotaoSairTreino"
	b_sair.text = "SAIR"
	b_sair.custom_minimum_size = Vector2(0, 34)
	EstiloVisual.aplicar_icone(b_sair, "sair", 20)
	EstiloVisual.aplicar_variante(b_sair, "perigo")
	b_sair.pressed.connect(_ao_clicar_sair)
	v.add_child(b_sair)

func _ao_invocar_teste() -> void:
	if batalha == null or _combo_treino == null:
		return
	batalha.invocar_inimigo_teste(String(Dados.ORDEM_TODAS_TROPAS[_combo_treino.selected]))

func _ao_invocar_aliado_teste() -> void:
	if batalha == null or _combo_treino == null:
		return
	batalha.invocar_aliado_teste(String(Dados.ORDEM_TODAS_TROPAS[_combo_treino.selected]))

func _ao_invocar_chefe_teste() -> void:
	if batalha == null or _combo_chefe_treino == null:
		return
	batalha.invocar_chefe_teste(String(Dados.ORDEM_CHEFES[_combo_chefe_treino.selected]))

func _ao_trocar_nave_teste() -> void:
	if batalha == null:
		return
	var nome: String = batalha.trocar_nave_treino()
	if nome != "" and _rotulo_nave_treino != null:
		_rotulo_nave_treino.text = "Sua nave: %s" % nome

func _ao_resetar_treino() -> void:
	if batalha != null:
		batalha.resetar_treino()

func _construir_minimapa() -> void:
	var painel := PanelContainer.new()
	painel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	painel.offset_left = -208
	painel.offset_right = -12
	painel.offset_top = 62
	painel.offset_bottom = 250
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
	EstiloVisual.rotulo_pilula(_rotulo_captura)
	add_child(_rotulo_captura)

## Indicador da Sobrevivência: onda atual / contagem do preparo.
func _construir_rotulo_onda() -> void:
	_rotulo_onda = Label.new()
	_rotulo_onda.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_rotulo_onda.offset_top = 160
	_rotulo_onda.offset_left = -260
	_rotulo_onda.offset_right = 260
	_rotulo_onda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rotulo_onda.add_theme_font_size_override("font_size", 20)
	_rotulo_onda.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	_rotulo_onda.visible = false
	EstiloVisual.rotulo_pilula(_rotulo_onda)
	add_child(_rotulo_onda)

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
	painel.custom_minimum_size = Vector2(400, 344)
	_caixa_pausa = painel
	centro.add_child(painel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	painel.add_child(v)
	v.add_child(EstiloVisual.titulo_tela("PAUSADO", 30))
	v.add_child(EstiloVisual.linha_decorativa(300.0))
	var b_cont := Button.new()
	b_cont.text = "CONTINUAR"
	EstiloVisual.aplicar_icone(b_cont, "jogar", 22)
	b_cont.custom_minimum_size = Vector2(0, 48)
	EstiloVisual.aplicar_variante(b_cont, "primario")
	b_cont.pressed.connect(_ao_clicar_pausa)
	v.add_child(b_cont)
	var b_conf := Button.new()
	b_conf.text = "CONFIGURAÇÕES"
	EstiloVisual.aplicar_icone(b_conf, "opcoes", 22)
	b_conf.custom_minimum_size = Vector2(0, 48)
	b_conf.pressed.connect(_ao_abrir_config)
	v.add_child(b_conf)
	var b_sair := Button.new()
	b_sair.name = "BotaoSairPausa"
	_botao_sair_pausa = b_sair
	b_sair.text = "SAIR PARA O MENU"
	EstiloVisual.aplicar_icone(b_sair, "sair", 22)
	b_sair.custom_minimum_size = Vector2(0, 48)
	EstiloVisual.aplicar_variante(b_sair, "perigo")
	b_sair.pressed.connect(_ao_clicar_sair)
	v.add_child(b_sair)
	_painel_config = ConfigUI.construir()
	_painel_config.visible = false
	_painel_pausa.add_child(_painel_config)

func atualizar() -> void:
	if batalha == null:
		return
	_atualizar_renascimento()
	_barra_energia.definir(Jogo.energia, Jogo.energia_max())
	_rotulo_energia.text = str(int(Jogo.energia))
	# Retrato acompanha nave/skin; skins animadas atualizam ~3x/s.
	_tempo_retrato += get_process_delta_time()
	if _retrato_nave != null and (_tempo_retrato >= 0.34 or String(_retrato_nave.get_meta("nave", "")) != Jogo.nave_equipada or String(_retrato_nave.get_meta("skin", "")) != Jogo.skin_equipada):
		_tempo_retrato = 0.0
		_retrato_nave.texture = EstiloVisual.retrato_nave(Jogo.nave_equipada, Jogo.skin_equipada, Time.get_ticks_msec() / 1000.0)
		_retrato_nave.set_meta("nave", Jogo.nave_equipada)
		_retrato_nave.set_meta("skin", Jogo.skin_equipada)
	if _rotulo_energia_p2 != null:
		_rotulo_energia_p2.text = "P2: %d" % int(Jogo.energia_p2)
	# v19 (desempenho): textos/cartas/placares 10x/s bastam — a
	# barra de energia acima continua suave a cada quadro.
	_tempo_hud += get_process_delta_time()
	_tempo_minimapa += get_process_delta_time()
	if _tempo_hud < 0.1:
		return
	_tempo_hud = 0.0
	# Leitura rápida de quem está vencendo (v21): seta e cor no
	# placar de bases, sem acrescentar elemento novo ao HUD.
	if Jogo.bases_jogador > Jogo.bases_inimigo:
		_rotulo_bases.text = "BASES  %d x %d  ▲" % [Jogo.bases_jogador, Jogo.bases_inimigo]
		_rotulo_bases.add_theme_color_override("font_color", Color(0.25, 1.0, 0.40) if Jogo.acess_alto_contraste else Color(0.55, 0.95, 0.60))
	elif Jogo.bases_jogador < Jogo.bases_inimigo:
		_rotulo_bases.text = "BASES  %d x %d  ▼" % [Jogo.bases_jogador, Jogo.bases_inimigo]
		_rotulo_bases.add_theme_color_override("font_color", Color(1.0, 0.20, 0.12) if Jogo.acess_alto_contraste else Color(1.0, 0.55, 0.45))
	else:
		_rotulo_bases.text = "BASES  %d x %d" % [Jogo.bases_jogador, Jogo.bases_inimigo]
		_rotulo_bases.add_theme_color_override("font_color", Color.WHITE)
	_atualizar_alerta()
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
		# Tecla do deck segue o remapeamento do P1 (v7).
		var tecla_carta := Jogo.tecla_nome_p1("tropa%d" % (i + 1))
		b.text = "%s\n$%d  -  tecla %s\n%s" % [String(d["nome"]).to_upper(), custo, tecla_carta, estado]
		# Miniatura desenhada da unidade (v14), trocada só quando o
		# deck muda para não gerar textura a cada frame.
		while _ids_cartoes.size() <= i:
			_ids_cartoes.append("")
		if _ids_cartoes[i] != id:
			_ids_cartoes[i] = id
			b.icon = EstiloVisual.miniatura_tropa(id)
			b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.expand_icon = false
			b.add_theme_constant_override("icon_max_width", 50)
			b.add_theme_constant_override("h_separation", 6)
			b.set_meta("miniatura_tropa", id)
		b.disabled = cd > 0.0 or Jogo.energia < custo
		# Carta pronta ganha borda ciano; em recarga, overlay encolhe.
		EstiloVisual.aplicar_variante(b, "pronto" if not b.disabled else "secundario")
		if i < _recargas_cartoes.size():
			_atualizar_overlay_recarga(_recargas_cartoes[i], b, cd / maxf(0.1, float(d["cooldown"])))
	var mostrando := false
	for base in batalha.bases:
		if base != null and is_instance_valid(base) and base.capturando_por >= 0 and base.progresso_captura > 0.05:
			var quem := "Voce" if base.capturando_por == 0 else "Inimigo"
			_rotulo_captura.text = "Capturando base... %s %d%%" % [quem, int(base.progresso_captura / Base.TEMPO_CAPTURA * 100.0)]
			mostrando = true
			break
	_rotulo_captura.visible = mostrando
	if _minimapa != null and _tempo_minimapa >= 0.2:
		_tempo_minimapa = 0.0
		_minimapa.queue_redraw()
	# Botão de transformar: mostra o modo atual (NAVE/MECH) e a tecla
	# atual do P1 (remapeável, v7).
	if _botao_transformar != null and batalha.nave_jogador != null and is_instance_valid(batalha.nave_jogador):
		var n: Nave = batalha.nave_jogador
		_botao_transformar.text = "TRANSFORMAR\n%s  •  %s" % [Jogo.tecla_nome_p1("transformar"), ("MECH" if n.modo == "mech" else "NAVE")]
		# Cooperativo e versus (v6/v7): botão de transformar do P2.
		if _botao_transformar2 != null and batalha.nave_jogador2 != null and is_instance_valid(batalha.nave_jogador2):
			var n2: Nave = batalha.nave_jogador2
			_botao_transformar2.text = "TRANSFORMAR P2\nENTER  •  %s" % ("MECH" if n2.modo == "mech" else "NAVE")
		# Torreta (v6): estado no botão (pronta / sem energia / base cheia).
		if _botao_torreta != null:
			var estado_torreta := "Pronta"
			if Jogo.energia < float(Dados.TORRETA_CUSTO):
				estado_torreta = "Sem energia"
			elif not batalha.pode_construir_torreta():
				estado_torreta = "Base cheia"
			_botao_torreta.text = "TORRETA\n-%d energia\n%s" % [Dados.TORRETA_CUSTO, estado_torreta]
			# Clicável de propósito (como "Sem moedas" na loja): sem
			# energia ou com a base cheia, o clique toca o som de erro.
			_botao_torreta.disabled = false
			EstiloVisual.aplicar_variante(_botao_torreta, "pronto" if estado_torreta == "Pronta" else "secundario")
		# Poderes especiais (v5): estado no botão (pronto / cooldown / sem energia).
		for id in _botoes_poderes.keys():
			var b_poder: Button = _botoes_poderes[id]
			var d_poder: Dictionary = Dados.PODERES[id]
			var cd := n.cd_poder(id)
			var custo := int(d_poder["energia"])
			var estado_poder := "Pronto"
			if cd > 0.0:
				estado_poder = "(%ds)" % int(ceil(cd))
			elif Jogo.energia < custo:
				estado_poder = "Sem energia"
			# Tecla do poder segue o remapeamento do P1 (v7).
			var tecla_poder := Jogo.tecla_nome_p1(id)
			b_poder.text = "%s (%s)\n-%d energia\n%s" % [String(d_poder["nome"]).to_upper(), tecla_poder, custo, estado_poder]
			b_poder.disabled = cd > 0.0 or Jogo.energia < custo
			EstiloVisual.aplicar_variante(b_poder, "pronto" if not b_poder.disabled else "secundario")
			if _recargas_poderes.has(id):
				_atualizar_overlay_recarga(_recargas_poderes[id], b_poder, cd / maxf(0.1, float(d_poder["cd"])))
	# Barra do chefe (v5/v8): visível enquanto o chefe vive, com o
	# nome do tipo (Destruidor, Rainha da Colmeia ou Titã de Aço).
	if _painel_chefe != null:
		var c: Nave = batalha.chefe
		if c != null and is_instance_valid(c) and not c.esta_morto():
			_painel_chefe.visible = true
			if _rotulo_chefe != null:
				_rotulo_chefe.text = "☠  " + String(c.chefe_nome).to_upper()
			_barra_chefe.definir(c.hp, c.hp_max)
			if _rotulo_chefe_hp != null:
				_rotulo_chefe_hp.text = "HP %d / %d  (%d%%)" % [maxi(0, int(ceil(c.hp))), int(c.hp_max), int(round(100.0 * clampf(c.hp / maxf(1.0, c.hp_max), 0.0, 1.0)))]
		else:
			_painel_chefe.visible = false
	# Rei da Colina (v8): tempo acumulado de cada lado.
	if _rotulo_colina != null and Jogo.colina_batalha():
		_rotulo_colina.visible = true
		_rotulo_colina.text = "COLINA  •  AZUL %ds  ×  VERMELHO %ds" % [int(batalha.tempo_colina[0]), int(batalha.tempo_colina[1])]
	# Indicador da Sobrevivência.
	if _rotulo_onda != null:
		if Jogo.modo == "sobrevivencia":
			_rotulo_onda.visible = true
			if batalha.em_preparo:
				_rotulo_onda.text = "PREPARO — PRÓXIMA ONDA EM %ds" % int(ceil(batalha.tempo_preparo))
			elif Jogo.sobrevivencia_infinita:
				_rotulo_onda.text = "MODO INFINITO  •  ONDA %d" % batalha.onda_atual
			else:
				_rotulo_onda.text = "ONDA %d / %d" % [batalha.onda_atual, Dados.SOBREVIVENCIA_ONDAS_VITORIA]
		elif Jogo.modo == "boss_rush":
			# Boss Rush (v10/v11/v16): chefe atual de 7, ou o preparo.
			_rotulo_onda.visible = true
			if batalha.em_preparo:
				_rotulo_onda.text = "PREPARO — PRÓXIMO CHEFE EM %ds" % int(ceil(batalha.tempo_preparo))
			else:
				_rotulo_onda.text = "BOSS RUSH  •  CHEFE %d / %d" % [maxi(1, Jogo.boss_rush_derrotados + 1), Dados.ORDEM_CHEFES.size()]
		elif Jogo.modo == "onda":
			# Onda (v23): onda atual, recorde e próximo chefe.
			_rotulo_onda.visible = true
			if batalha.em_preparo:
				_rotulo_onda.text = "ONDA  •  PREPARO — ONDA %d EM %ds  •  RECORDE %d" % [batalha.onda_atual + 1, int(ceil(batalha.tempo_preparo)), Jogo.onda_recorde]
			else:
				_rotulo_onda.text = "ONDA %d  •  RECORDE %d  •  CHEFE NA ONDA %d" % [batalha.onda_atual, Jogo.onda_recorde, (batalha.onda_atual / 5 + 1) * 5 if batalha.onda_atual % 5 != 0 else batalha.onda_atual]
		elif Jogo.modo == "defesa":
			# Defesa da Base (v12): onda atual e recorde salvo.
			_rotulo_onda.visible = true
			if batalha.em_preparo:
				_rotulo_onda.text = "DEFESA%s  •  PREPARO — ONDA %d EM %ds  •  RECORDE %d" % [" 2P" if Jogo.defesa_2p else "", batalha.onda_atual + 1, int(ceil(batalha.tempo_preparo)), Jogo.defesa_recorde_atual()]
			else:
				_rotulo_onda.text = "DEFESA DA BASE%s  •  ONDA %d  •  RECORDE %d" % [" 2P" if Jogo.defesa_2p else "", batalha.onda_atual, Jogo.defesa_recorde_atual()]
		elif Jogo.modo == "missao":
			# Missões da História (v12): objetivo e progresso no topo.
			_rotulo_onda.visible = true
			_rotulo_onda.text = Jogo.missao_objetivo_texto(batalha.neutras_do_jogador())
		elif Jogo.modo == "bandeira":
			# Captura a Bandeira (v16): placar no indicador de onda
			# e seta/distância para a bandeira inimiga logo abaixo.
			_rotulo_onda.visible = true
			if Jogo.bandeira_versus:
				_rotulo_onda.text = "BANDEIRAS  •  P1 %d × %d P2  •  PRIMEIRO A %d" % [Jogo.bandeiras_jogador, Jogo.bandeiras_inimigo, Dados.BANDEIRA_PONTOS_VITORIA]
			elif Jogo.bandeira_2p:
				_rotulo_onda.text = "BANDEIRAS  •  AZUL (P1+P2) %d × %d VERMELHO  •  PRIMEIRO A %d" % [Jogo.bandeiras_jogador, Jogo.bandeiras_inimigo, Dados.BANDEIRA_PONTOS_VITORIA]
			else:
				_rotulo_onda.text = "BANDEIRAS  •  AZUL %d × %d VERMELHO  •  PRIMEIRO A %d" % [Jogo.bandeiras_jogador, Jogo.bandeiras_inimigo, Dados.BANDEIRA_PONTOS_VITORIA]
			if _rotulo_bandeira != null:
				_rotulo_bandeira.visible = true
				var jogador: Nave = batalha.nave_jogador
				var jogador2: Nave = batalha.nave_jogador2
				if jogador != null and is_instance_valid(jogador) and jogador.carregando_bandeira:
					_rotulo_bandeira.text = "★ P1 CARREGA A BANDEIRA — VOLTE À SUA BASE!" if (Jogo.bandeira_2p or Jogo.bandeira_versus) else "★ VOCÊ CARREGA A BANDEIRA — VOLTE À SUA BASE!"
				elif jogador2 != null and is_instance_valid(jogador2) and jogador2.carregando_bandeira:
					_rotulo_bandeira.text = "★ P2 CARREGA A BANDEIRA — VOLTE À SUA BASE!"
				elif jogador != null and is_instance_valid(jogador):
					var pos_flag: Vector3 = batalha.posicao_bandeira_inimiga()
					var dx := pos_flag.x - jogador.global_position.x
					var dist := Vector2(pos_flag.x - jogador.global_position.x, pos_flag.z - jogador.global_position.z).length()
					if dist <= 5.0:
						_rotulo_bandeira.text = "★ BANDEIRA INIMIGA PERTO — VIRE MECH PARA PEGAR"
					elif dx >= 0.0:
						_rotulo_bandeira.text = "BANDEIRA INIMIGA %dm  →" % int(round(dist))
					else:
						_rotulo_bandeira.text = "←  BANDEIRA INIMIGA %dm" % int(round(dist))
		elif Jogo.modo == "torneio_versus":
			# Torneio versus 2P (v11): placar da melhor de 3 no topo.
			_rotulo_onda.visible = true
			_rotulo_onda.text = "TORNEIO VERSUS  •  P1 %d × %d P2  •  PARTIDA %d DE ATÉ 3" % [Jogo.torneio_versus_placar_p1, Jogo.torneio_versus_placar_p2, Jogo.partida_torneio_versus()]
		else:
			_rotulo_onda.visible = false
			if _rotulo_bandeira != null:
				_rotulo_bandeira.visible = false

## Contagem de renascimento (v22): "VOCÊ CAIU! RENASCENDO EM 5"
## grande no centro, com o número caindo a cada segundo. Com os
## dois jogadores mortos, mostra as duas contagens.
func _construir_renascimento() -> void:
	# Vinheta de dano (v22): clarão vermelho nas bordas ao tomar
	# dano na nave do jogador (respeita reduzir clarões).
	_vinheta_dano = ColorRect.new()
	_vinheta_dano.name = "VinhetaDanoV22"
	_vinheta_dano.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vinheta_dano.color = Color(1.0, 0.12, 0.05, 0.0)
	_vinheta_dano.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vinheta_dano)
	_rotulo_renascimento = Label.new()
	_rotulo_renascimento.name = "RotuloRenascimentoV22"
	_rotulo_renascimento.set_anchors_preset(Control.PRESET_CENTER)
	_rotulo_renascimento.offset_left = -340
	_rotulo_renascimento.offset_right = 340
	_rotulo_renascimento.offset_top = -150
	_rotulo_renascimento.offset_bottom = -40
	_rotulo_renascimento.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rotulo_renascimento.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rotulo_renascimento.add_theme_font_size_override("font_size", EstiloVisual.tamanho_texto(34))
	_rotulo_renascimento.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	_rotulo_renascimento.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	_rotulo_renascimento.add_theme_constant_override("shadow_offset_x", 3)
	_rotulo_renascimento.add_theme_constant_override("shadow_offset_y", 3)
	_rotulo_renascimento.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rotulo_renascimento.visible = false
	EstiloVisual.rotulo_pilula(_rotulo_renascimento)
	add_child(_rotulo_renascimento)

## Clarão de dano na tela (v22), chamado pela nave do jogador ao
## sofrer dano. Curto e com teto de frequência para não piscar
## sem parar em batalha cheia.
func piscar_dano() -> void:
	if _vinheta_dano == null or _tempo_vinheta > 0.0:
		return
	_tempo_vinheta = 0.45
	_vinheta_dano.color.a = 0.30 * Jogo.fator_clarao()

func _atualizar_renascimento() -> void:
	if _vinheta_dano != null and _vinheta_dano.color.a > 0.0:
		_tempo_vinheta = maxf(0.0, _tempo_vinheta - get_process_delta_time())
		_vinheta_dano.color.a = maxf(0.0, _vinheta_dano.color.a - get_process_delta_time() * 0.85)
	if _rotulo_renascimento == null or batalha == null:
		return
	var resto1: float = batalha.renascimento_restante(1)
	var resto2: float = batalha.renascimento_restante(2) if (Jogo.dois_jogadores or Jogo.versus) else -1.0
	if resto1 < 0.0 and resto2 < 0.0:
		_rotulo_renascimento.visible = false
		return
	var linhas: Array[String] = []
	if resto1 >= 0.0:
		var quem1 := "P1 CAIU!" if (Jogo.dois_jogadores or Jogo.versus) else "VOCÊ CAIU!"
		linhas.append("%s  RENASCENDO EM %d" % [quem1, maxi(1, int(ceil(resto1)))])
	if resto2 >= 0.0:
		linhas.append("P2 CAIU!  RENASCENDO EM %d" % maxi(1, int(ceil(resto2))))
	_rotulo_renascimento.text = "\n".join(linhas)
	_rotulo_renascimento.visible = true
	# Pulso suave no número (só visual).
	var pulso := 1.0 + 0.05 * sin(Time.get_ticks_msec() / 130.0)
	_rotulo_renascimento.scale = Vector2(pulso, pulso)
	_rotulo_renascimento.pivot_offset = _rotulo_renascimento.size * 0.5

## Alerta de base sob ataque + setas de objetivo (v21): aviso
## vermelho pulsante no topo (com som discreto), e setas nas
## bordas apontando o que está fora da vista — base ameaçada,
## chefe vivo e bandeira inimiga.
func _construir_alerta() -> void:
	_rotulo_alerta = Label.new()
	_rotulo_alerta.name = "RotuloAlertaBaseV21"
	_rotulo_alerta.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_rotulo_alerta.offset_top = 196
	_rotulo_alerta.offset_left = -300
	_rotulo_alerta.offset_right = 300
	_rotulo_alerta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rotulo_alerta.add_theme_font_size_override("font_size", EstiloVisual.tamanho_texto(21))
	_rotulo_alerta.add_theme_color_override("font_color", Color(1.0, 0.30, 0.20) if not Jogo.acess_alto_contraste else Color(1.0, 0.15, 0.05))
	_rotulo_alerta.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
	_rotulo_alerta.add_theme_constant_override("shadow_offset_x", 2)
	_rotulo_alerta.add_theme_constant_override("shadow_offset_y", 2)
	_rotulo_alerta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rotulo_alerta.visible = false
	EstiloVisual.rotulo_pilula(_rotulo_alerta)
	add_child(_rotulo_alerta)
	for i in range(4):
		var seta := Label.new()
		seta.name = "SetaObjetivoV21_%d" % i
		seta.add_theme_font_size_override("font_size", EstiloVisual.tamanho_texto(16))
		seta.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.95))
		seta.add_theme_constant_override("shadow_offset_x", 2)
		seta.add_theme_constant_override("shadow_offset_y", 2)
		seta.mouse_filter = Control.MOUSE_FILTER_IGNORE
		seta.visible = false
		EstiloVisual.rotulo_pilula(seta)
		add_child(seta)
		_setas_objetivo.append(seta)

var _rotulo_aviso: Label = null
var _tempo_aviso := 0.0

## Aviso temporário no topo da batalha (v22): usado pelo treino
## ao invocar um chefe. Some sozinho em ~3 segundos.
func mostrar_aviso(texto: String, cor: Color) -> void:
	if _rotulo_aviso == null:
		_rotulo_aviso = Label.new()
		_rotulo_aviso.name = "RotuloAvisoV22"
		_rotulo_aviso.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_rotulo_aviso.offset_top = 120
		_rotulo_aviso.offset_left = -320
		_rotulo_aviso.offset_right = 320
		_rotulo_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_rotulo_aviso.add_theme_font_size_override("font_size", EstiloVisual.tamanho_texto(22))
		_rotulo_aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
		EstiloVisual.rotulo_pilula(_rotulo_aviso)
		add_child(_rotulo_aviso)
	_rotulo_aviso.text = texto
	_rotulo_aviso.add_theme_color_override("font_color", cor)
	_rotulo_aviso.visible = true
	_tempo_aviso = 3.0

func _atualizar_alerta() -> void:
	if _rotulo_aviso != null and _rotulo_aviso.visible:
		_tempo_aviso -= 0.1
		if _tempo_aviso <= 0.0:
			_rotulo_aviso.visible = false
	if batalha == null or _rotulo_alerta == null:
		return
	var ameacadas: Array = batalha.bases_jogador_ameacadas
	var ativo := not ameacadas.is_empty()
	_rotulo_alerta.visible = ativo
	if ativo:
		_rotulo_alerta.text = "⚠ BASE SOB ATAQUE!" if ameacadas.size() == 1 else "⚠ %d BASES SOB ATAQUE!" % ameacadas.size()
		# Pulso suave (sem clarão): só a transparência oscila.
		_rotulo_alerta.modulate.a = 0.75 + 0.25 * sin(Time.get_ticks_msec() / 220.0)
		_alerta_som_tempo -= 0.1
		if not _alerta_ativo or _alerta_som_tempo <= 0.0:
			Sons.tocar("alerta")
			_alerta_som_tempo = 6.0
	_alerta_ativo = ativo
	_atualizar_setas(ameacadas)

func _atualizar_setas(ameacadas: Array) -> void:
	var objetivos: Array = [] # {pos, texto, cor}
	for b in ameacadas:
		if b != null and is_instance_valid(b):
			objetivos.append({"pos": (b as Node3D).global_position, "texto": "⚠ BASE", "cor": Color(1.0, 0.35, 0.25)})
	var c: Nave = batalha.chefe
	if c != null and is_instance_valid(c) and not c.esta_morto():
		objetivos.append({"pos": c.global_position, "texto": "☠ CHEFE", "cor": Color(0.90, 0.45, 1.0)})
	if Jogo.modo == "bandeira" and batalha.nave_jogador != null and is_instance_valid(batalha.nave_jogador) and not batalha.nave_jogador.carregando_bandeira:
		objetivos.append({"pos": batalha.posicao_bandeira_inimiga(), "texto": "★ BANDEIRA", "cor": Color(0.45, 0.85, 1.0)})
	var cam: Camera3D = batalha.camera
	var tela := get_viewport().get_visible_rect().size
	var usadas := 0
	if cam != null:
		for obj in objetivos:
			if usadas >= _setas_objetivo.size():
				break
			var pos_mundo: Vector3 = obj["pos"]
			var atras := cam.is_position_behind(pos_mundo)
			var pos_tela := cam.unproject_position(pos_mundo)
			if not atras and pos_tela.x >= 30.0 and pos_tela.x <= tela.x - 30.0:
				continue # Já está na vista: seta só atrapalharia.
			var jogador: Nave = batalha.nave_jogador
			var dist := 0
			if jogador != null and is_instance_valid(jogador):
				dist = int(round(Vector2(pos_mundo.x - jogador.global_position.x, pos_mundo.z - jogador.global_position.z).length()))
			var seta := _setas_objetivo[usadas]
			usadas += 1
			var esquerda := pos_tela.x < tela.x * 0.5
			if atras:
				esquerda = pos_mundo.x < cam.global_position.x
			seta.text = ("◀ %s %dm" % [String(obj["texto"]), dist]) if esquerda else ("%s %dm ▶" % [String(obj["texto"]), dist])
			seta.add_theme_color_override("font_color", obj["cor"])
			seta.visible = true
			seta.reset_size()
			var y := clampf(pos_tela.y if not atras else tela.y * 0.5, 120.0, tela.y - 240.0)
			seta.position = Vector2(10.0 if esquerda else tela.x - seta.size.x - 10.0, y + float(usadas - 1) * 8.0)
	for i in range(usadas, _setas_objetivo.size()):
		_setas_objetivo[i].visible = false

func mostrar_pausa(mostrar: bool) -> void:
	_painel_pausa.visible = mostrar
	if mostrar:
		_confirmar_sair = false
		if _botao_sair_pausa != null:
			_botao_sair_pausa.text = "SAIR PARA O MENU"
	if mostrar:
		# Entrada suave (v18): fade + leve escala do painel.
		_painel_pausa.modulate.a = 0.0
		var tween := create_tween()
		tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tween.tween_property(_painel_pausa, "modulate:a", 1.0, 0.18)
		if _caixa_pausa != null:
			_caixa_pausa.pivot_offset = _caixa_pausa.size * 0.5 if _caixa_pausa.size.x > 0.0 else _caixa_pausa.custom_minimum_size * 0.5
			_caixa_pausa.scale = Vector2(0.96, 0.96)
			var tween2 := create_tween()
			tween2.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			tween2.tween_property(_caixa_pausa, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	elif _painel_config != null:
		_painel_config.visible = false

func _ao_abrir_config() -> void:
	if _painel_config == null:
		return
	_painel_config.visible = true
	_painel_config.modulate.a = 0.0
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(_painel_config, "modulate:a", 1.0, 0.18)

## Overlay escuro que encolhe conforme o cooldown passa (v18).
func _criar_overlay_recarga(botao: Button) -> ColorRect:
	var overlay := ColorRect.new()
	overlay.name = "RecargaV18"
	overlay.color = Color(0.02, 0.03, 0.06, 0.55)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	overlay.offset_top = 0
	overlay.offset_bottom = 0
	overlay.visible = false
	botao.add_child(overlay)
	return overlay

func _atualizar_overlay_recarga(overlay: ColorRect, botao: Button, fracao: float) -> void:
	if overlay == null:
		return
	var f := clampf(fracao, 0.0, 1.0)
	overlay.visible = f > 0.01
	if overlay.visible:
		overlay.offset_top = -botao.size.y * f

func _ao_clicar_pausa() -> void:
	Sons.tocar("clique")
	if batalha != null:
		batalha.alternar_pausa()

func _ao_clicar_carta(idx: int) -> void:
	if batalha != null:
		batalha.invocar_tropa(idx)

func _ao_clicar_transformar() -> void:
	Sons.tocar("clique")
	if batalha != null and batalha.nave_jogador != null and is_instance_valid(batalha.nave_jogador):
		batalha.nave_jogador.alternar_modo()

func _ao_clicar_transformar2() -> void:
	Sons.tocar("clique")
	if batalha != null and batalha.nave_jogador2 != null and is_instance_valid(batalha.nave_jogador2):
		batalha.nave_jogador2.alternar_modo()

func _ao_clicar_torreta() -> void:
	# O som de construir já toca dentro de construir_torreta(); aqui
	# só o erro quando não dá para construir.
	if batalha != null and not batalha.construir_torreta():
		Sons.tocar("erro")

func _ao_clicar_poder(id: String) -> void:
	if batalha != null:
		batalha._usar_poder_jogador(id)

func _ao_clicar_sair() -> void:
	# v19: sair no meio da partida pede confirmação (2º clique) —
	# clique sem querer não joga a partida fora. Treino sai direto.
	if Jogo.modo != "treino" and Jogo.tempo_partida > 5.0 and not _confirmar_sair:
		_confirmar_sair = true
		Sons.tocar("erro")
		if _botao_sair_pausa != null:
			_botao_sair_pausa.text = "TEM CERTEZA? CLIQUE DE NOVO"
		return
	Sons.tocar("clique")
	if batalha != null:
		batalha.sair_para_menu()
