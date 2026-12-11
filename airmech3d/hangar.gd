extends Control
const EstiloVisual := preload("res://estilo_visual.gd")
## Hangar / Deck (v3; naves na v16): as naves possuídas aparecem
## para equipar com um clique (Condor e Arraia inclusas) e só as
## tropas possuídas aparecem na grade com rolagem; o jogador
## escolhe até 3 para levar (mínimo 1). O deck fica em Jogo.deck.

var _cartoes: Dictionary = {}
var _botoes_naves: Dictionary = {}
var _rot_equip: Label = null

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
	var titulo := Label.new()
	titulo.text = "HANGAR / TROPAS"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 34)
	titulo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	v.add_child(titulo)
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
	var rot_naves := Label.new()
	rot_naves.text = "NAVES POSSUÍDAS — CLIQUE PARA EQUIPAR"
	rot_naves.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rot_naves.add_theme_font_size_override("font_size", 15)
	rot_naves.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	v.add_child(rot_naves)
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
	var subt := Label.new()
	subt.text = "Escolha até 3 tropas para levar à batalha."
	subt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subt.add_theme_font_size_override("font_size", 17)
	v.add_child(subt)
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
	painel.custom_minimum_size = Vector2(205, 165)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	painel.add_child(v)
	var nome := Label.new()
	nome.text = String(d["nome"]).to_upper()
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nome.add_theme_font_size_override("font_size", 19)
	nome.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	v.add_child(nome)
	var l1 := Label.new()
	l1.text = "Vida %d  •  Dano %d  •  Vel %.0f" % [int(d["hp"]), int(d["dano"]), float(d["velocidade"])]
	l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l1.add_theme_font_size_override("font_size", 15)
	v.add_child(l1)
	var l2 := Label.new()
	l2.text = "Alcance %.0f  •  Recarga %.0fs  •  $%d" % [float(d["alcance"]), float(d["cooldown"]), int(d["custo"])]
	l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l2.add_theme_font_size_override("font_size", 15)
	v.add_child(l2)
	if float(d.get("cura", 0.0)) > 0.0:
		var l3 := Label.new()
		l3.text = "Cura aliados: %.0f HP/s" % float(d["cura"])
		l3.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l3.add_theme_font_size_override("font_size", 15)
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
	if _rot_equip != null:
		_rot_equip.text = "Nave: %s   •   Skin: %s" % [String(Dados.NAVES[Jogo.nave_equipada]["nome"]), String(Dados.SKINS[Jogo.skin_equipada]["nome"])]
	for id in _cartoes.keys():
		var b: Button = _cartoes[id]
		b.text = "NO DECK ✓" if Jogo.deck.has(id) else "ADICIONAR"

func _ao_jogar() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://modos.tscn")

func _ao_voltar() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://menu.tscn")
