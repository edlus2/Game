extends Control
const EstiloVisual := preload("res://estilo_visual.gd")
## Tela de fim de partida: vitória ou derrota + estatísticas.

func _ready() -> void:
	# Som de desbloqueio (mapa novo) ou de recompensa (missão cumprida).
	if Jogo.desbloqueou_mapa != "":
		Sons.tocar("desbloqueio")
	elif not Jogo.missoes_cumpridas_partida.is_empty():
		Sons.tocar("moeda")
	var fundo := EstiloVisual.criar_fundo()
	add_child(fundo)
	# Estrutura com rolagem (v10): a tela de fim do Boss Rush tem
	# linhas demais (prêmio + conquistas + XP + patentes) e estourava
	# 648 px — o botão MENU PRINCIPAL caía fora da janela e o clique
	# nunca acertava. O conteúdo rola; os botões ficam fixos embaixo
	# (mesmo padrão da loja).
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	var rolagem := ScrollContainer.new()
	rolagem.name = "RolagemFim"
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(rolagem)
	var centro := CenterContainer.new()
	rolagem.add_child(centro)
	var conteudo := VBoxContainer.new()
	# Compacto (separação 6, linhas 16).
	conteudo.add_theme_constant_override("separation", 6)
	conteudo.alignment = BoxContainer.ALIGNMENT_CENTER
	centro.add_child(conteudo)
	var botoes := VBoxContainer.new()
	botoes.add_theme_constant_override("separation", 6)
	botoes.alignment = BoxContainer.ALIGNMENT_CENTER
	var centro_botao := CenterContainer.new()
	centro_botao.add_child(botoes)
	v.add_child(centro_botao)
	var vitoria := Jogo.ultimo_resultado == "vitoria"
	var titulo := Label.new()
	if Jogo.modo == "torneio_versus" and Jogo.torneio_versus_campeao > 0:
		# Torneio versus 2P (v11): o título é o campeão da melhor de 3.
		titulo.text = "🏆 JOGADOR %d É O CAMPEÃO!" % Jogo.torneio_versus_campeao
		titulo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3) if Jogo.torneio_versus_campeao == 1 else Color(1.0, 0.35, 0.25))
	elif Jogo.versus:
		# Versus (v7): o título é o vencedor, não "vitória/derrota".
		titulo.text = "JOGADOR 1 VENCEU!" if Jogo.versus_vencedor == 1 else "JOGADOR 2 VENCEU!"
		titulo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3) if Jogo.versus_vencedor == 1 else Color(1.0, 0.35, 0.25))
	elif Jogo.modo == "defesa":
		# Defesa da Base (v12): sempre termina com a base caindo —
		# o título celebra as ondas sobrevividas e o recorde.
		titulo.text = "BASE CAIU!"
		titulo.add_theme_color_override("font_color", Color(1.0, 0.35, 0.25))
	elif Jogo.modo == "missao":
		# Missões da História (v12): capítulo cumprido ou falhado.
		titulo.text = "CAPÍTULO %d CUMPRIDO!" % Jogo.missao_capitulo if vitoria else "CAPÍTULO %d FALHOU" % Jogo.missao_capitulo
		titulo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3) if vitoria else Color(1.0, 0.35, 0.25))
	else:
		titulo.text = "VITÓRIA!" if vitoria else "DERROTA"
		titulo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3) if vitoria else Color(1.0, 0.35, 0.25))
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 44)
	conteudo.add_child(titulo)
	var subt := Label.new()
	if Jogo.modo == "torneio_versus" and Jogo.torneio_versus_campeao > 0:
		subt.text = "Placar final: P1 %d × %d P2 — campeão do Torneio Versus 2P!" % [Jogo.torneio_versus_placar_p1, Jogo.torneio_versus_placar_p2]
	elif Jogo.versus:
		subt.text = "A base do Jogador 2 foi destruída." if Jogo.versus_vencedor == 1 else "A base do Jogador 1 foi destruída."
	elif Jogo.modo == "boss_rush":
		# Boss Rush (v10/v11): até onde chegou, ou os 5 chefes.
		subt.text = "Você derrotou os 5 chefes!" if vitoria else "Você derrotou %d de 5 chefes." % Jogo.boss_rush_derrotados
	elif Jogo.modo == "sobrevivencia":
		if Jogo.dois_jogadores:
			subt.text = "Vocês sobreviveram a %d ondas." % Jogo.ondas_sobrevividas if vitoria else "A base de vocês foi destruída na onda %d." % maxi(1, Jogo.ondas_sobrevividas + 1)
		else:
			subt.text = "Você sobreviveu a %d ondas." % Jogo.ondas_sobrevividas if vitoria else "Sua base foi destruída na onda %d." % maxi(1, Jogo.ondas_sobrevividas + 1)
	elif Jogo.modo == "defesa":
		# Defesa da Base (v12): ondas sobrevividas e recorde.
		subt.text = "Você sobreviveu a %d ondas. Recorde: %d ondas." % [Jogo.ondas_sobrevividas, Jogo.defesa_recorde]
	elif Jogo.modo == "missao":
		# Missões da História (v12): objetivo cumprido ou o motivo
		# da falha (a batalha guarda em missao_motivo_falha).
		var info_m := Jogo.missao_info(Jogo.missao_capitulo)
		subt.text = "Objetivo cumprido: %s." % String(info_m.get("objetivo", "")) if vitoria else (Jogo.missao_motivo_falha if Jogo.missao_motivo_falha != "" else "O objetivo não foi cumprido: %s." % String(info_m.get("objetivo", "")))
	elif Jogo.fim_por_colina:
		# Rei da Colina (v8/v9): a vitória é segurar a colina 60 s,
		# não destruir a base inimiga.
		subt.text = "Você segurou a colina por 60 s!" if vitoria else "O inimigo segurou a colina por 60 s."
	else:
		subt.text = "A base inimiga foi destruída." if vitoria else "Sua base foi destruída."
	subt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subt.add_theme_font_size_override("font_size", 19)
	conteudo.add_child(subt)
	var minutos := int(Jogo.tempo_partida) / 60
	var segundos := int(Jogo.tempo_partida) % 60
	var modo_txt := "Torneio Versus 2P" if Jogo.modo == "torneio_versus" else ("Versus" if Jogo.versus else ("Campanha" if Jogo.modo == "campanha" else ("Sobrevivência 2P" if Jogo.modo == "sobrevivencia" and Jogo.dois_jogadores else ("Sobrevivência" if Jogo.modo == "sobrevivencia" else ("Cooperativo" if Jogo.modo == "cooperativo" else ("Rei da Colina" if Jogo.modo == "colina" else ("Treino" if Jogo.modo == "treino" else ("Torneio" if Jogo.modo == "torneio" else ("Boss Rush" if Jogo.modo == "boss_rush" else ("Defesa da Base" if Jogo.modo == "defesa" else ("Missão da História" if Jogo.modo == "missao" else ("Personalizado" if Jogo.modo == "personalizado" else "Batalha Rápida"))))))))))))
	var linhas: Array = [
		"Modo: %s  •  Mapa: %s  •  Dificuldade: %s" % [modo_txt, Jogo.mapa, String(Dados.DIFICULDADES[Jogo.dificuldade_ultima]["nome"]) if Jogo.dificuldade_ultima != "" and Dados.DIFICULDADES.has(Jogo.dificuldade_ultima) else Jogo.nome_dificuldade()],
		"Tempo de partida: %02d:%02d" % [minutos, segundos],
		"Tropas invocadas: %d" % Jogo.tropas_invocadas,
		"Bases no fim: %d x %d" % [Jogo.bases_jogador, Jogo.bases_inimigo],
	]
	# Versus (v7): sem moedas por vitória — a recompensa da partida
	# é a vitória sobre o outro jogador. No torneio versus (v11), o
	# prêmio do campeão (+200) aparece na linha do torneio abaixo.
	if not Jogo.versus:
		linhas.append("Moedas ganhas: +%d  (saldo: %d)" % [Jogo.moedas_ganhas, Jogo.moedas])
	# Torneio versus 2P (v11): campeão, placar final e prêmio.
	if Jogo.modo == "torneio_versus" and Jogo.torneio_versus_campeao > 0:
		linhas.append("🏆 CAMPEÃO DO TORNEIO VERSUS: Jogador %d! Placar final: P1 %d × %d P2" % [Jogo.torneio_versus_campeao, Jogo.torneio_versus_placar_p1, Jogo.torneio_versus_placar_p2])
		linhas.append("Prêmio do campeão: +%d moedas  (saldo: %d)" % [Dados.TORNEIO_VERSUS_PREMIO, Jogo.moedas])
	if Jogo.modo == "sobrevivencia":
		linhas.append("Ondas sobrevividas: %d" % Jogo.ondas_sobrevividas)
	# Defesa da Base (v12): ondas, moedas e recorde.
	if Jogo.modo == "defesa":
		linhas.append("Ondas sobrevividas: %d  •  Recorde: %d ondas" % [Jogo.ondas_sobrevividas, Jogo.defesa_recorde])
	# Missões da História (v12): capítulo, recompensa e próximo.
	if Jogo.modo == "missao":
		var info_l := Jogo.missao_info(Jogo.missao_capitulo)
		linhas.append("Capítulo %d — %s" % [Jogo.missao_capitulo, String(info_l.get("nome", ""))])
		if vitoria:
			linhas.append("Recompensa do capítulo: +%d moedas%s" % [Jogo.moedas_ganhas, " (primeira vitória!)" if Jogo.missao_primeira_vitoria else ""])
			if Jogo.missao_capitulo < Dados.MISSOES_HISTORIA.size():
				linhas.append("Novo capítulo desbloqueado: Capítulo %d!" % (Jogo.missao_capitulo + 1))
			else:
				linhas.append("Você completou todas as Missões da História!")
	# Torneio (v9): até onde chegou e, se venceu as 5, o prêmio.
	if Jogo.modo == "torneio":
		if vitoria and Jogo.torneios_vencidos > 0:
			linhas.append("🏆 CAMPEÃO DO TORNEIO! Prêmio: +%d moedas" % Dados.TORNEIO_PREMIO)
		elif vitoria:
			linhas.append("Torneio: você chegou à rodada %d de 5." % maxi(1, Jogo.torneio_rodada))
		else:
			linhas.append("Torneio encerrado na rodada %d de 5." % maxi(1, Jogo.torneio_rodada))
	# Boss Rush (v10/v11): até onde chegou e, se venceu os 5, o prêmio.
	if Jogo.modo == "boss_rush":
		if vitoria and Jogo.boss_rush_vencidos > 0:
			linhas.append("🏆 CAÇADOR DE CHEFES LENDÁRIO! Prêmio: +%d moedas" % Dados.BOSS_RUSH_PREMIO)
		else:
			linhas.append("Boss Rush: você derrotou %d de 5 chefes." % Jogo.boss_rush_derrotados)
	# 2 jogadores (v7/v10): comparação dos dois jogadores logo após
	# as linhas do modo, para caber na tela em 1152x648 sem rolar.
	# Versus (v7): estatísticas dos dois jogadores (bases, tropas, dano).
	if Jogo.versus:
		linhas.append("Jogador 1 — %d base(s) • %d tropas • %d dano" % [Jogo.capturas_p1, Jogo.tropas_p1, int(Jogo.dano_p1)])
		linhas.append("Jogador 2 — %d base(s) • %d tropas • %d dano" % [Jogo.capturas_p2, Jogo.tropas_p2, int(Jogo.dano_p2)])
	# Cooperativo (v6): quem capturou mais bases neutras.
	if Jogo.dois_jogadores and Jogo.modo == "sobrevivencia":
		# Sobrevivência 2P (v10): dano e tropas de cada jogador.
		linhas.append("Jogador 1 — %d dano • %d tropas" % [int(Jogo.dano_p1), Jogo.tropas_p1])
		linhas.append("Jogador 2 — %d dano • %d tropas" % [int(Jogo.dano_p2), Jogo.tropas_p2])
		if Jogo.dano_p1 > Jogo.dano_p2:
			linhas.append("Destaque da partida: Jogador 1 (mais dano)!")
		elif Jogo.dano_p2 > Jogo.dano_p1:
			linhas.append("Destaque da partida: Jogador 2 (mais dano)!")
		else:
			linhas.append("Destaque da partida: empate no dano!")
	elif Jogo.dois_jogadores:
		linhas.append("Jogador 1 capturou %d bases  •  Jogador 2 capturou %d bases" % [Jogo.capturas_p1, Jogo.capturas_p2])
		if Jogo.capturas_p1 > Jogo.capturas_p2:
			linhas.append("Destaque da partida: Jogador 1!")
		elif Jogo.capturas_p2 > Jogo.capturas_p1:
			linhas.append("Destaque da partida: Jogador 2!")
		else:
			linhas.append("Destaque da partida: empate!")
	# Estatísticas locais (v5): números da carreira até aqui.
	var e: Dictionary = Jogo.estatisticas
	var partidas := int(e.get("partidas", 0))
	var vitorias := int(e.get("vitorias", 0))
	linhas.append("Partidas: %d  •  Vitórias: %d  •  Derrotas: %d" % [partidas, vitorias, int(e.get("derrotas", 0))])
	linhas.append("Recorde: melhor onda %d  •  sequência de %d vitórias" % [int(e.get("melhor_onda", 0)), int(e.get("melhor_sequencia", 0))])
	if Jogo.desbloqueou_mapa != "":
		linhas.append("Novo mapa desbloqueado: %s!" % String(Dados.MAPAS[Jogo.desbloqueou_mapa]["nome"]))
	# Missões diárias cumpridas nesta partida (recompensa já entrou).
	for id in Jogo.missoes_cumpridas_partida:
		var d: Dictionary = Dados.MISSOES[id]
		linhas.append("Missão cumprida: %s +%d moedas" % [String(d["nome"]), int(d["recompensa"])])
	# Conquistas desbloqueadas nesta partida (v6, recompensa já entrou).
	for id in Jogo.conquistas_novas_partida:
		var dc: Dictionary = Dados.CONQUISTAS[id]
		linhas.append("🏆 Conquista: %s +%d moedas" % [String(dc["nome"]), int(dc["recompensa"])])
	# XP e patente (v8): o que a partida rendeu e a patente atual.
	if Jogo.xp_ganho_partida > 0:
		var prog: Dictionary = Jogo.progresso_patente()
		if int(prog["xp_proximo"]) < 0:
			linhas.append("XP ganho: +%d  •  Patente: %s (%d XP)" % [Jogo.xp_ganho_partida, String(prog["nome"]), int(prog["xp_atual"])])
		else:
			linhas.append("XP ganho: +%d  •  Patente: %s (%d/%d XP)" % [Jogo.xp_ganho_partida, String(prog["nome"]), int(prog["xp_atual"]), int(prog["xp_proximo"])])
	for nome_patente in Jogo.patentes_subidas_partida:
		linhas.append("⭐ Nova patente: %s! +100 moedas" % nome_patente)
	for linha in linhas:
		var l := Label.new()
		l.text = String(linha)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 16)
		if String(linha).begins_with("Moedas") or String(linha).begins_with("Novo mapa") or String(linha).begins_with("Ondas") or String(linha).begins_with("Capítulo") or String(linha).begins_with("Recompensa") or String(linha).begins_with("Novo capítulo") or String(linha).begins_with("Você completou") or String(linha).begins_with("Missão") or String(linha).begins_with("🏆") or String(linha).begins_with("Destaque") or String(linha).begins_with("XP ganho") or String(linha).begins_with("⭐"):
			l.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
		conteudo.add_child(l)
	# Sobrevivência vencida (10 ondas): continuar no infinito.
	if Jogo.modo == "sobrevivencia" and vitoria and Jogo.ondas_sobrevividas >= Dados.SOBREVIVENCIA_ONDAS_VITORIA and not Jogo.sobrevivencia_infinita:
		var b_inf := Button.new()
		b_inf.text = "CONTINUAR (INFINITO)"
		EstiloVisual.aplicar_icone(b_inf, "avancar", 20)
		b_inf.custom_minimum_size = Vector2(380, 46)
		b_inf.add_theme_font_size_override("font_size", 19)
		b_inf.pressed.connect(_ao_continuar_infinito)
		botoes.add_child(b_inf)
	var b_novo := Button.new()
	b_novo.text = "TENTAR DE NOVO" if (Jogo.modo == "missao" and not vitoria) else "JOGAR NOVAMENTE"
	EstiloVisual.aplicar_icone(b_novo, "jogar", 20)
	b_novo.custom_minimum_size = Vector2(380, 46)
	b_novo.add_theme_font_size_override("font_size", 19)
	b_novo.pressed.connect(_ao_jogar_novamente)
	botoes.add_child(b_novo)
	# Missões da História (v12): voltar à lista de capítulos.
	if Jogo.modo == "missao":
		var b_missoes := Button.new()
		b_missoes.text = "LISTA DE MISSÕES"
		EstiloVisual.aplicar_icone(b_missoes, "tutorial", 20)
		b_missoes.custom_minimum_size = Vector2(380, 42)
		b_missoes.add_theme_font_size_override("font_size", 18)
		b_missoes.pressed.connect(_ao_lista_missoes)
		botoes.add_child(b_missoes)
	var b_loja := Button.new()
	b_loja.text = "LOJA"
	EstiloVisual.aplicar_icone(b_loja, "loja", 20)
	b_loja.custom_minimum_size = Vector2(380, 42)
	b_loja.add_theme_font_size_override("font_size", 18)
	b_loja.pressed.connect(_ao_loja)
	botoes.add_child(b_loja)
	var b_menu := Button.new()
	b_menu.text = "MENU PRINCIPAL"
	EstiloVisual.aplicar_icone(b_menu, "voltar", 20)
	b_menu.custom_minimum_size = Vector2(380, 42)
	b_menu.add_theme_font_size_override("font_size", 18)
	b_menu.pressed.connect(_ao_menu)
	botoes.add_child(b_menu)

func _ao_jogar_novamente() -> void:
	Sons.tocar("clique")
	# Torneio (v9): recomeça do zero, na rodada 1. Mapa
	# personalizado (v9): joga de novo no mesmo mapa salvo.
	if Jogo.modo == "torneio":
		Jogo.iniciar_torneio()
	elif Jogo.modo == "torneio_versus":
		# Torneio versus 2P (v11): recomeça do zero, placar 0 × 0.
		Jogo.iniciar_torneio_versus()
	elif Jogo.modo == "boss_rush":
		# Boss Rush (v10): recomeça do zero, no chefe 1.
		Jogo.iniciar_boss_rush()
	elif Jogo.modo == "sobrevivencia" and Jogo.sobrevivencia_2p:
		# Sobrevivência 2P (v10): rejoga com os dois jogadores.
		Jogo.iniciar_sobrevivencia_2p()
	elif Jogo.modo == "personalizado":
		Jogo.iniciar_personalizado()
	elif Jogo.modo == "defesa":
		# Defesa da Base (v12): recomeça da onda 1.
		Jogo.iniciar_defesa()
	elif Jogo.modo == "missao":
		# Missões da História (v12): repete o mesmo capítulo (com o
		# diálogo de antes de novo).
		Jogo.iniciar_missao(Jogo.missao_capitulo)
		Jogo.historia_modo = "missao_antes"
		get_tree().change_scene_to_file("res://historia.tscn")
		return
	else:
		Jogo.iniciar_partida(Jogo.modo, Jogo.mapa_id)
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_continuar_infinito() -> void:
	Sons.tocar("clique")
	# Continua no infinito a partir da onda 11, com a base zerada.
	# Sobrevivência 2P (v10): continua com os dois jogadores.
	var era_2p := Jogo.sobrevivencia_2p
	Jogo.iniciar_partida("sobrevivencia", Jogo.mapa_id, true)
	if era_2p:
		Jogo.dois_jogadores = true
		Jogo.sobrevivencia_2p = true
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_lista_missoes() -> void:
	Sons.tocar("clique")
	Jogo.estado = Jogo.Estado.MENU
	get_tree().change_scene_to_file("res://missoes.tscn")

func _ao_loja() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://loja.tscn")

func _ao_menu() -> void:
	Sons.tocar("clique")
	Jogo.estado = Jogo.Estado.MENU
	get_tree().change_scene_to_file("res://menu.tscn")
