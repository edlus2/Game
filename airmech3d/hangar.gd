extends Control
const EstiloVisual := preload("res://estilo_visual.gd")
## Hangar / Deck (v3; naves na v16): as naves possuídas aparecem
## para equipar com um clique (Condor e Arraia inclusas) e só as
## tropas possuídas aparecem na grade com rolagem; o jogador
## escolhe até 3 para levar (mínimo 1). O deck fica em Jogo.deck.

var _cartoes: Dictionary = {}
var _selos_deck: Dictionary = {}
var _botoes_naves: Dictionary = {}
var _rot_equip: Label = null
# Comparação de tropas (v21): ⇄ em dois cartões abre o painel.
var _comparacao: Array[String] = []
var _painel_comparacao: PanelContainer = null
var _botoes_comparar: Dictionary = {}

func _ready() -> void:
	var fundo := EstiloVisual.criar_fundo()
	add_child(fundo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	centro.add_child(v)
	v.add_child(EstiloVisual.titulo_tela("HANGAR / TROPAS", 32))
	v.add_child(EstiloVisual.linha_decorativa(460.0))
	var nave_nome: String = String(Dados.NAVES[Jogo.nave_equipada]["nome"])
	var skin_nome: String = String(Dados.SKINS[Jogo.skin_equipada]["nome"])
	var linha_equip := HBoxContainer.new()
	linha_equip.alignment = BoxContainer.ALIGNMENT_CENTER
	linha_equip.add_theme_constant_override("separation", 10)
	v.add_child(linha_equip)
	var rot_equip := Label.new()
	_rot_equip = rot_equip
	rot_equip.text = "Nave: %s   •   Skin: %s" % [nave_nome, skin_nome]
	rot_equip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rot_equip.add_theme_font_size_override("font_size", 18)
	rot_equip.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	linha_equip.add_child(rot_equip)
	var amostra := ColorRect.new()
	amostra.color = Color(Dados.SKINS[Jogo.skin_equipada]["cor"])
	amostra.custom_minimum_size = Vector2(26, 26)
	linha_equip.add_child(amostra)
	# Naves possuídas (v16): clicar equipa na hora.
	v.add_child(EstiloVisual.cabecalho_secao("NAVES POSSUÍDAS — CLIQUE PARA EQUIPAR", 15))
	var grade_naves := GridContainer.new()
	grade_naves.columns = 7
	grade_naves.add_theme_constant_override("h_separation", 6)
	grade_naves.add_theme_constant_override("v_separation", 5)
	v.add_child(grade_naves)
	for id_nave in Dados.ORDEM_NAVES:
		if Jogo.possui("nave", id_nave):
			var b_nave := Button.new()
			b_nave.name = "BotaoHangarNave_%s" % id_nave
			b_nave.custom_minimum_size = Vector2(122, 32)
			b_nave.add_theme_font_size_override("font_size", 13)
			var nid: String = id_nave
			b_nave.pressed.connect(func() -> void: _ao_equipar_nave(nid))
			grade_naves.add_child(b_nave)
			_botoes_naves[id_nave] = b_nave
	v.add_child(EstiloVisual.subtitulo_tela("Escolha até 3 tropas para levar à batalha. ⇄ compara duas tropas.", 16))
	# Grade com rolagem: cabe qualquer quantidade de tropas possuídas.
	var rolagem := ScrollContainer.new()
	rolagem.custom_minimum_size = Vector2(900, 262)
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(rolagem)
	var grade := GridContainer.new()
	grade.columns = 4
	grade.add_theme_constant_override("h_separation", 12)
	grade.add_theme_constant_override("v_separation", 12)
	rolagem.add_child(grade)
	for id in Dados.ORDEM_TODAS_TROPAS:
		if Jogo.tropas_possuidas.has(id):
			grade.add_child(_criar_cartao(id))
	var b_jogar := Button.new()
	b_jogar.name = "BotaoJogar"
	b_jogar.text = "JOGAR COM ESTE DECK"
	EstiloVisual.aplicar_icone(b_jogar, "jogar", 22)
	b_jogar.custom_minimum_size = Vector2(460, 50)
	EstiloVisual.aplicar_variante(b_jogar, "primario")
	b_jogar.add_theme_font_size_override("font_size", 19)
	b_jogar.pressed.connect(_ao_jogar)
	v.add_child(b_jogar)
	var b_voltar := Button.new()
	b_voltar.text = "VOLTAR"
	EstiloVisual.aplicar_icone(b_voltar, "voltar", 22)
	b_voltar.custom_minimum_size = Vector2(460, 46)
	b_voltar.add_theme_font_size_override("font_size", 18)
	b_voltar.pressed.connect(_ao_voltar)
	v.add_child(b_voltar)
	_atualizar_cartoes()

func _criar_cartao(id: String) -> PanelContainer:
	var d: Dictionary = Dados.TROPAS[id]
	var painel := PanelContainer.new()
	# Cartão compacto (sem descrição — ela está na loja): 2 fileiras
	# de até 4 cartões cabem na área de rolagem sem precisar rolar.
	painel.custom_minimum_size = Vector2(214, 210)
	EstiloVisual.aplicar_cartao(painel)
	var raiz := Control.new()
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.add_child(raiz)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 6)
	raiz.add_child(v)
	# Selo NO DECK em fileira própria no topo do cartão (v18).
	var linha_selo := HBoxContainer.new()
	linha_selo.custom_minimum_size = Vector2(0, 24)
	v.add_child(linha_selo)
	var b_comp := Button.new()
	b_comp.name = "BotaoCompararHangar_%s" % id
	b_comp.text = "⇄ ✓" if _comparacao.has(id) else "⇄"
	b_comp.tooltip_text = "Comparar com outra tropa (marque 2)"
	b_comp.custom_minimum_size = Vector2(52, 24)
	b_comp.add_theme_font_size_override("font_size", 13)
	EstiloVisual.aplicar_variante(b_comp, "dourado" if _comparacao.has(id) else "secundario")
	var id_comp: String = id
	b_comp.pressed.connect(func() -> void: _ao_comparar(id_comp))
	linha_selo.add_child(b_comp)
	_botoes_comparar[id] = b_comp
	var espaco_selo := Control.new()
	espaco_selo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	espaco_selo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha_selo.add_child(espaco_selo)
	var selo := EstiloVisual.criar_selo("NO DECK", Color(0.72, 0.48, 0.10))
	linha_selo.add_child(selo)
	_selos_deck[id] = selo
	var nome := Label.new()
	nome.text = String(d["nome"]).to_upper()
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nome.add_theme_font_size_override("font_size", 19)
	nome.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	v.add_child(nome)
	var l1 := Label.new()
	l1.text = "Vida %d  •  Dano %d  •  Vel %.0f" % [int(d["hp"]), int(d["dano"]), float(d["velocidade"])]
	l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l1.add_theme_font_size_override("font_size", 14)
	v.add_child(l1)
	var l2 := Label.new()
	l2.text = "Alcance %.0f  •  Recarga %.0fs  •  $%d" % [float(d["alcance"]), float(d["cooldown"]), int(d["custo"])]
	l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l2.add_theme_font_size_override("font_size", 14)
	v.add_child(l2)
	# Força estimada (v21) vs a média do deck atual.
	var l_forca := Label.new()
	l_forca.name = "ForcaHangar_%s" % id
	l_forca.text = "Força: %d (deck: %d)" % [int(round(_forca_tropa(id))), int(round(_forca_media_deck()))]
	l_forca.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l_forca.add_theme_font_size_override("font_size", 14)
	l_forca.add_theme_color_override("font_color", EstiloVisual.COR_CIANO)
	v.add_child(l_forca)
	if float(d.get("cura", 0.0)) > 0.0:
		var l3 := Label.new()
		l3.text = "Cura aliados: %.0f HP/s" % float(d["cura"])
		l3.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l3.add_theme_font_size_override("font_size", 14)
		l3.add_theme_color_override("font_color", Color(0.4, 0.95, 0.5))
		v.add_child(l3)
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 42)
	b.add_theme_font_size_override("font_size", 16)
	var tid: String = id
	b.pressed.connect(func() -> void: _alternar(tid))
	v.add_child(b)
	_cartoes[id] = b
	return painel

func _alternar(id: String) -> void:
	Sons.tocar("clique")
	if Jogo.deck.has(id):
		if Jogo.deck.size() > 1:
			Jogo.deck.erase(id)
	else:
		if Jogo.deck.size() < 3:
			Jogo.deck.append(id)
	Jogo.salvar_config()
	_atualizar_cartoes()

func _ao_equipar_nave(id: String) -> void:
	Sons.tocar("clique")
	Jogo.nave_equipada = id
	Jogo.salvar_config()
	_atualizar_cartoes()

func _atualizar_cartoes() -> void:
	for id_nave in _botoes_naves.keys():
		var b_nave: Button = _botoes_naves[id_nave]
		b_nave.text = String(Dados.NAVES[id_nave]["nome"]) + (" ✓" if Jogo.nave_equipada == id_nave else "")
		EstiloVisual.aplicar_variante(b_nave, "dourado" if Jogo.nave_equipada == id_nave else "secundario")
	if _rot_equip != null:
		_rot_equip.text = "Nave: %s   •   Skin: %s" % [String(Dados.NAVES[Jogo.nave_equipada]["nome"]), String(Dados.SKINS[Jogo.skin_equipada]["nome"])]
	for id in _cartoes.keys():
		var b: Button = _cartoes[id]
		var no_deck: bool = Jogo.deck.has(id)
		b.text = "NO DECK ✓" if no_deck else "ADICIONAR"
		EstiloVisual.aplicar_variante(b, "dourado" if no_deck else "primario")
		if _selos_deck.has(id):
			(_selos_deck[id] as PanelContainer).visible = no_deck

func _ao_jogar() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://modos.tscn")

func _ao_voltar() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://menu.tscn")


## --- Comparação de tropas (v21), mesma conta da loja ---

func _forca_tropa(id: String) -> float:
	var d: Dictionary = Dados.TROPAS[id]
	return float(d["hp"]) + float(d["dano"]) * 6.0 + float(d["alcance"]) * 3.0 + float(d.get("cura", 0.0)) * 10.0 + float(d.get("area", 0.0)) * 8.0 - float(d["custo"])

func _forca_media_deck() -> float:
	if Jogo.deck.is_empty():
		return 0.0
	var soma := 0.0
	for id in Jogo.deck:
		soma += _forca_tropa(id)
	return soma / float(Jogo.deck.size())

func _ao_comparar(id: String) -> void:
	if _comparacao.has(id):
		_comparacao.erase(id)
	else:
		_comparacao.append(id)
		if _comparacao.size() > 2:
			_comparacao.pop_front()
	Sons.tocar("clique")
	for id_b in _botoes_comparar.keys():
		var b := _botoes_comparar[id_b] as Button
		if b != null and is_instance_valid(b):
			b.text = "⇄ ✓" if _comparacao.has(id_b) else "⇄"
			EstiloVisual.aplicar_variante(b, "dourado" if _comparacao.has(id_b) else "secundario")
	if _comparacao.size() == 2:
		_abrir_comparacao()

func _abrir_comparacao() -> void:
	var a: Dictionary = Dados.TROPAS[_comparacao[0]]
	var b: Dictionary = Dados.TROPAS[_comparacao[1]]
	var linhas: Array = []
	for par in [["Vida", "hp", false], ["Dano", "dano", false], ["Velocidade", "velocidade", false], ["Alcance", "alcance", false], ["Recarga (s)", "cooldown", true], ["Custo de energia", "custo", true]]:
		var va := float(a[par[1]])
		var vb := float(b[par[1]])
		var melhor := 0
		if not is_equal_approx(va, vb):
			melhor = -1 if (va < vb if bool(par[2]) else va > vb) else 1
		linhas.append([String(par[0]), _num(va), _num(vb), melhor])
	var fa := _forca_tropa(_comparacao[0])
	var fb := _forca_tropa(_comparacao[1])
	linhas.append(["Força estimada", str(int(round(fa))), str(int(round(fb))), 0 if is_equal_approx(fa, fb) else (-1 if fa > fb else 1)])
	if _painel_comparacao != null and is_instance_valid(_painel_comparacao):
		remove_child(_painel_comparacao)
		_painel_comparacao.queue_free()
	_painel_comparacao = EstiloVisual.construir_painel_comparacao("COMPARAR TROPAS", String(a["nome"]), String(b["nome"]), linhas)
	add_child(_painel_comparacao)
	_painel_comparacao.move_to_front()

func _num(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else "%.1f" % v
