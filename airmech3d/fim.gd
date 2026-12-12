extends Control
const EstiloVisual := preload("res://estilo_visual.gd")
## Tela de fim de partida: vitória ou derrota + estatísticas.
## V14: confete/troféu/barras na vitória e derrota dramática —
## textos, números e botões continuam exatamente os mesmos.

var _tempo_fim := 0.0
var _overlay_derrota: ColorRect = null
var _titulo_fim: Label = null
var _celebrando := false
var _itens_entrada: Array = [] # {controle, atraso}
var _barras_stats: Array = [] # {barra, valor, maximo, atraso}

func _ready() -> void:
	# Som de desbloqueio (mapa novo) ou de recompensa (missão cumprida).
	if Jogo.desbloqueou_mapa != "":
		Sons.tocar("desbloqueio")
	elif not Jogo.missoes_cumpridas_partida.is_empty():
		Sons.tocar("moeda")
	var fundo := EstiloVisual.criar_fundo()
	add_child(fundo)
	var vitoria_inicial := Jogo.ultimo_resultado == "vitoria"
	_celebrando = vitoria_inicial or (Jogo.versus and Jogo.versus_vencedor > 0) or (Jogo.modo == "torneio_versus" and Jogo.torneio_versus_campeao > 0)
	if Jogo.modo == "defesa" or Jogo.modo == "onda":
		_celebrando = false # A base caiu: tratamento dramático.
	if not _celebrando and Jogo.ultimo_resultado != "empate":
		_overlay_derrota = ColorRect.new()
		_overlay_derrota.name = "EscurecimentoDerrotaV14"
		_overlay_derrota.color = Color(0.02, 0.0, 0.03, 0.0)
		_overlay_derrota.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_overlay_derrota.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(_overlay_derrota)
	# Estrutura com rolagem (v10): a tela de fim do Boss Rush tem
	# linhas demais (prêmio + conquistas + XP + patentes) e estourava
	# 648 px — o botão MENU PRINCIPAL caía fora da janela e o clique
	# nunca acertava. O conteúdo rola; os botões ficam fixos embaixo
	# (mesmo padrão da loja).
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 5)
	add_child(v)
	var rolagem := ScrollContainer.new()
	rolagem.name = "RolagemFim"
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(rolagem)
	var centro := CenterContainer.new()
	centro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	centro.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.add_child(centro)
	var conteudo := VBoxContainer.new()
	# Compacto (separação 6, linhas 16).
	conteudo.add_theme_constant_override("separation", 4)
	conteudo.alignment = BoxContainer.ALIGNMENT_CENTER
	centro.add_child(conteudo)
	var botoes := VBoxContainer.new()
	botoes.add_theme_constant_override("separation", 6)
	botoes.alignment = BoxContainer.ALIGNMENT_CENTER
	var centro_botao := CenterContainer.new()
	centro_botao.add_child(botoes)
	v.add_child(centro_botao)
	var vitoria := Jogo.ultimo_resultado == "vitoria"
	if _celebrando:
		var trofeu := EstiloVisual.TrofeuAnimado.new()
		trofeu.custom_minimum_size = Vector2(180, 86)
		trofeu.name = "TrofeuVitoriaV14"
		trofeu.set_meta("brilho_girando", true)
		conteudo.add_child(trofeu)
	elif Jogo.ultimo_resultado == "empate":
		var empate := EstiloVisual.EmpateVersus.new()
		empate.name = "EmpateVersusV14"
		conteudo.add_child(empate)
	var titulo := Label.new()
	titulo.name = "TituloFimV14"
	_titulo_fim = titulo
	if Jogo.modo == "torneio_versus" and Jogo.torneio_versus_campeao > 0:
		# Torneio versus 2P (v11): o título é o campeão da melhor de 3.
		titulo.text = "🏆 JOGADOR %d É O CAMPEÃO!" % Jogo.torneio_versus_campeao
		titulo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3) if Jogo.torneio_versus_campeao == 1 else Color(1.0, 0.35, 0.25))
	elif Jogo.versus:
		# Versus (v7): o título é o vencedor, não "vitória/derrota".
		titulo.text = "JOGADOR 1 VENCEU!" if Jogo.versus_vencedor == 1 else "JOGADOR 2 VENCEU!"
		titulo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3) if Jogo.versus_vencedor == 1 else Color(1.0, 0.35, 0.25))
	elif Jogo.modo == "defesa" or Jogo.modo == "onda":
		# Defesa (v12) / Onda (v23): sempre termina com a base
		# caindo — o título celebra as ondas e o recorde.
		titulo.text = "BASE CAIU!"
		titulo.add_theme_color_override("font_color", Color(1.0, 0.35, 0.25))
	elif Jogo.modo == "labirinto":
		var numero_fase := Dados.ORDEM_MAPAS.find(Jogo.mapa_id) + 1
		titulo.text = "FASE %d VENCIDA!" % numero_fase if vitoria else "FASE %d — DERROTA" % numero_fase
		titulo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3) if vitoria else Color(1.0, 0.35, 0.25))
	elif Jogo.modo == "missao":
		# Missões da História (v12): capítulo cumprido ou falhado.
		titulo.text = "CAPÍTULO %d CUMPRIDO!" % Jogo.missao_capitulo if vitoria else "CAPÍTULO %d FALHOU" % Jogo.missao_capitulo
		titulo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3) if vitoria else Color(1.0, 0.35, 0.25))
	else:
		titulo.text = "VITÓRIA!" if vitoria else "DERROTA"
		titulo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3) if vitoria else Color(1.0, 0.35, 0.25))
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_override("font", EstiloVisual.fonte_espacada(2))
	titulo.add_theme_font_size_override("font_size", 36)
	if not _celebrando and Jogo.ultimo_resultado != "empate":
		titulo.add_theme_color_override("font_shadow_color", Color(0.45, 0.0, 0.0, 0.95))
		titulo.add_theme_constant_override("shadow_offset_x", 4)
		titulo.add_theme_constant_override("shadow_offset_y", 4)
	conteudo.add_child(titulo)
	conteudo.add_child(EstiloVisual.linha_decorativa(460.0))
	var subt := Label.new()
	if Jogo.modo == "torneio_versus" and Jogo.torneio_versus_campeao > 0:
		subt.text = "Placar final: P1 %d × %d P2 — campeão do Torneio Versus 2P!" % [Jogo.torneio_versus_placar_p1, Jogo.torneio_versus_placar_p2]
	elif Jogo.versus and Jogo.modo == "bandeira":
		# Bandeira versus 2P (v17): placar final dos dois jogadores.
		subt.text = "Placar de bandeiras: P1 %d × %d P2." % [Jogo.bandeiras_jogador, Jogo.bandeiras_inimigo]
	elif Jogo.versus:
		subt.text = "A base do Jogador 2 foi destruída." if Jogo.versus_vencedor == 1 else "A base do Jogador 1 foi destruída."
	elif Jogo.modo == "boss_rush":
		# Boss Rush (v10/v11/v16): até onde chegou, ou os 7 chefes.
		subt.text = "Você derrotou os 7 chefes!" if vitoria else "Você derrotou %d de 7 chefes." % Jogo.boss_rush_derrotados
	elif Jogo.modo == "bandeira":
		# Captura a Bandeira (v16; 2P na v17): placar final.
		if Jogo.bandeira_2p:
			subt.text = "Vocês entregaram %d bandeiras juntos! Placar: AZUL (P1+P2) %d × %d VERMELHO." % [Jogo.bandeiras_jogador, Jogo.bandeiras_jogador, Jogo.bandeiras_inimigo]
		else:
			subt.text = "Placar de bandeiras: AZUL %d × %d VERMELHO." % [Jogo.bandeiras_jogador, Jogo.bandeiras_inimigo]
	elif Jogo.modo == "sobrevivencia":
		if Jogo.dois_jogadores:
			subt.text = "Vocês sobreviveram a %d ondas." % Jogo.ondas_sobrevividas if vitoria else "A base de vocês foi destruída na onda %d." % maxi(1, Jogo.ondas_sobrevividas + 1)
		else:
			subt.text = "Você sobreviveu a %d ondas." % Jogo.ondas_sobrevividas if vitoria else "Sua base foi destruída na onda %d." % maxi(1, Jogo.ondas_sobrevividas + 1)
	elif Jogo.modo == "onda":
		# Onda (v23): ondas vencidas, chefes e recorde salvo.
		subt.text = "Você venceu %d onda(s) e derrotou %d chefe(s). Recorde: %d ondas." % [Jogo.ondas_sobrevividas, Jogo.chefes_derrotados_partida, Jogo.onda_recorde]
	elif Jogo.modo == "labirinto":
		if vitoria and Jogo.mapa_id == "mapa9":
			subt.text = "Você completou o Labirinto inteiro: as 9 fases vencidas!"
		elif vitoria and Jogo.desbloqueou_mapa != "":
			subt.text = "Nova fase liberada no Labirinto: %s!" % String(Dados.MAPAS[Jogo.desbloqueou_mapa]["nome"])
		elif vitoria:
			subt.text = "Fase vencida de novo. O caminho do Labirinto continua aberto."
		else:
			subt.text = "A fase continua aberta no Labirinto: tente de novo."
	elif Jogo.modo == "defesa":
		# Defesa da Base (v12; 2P na v15): ondas e recorde do formato.
		if Jogo.defesa_2p:
			subt.text = "Vocês defenderam juntos por %d ondas. Recorde 2P: %d ondas." % [Jogo.ondas_sobrevividas, Jogo.defesa_recorde_2p]
		else:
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
	var modo_txt := "Livre" if Jogo.modo == "livre" else ("Labirinto" if Jogo.modo == "labirinto" else ("Onda" if Jogo.modo == "onda" else ("Bandeira Versus 2P" if Jogo.modo == "bandeira" and Jogo.bandeira_versus else ("Torneio Versus 2P" if Jogo.modo == "torneio_versus" else ("Versus" if Jogo.versus else ("Campanha" if Jogo.modo == "campanha" else ("Sobrevivência 2P" if Jogo.modo == "sobrevivencia" and Jogo.dois_jogadores else ("Sobrevivência" if Jogo.modo == "sobrevivencia" else ("Cooperativo" if Jogo.modo == "cooperativo" else ("Rei da Colina" if Jogo.modo == "colina" else ("Treino" if Jogo.modo == "treino" else ("Torneio" if Jogo.modo == "torneio" else ("Boss Rush" if Jogo.modo == "boss_rush" else ("Defesa da Base 2P" if Jogo.modo == "defesa" and Jogo.defesa_2p else ("Defesa da Base" if Jogo.modo == "defesa" else ("Missão da História" if Jogo.modo == "missao" else ("Bandeira 2P" if Jogo.modo == "bandeira" and Jogo.bandeira_2p else ("Captura a Bandeira" if Jogo.modo == "bandeira" else ("Personalizado" if Jogo.modo == "personalizado" else "Batalha Rápida")))))))))))))))))))
	var linhas: Array = [
		"Modo: %s  •  Mapa: %s  •  Dificuldade: %s" % [modo_txt, Jogo.mapa, String(Dados.DIFICULDADES[Jogo.dificuldade_ultima]["nome"]) if Jogo.dificuldade_ultima != "" and Dados.DIFICULDADES.has(Jogo.dificuldade_ultima) else Jogo.nome_dificuldade()],
		"Tempo de partida: %02d:%02d" % [minutos, segundos],
		"Tropas invocadas: %d" % Jogo.tropas_invocadas,
		"Bases no fim: %d x %d" % [Jogo.bases_jogador, Jogo.bases_inimigo],
	]
	# v19: moedas sempre visíveis (antes o versus escondia a linha,
	# mas as moedas entravam no saldo do mesmo jeito) + a conta
	# detalhada de onde veio cada parte.
	linhas.append("Moedas ganhas: +%d  (saldo: %d)" % [Jogo.moedas_ganhas, Jogo.moedas])
	for detalhe in Jogo.detalhe_recompensa:
		linhas.append("• " + detalhe)
	# Torneio versus 2P (v11): campeão, placar final e prêmio.
	if Jogo.modo == "torneio_versus" and Jogo.torneio_versus_campeao > 0:
		linhas.append("🏆 CAMPEÃO DO TORNEIO VERSUS: Jogador %d! Placar final: P1 %d × %d P2" % [Jogo.torneio_versus_campeao, Jogo.torneio_versus_placar_p1, Jogo.torneio_versus_placar_p2])
		linhas.append("Prêmio do campeão: +%d moedas  (saldo: %d)" % [Dados.TORNEIO_VERSUS_PREMIO, Jogo.moedas])
	if Jogo.modo == "sobrevivencia":
		linhas.append("Ondas sobrevividas: %d" % Jogo.ondas_sobrevividas)
	# Onda (v23): ondas, chefes e recorde.
	if Jogo.modo == "onda":
		linhas.append("Ondas vencidas: %d  •  Chefes derrotados: %d  •  Recorde: %d ondas" % [Jogo.ondas_sobrevividas, Jogo.chefes_derrotados_partida, Jogo.onda_recorde])
	# Labirinto (v23): progresso das fases.
	if Jogo.modo == "labirinto":
		linhas.append("Labirinto: %d de 9 fases vencidas" % Jogo.fases_labirinto_vencidas_qtd())
	# Defesa da Base (v12): ondas, moedas e recorde.
	if Jogo.modo == "defesa":
		linhas.append("Ondas sobrevividas: %d  •  Recorde%s: %d ondas" % [Jogo.ondas_sobrevividas, " 2P" if Jogo.defesa_2p else "", Jogo.defesa_recorde_atual()])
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
	# Boss Rush (v10/v11/v16): até onde chegou e, se venceu os 7, o prêmio.
	if Jogo.modo == "boss_rush":
		if vitoria and Jogo.boss_rush_vencidos > 0:
			linhas.append("🏆 CAÇADOR DE CHEFES LENDÁRIO! Prêmio: +%d moedas" % Dados.BOSS_RUSH_PREMIO)
		else:
			linhas.append("Boss Rush: você derrotou %d de 7 chefes." % Jogo.boss_rush_derrotados)
	# Captura a Bandeira (v16; 2P/versus na v17): placar final.
	if Jogo.modo == "bandeira":
		if Jogo.bandeira_versus:
			linhas.append("Bandeiras entregues: P1 %d × %d P2" % [Jogo.bandeiras_jogador, Jogo.bandeiras_inimigo])
		elif Jogo.bandeira_2p:
			linhas.append("Bandeiras entregues: AZUL (P1+P2) %d × %d VERMELHO" % [Jogo.bandeiras_jogador, Jogo.bandeiras_inimigo])
		else:
			linhas.append("Bandeiras entregues: AZUL %d × %d VERMELHO" % [Jogo.bandeiras_jogador, Jogo.bandeiras_inimigo])
	# 2 jogadores (v7/v10): comparação dos dois jogadores logo após
	# as linhas do modo, para caber na tela em 1152x648 sem rolar.
	# Versus (v7): estatísticas dos dois jogadores (bases, tropas, dano).
	if Jogo.versus:
		linhas.append("Jogador 1 — %d base(s) • %d tropas • %d dano" % [Jogo.capturas_p1, Jogo.tropas_p1, int(Jogo.dano_p1)])
		linhas.append("Jogador 2 — %d base(s) • %d tropas • %d dano" % [Jogo.capturas_p2, Jogo.tropas_p2, int(Jogo.dano_p2)])
	# Cooperativo (v6): quem capturou mais bases neutras.
	if Jogo.dois_jogadores and (Jogo.modo == "sobrevivencia" or Jogo.modo == "defesa" or Jogo.modo == "bandeira"):
		# Sobrevivência 2P (v10) e Defesa 2P (v15): os dois jogadores.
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
	linhas.append("Recorde do Onda: %d ondas  •  sequência de %d vitórias" % [Jogo.onda_recorde, int(e.get("melhor_sequencia", 0))])
	if Jogo.desbloqueou_mapa != "":
		linhas.append("Nova fase do Labirinto liberada: %s!" % String(Dados.MAPAS[Jogo.desbloqueou_mapa]["nome"]))
	# Missões diárias cumpridas nesta partida (recompensa já entrou).
	for id in Jogo.missoes_cumpridas_partida:
		var d: Dictionary = Dados.MISSOES[id]
		linhas.append("Missão cumprida: %s +%d moedas" % [String(d["nome"]), int(d["recompensa"])])
	# Conquistas desbloqueadas nesta partida (v6, recompensa já entrou).
	for id in Jogo.conquistas_novas_partida:
		var dc: Dictionary = Dados.CONQUISTAS[id]
		linhas.append("🏆 Conquista: %s +%d moedas" % [String(dc["nome"]), int(dc["recompensa"])])
	# XP e patente (v8): o que a partida rendeu e a patente atual.
	if Jogo.detalhe_xp != "":
		linhas.append("XP: " + Jogo.detalhe_xp)
	if Jogo.xp_ganho_partida > 0:
		var prog: Dictionary = Jogo.progresso_patente()
		if int(prog["xp_proximo"]) < 0:
			linhas.append("XP ganho: +%d  •  Patente: %s (%d XP)" % [Jogo.xp_ganho_partida, String(prog["nome"]), int(prog["xp_atual"])])
		else:
			linhas.append("XP ganho: +%d  •  Patente: %s (%d/%d XP)" % [Jogo.xp_ganho_partida, String(prog["nome"]), int(prog["xp_atual"]), int(prog["xp_proximo"])])
	for nome_patente in Jogo.patentes_subidas_partida:
		linhas.append("⭐ Nova patente: %s! +100 moedas" % nome_patente)
	# Cartão de estatísticas (v18): números agrupados num painel.
	var painel_stats := PanelContainer.new()
	painel_stats.custom_minimum_size = Vector2(600, 0)
	EstiloVisual.aplicar_cartao(painel_stats)
	conteudo.add_child(painel_stats)
	var caixa_stats := VBoxContainer.new()
	caixa_stats.add_theme_constant_override("separation", 4)
	painel_stats.add_child(caixa_stats)
	var indice_linha := 0
	for linha in linhas:
		var l := Label.new()
		l.text = String(linha)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 14 if (String(linha).begins_with("•") or String(linha).begins_with("XP:")) else 16)
		if String(linha).begins_with("Moedas") or String(linha).begins_with("Nova fase") or String(linha).begins_with("Labirinto:") or String(linha).begins_with("Ondas") or String(linha).begins_with("Capítulo") or String(linha).begins_with("Recompensa") or String(linha).begins_with("Novo capítulo") or String(linha).begins_with("Você completou") or String(linha).begins_with("Missão") or String(linha).begins_with("🏆") or String(linha).begins_with("Destaque") or String(linha).begins_with("XP ganho") or String(linha).begins_with("•") or String(linha).begins_with("XP:") or String(linha).begins_with("⭐"):
			l.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
		l.modulate.a = 0.0
		caixa_stats.add_child(l)
		_itens_entrada.append({"controle": l, "atraso": 0.2 + float(indice_linha) * 0.09})
		# Barra animada nas estatísticas numéricas (só enfeite: o
		# número do texto continua sendo o valor oficial).
		var dados_barra := _dados_barra_stat(String(linha))
		if not dados_barra.is_empty():
			var centro_barra := CenterContainer.new()
			centro_barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var barra := EstiloVisual.BarraGradiente.new()
			barra.name = "BarraEstatisticaV14"
			barra.custom_minimum_size = Vector2(360, 8)
			barra.cor_inicio = Color(0.20, 0.55, 1.0)
			barra.cor_meio = Color(0.35, 0.85, 1.0)
			barra.cor_fim = Color(1.0, 0.82, 0.30)
			barra.definir(0.0, float(dados_barra[1]))
			barra.modulate.a = 0.0
			centro_barra.add_child(barra)
			caixa_stats.add_child(centro_barra)
			_itens_entrada.append({"controle": barra, "atraso": 0.32 + float(indice_linha) * 0.16})
			_barras_stats.append({"barra": barra, "valor": float(dados_barra[0]), "maximo": float(dados_barra[1]), "atraso": 0.32 + float(indice_linha) * 0.16})
		indice_linha += 1
	# Sobrevivência vencida (10 ondas): continuar no infinito.
	if Jogo.modo == "sobrevivencia" and vitoria and Jogo.ondas_sobrevividas >= Dados.SOBREVIVENCIA_ONDAS_VITORIA and not Jogo.sobrevivencia_infinita:
		var b_inf := Button.new()
		b_inf.text = "CONTINUAR (INFINITO)"
		EstiloVisual.aplicar_icone(b_inf, "avancar", 20)
		b_inf.custom_minimum_size = Vector2(380, 40)
		EstiloVisual.aplicar_variante(b_inf, "dourado")
		b_inf.add_theme_font_size_override("font_size", 19)
		b_inf.pressed.connect(_ao_continuar_infinito)
		botoes.add_child(b_inf)
	# Labirinto (v23): vitória com próxima fase ganha o botão direto.
	if Jogo.modo == "labirinto" and vitoria and String(Dados.MAPAS[Jogo.mapa_id]["proximo"]) != "":
		var b_proxima := Button.new()
		b_proxima.name = "BotaoProximaFase"
		b_proxima.text = "PRÓXIMA FASE"
		EstiloVisual.aplicar_icone(b_proxima, "avancar", 20)
		b_proxima.custom_minimum_size = Vector2(380, 44)
		EstiloVisual.aplicar_variante(b_proxima, "dourado")
		b_proxima.add_theme_font_size_override("font_size", 20)
		b_proxima.pressed.connect(_ao_proxima_fase)
		botoes.add_child(b_proxima)
	var b_novo := Button.new()
	b_novo.name = "BotaoJogarNovamente"
	b_novo.text = "TENTAR DE NOVO" if ((Jogo.modo == "missao" or Jogo.modo == "labirinto") and not vitoria) else "JOGAR NOVAMENTE"
	EstiloVisual.aplicar_icone(b_novo, "jogar", 20)
	b_novo.custom_minimum_size = Vector2(380, 40)
	EstiloVisual.aplicar_variante(b_novo, "primario")
	b_novo.add_theme_font_size_override("font_size", 19)
	b_novo.pressed.connect(_ao_jogar_novamente)
	botoes.add_child(b_novo)
	# Missões da História (v12): voltar à lista de capítulos.
	if Jogo.modo == "missao":
		var b_missoes := Button.new()
		b_missoes.text = "LISTA DE MISSÕES"
		EstiloVisual.aplicar_icone(b_missoes, "tutorial", 20)
		b_missoes.custom_minimum_size = Vector2(380, 38)
		b_missoes.add_theme_font_size_override("font_size", 18)
		b_missoes.pressed.connect(_ao_lista_missoes)
		botoes.add_child(b_missoes)
	var b_loja := Button.new()
	b_loja.name = "BotaoLojaFim"
	b_loja.text = "LOJA"
	EstiloVisual.aplicar_icone(b_loja, "loja", 20)
	b_loja.custom_minimum_size = Vector2(380, 38)
	b_loja.add_theme_font_size_override("font_size", 18)
	b_loja.pressed.connect(_ao_loja)
	botoes.add_child(b_loja)
	var b_menu := Button.new()
	b_menu.name = "BotaoMenuFim"
	b_menu.text = "MENU PRINCIPAL"
	EstiloVisual.aplicar_icone(b_menu, "voltar", 20)
	b_menu.custom_minimum_size = Vector2(380, 38)
	b_menu.add_theme_font_size_override("font_size", 18)
	b_menu.pressed.connect(_ao_menu)
	botoes.add_child(b_menu)
	if _celebrando:
		var confete := EstiloVisual.Confete.new()
		confete.name = "ConfeteVitoriaV14"
		confete.z_index = 20
		add_child(confete)

## Valor/máximo decorativos da barra de cada estatística.
func _dados_barra_stat(linha: String) -> Array:
	if linha.begins_with("Tempo de partida"):
		return [Jogo.tempo_partida, maxf(300.0, Jogo.tempo_partida)]
	if linha.begins_with("Tropas invocadas"):
		return [float(Jogo.tropas_invocadas), maxf(30.0, float(Jogo.tropas_invocadas))]
	if linha.begins_with("Bases no fim"):
		return [float(Jogo.bases_jogador), maxf(1.0, float(Jogo.bases_jogador + Jogo.bases_inimigo))]
	if linha.begins_with("Moedas ganhas"):
		return [float(Jogo.moedas_ganhas), maxf(200.0, float(Jogo.moedas_ganhas))]
	if linha.begins_with("Ondas sobrevividas"):
		return [float(Jogo.ondas_sobrevividas), maxf(10.0, float(Jogo.ondas_sobrevividas))]
	if linha.begins_with("Partidas:"):
		var partidas := int(Jogo.estatisticas.get("partidas", 0))
		var vitorias := int(Jogo.estatisticas.get("vitorias", 0))
		return [float(vitorias), maxf(1.0, float(partidas))]
	if linha.begins_with("XP ganho"):
		return [float(Jogo.xp_ganho_partida), maxf(150.0, float(Jogo.xp_ganho_partida))]
	if linha.begins_with("Jogador 1 —") and Jogo.versus:
		return [Jogo.dano_p1, maxf(1.0, maxf(Jogo.dano_p1, Jogo.dano_p2))]
	if linha.begins_with("Jogador 2 —") and Jogo.versus:
		return [Jogo.dano_p2, maxf(1.0, maxf(Jogo.dano_p1, Jogo.dano_p2))]
	return []

func _process(delta: float) -> void:
	_tempo_fim += delta
	if _overlay_derrota != null:
		_overlay_derrota.color.a = clampf(_tempo_fim / 2.6, 0.0, 1.0) * 0.52
	if _titulo_fim != null and is_instance_valid(_titulo_fim):
		_titulo_fim.pivot_offset = _titulo_fim.size * 0.5
		if _celebrando:
			var pulso := 1.0 + 0.035 * sin(_tempo_fim * 3.2)
			_titulo_fim.scale = Vector2(pulso, pulso)
		else:
			var entrada := clampf(_tempo_fim / 0.9, 0.0, 1.0)
			var escala := lerpf(1.28, 1.0, entrada * entrada)
			_titulo_fim.scale = Vector2(escala, escala)
	for item in _itens_entrada:
		var controle: Control = item["controle"]
		if controle != null and is_instance_valid(controle):
			controle.modulate.a = clampf((_tempo_fim - float(item["atraso"])) / 0.35, 0.0, 1.0)
	for item in _barras_stats:
		var barra: Control = item["barra"]
		if barra != null and is_instance_valid(barra):
			var t := clampf((_tempo_fim - float(item["atraso"])) / 0.85, 0.0, 1.0)
			t = 1.0 - pow(1.0 - t, 3.0)
			barra.definir(float(item["valor"]) * t, float(item["maximo"]))

## v19 (qualidade de vida): ENTER joga de novo, ESC volta ao menu.
func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventKey and (evento as InputEventKey).pressed and not (evento as InputEventKey).echo:
		match (evento as InputEventKey).keycode:
			KEY_ENTER, KEY_KP_ENTER:
				_ao_jogar_novamente()
			KEY_ESCAPE:
				_ao_menu()

func _ao_proxima_fase() -> void:
	Sons.tocar("clique")
	# Labirinto (v23): direto para a próxima fase, com a história.
	var proxima := String(Dados.MAPAS[Jogo.mapa_id]["proximo"])
	if proxima == "":
		return
	Jogo.iniciar_labirinto(proxima)
	get_tree().change_scene_to_file("res://historia.tscn")

func _ao_jogar_novamente() -> void:
	Sons.tocar("clique")
	# Os 3 modos da v23 rejogam no mesmo modo/mapa (o Labirinto
	# repete a fase com a história de novo).
	if Jogo.modo == "livre":
		Jogo.iniciar_livre(Jogo.mapa_id)
		get_tree().change_scene_to_file("res://batalha.tscn")
		return
	if Jogo.modo == "onda":
		Jogo.iniciar_onda(Jogo.mapa_id)
		get_tree().change_scene_to_file("res://batalha.tscn")
		return
	if Jogo.modo == "labirinto":
		Jogo.iniciar_labirinto(Jogo.mapa_id)
		get_tree().change_scene_to_file("res://historia.tscn")
		return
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
	elif Jogo.modo == "bandeira":
		# Bandeira (v17): rejoga no mesmo formato (1P, 2P ou versus).
		if Jogo.bandeira_versus:
			Jogo.iniciar_bandeira_versus()
		elif Jogo.bandeira_2p:
			Jogo.iniciar_bandeira_2p()
		else:
			Jogo.iniciar_bandeira()
	elif Jogo.modo == "personalizado":
		Jogo.iniciar_personalizado()
	elif Jogo.modo == "defesa":
		# Defesa da Base (v12; 2P na v15): recomeça da onda 1
		# no mesmo formato (1P ou 2P cooperativo).
		if Jogo.defesa_2p:
			Jogo.iniciar_defesa_2p()
		else:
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
