## Teste automatizado do AirMech 3D v21 (Godot 4.6, headless Xvfb).
## Cobertura: melhoria do que já existe, sem conteúdo novo —
## alertas e leitura da batalha (base sob ataque, setas de borda,
## barra do chefe com HP, placar com vantagem), loja/hangar mais
## claros (comparar lado a lado, diferença vs equipada, força,
## ordenação e filtro), progresso e recordes, acessibilidade
## (tremida, clarões, texto maior, alto contraste) e salvamento
## seguro (backup rotativo, exportar/importar validado,
## recuperação de save corrompido) + regressão (batalha, Boss
## Rush, Bandeira, Defesa, campanha/história, pausa/fim).
## Uso: xvfb-run -a Godot --path . --resolution 1152x648 -s
##   res://teste_airmech3d_v21.gd -- --res=1152x648
## Saída: [RESULTADO] e prints *-v21.png em workspace/airmech3d-prints/.
extends SceneTree
const EstiloVisual := preload("res://estilo_visual.gd")

var _fotos := 0
var _log: Array[String] = []
var _pass := 0
var _fail := 0
var _pasta_prints := "/home/hatch/workspace/airmech3d-prints"
var _estagio := -1
var _etapa := 0
var _espera := 0.0
var _clique_pendente := Vector2(-1, -1)
var _clique_alvo: Control = null
var _clique_fase := 0
var _resumo := ""
var jogo: Node = null
var sons: Node = null
var _tempo_autoload := 0.0
var _inicio_msec := 0
var _largura := 1152
var _altura := 648
var _parar_estagio := -1
var _parar_etapa := -1

func _initialize() -> void:
	_inicio_msec = Time.get_ticks_msec()
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--res="):
			var partes := String(a).trim_prefix("--res=").split("x")
			_largura = int(partes[0])
			_altura = int(partes[1])
		if String(a).begins_with("--parar="):
			var partes2 := String(a).trim_prefix("--parar=").split(":")
			_parar_estagio = int(partes2[0])
			_parar_etapa = int(partes2[1])
	root.size = Vector2i(_largura, _altura)
	Engine.time_scale = 1.8
	DirAccess.remove_absolute("user://airmech3d_config.cfg")
	DirAccess.remove_absolute("user://airmech3d_config.cfg.bak")
	DirAccess.remove_absolute("user://airmech3d_save.txt")
	var dir_backups := DirAccess.open("user://backups")
	if dir_backups != null:
		for nome_backup in dir_backups.get_files():
			DirAccess.remove_absolute("user://backups/" + nome_backup)
	_estagio = 0
	print("[TESTE] v21 iniciado (config zerada, res=%dx%d)" % [_largura, _altura])

func _process(delta: float) -> bool:
	if _estagio == -1:
		return false
	var tempo_total := (Time.get_ticks_msec() - _inicio_msec) / 1000.0
	if tempo_total > 600.0:
		_ok("vigia: teste terminou dentro do tempo (estágio %d etapa %d)" % [_estagio, _etapa], false)
		_foto("travado")
		_estagio = -1
		_resumo = _finalizar()
		return false
	if _clique_pendente.x >= 0.0:
		if _clique_alvo != null and is_instance_valid(_clique_alvo):
			_clique_pendente = root.get_final_transform() * _clique_alvo.get_global_rect().get_center()
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = _clique_pendente
		if _clique_fase == 0:
			ev.pressed = true
			root.push_input(ev)
			_clique_fase = 1
		else:
			ev.pressed = false
			root.push_input(ev)
			_clique_pendente = Vector2(-1, -1)
			_clique_fase = 0
	if _espera > 0.0:
		_espera -= delta
		return false
	if _estagio == 0:
		var j = root.get_node_or_null("Jogo")
		if j == null:
			_tempo_autoload += delta
			if _tempo_autoload > 5.0:
				var jm = load("res://game_manager.gd").new()
				jm.name = "Jogo"
				root.add_child(jm)
				j = jm
			else:
				return false
		jogo = j
		if root.get_node_or_null("Sons") == null:
			var s = load("res://sons.gd").new()
			s.name = "Sons"
			root.add_child(s)
		sons = root.get_node_or_null("Sons")
		jogo.redefinir_progresso()
		jogo._carregar_config()
		var mapas: Array[String] = ["mapa1", "mapa2", "mapa3", "mapa4", "mapa5", "mapa6", "mapa7", "mapa8", "mapa9"]
		jogo.mapas_desbloqueados = mapas
		jogo.moedas = 30000
		jogo.xp = 350
		jogo.mapa_id = "mapa1"
		jogo.qualidade = 1
		jogo.aplicar_qualidade()
		var tropas: Array[String] = ["soldado", "tanque", "artilharia", "atirador", "medico"]
		jogo.tropas_possuidas = tropas
		var deck: Array[String] = ["soldado", "tanque", "artilharia"]
		jogo.deck = deck
		var skins: Array[String] = ["padrao"]
		jogo.skins_possuidas = skins
		jogo.skin_equipada = "padrao"
		var naves: Array[String] = ["falcao", "condor"]
		jogo.naves_possuidas = naves
		jogo.nave_equipada = "falcao"
		# Conquistas que os números abaixo já cumprem (sem surpresa
		# de recompensa no meio do teste de save).
		var conquistas: Array[String] = ["primeira_vitoria", "explorador", "magnata", "conquistador", "sobrevivente", "cacador_chefes", "campeao_torneio", "cacador_lendario"]
		jogo.conquistas_desbloqueadas = conquistas
		jogo.estatisticas = {"partidas": 12, "vitorias": 8, "derrotas": 4, "melhor_onda": 15, "moedas_totais": 5400, "bases_capturadas": 31, "melhor_sequencia": 4, "sequencia_atual": 0}
		jogo.defesa_recorde = 12
		jogo.defesa_recorde_2p = 9
		jogo.defesa_maior_onda = 12
		jogo.boss_rush_vencidos = 2
		jogo.torneios_vencidos = 1
		var tipos: Array[String] = ["destruidor", "rainha", "tita", "leviata", "omega"]
		jogo.chefes_tipos = tipos
		jogo.chefes_derrotados = 3
		jogo.salvar_config()
		_ok("viewport real %dx%d" % [_largura, _altura], root.size == Vector2i(_largura, _altura))
		_ok("dados: 13 naves / 19 tropas / 9 mapas / 17 skins / 22 conquistas", Dados.ORDEM_NAVES.size() == 13 and Dados.ORDEM_TODAS_TROPAS.size() == 19 and Dados.ORDEM_MAPAS.size() == 9 and Dados.ORDEM_SKINS.size() == 17 and Dados.ORDEM_CONQUISTAS.size() == 22)
		_ok("acessibilidade: padrões desligados (comportamento atual)", not jogo.acess_reduzir_tremida and not jogo.acess_reduzir_claroes and not jogo.acess_texto_grande and not jogo.acess_alto_contraste and is_equal_approx(jogo.fator_tremida(), 1.0) and is_equal_approx(jogo.fator_clarao(), 1.0))
		_ok("progresso: conquistas quase prontas ordenadas", jogo.conquistas_quase_prontas(5).size() == 5)
		var menu = load("res://menu.tscn").instantiate()
		root.add_child(menu)
		current_scene = menu
		_estagio = 1
		_espera = 0.8
		return false
	if _estagio == _parar_estagio and _etapa == _parar_etapa:
		_estagio = -1
		_resumo = _finalizar()
		return false
	match _estagio:
		1:
			_estagio_menu_progresso()
		2:
			_estagio_loja()
		3:
			_estagio_hangar()
		4:
			_estagio_opcoes_save()
		5:
			_estagio_batalha_alerta()
		6:
			_estagio_regressao()
		7:
			_estagio_fim()
		_:
			return false
	return false

func _ok(nome: String, cond: bool) -> void:
	if cond:
		_pass += 1
		print("[PASS] " + nome)
	else:
		_fail += 1
		print("[FAIL] " + nome)
	_log.append(("[PASS] " if cond else "[FAIL] ") + nome)

func _clicar(c: Control) -> void:
	if c == null:
		_ok("tentativa de clicar em controle nulo", false)
		return
	_clique_alvo = c
	_clique_pendente = root.get_final_transform() * c.get_global_rect().get_center()
	_clique_fase = 0

func _clicar_ponto(p: Vector2) -> void:
	_clique_alvo = null
	_clique_pendente = root.get_final_transform() * p
	_clique_fase = 0

func _achar_nome(raiz: Node, nome: String) -> Node:
	if raiz == null:
		return null
	if raiz.name == nome:
		return raiz
	for f in raiz.get_children():
		var r := _achar_nome(f, nome)
		if r != null:
			return r
	return null

func _contar_nome(raiz: Node, nome: String) -> int:
	if raiz == null:
		return 0
	var total := 1 if String(raiz.name).contains(nome) else 0
	for f in raiz.get_children():
		total += _contar_nome(f, nome)
	return total

func _botao_texto(raiz: Node, texto: String) -> Button:
	if raiz == null:
		return null
	if raiz is Button and String((raiz as Button).text).contains(texto):
		return raiz as Button
	for f in raiz.get_children():
		var r := _botao_texto(f, texto)
		if r != null:
			return r
	return null

func _rotulo_texto(raiz: Node, texto: String) -> Label:
	if raiz == null:
		return null
	if raiz is Label and String((raiz as Label).text).contains(texto):
		return raiz as Label
	for f in raiz.get_children():
		var r := _rotulo_texto(f, texto)
		if r != null:
			return r
	return null

func _botoes(raiz: Node, lista: Array) -> void:
	if raiz == null:
		return
	if raiz is Button:
		lista.append(raiz)
	for f in raiz.get_children():
		_botoes(f, lista)

func _cena() -> Node:
	return current_scene

func _script() -> String:
	var cena := _cena()
	if cena == null or cena.get_script() == null:
		return ""
	return String(cena.get_script().resource_path)

func _bat() -> Node:
	return _cena() if _script().contains("batalha.gd") else null

func _foto(nome: String) -> void:
	if jogo != null:
		jogo._fila_avisos.clear()
		jogo._aviso_tempo = 0.0
		if jogo._aviso_no != null and is_instance_valid(jogo._aviso_no):
			jogo._aviso_no.visible = false
	_fotos += 1
	await RenderingServer.frame_post_draw
	var tex := root.get_texture()
	if tex == null:
		print("[TESTE] foto pulada (sem renderização): " + nome)
		return
	var img := tex.get_image()
	if img == null or img.get_width() <= 0:
		print("[TESTE] foto pulada (imagem vazia): " + nome)
		return
	DirAccess.make_dir_recursive_absolute(_pasta_prints)
	var caminho := "%s/%s-%dx%d-v21.png" % [_pasta_prints, nome, img.get_width(), img.get_height()]
	if img.save_png(caminho) == OK:
		print("[FOTO] " + caminho)

func _avancar(novo: int, espera := 0.6) -> void:
	_estagio = novo
	_etapa = 0
	_espera = espera

func _clicar_texto(texto: String) -> bool:
	var b := _botao_texto(_cena(), texto)
	if b == null:
		return false
	_clicar(b)
	return true

func _todos_dentro(lista: Array) -> bool:
	for b in lista:
		var r := (b as Control).get_global_rect()
		if r.position.x < -2.0 or r.position.y < -2.0 or r.position.x + r.size.x > float(_largura) + 2.0 or r.position.y + r.size.y > float(_altura) + 2.0:
			print("[TESTE] fora da tela: %s rect=%s" % [String((b as Button).text), str(r)])
			return false
	return true

func _rolar_loja_para(nome_cartao: String) -> void:
	var rolagem := _achar_nome(_cena(), "RolagemLoja") as ScrollContainer
	var cartao := _achar_nome(_cena(), nome_cartao) as Control
	if rolagem == null or cartao == null:
		return
	var delta := cartao.get_global_rect().get_center().y - rolagem.get_global_rect().get_center().y
	rolagem.scroll_vertical = maxi(0, rolagem.scroll_vertical + int(delta) - 170)

func _rolar_opcoes() -> void:
	# Opções: conteúdo em rolagem — desce até acessibilidade/save.
	for no in _cena().get_children():
		_rolar_recursivo(no)

func _rolar_recursivo(no: Node) -> void:
	if no is ScrollContainer:
		(no as ScrollContainer).scroll_vertical = 100000
	for f in no.get_children():
		_rolar_recursivo(f)

func _criar_tropa_teste(dono: int, tipo: String, pos: Vector3, vida_extra := false) -> void:
	var bat = _bat()
	if bat == null:
		return
	var t = load("res://tropa.gd").new()
	t.dono = dono
	t.tipo = tipo
	bat.add_child(t)
	if vida_extra:
		t.hp = 9999.0
		t.hp_max = 9999.0
	t.global_position = pos
	bat.tropas.append(t)

## --- Menu + Progresso e Recordes ---
func _estagio_menu_progresso() -> void:
	match _etapa:
		0:
			_ok("menu: cena do menu", _script().contains("menu.gd"))
			_ok("menu: rodapé v21", _rotulo_texto(_cena(), "v21") != null)
			_ok("menu: botão PROGRESSO E RECORDES", _botao_texto(_cena(), "PROGRESSO E RECORDES") != null)
			var lista: Array = []
			_botoes(_cena(), lista)
			_ok("menu: 9 botões dentro da tela", lista.size() >= 9 and _todos_dentro(lista))
			_foto("menu")
			_clicar_texto("PROGRESSO E RECORDES")
			_etapa = 1
			_espera = 0.8
		1:
			_ok("progresso: cena de progresso", _script().contains("progresso.gd"))
			var pat := _achar_nome(_cena(), "RotuloPatenteProgresso") as Label
			_ok("progresso: patente e XP visíveis", pat != null and pat.text.contains("XP"))
			var rec_def := _achar_nome(_cena(), "RecordeDefesa") as Label
			_ok("progresso: recorde da Defesa (12/9)", rec_def != null and rec_def.text.contains("12") and rec_def.text.contains("9"))
			var rec_sob := _achar_nome(_cena(), "RecordeSobrevivencia") as Label
			_ok("progresso: melhor onda da Sobrevivência (15)", rec_sob != null and rec_sob.text.contains("15"))
			var rec_boss := _achar_nome(_cena(), "RecordeBossRush") as Label
			_ok("progresso: Boss Rush e chefes diferentes", rec_boss != null and rec_boss.text.contains("2") and rec_boss.text.contains("5/7"))
			_ok("progresso: 5 conquistas quase prontas com barra", _contar_nome(_cena(), "QuasePronta_") >= 5 and _contar_nome(_cena(), "BarraQuasePronta_") >= 5)
			var conc := _achar_nome(_cena(), "RotuloConquistasProgresso") as Label
			_ok("progresso: total de conquistas", conc != null and conc.text.contains("/22"))
			_foto("progresso-recordes")
			_clicar(_achar_nome(_cena(), "BotaoVoltarProgresso") as Button)
			_etapa = 2
			_espera = 0.7
		2:
			_ok("progresso: VOLTAR leva ao menu", _script().contains("menu.gd"))
			_avancar(2)

## --- Loja: comparar, diferença, ordenação, filtro ---
func _estagio_loja() -> void:
	match _etapa:
		0:
			jogo.ultima_aba_loja = "nave"
			_clicar_texto("LOJA")
			_etapa = 1
			_espera = 0.8
		1:
			_ok("loja: cena da loja", _script().contains("loja.gd"))
			_ok("loja: ferramentas de ordenar/filtrar", _achar_nome(_cena(), "OrdenacaoLojaV21") != null and _achar_nome(_cena(), "FiltroLojaV21") != null)
			_ok("loja: diferença vs equipada no cartão", _rotulo_texto(_cena(), "vs equipada:") != null)
			_ok("loja: cartão da equipada marcado", _rotulo_texto(_cena(), "É a equipada atual") != null)
			# Marca Falcão e Condor para comparar (cliques reais).
			_clicar(_achar_nome(_cena(), "BotaoComparar_nave_falcao") as Button)
			_etapa = 2
			_espera = 0.5
		2:
			_rolar_loja_para("CartaoLoja_nave_condor")
			_etapa = 3
			_espera = 0.4
		3:
			_clicar(_achar_nome(_cena(), "BotaoComparar_nave_condor") as Button)
			_etapa = 4
			_espera = 0.6
		4:
			var painel := _achar_nome(_cena(), "PainelComparacaoV21") as PanelContainer
			_ok("loja: painel de comparação abriu", painel != null and painel.visible)
			_ok("loja: comparação com ▲/▼ e força", _rotulo_texto(painel, "▲") != null and _rotulo_texto(painel, "Força estimada") != null)
			_foto("loja-comparando")
			_clicar(_achar_nome(_cena(), "BotaoFecharComparacao") as Button)
			_etapa = 5
			_espera = 0.5
		5:
			var painel := _achar_nome(_cena(), "PainelComparacaoV21") as PanelContainer
			_ok("loja: FECHAR fecha a comparação", painel == null or not painel.visible)
			# Ordenação por preço menor: Falcão (0) primeiro.
			var op := _achar_nome(_cena(), "OrdenacaoLojaV21") as OptionButton
			op.select(1)
			op.item_selected.emit(1)
			_etapa = 6
			_espera = 0.5
		6:
			var grade := _achar_nome(_cena(), "CartaoLoja_nave_falcao") as Control
			var grade2 := _achar_nome(_cena(), "CartaoLoja_nave_vespa") as Control
			_ok("loja: ordenação preço menor põe Falcão antes da Vespa", grade != null and grade2 != null and grade.get_global_rect().position.y <= grade2.get_global_rect().position.y)
			# Filtro possuídos: só Falcão e Condor.
			var opf := _achar_nome(_cena(), "FiltroLojaV21") as OptionButton
			opf.select(1)
			opf.item_selected.emit(1)
			_etapa = 7
			_espera = 0.5
		7:
			_ok("loja: filtro possuídos mostra 2 naves", _contar_nome(_cena(), "CartaoLoja_nave_") == 2)
			var opf := _achar_nome(_cena(), "FiltroLojaV21") as OptionButton
			opf.select(0)
			opf.item_selected.emit(0)
			_clicar_texto("SOLDADOS")
			_etapa = 8
			_espera = 0.6
		8:
			_ok("loja: força da tropa vs deck no cartão", _rotulo_texto(_cena(), "Força:") != null and _rotulo_texto(_cena(), "deck atual:") != null)
			_rolar_loja_para("CartaoLoja_tropa_atirador")
			_etapa = 85
			_espera = 0.4
		85:
			_clicar(_achar_nome(_cena(), "BotaoComparar_tropa_atirador") as Button)
			_etapa = 9
			_espera = 0.5
		9:
			_rolar_loja_para("CartaoLoja_tropa_cerco")
			_etapa = 10
			_espera = 0.4
		10:
			_clicar(_achar_nome(_cena(), "BotaoComparar_tropa_cerco") as Button)
			_etapa = 11
			_espera = 0.6
		11:
			var painel := _achar_nome(_cena(), "PainelComparacaoV21") as PanelContainer
			print("[TESTE] comparacao loja tropas: ", _cena()._comparacao, " painel=", painel != null and painel.visible)
			_foto("loja-comparando-tropas")
			_ok("loja: comparação de tropas abriu", painel != null and painel.visible and _rotulo_texto(painel, "Custo de energia") != null)
			_clicar(_achar_nome(_cena(), "BotaoFecharComparacao") as Button)
			_etapa = 12
			_espera = 0.4
		12:
			_clicar_texto("VOLTAR")
			_etapa = 13
			_espera = 0.7
		13:
			_ok("loja: VOLTAR leva ao menu", _script().contains("menu.gd"))
			_avancar(3)

## --- Hangar: comparar tropas + força ---
func _estagio_hangar() -> void:
	match _etapa:
		0:
			_clicar_texto("HANGAR")
			_etapa = 1
			_espera = 0.8
		1:
			_ok("hangar: cena do hangar", _script().contains("hangar.gd"))
			_ok("hangar: força vs deck no cartão", _achar_nome(_cena(), "ForcaHangar_soldado") != null)
			_clicar(_achar_nome(_cena(), "BotaoCompararHangar_soldado") as Button)
			_etapa = 2
			_espera = 0.5
		2:
			_clicar(_achar_nome(_cena(), "BotaoCompararHangar_tanque") as Button)
			_etapa = 3
			_espera = 0.6
		3:
			var painel := _achar_nome(_cena(), "PainelComparacaoV21") as PanelContainer
			_ok("hangar: comparação de tropas abriu", painel != null and painel.visible and _rotulo_texto(painel, "COMPARAR TROPAS") != null)
			_foto("hangar-comparando")
			_clicar(_achar_nome(_cena(), "BotaoFecharComparacao") as Button)
			_etapa = 4
			_espera = 0.4
		4:
			_clicar_texto("VOLTAR")
			_etapa = 5
			_espera = 0.7
		5:
			_ok("hangar: VOLTAR leva ao menu", _script().contains("menu.gd"))
			_avancar(4)

## --- Opções: acessibilidade + salvamento seguro ---
func _estagio_opcoes_save() -> void:
	match _etapa:
		0:
			_clicar_texto("OPÇÕES")
			_etapa = 1
			_espera = 0.8
		1:
			_ok("opções: cena de opções", _script().contains("opcoes.gd"))
			_rolar_opcoes()
			_etapa = 2
			_espera = 0.5
		2:
			_ok("opções: 4 botões de acessibilidade", _contar_nome(_cena(), "BotaoAcess_") == 4)
			_ok("opções: exportar/importar save presentes", _achar_nome(_cena(), "BotaoExportarSave") != null and _achar_nome(_cena(), "BotaoImportarSave") != null)
			_foto("opcoes-acessibilidade")
			_clicar(_achar_nome(_cena(), "BotaoAcess_reduzir_tremida") as Button)
			_etapa = 3
			_espera = 0.4
		3:
			_ok("acessibilidade: tremida reduzida ligada (fator 0,25)", jogo.acess_reduzir_tremida and is_equal_approx(jogo.fator_tremida(), 0.25))
			_clicar(_achar_nome(_cena(), "BotaoAcess_reduzir_claroes") as Button)
			_etapa = 4
			_espera = 0.4
		4:
			_ok("acessibilidade: clarões reduzidos ligados (fator 0,3)", jogo.acess_reduzir_claroes and is_equal_approx(jogo.fator_clarao(), 0.3))
			_clicar(_achar_nome(_cena(), "BotaoAcess_alto_contraste") as Button)
			_etapa = 5
			_espera = 0.4
		5:
			_ok("acessibilidade: alto contraste ligado", jogo.acess_alto_contraste)
			_clicar(_achar_nome(_cena(), "BotaoAcess_texto_grande") as Button)
			_etapa = 6
			_espera = 0.5
		6:
			_ok("acessibilidade: texto maior ligado (escala 1,18)", jogo.acess_texto_grande and is_equal_approx(EstiloVisual.escala_texto, 1.18))
			var cfg := ConfigFile.new()
			_ok("acessibilidade: persistida no config", cfg.load("user://airmech3d_config.cfg") == OK and bool(cfg.get_value("acessibilidade", "texto_grande", false)) and bool(cfg.get_value("acessibilidade", "alto_contraste", false)))
			_foto("opcoes-texto-grande")
			_clicar_texto("VOLTAR")
			_etapa = 7
			_espera = 0.7
		7:
			var lista: Array = []
			_botoes(_cena(), lista)
			_ok("acessibilidade: menu com texto maior cabe na tela", _script().contains("menu.gd") and _todos_dentro(lista))
			_clicar_texto("OPÇÕES")
			_etapa = 8
			_espera = 0.8
		8:
			_rolar_opcoes()
			_etapa = 9
			_espera = 0.5
		9:
			# Desliga o texto maior (o resto fica ligado p/ a batalha).
			_clicar(_achar_nome(_cena(), "BotaoAcess_texto_grande") as Button)
			_etapa = 10
			_espera = 0.4
		10:
			_ok("acessibilidade: texto maior desligado (escala 1,0)", not jogo.acess_texto_grande and is_equal_approx(EstiloVisual.escala_texto, 1.0))
			# Save seguro: exporta com 7777 moedas.
			jogo.moedas = 7777
			jogo.salvar_config()
			_clicar(_achar_nome(_cena(), "BotaoExportarSave") as Button)
			_etapa = 11
			_espera = 0.5
		11:
			_ok("save: arquivo exportado existe", FileAccess.file_exists("user://airmech3d_save.txt"))
			var rot := _achar_nome(_cena(), "RotuloSaveV21") as Label
			_ok("save: confirmação da exportação na tela", rot != null and rot.text.contains("exportado"))
			_ok("save: backup rotativo criado", jogo._backups_existentes().size() >= 1)
			jogo.moedas = 1
			_clicar(_achar_nome(_cena(), "BotaoImportarSave") as Button)
			_etapa = 12
			_espera = 0.4
		12:
			var b_imp := _achar_nome(_cena(), "BotaoImportarSave") as Button
			_ok("save: importar pede confirmação (2 cliques)", b_imp != null and b_imp.text.contains("CONFIRMAR") and jogo.moedas == 1)
			_clicar(b_imp)
			_etapa = 13
			_espera = 0.6
		13:
			_ok("save: importação restaurou as 7777 moedas", jogo.moedas == 7777)
			# Arquivo inválido: recusado sem tocar no progresso.
			var arq := FileAccess.open("user://airmech3d_save.txt", FileAccess.WRITE)
			arq.store_string("isto nao e um save do jogo")
			arq.close()
			_clicar(_achar_nome(_cena(), "BotaoImportarSave") as Button)
			_etapa = 14
			_espera = 0.4
		14:
			_clicar(_achar_nome(_cena(), "BotaoImportarSave") as Button)
			_etapa = 15
			_espera = 0.5
		15:
			var rot := _achar_nome(_cena(), "RotuloSaveV21") as Label
			_ok("save: arquivo inválido recusado, progresso intacto", jogo.moedas == 7777 and rot != null and rot.text.contains("recusada"))
			# Recuperação: corrompe principal e .bak; o backup
			# rotativo mais novo tem de salvar o progresso.
			for caminho in ["user://airmech3d_config.cfg", "user://airmech3d_config.cfg.bak"]:
				var f := FileAccess.open(caminho, FileAccess.WRITE)
				f.store_string("@@@ corrompido @@@")
				f.close()
			jogo.moedas = 1
			print("[TESTE] backups antes da recuperação: ", jogo._backups_existentes())
			jogo._carregar_config()
			print("[TESTE] após recuperação: moedas=%d de=%s tremida=%s contraste=%s" % [jogo.moedas, jogo.ultimo_recuperado_de, str(jogo.acess_reduzir_tremida), str(jogo.acess_alto_contraste)])
			_ok("save: recuperação automática do backup rotativo", jogo.moedas == 7777 and jogo.ultimo_recuperado_de.contains("backups"))
			_ok("save: acessibilidade sobreviveu à recuperação", jogo.acess_reduzir_tremida and jogo.acess_alto_contraste)
			jogo.salvar_config()
			_clicar_texto("VOLTAR")
			_etapa = 16
			_espera = 0.7
		16:
			_ok("opções: VOLTAR leva ao menu", _script().contains("menu.gd"))
			_avancar(5)

## --- Batalha: alerta, setas, placar, tremida reduzida ---
func _estagio_batalha_alerta() -> void:
	match _etapa:
		0:
			jogo.estatisticas["partidas"] = 12
			_clicar_texto("JOGAR")
			_etapa = 1
			_espera = 0.7
		1:
			_clicar_texto("BATALHA RÁPIDA  —  MAPA 1")
			_etapa = 2
			_espera = 1.4
		2:
			_ok("batalha: entrou na rápida mapa 1", _bat() != null)
			_clicar_ponto(Vector2(_largura * 0.5, _altura * 0.42))
			_etapa = 3
			_espera = 1.0
		3:
			var bat = _bat()
			# Jogador longe, à direita: a base dele fica fora da vista.
			if bat != null and bat.nave_jogador != null:
				bat.nave_jogador.global_position = Vector3(52, 10, 0)
				bat.nave_jogador.velocity = Vector3.ZERO
				bat.nave_jogador.hp = bat.nave_jogador.hp_max
			# Inimigo colado na base do jogador (x=-60).
			_criar_tropa_teste(1, "tanque", Vector3(-54, 2, 0), true)
			_etapa = 4
			_espera = 1.2
		4:
			var bat = _bat()
			_ok("alerta: base do jogador detectada sob ataque", bat != null and bat.bases_jogador_ameacadas.size() >= 1)
			var rot := _achar_nome(_cena(), "RotuloAlertaBaseV21") as Label
			_ok("alerta: aviso visível no HUD", rot != null and rot.visible and rot.text.contains("SOB ATAQUE"))
			_ok("alerta: som de alerta tocou", sons.historico_tocados.has("alerta"))
			var seta_visivel := false
			for i in range(4):
				var seta := _achar_nome(_cena(), "SetaObjetivoV21_%d" % i) as Label
				if seta != null and seta.visible and seta.text.contains("BASE"):
					seta_visivel = true
			_ok("alerta: seta de borda apontando a base", seta_visivel)
			_foto("batalha-alerta")
			# Placar com vantagem + tremida reduzida.
			jogo.bases_jogador = 2
			jogo.bases_inimigo = 1
			if bat != null:
				bat.tremer_camera(0.8, 0.5)
			_etapa = 5
			_espera = 0.6
		5:
			var bat = _bat()
			_ok("leitura: placar mostra vantagem ▲", _rotulo_texto(_cena(), "BASES  2 x 1  ▲") != null)
			_ok("acessibilidade: tremida reduzida na batalha (força %.2f)" % (bat._tremida_forca if bat != null else -1.0), bat != null and bat._tremida_forca <= 0.21)
			# Carta + transformar continuam funcionando.
			if bat != null and bat.hud._cartoes.size() > 0:
				_clicar(bat.hud._cartoes[0])
			_etapa = 6
			_espera = 0.6
		6:
			var bat = _bat()
			if bat != null:
				_clicar(bat.hud._botao_transformar)
			_etapa = 7
			_espera = 0.5
		7:
			_clicar_texto("PAUSA")
			_etapa = 8
			_espera = 0.7
		8:
			jogo.tempo_partida = 30.0
			_clicar_texto("SAIR PARA O MENU")
			_etapa = 9
			_espera = 0.6
		9:
			_clicar_texto("TEM CERTEZA")
			_etapa = 10
			_espera = 0.9
		10:
			_ok("batalha: pausa/sair volta ao menu", _script().contains("menu.gd"))
			_avancar(6)

## --- Regressão: Boss Rush (barra do chefe), Bandeira, Defesa, campanha ---
func _estagio_regressao() -> void:
	match _etapa:
		0:
			_clicar_texto("JOGAR")
			_etapa = 1
			_espera = 0.7
		1:
			_clicar_texto("BOSS RUSH")
			_etapa = 2
			_espera = 1.4
		2:
			_ok("boss rush: entrou no modo", _bat() != null and jogo.modo == "boss_rush")
			_clicar_ponto(Vector2(_largura * 0.5, _altura * 0.42))
			_etapa = 3
			_espera = 10.5
		3:
			var rot := _achar_nome(_cena(), "RotuloChefe") as Label
			var rot_hp := _achar_nome(_cena(), "RotuloChefeHpV21") as Label
			_ok("boss rush: barra do chefe com nome e HP numérico", rot != null and rot.text.contains("DESTRUIDOR") and rot_hp != null and rot_hp.text.contains("HP") and rot_hp.text.contains("%"))
			_foto("boss-rush-barra-chefe")
			_clicar_texto("PAUSA")
			_etapa = 4
			_espera = 0.7
		4:
			jogo.tempo_partida = 30.0
			_clicar_texto("SAIR PARA O MENU")
			_etapa = 5
			_espera = 0.6
		5:
			_clicar_texto("TEM CERTEZA")
			_etapa = 6
			_espera = 0.9
		6:
			_clicar_texto("JOGAR")
			_etapa = 7
			_espera = 0.7
		7:
			_clicar_texto("CAPTURA A BANDEIRA")
			_etapa = 8
			_espera = 1.4
		8:
			_ok("bandeira: entrou no modo", _bat() != null and jogo.modo == "bandeira")
			_clicar_ponto(Vector2(_largura * 0.5, _altura * 0.42))
			_etapa = 9
			_espera = 1.0
		9:
			var rot := _achar_nome(_cena(), "RotuloBandeiraV16") as Label
			_ok("bandeira: placar visível", rot != null and rot.visible)
			_clicar_texto("PAUSA")
			_etapa = 10
			_espera = 0.7
		10:
			jogo.tempo_partida = 30.0
			_clicar_texto("SAIR PARA O MENU")
			_etapa = 11
			_espera = 0.6
		11:
			_clicar_texto("TEM CERTEZA")
			_etapa = 12
			_espera = 0.9
		12:
			_clicar_texto("JOGAR")
			_etapa = 13
			_espera = 0.7
		13:
			_clicar_texto("DEFESA DA BASE")
			_etapa = 14
			_espera = 1.4
		14:
			_ok("defesa: entrou no modo", _bat() != null and jogo.modo == "defesa")
			_clicar_ponto(Vector2(_largura * 0.5, _altura * 0.42))
			_etapa = 15
			_espera = 2.0
		15:
			var bat = _bat()
			_ok("defesa: onda/preparação ativa", bat != null and (bat.onda_atual >= 1 or bat.em_preparo))
			_clicar_texto("PAUSA")
			_etapa = 16
			_espera = 0.7
		16:
			jogo.tempo_partida = 30.0
			_clicar_texto("SAIR PARA O MENU")
			_etapa = 17
			_espera = 0.6
		17:
			_clicar_texto("TEM CERTEZA")
			_etapa = 18
			_espera = 0.9
		18:
			_clicar_texto("JOGAR")
			_etapa = 19
			_espera = 0.7
		19:
			_clicar_texto("CAMPANHA 1")
			_etapa = 20
			_espera = 0.9
		20:
			_ok("campanha: história abriu", _script().contains("historia.gd"))
			_clicar(_achar_nome(_cena(), "BotaoPular") as Button)
			_etapa = 21
			_espera = 1.4
		21:
			_ok("campanha: PULAR entra na batalha", _bat() != null)
			_clicar_ponto(Vector2(_largura * 0.5, _altura * 0.42))
			_etapa = 22
			_espera = 0.8
		22:
			_clicar_texto("PAUSA")
			_etapa = 23
			_espera = 0.7
		23:
			jogo.tempo_partida = 30.0
			_clicar_texto("SAIR PARA O MENU")
			_etapa = 24
			_espera = 0.6
		24:
			_clicar_texto("TEM CERTEZA")
			_etapa = 25
			_espera = 0.9
		25:
			_ok("regressão: voltou ao menu", _script().contains("menu.gd"))
			_avancar(7)

## --- Fim de partida ---
func _estagio_fim() -> void:
	match _etapa:
		0:
			jogo.modo = "rapida"
			jogo.mapa_id = "mapa1"
			jogo.ultimo_resultado = "vitoria"
			jogo.detalhe_recompensa = ["Vitória: +100 moedas"] as Array[String]
			jogo.detalhe_xp = "+100 pela vitória"
			jogo.moedas_ganhas = 100
			jogo.tempo_partida = 90.0
			jogo.tropas_invocadas = 8
			jogo.xp_ganho_partida = 100
			change_scene_to_file("res://fim.tscn")
			_etapa = 1
			_espera = 0.9
		1:
			_ok("fim: cena de fim abre", _script().contains("fim.gd"))
			_foto("fim")
			_estagio = -1
			_resumo = _finalizar()

func _finalizar() -> String:
	var linhas: Array[String] = []
	linhas.append("[RESULTADO] AirMech 3D v21 %dx%d: %d PASS, %d FAIL, %d fotos" % [_largura, _altura, _pass, _fail, _fotos])
	for l in _log:
		if l.begins_with("[FAIL]"):
			linhas.append(l)
	var texto := "\n".join(linhas)
	print(texto)
	quit(0 if _fail == 0 else 1)
	return texto
