extends Control
const EstiloVisual := preload("res://estilo_visual.gd")
## Seleção de modos (v3): Campanha com 3 mapas (desbloqueio
## sequencial), Batalha Rápida em qualquer mapa desbloqueado,
## Sobrevivência (10 ondas + infinito) e seletor de dificuldade
## da IA (Fácil / Normal / Difícil).

func _ready() -> void:
	var fundo := EstiloVisual.criar_fundo()
	add_child(fundo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var v := VBoxContainer.new()
	# Compacto (v11/v12): com os 7 mapas abertos são 28 botões +
	# título + dificuldade em 648 px — botões de 18 px, fonte 11 e
	# separação -1 (a v11 tinha 24 botões; o Mapa 7, a Defesa da
	# Base e as Missões da História exigiram conferir o encaixe).
	v.add_theme_constant_override("separation", -1)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	centro.add_child(v)
	var titulo := Label.new()
	titulo.text = "ESCOLHER MODO"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 18)
	titulo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	v.add_child(titulo)
	# Seletor de dificuldade da IA.
	var rot_dif := Label.new()
	rot_dif.text = "DIFICULDADE DA IA"
	rot_dif.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rot_dif.add_theme_font_size_override("font_size", 11)
	rot_dif.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	v.add_child(rot_dif)
	var linha_dif := HBoxContainer.new()
	linha_dif.alignment = BoxContainer.ALIGNMENT_CENTER
	linha_dif.add_theme_constant_override("separation", 10)
	v.add_child(linha_dif)
	var grupo := ButtonGroup.new()
	for id in Dados.ORDEM_DIFICULDADES:
		var b := Button.new()
		b.text = String(Dados.DIFICULDADES[id]["nome"]).to_upper()
		b.toggle_mode = true
		b.button_group = grupo
		b.button_pressed = Jogo.dificuldade == id
		b.custom_minimum_size = Vector2(150, 18)
		b.add_theme_font_size_override("font_size", 11)
		var did: String = id
		b.pressed.connect(func() -> void: _ao_dificuldade(did))
		linha_dif.add_child(b)
	for id in Dados.ORDEM_MAPAS:
		var d: Dictionary = Dados.MAPAS[id]
		var nome: String = String(d["nome"]).to_upper()
		var numero := int(id.trim_prefix("mapa"))
		if Jogo.mapa_desbloqueado(id):
			v.add_child(_botao("CAMPANHA  —  MAPA %d: %s" % [numero, nome], true, func() -> void: _ao_campanha(id)))
		else:
			var anterior: String = Dados.ORDEM_MAPAS[numero - 2]
			var nome_ant: String = String(Dados.MAPAS[anterior]["nome"])
			v.add_child(_botao("🔒  MAPA %d: %s  —  Vença o mapa %s" % [numero, nome, nome_ant], false, Callable()))
	for id in Dados.ORDEM_MAPAS:
		if Jogo.mapa_desbloqueado(id):
			var d: Dictionary = Dados.MAPAS[id]
			var nome: String = String(d["nome"]).to_upper()
			var numero := int(id.trim_prefix("mapa"))
			v.add_child(_botao("BATALHA RÁPIDA  —  MAPA %d: %s" % [numero, nome], true, func() -> void: _ao_rapida(id)))
	v.add_child(_botao("SOBREVIVÊNCIA  —  10 ONDAS", true, _ao_sobrevivencia))
	# Sobrevivência 2P (v10): os dois jogadores no mesmo PC defendem
	# a base da esquerda juntos contra as ondas. P1: WASD + ESPAÇO +
	# 1/2/3 + Q/E/F; P2: setas + ENTER + 7/8/9 + , . /
	v.add_child(_botao("SOBREVIVÊNCIA  —  2 JOGADORES (P1: WASD  •  P2: SETAS)", true, _ao_sobrevivencia_2p))
	# Cooperativo (v6): 2 jogadores no mesmo PC, contra a IA,
	# no Mapa 1 - Planície. P1: WASD + ESPAÇO + 1/2/3 + Q/E/F;
	# P2: setas + ENTER + 7/8/9 + , . /
	v.add_child(_botao("2 JOGADORES  —  CO-OP (P1: WASD  •  P2: SETAS)", true, _ao_cooperativo))
	# Versus (v7): P1 (base da esquerda) contra P2 (base da direita),
	# um contra o outro no mesmo PC. Mesmos controles do co-op.
	v.add_child(_botao("VERSUS  —  2 JOGADORES (P1: WASD  •  P2: SETAS)", true, _ao_versus))
	# Rei da Colina (v8): segurar a base central por 60 s acumulados.
	v.add_child(_botao("REI DA COLINA  —  SEGURE A BASE CENTRAL 60s", true, _ao_colina))
	# Rei da Colina no versus (v8): P1 contra P2 disputando a colina.
	v.add_child(_botao("REI DA COLINA  —  VERSUS 2 JOGADORES", true, _ao_colina_versus))
	# Treino / sandbox (v8): sem inimigo, sem derrota, energia infinita.
	v.add_child(_botao("TREINO  —  SANDBOX SEM INIMIGO", true, _ao_treino))
	# Torneio / liga (v9): 5 batalhas contra a IA, dificuldade
	# crescente (Fácil no Mapa 1 até Difícil no Mapa 5). Vencer as
	# 5 paga +500 moedas e a conquista "Campeão do Torneio".
	v.add_child(_botao("TORNEIO  —  5 BATALHAS, DIFICULDADE CRESCENTE", true, _ao_torneio))
	# Torneio versus 2P (v11): melhor de 3 partidas versus no mesmo
	# PC. Quem vencer 2 é campeão (+200 moedas e conquista).
	v.add_child(_botao("TORNEIO VERSUS 2P  —  MELHOR DE 3 (P1: WASD  •  P2: SETAS)", true, _ao_torneio_versus))
	# Boss Rush (v10, atualizado na v11): só chefes, um atrás do
	# outro — os 5 chefes. Vencer os 5 paga +500 moedas e a
	# conquista "Caçador de Chefes Lendário".
	v.add_child(_botao("BOSS RUSH  —  5 CHEFES EM SEQUÊNCIA", true, _ao_boss_rush))
	# Defesa da Base (v12): ondas infinitas contra a sua base,
	# chefe a cada 5 ondas, recorde salvo.
	v.add_child(_botao("DEFESA DA BASE  —  ONDAS INFINITAS, RECORDE %d" % Jogo.defesa_recorde, true, _ao_defesa))
	# Missões da História (v12): 5 capítulos com objetivo próprio.
	v.add_child(_botao("MISSÕES DA HISTÓRIA  —  5 CAPÍTULOS COM OBJETIVO", true, _ao_missoes))
	# Editor de mapa (v9): monte um mapa personalizado (tema,
	# bases neutras, dificuldade e colina) e jogue contra a IA.
	v.add_child(_botao("EDITOR DE MAPA  —  MONTE SEU MAPA E JOGUE", true, _ao_editor))
	v.add_child(_botao("VOLTAR", true, _ao_voltar))

func _botao(texto: String, habilitado: bool, acao: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	# Compacto (v12): 15 px para os 28 botões caberem em 648 px
	# com todos os mapas abertos (medido no teste v12: com 18 px o
	# VOLTAR caía em y=699, fora da janela).
	b.custom_minimum_size = Vector2(520, 15)
	b.add_theme_font_size_override("font_size", 10)
	# Ícone pequeno por modo (v13), sem aumentar a altura do botão.
	var icone_modo := "jogar"
	if texto.begins_with("CAMPANHA") or texto.contains("MAPA"):
		icone_modo = "mapa"
	elif texto.begins_with("SOBREVIVÊNCIA"):
		icone_modo = "onda"
	elif texto.begins_with("BOSS RUSH"):
		icone_modo = "chefe"
	elif texto.begins_with("DEFESA"):
		icone_modo = "escudo"
	elif texto.begins_with("MISSÕES"):
		icone_modo = "tutorial"
	elif texto.begins_with("EDITOR"):
		icone_modo = "editor"
	elif texto.begins_with("TORNEIO"):
		icone_modo = "conquistas"
	elif texto.begins_with("VOLTAR"):
		icone_modo = "voltar"
	EstiloVisual.aplicar_icone(b, icone_modo, 12)
	b.disabled = not habilitado
	if habilitado and acao.is_valid():
		b.pressed.connect(acao)
	return b

func _ao_dificuldade(id: String) -> void:
	Sons.tocar("clique")
	Jogo.dificuldade = id
	Jogo.salvar_config()

func _ao_campanha(id: String) -> void:
	Sons.tocar("clique")
	Jogo.iniciar_partida("campanha", id)
	# História (v7): a introdução do mapa aparece antes da batalha.
	Jogo.historia_modo = "intro"
	Jogo.historia_mapa = id
	get_tree().change_scene_to_file("res://historia.tscn")

func _ao_rapida(id: String) -> void:
	Sons.tocar("clique")
	Jogo.iniciar_partida("rapida", id)
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_sobrevivencia() -> void:
	Sons.tocar("clique")
	Jogo.iniciar_partida("sobrevivencia", "mapa1")
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_sobrevivencia_2p() -> void:
	Sons.tocar("clique")
	Jogo.iniciar_sobrevivencia_2p()
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_cooperativo() -> void:
	Sons.tocar("clique")
	Jogo.iniciar_partida("cooperativo", "mapa1")
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_versus() -> void:
	Sons.tocar("clique")
	Jogo.iniciar_partida("versus", "mapa1")
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_colina() -> void:
	Sons.tocar("clique")
	Jogo.iniciar_partida("colina", "mapa1")
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_colina_versus() -> void:
	Sons.tocar("clique")
	Jogo.iniciar_partida("colina_versus", "mapa1")
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_treino() -> void:
	Sons.tocar("clique")
	Jogo.iniciar_partida("treino", "mapa1")
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_torneio() -> void:
	Sons.tocar("clique")
	Jogo.iniciar_torneio()
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_torneio_versus() -> void:
	Sons.tocar("clique")
	Jogo.iniciar_torneio_versus()
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_boss_rush() -> void:
	Sons.tocar("clique")
	Jogo.iniciar_boss_rush()
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_defesa() -> void:
	Sons.tocar("clique")
	Jogo.iniciar_defesa()
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_missoes() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://missoes.tscn")

func _ao_editor() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://editor.tscn")

func _ao_voltar() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://menu.tscn")
