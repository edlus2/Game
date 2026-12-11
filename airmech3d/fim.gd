extends Control
## Tela de fim de partida: vitória ou derrota + estatísticas.

func _ready() -> void:
	# Som de desbloqueio (mapa novo) ou de recompensa (missão cumprida).
	if Jogo.desbloqueou_mapa != "":
		Sons.tocar("desbloqueio")
	elif not Jogo.missoes_cumpridas_partida.is_empty():
		Sons.tocar("moeda")
	var fundo := ColorRect.new()
	fundo.color = Color(0.06, 0.08, 0.14)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var v := VBoxContainer.new()
	# Compacto (separação 6, linhas 16): com desbloqueio + 2 missões +
	# conquistas + XP a tela tem ~600 px e cabe em 648 px.
	v.add_theme_constant_override("separation", 6)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	centro.add_child(v)
	var vitoria := Jogo.ultimo_resultado == "vitoria"
	var titulo := Label.new()
	if Jogo.versus:
		# Versus (v7): o título é o vencedor, não "vitória/derrota".
		titulo.text = "JOGADOR 1 VENCEU!" if Jogo.versus_vencedor == 1 else "JOGADOR 2 VENCEU!"
		titulo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3) if Jogo.versus_vencedor == 1 else Color(1.0, 0.35, 0.25))
	else:
		titulo.text = "VITÓRIA!" if vitoria else "DERROTA"
		titulo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3) if vitoria else Color(1.0, 0.35, 0.25))
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 44)
	v.add_child(titulo)
	var subt := Label.new()
	if Jogo.versus:
		subt.text = "A base do Jogador 2 foi destruída." if Jogo.versus_vencedor == 1 else "A base do Jogador 1 foi destruída."
	elif Jogo.modo == "sobrevivencia":
		subt.text = "Você sobreviveu a %d ondas." % Jogo.ondas_sobrevividas if vitoria else "Sua base foi destruída na onda %d." % maxi(1, Jogo.ondas_sobrevividas + 1)
	elif Jogo.fim_por_colina:
		# Rei da Colina (v8/v9): a vitória é segurar a colina 60 s,
		# não destruir a base inimiga.
		subt.text = "Você segurou a colina por 60 s!" if vitoria else "O inimigo segurou a colina por 60 s."
	else:
		subt.text = "A base inimiga foi destruída." if vitoria else "Sua base foi destruída."
	subt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subt.add_theme_font_size_override("font_size", 19)
	v.add_child(subt)
	var minutos := int(Jogo.tempo_partida) / 60
	var segundos := int(Jogo.tempo_partida) % 60
	var modo_txt := "Versus" if Jogo.versus else ("Campanha" if Jogo.modo == "campanha" else ("Sobrevivência" if Jogo.modo == "sobrevivencia" else ("Cooperativo" if Jogo.modo == "cooperativo" else ("Rei da Colina" if Jogo.modo == "colina" else ("Treino" if Jogo.modo == "treino" else ("Torneio" if Jogo.modo == "torneio" else ("Personalizado" if Jogo.modo == "personalizado" else "Batalha Rápida")))))))
	var linhas: Array = [
		"Modo: %s  •  Mapa: %s  •  Dificuldade: %s" % [modo_txt, Jogo.mapa, String(Dados.DIFICULDADES[Jogo.dificuldade_ultima]["nome"]) if Jogo.dificuldade_ultima != "" and Dados.DIFICULDADES.has(Jogo.dificuldade_ultima) else Jogo.nome_dificuldade()],
		"Tempo de partida: %02d:%02d" % [minutos, segundos],
		"Tropas invocadas: %d" % Jogo.tropas_invocadas,
		"Bases no fim: %d x %d" % [Jogo.bases_jogador, Jogo.bases_inimigo],
	]
	# Versus (v7): sem moedas por vitória — a recompensa da partida
	# é a vitória sobre o outro jogador.
	if not Jogo.versus:
		linhas.append("Moedas ganhas: +%d  (saldo: %d)" % [Jogo.moedas_ganhas, Jogo.moedas])
	if Jogo.modo == "sobrevivencia":
		linhas.append("Ondas sobrevividas: %d" % Jogo.ondas_sobrevividas)
	# Torneio (v9): até onde chegou e, se venceu as 5, o prêmio.
	if Jogo.modo == "torneio":
		if vitoria and Jogo.torneios_vencidos > 0:
			linhas.append("🏆 CAMPEÃO DO TORNEIO! Prêmio: +%d moedas" % Dados.TORNEIO_PREMIO)
		elif vitoria:
			linhas.append("Torneio: você chegou à rodada %d de 5." % maxi(1, Jogo.torneio_rodada))
		else:
			linhas.append("Torneio encerrado na rodada %d de 5." % maxi(1, Jogo.torneio_rodada))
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
	# Versus (v7): estatísticas dos dois jogadores (bases, tropas, dano).
	if Jogo.versus:
		linhas.append("Jogador 1 — %d base(s) • %d tropas • %d dano" % [Jogo.capturas_p1, Jogo.tropas_p1, int(Jogo.dano_p1)])
		linhas.append("Jogador 2 — %d base(s) • %d tropas • %d dano" % [Jogo.capturas_p2, Jogo.tropas_p2, int(Jogo.dano_p2)])
	# Cooperativo (v6): quem capturou mais bases neutras.
	if Jogo.dois_jogadores:
		linhas.append("Jogador 1 capturou %d bases  •  Jogador 2 capturou %d bases" % [Jogo.capturas_p1, Jogo.capturas_p2])
		if Jogo.capturas_p1 > Jogo.capturas_p2:
			linhas.append("Destaque da partida: Jogador 1!")
		elif Jogo.capturas_p2 > Jogo.capturas_p1:
			linhas.append("Destaque da partida: Jogador 2!")
		else:
			linhas.append("Destaque da partida: empate!")
	for linha in linhas:
		var l := Label.new()
		l.text = String(linha)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 16)
		if String(linha).begins_with("Moedas") or String(linha).begins_with("Novo mapa") or String(linha).begins_with("Ondas") or String(linha).begins_with("Missão") or String(linha).begins_with("🏆") or String(linha).begins_with("Destaque") or String(linha).begins_with("XP ganho") or String(linha).begins_with("⭐"):
			l.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
		v.add_child(l)
	# Sobrevivência vencida (10 ondas): continuar no infinito.
	if Jogo.modo == "sobrevivencia" and vitoria and Jogo.ondas_sobrevividas >= Dados.SOBREVIVENCIA_ONDAS_VITORIA and not Jogo.sobrevivencia_infinita:
		var b_inf := Button.new()
		b_inf.text = "CONTINUAR (INFINITO)"
		b_inf.custom_minimum_size = Vector2(380, 46)
		b_inf.add_theme_font_size_override("font_size", 19)
		b_inf.pressed.connect(_ao_continuar_infinito)
		v.add_child(b_inf)
	var b_novo := Button.new()
	b_novo.text = "JOGAR NOVAMENTE"
	b_novo.custom_minimum_size = Vector2(380, 46)
	b_novo.add_theme_font_size_override("font_size", 19)
	b_novo.pressed.connect(_ao_jogar_novamente)
	v.add_child(b_novo)
	var b_loja := Button.new()
	b_loja.text = "LOJA"
	b_loja.custom_minimum_size = Vector2(380, 42)
	b_loja.add_theme_font_size_override("font_size", 18)
	b_loja.pressed.connect(_ao_loja)
	v.add_child(b_loja)
	var b_menu := Button.new()
	b_menu.text = "MENU PRINCIPAL"
	b_menu.custom_minimum_size = Vector2(380, 42)
	b_menu.add_theme_font_size_override("font_size", 18)
	b_menu.pressed.connect(_ao_menu)
	v.add_child(b_menu)

func _ao_jogar_novamente() -> void:
	Sons.tocar("clique")
	# Torneio (v9): recomeça do zero, na rodada 1. Mapa
	# personalizado (v9): joga de novo no mesmo mapa salvo.
	if Jogo.modo == "torneio":
		Jogo.iniciar_torneio()
	elif Jogo.modo == "personalizado":
		Jogo.iniciar_personalizado()
	else:
		Jogo.iniciar_partida(Jogo.modo, Jogo.mapa_id)
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_continuar_infinito() -> void:
	Sons.tocar("clique")
	# Continua no infinito a partir da onda 11, com a base zerada.
	Jogo.iniciar_partida("sobrevivencia", Jogo.mapa_id, true)
	get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_loja() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://loja.tscn")

func _ao_menu() -> void:
	Sons.tocar("clique")
	Jogo.estado = Jogo.Estado.MENU
	get_tree().change_scene_to_file("res://menu.tscn")
