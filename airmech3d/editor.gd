extends Control
const EstiloVisual := preload("res://estilo_visual.gd")
## Editor de mapa avançado (v9; decorações e 3 slots na v16;
## mais fácil na v22): o jogador escolhe tema, bases neutras
## (0, 2 ou 4), dificuldade da IA e Rei da Colina, e clica — ou
## arrasta — no mapa para colocar decorações (árvore, pedra,
## prédio, lago e poste — só visuais, sem colisão). Botão direito
## apaga, teclas 1-5 trocam a ferramenta, E vira borracha,
## Ctrl+Z desfaz, ESPALHAR semeia a decoração pelo mapa e a
## prévia fantasma mostra onde vai cair. SALVAR 1/2/3 e
## CARREGAR 1/2/3 guardam três mapas separados; o save antigo de
## 1 slot vira o slot 1 (game_manager.gd). JOGAR abre a batalha
## nesse mapa contra a IA. Vitórias aqui pagam como Batalha
## Rápida, sem desbloquear a campanha nem a história.

## Mapa clicável do editor: desenha o terreno (cor do tema), as
## bases e as decorações colocadas, e avisa o clique em coordenadas
## do mundo (x -80..80, z -30..30).
class MapaEditor:
	extends Control
	signal clicou(pos_mundo: Vector2)
	signal apagou_direito(pos_mundo: Vector2) # Botão direito (v22).
	var decoracoes: Array = []
	var neutras: int = 2
	var colina: bool = false
	var tema: String = "planicie"
	var ferramenta: String = "arvore" # Para a prévia fantasma (v22).
	var _mouse_tela := Vector2(-999, -999)
	var _arrastando := false
	var _ultimo_arrasto := Vector2(9999, 9999)

	func _init() -> void:
		name = "MapaEditorV16"
		custom_minimum_size = Vector2(500, 420)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_STOP
		clip_contents = true

	func _tela_para_mundo(p: Vector2) -> Vector2:
		return Vector2(
			clampf(p.x / maxf(size.x, 1.0) * 160.0 - 80.0, -76.0, 76.0),
			clampf(p.y / maxf(size.y, 1.0) * 60.0 - 30.0, -26.0, 26.0))

	func _gui_input(evento: InputEvent) -> void:
		if evento is InputEventMouseButton:
			var clique := evento as InputEventMouseButton
			_mouse_tela = clique.position
			if clique.button_index == MOUSE_BUTTON_LEFT:
				if clique.pressed:
					# Clicar coloca; segurar e arrastar pinta (v22).
					_arrastando = true
					_ultimo_arrasto = _tela_para_mundo(clique.position)
					clicou.emit(_ultimo_arrasto)
				else:
					_arrastando = false
				accept_event()
			elif clique.button_index == MOUSE_BUTTON_RIGHT and clique.pressed:
				# Botão direito apaga perto do clique (v22).
				apagou_direito.emit(_tela_para_mundo(clique.position))
				accept_event()
			queue_redraw()
		elif evento is InputEventMouseMotion:
			var movimento := evento as InputEventMouseMotion
			_mouse_tela = movimento.position
			if _arrastando:
				var pos := _tela_para_mundo(movimento.position)
				# Só coloca de novo depois de andar um pouco, para
				# não empilhar dezenas no mesmo ponto.
				if pos.distance_to(_ultimo_arrasto) >= 4.5:
					_ultimo_arrasto = pos
					clicou.emit(pos)
			queue_redraw()

	func _notification(o_que: int) -> void:
		if o_que == NOTIFICATION_MOUSE_EXIT:
			_mouse_tela = Vector2(-999, -999)
			_arrastando = false
			queue_redraw()

	func _mundo_para_tela(pos: Vector2) -> Vector2:
		return Vector2((pos.x + 80.0) / 160.0 * size.x, (pos.y + 30.0) / 60.0 * size.y)

	func _cor_tema() -> Color:
		match tema:
			"deserto":
				return Color(0.76, 0.62, 0.34)
			"neve":
				return Color(0.82, 0.88, 0.94)
			"vulcao":
				return Color(0.24, 0.16, 0.14)
			"selva":
				return Color(0.16, 0.42, 0.20)
			"pantano":
				return Color(0.28, 0.40, 0.26)
			"orbital":
				return Color(0.22, 0.26, 0.36)
			"cidade":
				return Color(0.42, 0.42, 0.46)
			"ilha":
				return Color(0.55, 0.82, 0.85)
			_:
				return Color(0.34, 0.58, 0.28)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), _cor_tema())
		for i in range(1, 16):
			var x := size.x * float(i) / 16.0
			draw_line(Vector2(x, 0), Vector2(x, size.y), Color(1, 1, 1, 0.10), 1.0)
		for i in range(1, 6):
			var y := size.y * float(i) / 6.0
			draw_line(Vector2(0, y), Vector2(size.x, y), Color(1, 1, 1, 0.10), 1.0)
		var estrada_y := size.y * 0.5
		draw_rect(Rect2(0, estrada_y - size.y * 0.055, size.x, size.y * 0.11), Color(0.45, 0.38, 0.30, 0.75))
		_desenhar_base(Vector2(-60, 0), Color(0.25, 0.55, 1.0), "AZUL")
		_desenhar_base(Vector2(60, 0), Color(1.0, 0.35, 0.25), "VERMELHO")
		var pos_neutras: Array = []
		if neutras == 2:
			pos_neutras = Dados.EDITOR_NEUTRAS_2
		elif neutras == 4:
			pos_neutras = Dados.EDITOR_NEUTRAS_4
		for pos in pos_neutras:
			_desenhar_base(pos, Color(0.75, 0.75, 0.75), "")
		if colina:
			_desenhar_base(Vector2(0, 0), Color(1.0, 0.85, 0.3), "COLINA")
		for d in decoracoes:
			if d is Dictionary:
				_desenhar_decoracao(String(Dictionary(d).get("tipo", "")), Vector2(float(Dictionary(d).get("x", 0.0)), float(Dictionary(d).get("z", 0.0))))
		# Prévia fantasma (v22): onde a decoração vai cair (ou o
		# raio da borracha), seguindo o mouse.
		if _mouse_tela.x > -100.0:
			if ferramenta == "apagar":
				draw_arc(_mouse_tela, 16.0, 0.0, TAU, 24, Color(1.0, 0.35, 0.25, 0.9), 2.0, true)
				draw_line(_mouse_tela + Vector2(-7, -7), _mouse_tela + Vector2(7, 7), Color(1.0, 0.35, 0.25, 0.9), 2.0)
				draw_line(_mouse_tela + Vector2(7, -7), _mouse_tela + Vector2(-7, 7), Color(1.0, 0.35, 0.25, 0.9), 2.0)
			else:
				draw_arc(_mouse_tela, 15.0, 0.0, TAU, 24, Color(1, 1, 1, 0.55), 1.5, true)
				_desenhar_decoracao(ferramenta, _tela_para_mundo(_mouse_tela))
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.92, 0.72, 0.28), false, 3.0)
		draw_rect(Rect2(Vector2(5, 5), size - Vector2(10, 10)), Color(1.0, 0.88, 0.45, 0.5), false, 1.0)

	func _desenhar_base(pos_mundo: Vector2, cor: Color, rotulo: String) -> void:
		var p := _mundo_para_tela(pos_mundo)
		draw_circle(p, 17.0, cor.darkened(0.25))
		draw_circle(p, 13.0, cor)
		draw_circle(p, 5.0, Color.WHITE)
		if rotulo != "":
			var fonte := get_theme_default_font()
			# Rótulo largo o bastante para "VERMELHO" sem cortar na borda.
			var x_rotulo := clampf(p.x - 45.0, 2.0, maxf(2.0, size.x - 92.0))
			draw_string(fonte, Vector2(x_rotulo, p.y - 22), rotulo, HORIZONTAL_ALIGNMENT_CENTER, 90, 13, Color.WHITE)

	func _desenhar_decoracao(tipo: String, pos_mundo: Vector2) -> void:
		var p := _mundo_para_tela(pos_mundo)
		match tipo:
			"arvore":
				draw_rect(Rect2(p + Vector2(-2, 2), Vector2(4, 10)), Color(0.36, 0.22, 0.12))
				draw_colored_polygon(PackedVector2Array([p + Vector2(0, -20), p + Vector2(-11, 4), p + Vector2(11, 4)]), Color(0.10, 0.48, 0.18))
			"pedra":
				draw_colored_polygon(PackedVector2Array([p + Vector2(-12, 7), p + Vector2(-7, -7), p + Vector2(4, -11), p + Vector2(12, 2), p + Vector2(9, 8)]), Color(0.55, 0.56, 0.60))
			"predio":
				draw_rect(Rect2(p + Vector2(-11, -20), Vector2(22, 28)), Color(0.52, 0.50, 0.52))
				draw_rect(Rect2(p + Vector2(-7, -15), Vector2(5, 6)), Color(0.95, 0.85, 0.45))
				draw_rect(Rect2(p + Vector2(3, -6), Vector2(5, 6)), Color(0.95, 0.85, 0.45))
			"lago":
				var pontos := PackedVector2Array()
				for i in range(24):
					var ang := TAU * float(i) / 24.0
					pontos.append(p + Vector2(cos(ang) * 20.0, sin(ang) * 9.0))
				draw_colored_polygon(pontos, Color(0.20, 0.55, 0.95, 0.88))
			"poste":
				draw_line(p + Vector2(0, 9), p + Vector2(0, -15), Color(0.25, 0.25, 0.28), 3.0)
				draw_circle(p + Vector2(0, -17), 6.0, Color(1.0, 0.90, 0.45))

var _cfg: Dictionary = {}
var _grupos: Dictionary = {}
var _status: Label
var _mapa: MapaEditor
var _ferramenta: String = "arvore"
var _rotulo_contagem: Label
var _historico: Array = [] # Desfazer (v22): fotos das decorações.

func _ready() -> void:
	_cfg = Jogo.mapa_personalizado.duplicate(true)
	if not _cfg.has("decoracoes"):
		_cfg["decoracoes"] = []
	var fundo := EstiloVisual.criar_fundo()
	add_child(fundo)
	var margem := MarginContainer.new()
	margem.set_anchors_preset(Control.PRESET_FULL_RECT)
	for lado in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margem.add_theme_constant_override(lado, 14)
	add_child(margem)
	var colunas := HBoxContainer.new()
	colunas.add_theme_constant_override("separation", 14)
	margem.add_child(colunas)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(552, 0)
	v.add_theme_constant_override("separation", 5)
	colunas.add_child(v)
	v.add_child(EstiloVisual.titulo_tela("🗺️ EDITOR DE MAPA AVANÇADO", 27))
	var temas: Array = []
	for id_mapa in Dados.ORDEM_MAPAS:
		var d_mapa: Dictionary = Dados.MAPAS[id_mapa]
		temas.append([String(d_mapa["tema"]), String(d_mapa["nome"]).replace("Cidade em Ruínas", "Cidade").replace("Estação Orbital", "Est. Orbital")])
	_grupos["tema"] = _criar_grupo(v, "TEMA", temas, String(_cfg.get("tema", "planicie")), 5)
	var neutras: Array = []
	for n in Dados.EDITOR_NEUTRAS_OPCOES:
		neutras.append([n, "%d bases neutras" % n if n > 0 else "Nenhuma base neutra"])
	_grupos["neutras"] = _criar_grupo(v, "BASES NEUTRAS", neutras, int(_cfg.get("neutras", 2)), 3)
	var difs: Array = []
	for id in Dados.ORDEM_DIFICULDADES:
		difs.append([id, String(Dados.DIFICULDADES[id]["nome"])])
	_grupos["dificuldade"] = _criar_grupo(v, "DIFICULDADE DA IA", difs, String(_cfg.get("dificuldade", "normal")), 3)
	_grupos["colina"] = _criar_grupo(v, "REI DA COLINA", [[true, "Sim — colina central"], [false, "Não"]], bool(_cfg.get("colina", false)), 2)
	_rotulo_grupo(v, "DECORAÇÕES — ESCOLHA E CLIQUE NO MAPA")
	var grade_paleta := GridContainer.new()
	grade_paleta.columns = 3
	grade_paleta.add_theme_constant_override("h_separation", 6)
	grade_paleta.add_theme_constant_override("v_separation", 5)
	v.add_child(grade_paleta)
	var grupo_paleta := ButtonGroup.new()
	for id_dec in Dados.ORDEM_DECORACOES_EDITOR:
		var def_dec: Dictionary = Dados.EDITOR_DECORACOES[id_dec]
		var b_dec := Button.new()
		b_dec.name = "BotaoDecoracao_%s" % id_dec
		b_dec.text = "%s %s" % [String(def_dec["icone"]), String(def_dec["nome"])]
		b_dec.toggle_mode = true
		b_dec.button_group = grupo_paleta
		b_dec.button_pressed = _ferramenta == id_dec
		b_dec.custom_minimum_size = Vector2(176, 32)
		b_dec.add_theme_font_size_override("font_size", 14)
		var ferramenta: String = id_dec
		b_dec.pressed.connect(func() -> void: _ao_ferramenta(ferramenta))
		grade_paleta.add_child(b_dec)
	var b_apagar := Button.new()
	b_apagar.name = "BotaoApagarDecoracaoV16"
	b_apagar.text = "🧽 APAGAR"
	b_apagar.toggle_mode = true
	b_apagar.button_group = grupo_paleta
	b_apagar.custom_minimum_size = Vector2(176, 32)
	EstiloVisual.aplicar_variante(b_apagar, "perigo")
	b_apagar.add_theme_font_size_override("font_size", 14)
	b_apagar.pressed.connect(func() -> void: _ao_ferramenta("apagar"))
	grade_paleta.add_child(b_apagar)
	var linha_ferramentas := HBoxContainer.new()
	linha_ferramentas.add_theme_constant_override("separation", 6)
	v.add_child(linha_ferramentas)
	var b_desfazer := Button.new()
	b_desfazer.name = "BotaoDesfazerEditorV22"
	b_desfazer.text = "↩ DESFAZER"
	b_desfazer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_desfazer.custom_minimum_size = Vector2(0, 30)
	b_desfazer.add_theme_font_size_override("font_size", 14)
	b_desfazer.tooltip_text = "Desfaz a última colocação (Ctrl+Z)"
	b_desfazer.pressed.connect(_ao_desfazer)
	linha_ferramentas.add_child(b_desfazer)
	var b_espalhar := Button.new()
	b_espalhar.name = "BotaoEspalharEditorV22"
	b_espalhar.text = "✦ ESPALHAR"
	b_espalhar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_espalhar.custom_minimum_size = Vector2(0, 30)
	b_espalhar.add_theme_font_size_override("font_size", 14)
	b_espalhar.tooltip_text = "Espalha 12 da decoração escolhida pelo mapa"
	b_espalhar.pressed.connect(_ao_espalhar)
	linha_ferramentas.add_child(b_espalhar)
	var b_limpar := Button.new()
	b_limpar.name = "BotaoLimparDecoracoesV16"
	b_limpar.text = "LIMPAR TUDO"
	b_limpar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_limpar.custom_minimum_size = Vector2(0, 30)
	EstiloVisual.aplicar_variante(b_limpar, "perigo")
	b_limpar.add_theme_font_size_override("font_size", 14)
	b_limpar.pressed.connect(_ao_limpar)
	linha_ferramentas.add_child(b_limpar)
	_rotulo_grupo(v, "MAPAS SALVOS — 3 SLOTS")
	var linha_salvar := HBoxContainer.new()
	linha_salvar.add_theme_constant_override("separation", 6)
	v.add_child(linha_salvar)
	var linha_carregar := HBoxContainer.new()
	linha_carregar.add_theme_constant_override("separation", 6)
	v.add_child(linha_carregar)
	for slot in range(1, Dados.EDITOR_SLOTS + 1):
		var b_salvar := Button.new()
		b_salvar.name = "SalvarSlot%dV16" % slot
		b_salvar.text = "SALVAR %d" % slot
		b_salvar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_salvar.custom_minimum_size = Vector2(0, 32)
		b_salvar.add_theme_font_size_override("font_size", 15)
		var slot_salvar := slot
		b_salvar.pressed.connect(func() -> void: _ao_salvar_slot(slot_salvar))
		linha_salvar.add_child(b_salvar)
		var b_carregar := Button.new()
		b_carregar.name = "CarregarSlot%dV16" % slot
		b_carregar.text = "CARREGAR %d" % slot
		b_carregar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_carregar.custom_minimum_size = Vector2(0, 32)
		b_carregar.add_theme_font_size_override("font_size", 15)
		var slot_carregar := slot
		b_carregar.pressed.connect(func() -> void: _ao_carregar_slot(slot_carregar))
		linha_carregar.add_child(b_carregar)
	var linha_botoes := HBoxContainer.new()
	linha_botoes.add_theme_constant_override("separation", 8)
	v.add_child(linha_botoes)
	var b_jogar := Button.new()
	b_jogar.name = "BotaoJogarEditorV16"
	b_jogar.text = "JOGAR"
	EstiloVisual.aplicar_icone(b_jogar, "jogar", 20)
	b_jogar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_jogar.custom_minimum_size = Vector2(0, 42)
	EstiloVisual.aplicar_variante(b_jogar, "primario")
	b_jogar.add_theme_font_size_override("font_size", 19)
	b_jogar.pressed.connect(_ao_jogar)
	linha_botoes.add_child(b_jogar)
	var b_voltar := Button.new()
	b_voltar.name = "BotaoVoltarEditorV16"
	b_voltar.text = "VOLTAR"
	EstiloVisual.aplicar_icone(b_voltar, "voltar", 20)
	b_voltar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_voltar.custom_minimum_size = Vector2(0, 42)
	b_voltar.add_theme_font_size_override("font_size", 19)
	b_voltar.pressed.connect(_ao_voltar)
	linha_botoes.add_child(b_voltar)
	_status = Label.new()
	_status.text = "Arraste para pintar • botão direito apaga • teclas 1-5 e E trocam a ferramenta • Ctrl+Z desfaz. Vitórias aqui valem como Batalha Rápida."
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 13)
	_status.add_theme_color_override("font_color", EstiloVisual.COR_TEXTO_SEC)
	v.add_child(_status)
	var coluna_mapa := VBoxContainer.new()
	coluna_mapa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna_mapa.add_theme_constant_override("separation", 6)
	colunas.add_child(coluna_mapa)
	coluna_mapa.add_child(EstiloVisual.cabecalho_secao("CLIQUE NO MAPA PARA COLOCAR A DECORAÇÃO", 15))
	_mapa = MapaEditor.new()
	_mapa.clicou.connect(_ao_clicar_mapa)
	_mapa.apagou_direito.connect(_ao_apagar_direito)
	coluna_mapa.add_child(_mapa)
	_rotulo_contagem = Label.new()
	_rotulo_contagem.name = "ContagemDecoracoesV16"
	_rotulo_contagem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rotulo_contagem.add_theme_font_size_override("font_size", 14)
	_rotulo_contagem.add_theme_color_override("font_color", EstiloVisual.COR_TEXTO_SEC)
	coluna_mapa.add_child(_rotulo_contagem)
	_sincronizar_mapa()

func _rotulo_grupo(pai: Control, texto: String) -> void:
	pai.add_child(EstiloVisual.cabecalho_secao(texto, 14))

func _criar_grupo(pai: Control, rotulo: String, opcoes: Array, atual: Variant, colunas: int) -> Dictionary:
	_rotulo_grupo(pai, rotulo)
	var grade := GridContainer.new()
	grade.columns = colunas
	grade.add_theme_constant_override("h_separation", 6)
	grade.add_theme_constant_override("v_separation", 5)
	pai.add_child(grade)
	var grupo := ButtonGroup.new()
	var botoes: Dictionary = {}
	for opcao in opcoes:
		var valor: Variant = opcao[0]
		var b := Button.new()
		b.text = String(opcao[1])
		b.toggle_mode = true
		b.button_group = grupo
		b.button_pressed = valor == atual
		b.custom_minimum_size = Vector2(102 if colunas >= 5 else (132 if colunas >= 4 else 176), 30)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 11 if colunas >= 5 else (12 if colunas >= 4 else 13))
		b.clip_text = true
		var v2: Variant = valor
		b.pressed.connect(func() -> void: _ao_opcao(rotulo, v2))
		grade.add_child(b)
		botoes[valor] = b
	return botoes

func _ao_opcao(rotulo: String, valor: Variant) -> void:
	Sons.tocar("clique")
	match rotulo:
		"TEMA":
			_cfg["tema"] = String(valor)
		"BASES NEUTRAS":
			_cfg["neutras"] = int(valor)
		"DIFICULDADE DA IA":
			_cfg["dificuldade"] = String(valor)
		"REI DA COLINA":
			_cfg["colina"] = bool(valor)
	_sincronizar_mapa()

func _ao_ferramenta(ferramenta: String) -> void:
	Sons.tocar("clique")
	_ferramenta = ferramenta
	if _mapa != null:
		_mapa.ferramenta = ferramenta
		_mapa.queue_redraw()
	if ferramenta == "apagar":
		_status.text = "Apagar: clique numa decoração do mapa para removê-la."
	else:
		_status.text = "Colocando: %s — clique no mapa." % String(Dados.EDITOR_DECORACOES[ferramenta]["nome"])

## Guarda uma foto das decorações para o DESFAZER (v22).
func _guardar_historico() -> void:
	_historico.append(Array(_cfg.get("decoracoes", [])).duplicate(true))
	if _historico.size() > 30:
		_historico.pop_front()

func _ao_desfazer() -> void:
	if _historico.is_empty():
		Sons.tocar("erro")
		_status.text = "Nada para desfazer."
		return
	Sons.tocar("clique")
	_cfg["decoracoes"] = _historico.pop_back()
	_status.text = "Desfeito. Restam %d decorações." % Array(_cfg["decoracoes"]).size()
	_sincronizar_mapa()

## Espalha 12 da decoração escolhida pelo mapa (v22), longe das
## bases principais, respeitando o limite.
func _ao_espalhar() -> void:
	if _ferramenta == "apagar":
		Sons.tocar("erro")
		_status.text = "Escolha uma decoração para espalhar (a borracha não espalha)."
		return
	var decoracoes: Array = Array(_cfg.get("decoracoes", []))
	if decoracoes.size() >= Dados.EDITOR_MAX_DECORACOES:
		Sons.tocar("erro")
		_status.text = "Limite de %d decorações atingido." % Dados.EDITOR_MAX_DECORACOES
		return
	_guardar_historico()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var colocadas := 0
	for i in range(12):
		if decoracoes.size() >= Dados.EDITOR_MAX_DECORACOES:
			break
		var pos := Vector2(rng.randf_range(-72.0, 72.0), rng.randf_range(-24.0, 24.0))
		if pos.distance_to(Vector2(-60, 0)) < 13.0 or pos.distance_to(Vector2(60, 0)) < 13.0:
			continue
		decoracoes.append({"tipo": _ferramenta, "x": pos.x, "z": pos.y})
		colocadas += 1
	_cfg["decoracoes"] = decoracoes
	Sons.tocar("comprar")
	_status.text = "%d × %s espalhadas (%d no mapa)." % [colocadas, String(Dados.EDITOR_DECORACOES[_ferramenta]["nome"]), decoracoes.size()]
	_sincronizar_mapa()

## Botão direito no mapa (v22): apaga a decoração mais perto.
func _ao_apagar_direito(pos: Vector2) -> void:
	var anterior := _ferramenta
	_ferramenta = "apagar"
	_ao_clicar_mapa(pos)
	_ferramenta = anterior

## Atalhos do editor (v22): 1-5 ferramentas, E borracha,
## Ctrl+Z desfazer, J jogar.
func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventKey:
		var tecla := evento as InputEventKey
		if not tecla.pressed or tecla.echo:
			return
		if tecla.keycode == KEY_Z and tecla.ctrl_pressed:
			_ao_desfazer()
			accept_event()
			return
		match tecla.keycode:
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
				var idx := int(tecla.keycode) - int(KEY_1)
				if idx < Dados.ORDEM_DECORACOES_EDITOR.size():
					_ao_ferramenta(String(Dados.ORDEM_DECORACOES_EDITOR[idx]))
					accept_event()
			KEY_E:
				_ao_ferramenta("apagar")
				accept_event()

func _ao_clicar_mapa(pos: Vector2) -> void:
	var decoracoes: Array = Array(_cfg.get("decoracoes", []))
	if _ferramenta == "apagar":
		var melhor := -1
		var melhor_dist := 7.0
		for i in range(decoracoes.size()):
			var d: Dictionary = decoracoes[i]
			var dist := Vector2(float(d.get("x", 0.0)), float(d.get("z", 0.0))).distance_to(pos)
			if dist < melhor_dist:
				melhor_dist = dist
				melhor = i
		if melhor >= 0:
			_guardar_historico()
			decoracoes.remove_at(melhor)
			Sons.tocar("clique")
			_status.text = "Decoração apagada. Restam %d." % decoracoes.size()
		else:
			Sons.tocar("erro")
			_status.text = "Nenhuma decoração perto do clique."
	else:
		if decoracoes.size() >= Dados.EDITOR_MAX_DECORACOES:
			Sons.tocar("erro")
			_status.text = "Limite de %d decorações atingido." % Dados.EDITOR_MAX_DECORACOES
			return
		_guardar_historico()
		decoracoes.append({"tipo": _ferramenta, "x": pos.x, "z": pos.y})
		Sons.tocar("clique")
		_status.text = "%s colocada (%d no mapa)." % [String(Dados.EDITOR_DECORACOES[_ferramenta]["nome"]), decoracoes.size()]
	_cfg["decoracoes"] = decoracoes
	_sincronizar_mapa()

func _ao_limpar() -> void:
	Sons.tocar("clique")
	_guardar_historico()
	_cfg["decoracoes"] = []
	_status.text = "Todas as decorações foram removidas."
	_sincronizar_mapa()

func _sincronizar_mapa() -> void:
	if _mapa == null:
		return
	_mapa.decoracoes = Array(_cfg.get("decoracoes", [])).duplicate(true)
	_mapa.neutras = int(_cfg.get("neutras", 2))
	_mapa.colina = bool(_cfg.get("colina", false))
	_mapa.tema = String(_cfg.get("tema", "planicie"))
	_mapa.queue_redraw()
	if _rotulo_contagem != null:
		# Resumo do mapa (v22): o que vai para a batalha, numa linha.
		var nome_tema := String(_cfg.get("tema", "planicie"))
		for id_mapa in Dados.ORDEM_MAPAS:
			if String(Dados.MAPAS[id_mapa]["tema"]) == nome_tema:
				nome_tema = String(Dados.MAPAS[id_mapa]["nome"])
		var nome_dif := String(Dados.DIFICULDADES.get(String(_cfg.get("dificuldade", "normal")), {}).get("nome", "Normal"))
		_rotulo_contagem.text = "Mapa: %s • %d neutras • IA %s%s\n%d decorações (máx. %d) — só visuais, sem colisão" % [nome_tema, int(_cfg.get("neutras", 2)), nome_dif, " • Rei da Colina" if bool(_cfg.get("colina", false)) else "", Array(_cfg.get("decoracoes", [])).size(), Dados.EDITOR_MAX_DECORACOES]

func _ao_salvar_slot(slot: int) -> void:
	if Jogo.salvar_slot_personalizado(slot, _cfg):
		Sons.tocar("comprar")
		_status.text = "Mapa salvo no slot %d!" % slot
	else:
		Sons.tocar("erro")
		_status.text = "Não foi possível salvar no slot %d." % slot

func _ao_carregar_slot(slot: int) -> void:
	Sons.tocar("clique")
	_cfg = Jogo.carregar_slot_personalizado(slot).duplicate(true)
	if not _cfg.has("decoracoes"):
		_cfg["decoracoes"] = []
	_atualizar_botoes()
	_sincronizar_mapa()
	_status.text = "Mapa do slot %d carregado." % slot

func _atualizar_botoes() -> void:
	for chave in _grupos.keys():
		var botoes: Dictionary = _grupos[chave]
		for valor in botoes.keys():
			(botoes[valor] as Button).button_pressed = valor == _cfg.get(chave)

func _ao_jogar() -> void:
	Sons.tocar("clique")
	Jogo.mapa_personalizado = _cfg.duplicate(true)
	Jogo.salvar_config()
	Jogo.iniciar_personalizado()
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_voltar() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://modos.tscn")
