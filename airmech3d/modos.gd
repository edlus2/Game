extends Control
const EstiloVisual := preload("res://estilo_visual.gd")
## Seleção de modos (v3; duas colunas na v15, 9 mapas com
## Campanha/Batalha Rápida lado a lado na v17): Campanha (desbloqueio
## sequencial), Batalha Rápida em qualquer mapa desbloqueado,
## Sobrevivência (10 ondas + infinito) e seletor de dificuldade
## da IA (Fácil / Normal / Difícil).

func _ready() -> void:
	var fundo := EstiloVisual.criar_fundo()
	add_child(fundo)
	# Duas colunas (v15): mapas à esquerda, modos especiais à
	# direita. Na v17 cada mapa virou uma linha com Campanha e
	# Batalha Rápida lado a lado: 9 mapas + Bandeira 2P/versus
	# cabem em 1152x648 com botões legíveis e clicáveis.
	var margem := MarginContainer.new()
	margem.set_anchors_preset(Control.PRESET_FULL_RECT)
	for lado in ["margin_left", "margin_right"]:
		margem.add_theme_constant_override(lado, 16)
	for lado in ["margin_top", "margin_bottom"]:
		margem.add_theme_constant_override(lado, 12)
	add_child(margem)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	margem.add_child(v)
	v.add_child(EstiloVisual.titulo_tela("ESCOLHER MODO", 26))
	v.add_child(EstiloVisual.linha_decorativa(520.0))
	# Seletor de dificuldade da IA, numa linha só.
	var linha_dif := HBoxContainer.new()
	linha_dif.alignment = BoxContainer.ALIGNMENT_CENTER
	linha_dif.add_theme_constant_override("separation", 10)
	v.add_child(linha_dif)
	var rot_dif := Label.new()
	rot_dif.text = "DIFICULDADE DA IA:"
	rot_dif.add_theme_font_size_override("font_size", 14)
	rot_dif.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	linha_dif.add_child(rot_dif)
	var grupo := ButtonGroup.new()
	for id in Dados.ORDEM_DIFICULDADES:
		var b := Button.new()
		b.text = String(Dados.DIFICULDADES[id]["nome"]).to_upper()
		b.toggle_mode = true
		b.button_group = grupo
		b.button_pressed = Jogo.dificuldade == id
		b.custom_minimum_size = Vector2(150, 24)
		b.add_theme_font_size_override("font_size", 13)
		var did: String = id
		b.pressed.connect(func() -> void: _ao_dificuldade(did))
		linha_dif.add_child(b)
	var colunas := HBoxContainer.new()
	colunas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	colunas.add_theme_constant_override("separation", 16)
	v.add_child(colunas)
	var col_mapas := VBoxContainer.new()
	col_mapas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_mapas.add_theme_constant_override("separation", 3)
	colunas.add_child(col_mapas)
	col_mapas.add_child(_titulo_coluna("CAMPANHA E BATALHA RÁPIDA — 9 MAPAS"))
	for id in Dados.ORDEM_MAPAS:
		var d: Dictionary = Dados.MAPAS[id]
		var nome: String = String(d["nome"]).to_upper()
		var numero := int(id.trim_prefix("mapa"))
		if Jogo.mapa_desbloqueado(id):
			# Uma linha por mapa (v17): Campanha | Batalha Rápida.
			var linha_mapa := HBoxContainer.new()
			linha_mapa.add_theme_constant_override("separation", 6)
			var mapa_id: String = id
			var b_camp := _botao("CAMPANHA %d — %s" % [numero, nome], true, func() -> void: _ao_campanha(mapa_id), "campanha_" + mapa_id)
			b_camp.custom_minimum_size = Vector2(0, 30)
			linha_mapa.add_child(b_camp)
			var b_rap := _botao("BATALHA RÁPIDA  —  MAPA %d" % numero, true, func() -> void: _ao_rapida(mapa_id), "rapida_" + mapa_id)
			b_rap.custom_minimum_size = Vector2(0, 30)
			linha_mapa.add_child(b_rap)
			col_mapas.add_child(linha_mapa)
		else:
			var anterior: String = Dados.ORDEM_MAPAS[numero - 2]
			var nome_ant: String = String(Dados.MAPAS[anterior]["nome"])
			var b_trancado := _botao("🔒  MAPA %d: %s  —  Vença %s" % [numero, nome, nome_ant], false, Callable())
			b_trancado.custom_minimum_size = Vector2(0, 30)
			col_mapas.add_child(b_trancado)
	# Painel de novidades (v17): preenche a coluna dos mapas e
	# avisa o que chegou sem esconder nenhum botão.
	var painel := PanelContainer.new()
	painel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	EstiloVisual.aplicar_cartao(painel)
	var rot_novo := Label.new()
	rot_novo.text = "V19 — MELHORIAS, SEM CONTEÚDO NOVO\n• Equilíbrio revisado: preços, tropas, naves, chefes e recompensas\n• IA mais esperta: defende, recua para reparar e foca alvos valiosos\n• Mais leve e fluido, mesmo com a batalha cheia\n• Loja lembra a aba, modos destacam o último jogado (★) e a tela de fim mostra a conta das moedas"
	rot_novo.add_theme_font_size_override("font_size", 13)
	rot_novo.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
	rot_novo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	painel.add_child(rot_novo)
	col_mapas.add_child(painel)
	var col_modos := VBoxContainer.new()
	col_modos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_modos.add_theme_constant_override("separation", 3)
	colunas.add_child(col_modos)
	col_modos.add_child(_titulo_coluna("MODOS ESPECIAIS"))
	col_modos.add_child(_botao("SOBREVIVÊNCIA  —  10 ONDAS", true, _ao_sobrevivencia, "sobrevivencia"))
	col_modos.add_child(_botao("SOBREVIVÊNCIA  —  2 JOGADORES (P1: WASD  •  P2: SETAS)", true, _ao_sobrevivencia_2p, "sobrevivencia_2p"))
	col_modos.add_child(_botao("2 JOGADORES  —  CO-OP (P1: WASD  •  P2: SETAS)", true, _ao_cooperativo, "cooperativo"))
	col_modos.add_child(_botao("VERSUS  —  2 JOGADORES (P1: WASD  •  P2: SETAS)", true, _ao_versus, "versus"))
	col_modos.add_child(_botao("REI DA COLINA  —  SEGURE A BASE CENTRAL 60s", true, _ao_colina, "colina"))
	col_modos.add_child(_botao("REI DA COLINA  —  VERSUS 2 JOGADORES", true, _ao_colina_versus, "colina_versus"))
	col_modos.add_child(_botao("TREINO  —  SANDBOX SEM INIMIGO", true, _ao_treino, "treino"))
	col_modos.add_child(_botao("TORNEIO  —  5 BATALHAS, DIFICULDADE CRESCENTE", true, _ao_torneio, "torneio"))
	col_modos.add_child(_botao("TORNEIO VERSUS 2P  —  MELHOR DE 3", true, _ao_torneio_versus, "torneio_versus"))
	col_modos.add_child(_botao("BOSS RUSH  —  7 CHEFES EM SEQUÊNCIA", true, _ao_boss_rush, "boss_rush"))
	# Defesa da Base 1P e 2P cooperativo (v15), recordes separados.
	col_modos.add_child(_botao("DEFESA DA BASE  —  ONDAS INFINITAS, RECORDE %d" % Jogo.defesa_recorde, true, _ao_defesa, "defesa"))
	col_modos.add_child(_botao("DEFESA DA BASE — 2 JOGADORES  •  RECORDE %d" % Jogo.defesa_recorde_2p, true, _ao_defesa_2p, "defesa_2p"))
	col_modos.add_child(_botao("MISSÕES DA HISTÓRIA  —  10 CAPÍTULOS COM OBJETIVO", true, _ao_missoes, "missoes"))
	col_modos.add_child(_botao("CAPTURA A BANDEIRA  —  PEGUE E ENTREGUE 3 VEZES", true, _ao_bandeira, "bandeira"))
	# Bandeira 2P cooperativo e versus (v17), mesmas regras.
	col_modos.add_child(_botao("BANDEIRA — 2 JOGADORES  •  CO-OP CONTRA A IA", true, _ao_bandeira_2p, "bandeira_2p"))
	col_modos.add_child(_botao("BANDEIRA VERSUS 2P  —  P1 × P2, PRIMEIRO A 3", true, _ao_bandeira_versus, "bandeira_versus"))
	col_modos.add_child(_botao("EDITOR DE MAPA  —  MONTE SEU MAPA E JOGUE", true, _ao_editor, "editor"))
	var voltar := _botao("VOLTAR", true, _ao_voltar)
	voltar.custom_minimum_size = Vector2(0, 32)
	voltar.add_theme_font_size_override("font_size", 15)
	v.add_child(voltar)

func _titulo_coluna(texto: String) -> HBoxContainer:
	return EstiloVisual.cabecalho_secao(texto, 14)

func _botao(texto: String, habilitado: bool, acao: Callable, chave: String = "") -> Button:
	var b := Button.new()
	# v19: o último modo jogado ganha ★ e destaque.
	var ultimo := chave != "" and chave == Jogo.ultimo_modo_chave
	b.text = ("★ " + texto) if ultimo else texto
	if chave != "":
		b.set_meta("chave_modo", chave)
	b.custom_minimum_size = Vector2(500, 24)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 12)
	b.clip_text = true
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
	elif texto.begins_with("CAPTURA") or texto.begins_with("BANDEIRA"):
		icone_modo = "conquistas"
	elif texto.begins_with("EDITOR"):
		icone_modo = "editor"
	elif texto.begins_with("TORNEIO"):
		icone_modo = "conquistas"
	elif texto.begins_with("VOLTAR"):
		icone_modo = "voltar"
	EstiloVisual.aplicar_icone(b, icone_modo, 16)
	if ultimo:
		EstiloVisual.aplicar_variante(b, "primario")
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
	Jogo.registrar_ultimo_modo("campanha_" + id)
	Jogo.iniciar_partida("campanha", id)
	# História (v7): a introdução do mapa aparece antes da batalha.
	Jogo.historia_modo = "intro"
	Jogo.historia_mapa = id
	get_tree().change_scene_to_file("res://historia.tscn")

func _ao_rapida(id: String) -> void:
	Sons.tocar("clique")
	Jogo.registrar_ultimo_modo("rapida_" + id)
	Jogo.iniciar_partida("rapida", id)
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_sobrevivencia() -> void:
	Sons.tocar("clique")
	Jogo.registrar_ultimo_modo("sobrevivencia")
	Jogo.iniciar_partida("sobrevivencia", "mapa1")
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_sobrevivencia_2p() -> void:
	Sons.tocar("clique")
	Jogo.registrar_ultimo_modo("sobrevivencia_2p")
	Jogo.iniciar_sobrevivencia_2p()
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_cooperativo() -> void:
	Sons.tocar("clique")
	Jogo.registrar_ultimo_modo("cooperativo")
	Jogo.iniciar_partida("cooperativo", "mapa1")
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_versus() -> void:
	Sons.tocar("clique")
	Jogo.registrar_ultimo_modo("versus")
	Jogo.iniciar_partida("versus", "mapa1")
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_colina() -> void:
	Sons.tocar("clique")
	Jogo.registrar_ultimo_modo("colina")
	Jogo.iniciar_partida("colina", "mapa1")
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_colina_versus() -> void:
	Sons.tocar("clique")
	Jogo.registrar_ultimo_modo("colina_versus")
	Jogo.iniciar_partida("colina_versus", "mapa1")
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_treino() -> void:
	Sons.tocar("clique")
	Jogo.registrar_ultimo_modo("treino")
	Jogo.iniciar_partida("treino", "mapa1")
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_torneio() -> void:
	Sons.tocar("clique")
	Jogo.registrar_ultimo_modo("torneio")
	Jogo.iniciar_torneio()
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_torneio_versus() -> void:
	Sons.tocar("clique")
	Jogo.registrar_ultimo_modo("torneio_versus")
	Jogo.iniciar_torneio_versus()
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_boss_rush() -> void:
	Sons.tocar("clique")
	Jogo.registrar_ultimo_modo("boss_rush")
	Jogo.iniciar_boss_rush()
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_defesa() -> void:
	Sons.tocar("clique")
	Jogo.registrar_ultimo_modo("defesa")
	Jogo.iniciar_defesa()
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_defesa_2p() -> void:
	Sons.tocar("clique")
	Jogo.registrar_ultimo_modo("defesa_2p")
	Jogo.iniciar_defesa_2p()
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_missoes() -> void:
	Sons.tocar("clique")
	Jogo.registrar_ultimo_modo("missoes")
	get_tree().change_scene_to_file("res://missoes.tscn")

func _ao_bandeira() -> void:
	Sons.tocar("clique")
	Jogo.registrar_ultimo_modo("bandeira")
	Jogo.iniciar_bandeira()
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_bandeira_2p() -> void:
	Sons.tocar("clique")
	Jogo.registrar_ultimo_modo("bandeira_2p")
	Jogo.iniciar_bandeira_2p()
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_bandeira_versus() -> void:
	Sons.tocar("clique")
	Jogo.registrar_ultimo_modo("bandeira_versus")
	Jogo.iniciar_bandeira_versus()
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_editor() -> void:
	Sons.tocar("clique")
	Jogo.registrar_ultimo_modo("editor")
	get_tree().change_scene_to_file("res://editor.tscn")

func _ao_voltar() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://menu.tscn")
