extends Control
## Hangar / Deck (v2): só as tropas possuídas (3 da v1 + as compradas
## na loja) aparecem; o jogador escolhe até 3 para levar (mínimo 1).
## Mostra a nave e a skin equipadas. O deck fica em Jogo.deck.

var _cartoes: Dictionary = {}

func _ready() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0.06, 0.08, 0.14)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	centro.add_child(v)
	var titulo := Label.new()
	titulo.text = "HANGAR / TROPAS"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 36)
	titulo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	v.add_child(titulo)
	var nave_nome: String = String(Dados.NAVES[Jogo.nave_equipada]["nome"])
	var skin_nome: String = String(Dados.SKINS[Jogo.skin_equipada]["nome"])
	var linha_equip := HBoxContainer.new()
	linha_equip.alignment = BoxContainer.ALIGNMENT_CENTER
	linha_equip.add_theme_constant_override("separation", 10)
	v.add_child(linha_equip)
	var rot_equip := Label.new()
	rot_equip.text = "Nave: %s   •   Skin: %s" % [nave_nome, skin_nome]
	rot_equip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rot_equip.add_theme_font_size_override("font_size", 18)
	rot_equip.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	linha_equip.add_child(rot_equip)
	var amostra := ColorRect.new()
	amostra.color = Color(Dados.SKINS[Jogo.skin_equipada]["cor"])
	amostra.custom_minimum_size = Vector2(26, 26)
	linha_equip.add_child(amostra)
	var subt := Label.new()
	subt.text = "Escolha até 3 tropas para levar à batalha."
	subt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subt.add_theme_font_size_override("font_size", 17)
	v.add_child(subt)
	var contagem := 0
	for id in Dados.ORDEM_TODAS_TROPAS:
		if Jogo.tropas_possuidas.has(id):
			contagem += 1
	# Uma só linha: cartas mais estreitas quando há mais de 3, para
	# tudo caber na tela sem rolar (a 2ª linha ficava fora da janela).
	var largura_cartao := 280 if contagem <= 3 else 200
	var centro_linha := CenterContainer.new()
	v.add_child(centro_linha)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 14)
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	centro_linha.add_child(linha)
	for id in Dados.ORDEM_TODAS_TROPAS:
		if Jogo.tropas_possuidas.has(id):
			linha.add_child(_criar_cartao(id, largura_cartao))
	var b_jogar := Button.new()
	b_jogar.name = "BotaoJogar"
	b_jogar.text = "JOGAR COM ESTE DECK"
	b_jogar.custom_minimum_size = Vector2(460, 54)
	b_jogar.add_theme_font_size_override("font_size", 19)
	b_jogar.pressed.connect(_ao_jogar)
	v.add_child(b_jogar)
	var b_voltar := Button.new()
	b_voltar.text = "VOLTAR"
	b_voltar.custom_minimum_size = Vector2(460, 48)
	b_voltar.add_theme_font_size_override("font_size", 18)
	b_voltar.pressed.connect(_ao_voltar)
	v.add_child(b_voltar)
	_atualizar_cartoes()

func _criar_cartao(id: String, largura: int = 280) -> PanelContainer:
	var d: Dictionary = Dados.TROPAS[id]
	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(largura, 300)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	painel.add_child(v)
	var nome := Label.new()
	nome.text = String(d["nome"]).to_upper()
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nome.add_theme_font_size_override("font_size", 22)
	nome.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	v.add_child(nome)
	var desc := Label.new()
	desc.text = String(d["descricao"])
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(desc)
	for linha in [
		"Custo: $%d de energia" % int(d["custo"]),
		"Vida: %d" % int(d["hp"]),
		"Dano: %d" % int(d["dano"]),
		"Velocidade: %.0f" % float(d["velocidade"]),
		"Alcance: %.0f" % float(d["alcance"]),
		"Recarga: %.0fs" % float(d["cooldown"]),
	]:
		var l := Label.new()
		l.text = linha
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 16)
		v.add_child(l)
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 44)
	b.add_theme_font_size_override("font_size", 17)
	var tid := id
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

func _atualizar_cartoes() -> void:
	for id in _cartoes.keys():
		var b: Button = _cartoes[id]
		b.text = "NO DECK ✓" if Jogo.deck.has(id) else "ADICIONAR"

func _ao_jogar() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://modos.tscn")

func _ao_voltar() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://menu.tscn")
