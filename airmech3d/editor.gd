extends Control
const EstiloVisual := preload("res://estilo_visual.gd")
## Editor de mapa (v9): o jogador monta um mapa personalizado
## escolhendo tema, número de bases neutras (0, 2 ou 4),
## dificuldade da IA e se tem Rei da Colina (a colina central
## entra no lugar das neutras do meio quando ativada). JOGAR
## abre a batalha nesse mapa contra a IA; SALVAR guarda 1 slot
## no config e CARREGAR traz o mapa salvo de volta. Vitórias
## no mapa personalizado contam para as estatísticas e pagam
## moedas como uma Batalha Rápida, mas não desbloqueiam mapas
## da campanha nem contam para a história.

var _cfg: Dictionary = {}
var _grupos: Dictionary = {}
var _status: Label

func _ready() -> void:
	_cfg = Jogo.mapa_personalizado.duplicate()
	var fundo := EstiloVisual.criar_fundo()
	add_child(fundo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var v := VBoxContainer.new()
	# Compacto: título 40 + 4 grupos (rótulo 20 + botões 34) +
	# botões 46 + status 20 + separações ~6x8 = ~360 px, cabe em 648 px.
	v.add_theme_constant_override("separation", 8)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	centro.add_child(v)
	var titulo := Label.new()
	titulo.text = "🗺️ EDITOR DE MAPA"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 40)
	titulo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	v.add_child(titulo)
	# Tema: os 8 temas do jogo (Cidade em Ruínas na v15) (o terreno e o clima seguem o tema).
	# Os nomes vêm de Dados.MAPAS (Terreno.TEMAS só tem cores e
	# relevo, sem nome de exibição).
	var temas: Array = []
	for id_mapa in Dados.ORDEM_MAPAS:
		var d_mapa: Dictionary = Dados.MAPAS[id_mapa]
		temas.append([String(d_mapa["tema"]), String(d_mapa["nome"])])
	_grupos["tema"] = _criar_grupo(v, "TEMA", temas, String(_cfg.get("tema", "planicie")))
	# Bases neutras: 0, 2 ou 4.
	var neutras: Array = []
	for n in Dados.EDITOR_NEUTRAS_OPCOES:
		neutras.append([n, "%d bases neutras" % n if n > 0 else "Nenhuma base neutra"])
	_grupos["neutras"] = _criar_grupo(v, "BASES NEUTRAS", neutras, int(_cfg.get("neutras", 2)))
	# Dificuldade da IA.
	var difs: Array = []
	for id in Dados.ORDEM_DIFICULDADES:
		difs.append([id, String(Dados.DIFICULDADES[id]["nome"])])
	_grupos["dificuldade"] = _criar_grupo(v, "DIFICULDADE DA IA", difs, String(_cfg.get("dificuldade", "normal")))
	# Rei da Colina: a colina central no lugar das neutras do meio.
	_grupos["colina"] = _criar_grupo(v, "REI DA COLINA", [[true, "Sim — colina central"], [false, "Não"]], bool(_cfg.get("colina", false)))
	var linha_botoes := HBoxContainer.new()
	linha_botoes.alignment = BoxContainer.ALIGNMENT_CENTER
	linha_botoes.add_theme_constant_override("separation", 10)
	v.add_child(linha_botoes)
	var b_jogar := Button.new()
	b_jogar.text = "JOGAR"
	EstiloVisual.aplicar_icone(b_jogar, "jogar", 20)
	b_jogar.custom_minimum_size = Vector2(160, 46)
	b_jogar.add_theme_font_size_override("font_size", 20)
	b_jogar.pressed.connect(_ao_jogar)
	linha_botoes.add_child(b_jogar)
	var b_salvar := Button.new()
	b_salvar.text = "SALVAR"
	EstiloVisual.aplicar_icone(b_salvar, "mapa", 20)
	b_salvar.custom_minimum_size = Vector2(160, 46)
	b_salvar.add_theme_font_size_override("font_size", 20)
	b_salvar.pressed.connect(_ao_salvar)
	linha_botoes.add_child(b_salvar)
	var b_carregar := Button.new()
	b_carregar.text = "CARREGAR"
	EstiloVisual.aplicar_icone(b_carregar, "mapa", 20)
	b_carregar.custom_minimum_size = Vector2(160, 46)
	b_carregar.add_theme_font_size_override("font_size", 20)
	b_carregar.pressed.connect(_ao_carregar)
	linha_botoes.add_child(b_carregar)
	var b_voltar := Button.new()
	b_voltar.text = "VOLTAR"
	EstiloVisual.aplicar_icone(b_voltar, "voltar", 20)
	b_voltar.custom_minimum_size = Vector2(160, 46)
	b_voltar.add_theme_font_size_override("font_size", 20)
	b_voltar.pressed.connect(_ao_voltar)
	linha_botoes.add_child(b_voltar)
	_status = Label.new()
	_status.text = "Vitórias aqui valem como Batalha Rápida (não desbloqueiam a campanha)."
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.add_theme_font_size_override("font_size", 16)
	_status.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	v.add_child(_status)

## Um grupo de opções (rótulo + botões de alternância). Devolve
## o dicionário {valor: botão} para atualizar o estado marcado.
func _criar_grupo(pai: Control, rotulo: String, opcoes: Array, atual: Variant) -> Dictionary:
	var l := Label.new()
	l.text = rotulo
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	pai.add_child(l)
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override("separation", 6 if opcoes.size() > 6 else 10)
	pai.add_child(linha)
	var grupo := ButtonGroup.new()
	var botoes: Dictionary = {}
	for opcao in opcoes:
		var valor: Variant = opcao[0]
		var b := Button.new()
		b.text = String(opcao[1])
		b.toggle_mode = true
		b.button_group = grupo
		b.button_pressed = valor == atual
		# Com 8 temas (v15), botões mais estreitos para caberem.
		b.custom_minimum_size = Vector2(128, 34) if opcoes.size() > 6 else Vector2(150, 34)
		b.add_theme_font_size_override("font_size", 13 if opcoes.size() > 6 else 16)
		b.clip_text = true
		var v2: Variant = valor
		b.pressed.connect(func() -> void: _ao_opcao(rotulo, v2))
		linha.add_child(b)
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

func _aplicar() -> void:
	Jogo.mapa_personalizado = _cfg.duplicate()
	Jogo.salvar_config()

func _ao_jogar() -> void:
	Sons.tocar("clique")
	_aplicar()
	Jogo.iniciar_personalizado()
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_salvar() -> void:
	Sons.tocar("compra")
	_aplicar()
	_status.text = "Mapa personalizado salvo!"

func _ao_carregar() -> void:
	Sons.tocar("clique")
	_cfg = Jogo.mapa_personalizado.duplicate()
	_atualizar_botoes()
	_status.text = "Mapa personalizado carregado."

## Marca os botões conforme o _cfg atual (após CARREGAR).
func _atualizar_botoes() -> void:
	for chave in _grupos.keys():
		var botoes: Dictionary = _grupos[chave]
		for valor in botoes.keys():
			(botoes[valor] as Button).button_pressed = valor == _cfg[chave]

func _ao_voltar() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://modos.tscn")
