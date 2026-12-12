extends Control
const EstiloVisual := preload("res://estilo_visual.gd")
## Progresso e recordes (v21; 3 modos na v23): patente/XP,
## totais, recordes do Livre/Labirinto/Onda e as conquistas mais
## perto de completar — tudo num lugar só, lido do progresso
## salvo. Estatísticas e Conquistas continuam (botões embaixo).

func _ready() -> void:
	var fundo := EstiloVisual.criar_fundo()
	add_child(fundo)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	var titulo := EstiloVisual.titulo_tela("PROGRESSO E RECORDES", 30)
	titulo.name = "TituloProgresso"
	v.add_child(titulo)
	v.add_child(EstiloVisual.linha_decorativa(460.0))
	var rolagem := ScrollContainer.new()
	rolagem.name = "RolagemProgresso"
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(rolagem)
	var centro := CenterContainer.new()
	rolagem.add_child(centro)
	var colunas := HBoxContainer.new()
	colunas.add_theme_constant_override("separation", 16)
	centro.add_child(colunas)
	colunas.add_child(_coluna_esquerda())
	colunas.add_child(_coluna_direita())
	var centro_botoes := CenterContainer.new()
	v.add_child(centro_botoes)
	var botoes := HBoxContainer.new()
	botoes.add_theme_constant_override("separation", 14)
	centro_botoes.add_child(botoes)
	for par in [["CONQUISTAS", "res://conquistas.tscn"], ["ESTATÍSTICAS", "res://estatisticas.tscn"], ["VOLTAR", "res://menu.tscn"]]:
		var b := Button.new()
		b.name = "Botao" + String(par[0]).capitalize().replace(" ", "") + "Progresso"
		b.text = String(par[0])
		b.custom_minimum_size = Vector2(250, 46)
		b.add_theme_font_size_override("font_size", EstiloVisual.tamanho_texto(17))
		if String(par[0]) == "VOLTAR":
			EstiloVisual.aplicar_icone(b, "voltar", 22)
			EstiloVisual.aplicar_variante(b, "primario")
		var destino := String(par[1])
		b.pressed.connect(func() -> void:
			Sons.tocar("clique")
			get_tree().change_scene_to_file(destino))
		botoes.add_child(b)

func _cartao(titulo: String, largura: int) -> VBoxContainer:
	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(largura, 0)
	EstiloVisual.aplicar_cartao(painel)
	var caixa := VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 6)
	painel.add_child(caixa)
	caixa.add_child(EstiloVisual.cabecalho_secao(titulo, 16))
	# O painel vai para a coluna via metadado: devolve a caixa e
	# quem chama adiciona caixa.get_parent().
	return caixa

func _linha(caixa: VBoxContainer, texto: String, nome: String = "", destaque: bool = false) -> Label:
	var l := Label.new()
	if nome != "":
		l.name = nome
	l.text = texto
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", EstiloVisual.tamanho_texto(16))
	if destaque:
		l.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	caixa.add_child(l)
	return l

func _coluna_esquerda() -> VBoxContainer:
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 14)
	# Patente e XP.
	var caixa_pat := _cartao("PATENTE", 500)
	coluna.add_child(caixa_pat.get_parent())
	var prog := Jogo.progresso_patente()
	if int(prog["xp_proximo"]) < 0:
		_linha(caixa_pat, "⭐ %s — patente máxima  •  %d XP" % [String(prog["nome"]), int(prog["xp_atual"])], "RotuloPatenteProgresso", true)
	else:
		var faltam := int(prog["xp_proximo"]) - int(prog["xp_atual"])
		_linha(caixa_pat, "⭐ %s  •  %d XP (faltam %d para a próxima)" % [String(prog["nome"]), int(prog["xp_atual"]), faltam], "RotuloPatenteProgresso", true)
	var barra := EstiloVisual.BarraGradiente.new()
	barra.name = "BarraXpProgresso"
	barra.custom_minimum_size = Vector2(0, 14)
	barra.cor_inicio = Color(0.20, 0.55, 1.0)
	barra.cor_meio = Color(0.35, 0.85, 1.0)
	barra.cor_fim = Color(1.0, 0.82, 0.30)
	barra.definir(float(prog["fracao"]), 1.0)
	caixa_pat.add_child(barra)
	_linha(caixa_pat, "Moedas agora: %d" % Jogo.moedas, "RotuloMoedasProgresso")
	# Totais.
	var caixa_tot := _cartao("TOTAIS", 500)
	coluna.add_child(caixa_tot.get_parent())
	var e: Dictionary = Jogo.estatisticas
	var partidas := int(e.get("partidas", 0))
	var vitorias := int(e.get("vitorias", 0))
	var pct := 100.0 * float(vitorias) / float(maxi(1, partidas))
	_linha(caixa_tot, "Partidas: %d  •  Vitórias: %d (%.0f%%)  •  Derrotas: %d" % [partidas, vitorias, pct, int(e.get("derrotas", 0))])
	_linha(caixa_tot, "Moedas ganhas no total: %d" % int(e.get("moedas_totais", 0)))
	_linha(caixa_tot, "Bases neutras capturadas: %d" % int(e.get("bases_capturadas", 0)))
	_linha(caixa_tot, "Maior sequência de vitórias: %d" % int(e.get("melhor_sequencia", 0)))
	_linha(caixa_tot, "Labirinto: %d/%d fases vencidas  •  Fases liberadas: %d/%d" % [Jogo.fases_labirinto_vencidas_qtd(), Dados.ORDEM_MAPAS.size(), Jogo.mapas_desbloqueados.size(), Dados.ORDEM_MAPAS.size()])
	_linha(caixa_tot, "Coleção: %d naves  •  %d tropas  •  %d skins" % [Jogo.naves_possuidas.size(), Jogo.tropas_possuidas.size(), Jogo.skins_possuidas.size()])
	_linha(caixa_tot, "Conquistas: %d/%d desbloqueadas" % [Jogo.conquistas_desbloqueadas.size(), Jogo.conquistas_visiveis().size()], "RotuloConquistasProgresso", true)
	return coluna

func _coluna_direita() -> VBoxContainer:
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 14)
	# Recordes dos 3 modos (v23).
	var caixa_rec := _cartao("RECORDES — LIVRE • LABIRINTO • ONDA", 500)
	coluna.add_child(caixa_rec.get_parent())
	var e: Dictionary = Jogo.estatisticas
	_linha(caixa_rec, "Livre: %d vitória(s)" % int(e.get("vitorias_livre", 0)), "RecordeLivre")
	var fase_atual := Jogo.fase_labirinto_atual()
	_linha(caixa_rec, "Labirinto: %d/%d fases vencidas (atual: Fase %d — %s)" % [Jogo.fases_labirinto_vencidas_qtd(), Dados.ORDEM_MAPAS.size(), Dados.ORDEM_MAPAS.find(fase_atual) + 1, String(Dados.MAPAS[fase_atual]["nome"])], "RecordeLabirinto")
	_linha(caixa_rec, "Onda: recorde de %d ondas (maior alcançada: %d)" % [Jogo.onda_recorde, Jogo.onda_maior_alcancada], "RecordeOnda")
	_linha(caixa_rec, "Chefes diferentes derrotados: %d/%d  •  Vitórias no Difícil: %d" % [Jogo.chefes_tipos.size(), Dados.ORDEM_CHEFES.size(), Jogo.vitorias_dificil], "RecordeChefes")
	# Conquistas quase prontas.
	var caixa_quase := _cartao("CONQUISTAS QUASE PRONTAS", 500)
	coluna.add_child(caixa_quase.get_parent())
	var quase := Jogo.conquistas_quase_prontas(5)
	if quase.is_empty():
		_linha(caixa_quase, "🏆 Todas as conquistas desbloqueadas!", "QuaseProntaVazia", true)
	for i in range(quase.size()):
		var item: Dictionary = quase[i]
		var d: Dictionary = Dados.CONQUISTAS[String(item["id"])]
		_linha(caixa_quase, "🏆 %s — %d/%d  (+%d moedas)" % [String(d["nome"]), int(item["atual"]), int(item["meta"]), int(d["recompensa"])], "QuasePronta_%d" % i)
		var barra := EstiloVisual.BarraGradiente.new()
		barra.name = "BarraQuasePronta_%d" % i
		barra.custom_minimum_size = Vector2(0, 10)
		barra.cor_inicio = Color(0.72, 0.48, 0.10)
		barra.cor_meio = Color(1.0, 0.78, 0.18)
		barra.cor_fim = Color(1.0, 0.92, 0.48)
		barra.definir(float(item["fracao"]), 1.0)
		caixa_quase.add_child(barra)
	return coluna
