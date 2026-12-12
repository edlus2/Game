## Teste automatizado do AirMech 3D v18 (Godot 4.6, headless Xvfb).
## Cobertura: passada visual de interface — menu recomposto (cartão
## de perfil, JOGAR primário, SAIR em perigo, rodapé v18), hover
## animado com som, modos (dificuldade, painel NOVO NA V18, VOLTAR
## clicável), editor, loja nas 4 abas (selos NOVO/POSSUÍDO/EQUIPADO,
## variantes de compra), hangar (selo NO DECK, nave equipada
## dourada), opções (captura de tecla dourada, restaurar em perigo),
## conquistas (barra de progresso, 22 linhas), estatísticas,
## tutorial, missões, batalha (HUD com carta pronta/cooldown,
## transformar primário, pausa animada, configurações), regressão
## (Boss Rush, Bandeira 1P, campanha com história) e tela de fim.
## Uso: xvfb-run -a Godot --path . --resolution 1152x648 -s
##   res://teste_airmech3d_v18.gd -- --res=1152x648
## Saída: [RESULTADO] e prints *-v18.png em workspace/airmech3d-prints/.
extends SceneTree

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
var _moedas_antes := 0
var _tropas_antes := 0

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
	_estagio = 0
	print("[TESTE] v18 iniciado (config zerada, res=%dx%d)" % [_largura, _altura])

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
		jogo.qualidade = 2
		jogo.aplicar_qualidade()
		var tropas: Array[String] = ["soldado", "tanque", "artilharia", "atirador", "medico"]
		jogo.tropas_possuidas = tropas
		var deck: Array[String] = ["soldado", "tanque", "artilharia"]
		jogo.deck = deck
		var skins: Array[String] = ["padrao"]
		jogo.skins_possuidas = skins
		jogo.skin_equipada = "padrao"
		var naves: Array[String] = ["falcao"]
		jogo.naves_possuidas = naves
		jogo.nave_equipada = "falcao"
		var conquistas: Array[String] = ["primeira_vitoria", "veterano", "explorador"]
		jogo.conquistas_desbloqueadas = conquistas
		jogo.estatisticas = {"partidas": 12, "vitorias": 8, "derrotas": 4, "melhor_onda": 15, "moedas_totais": 5400, "bases_capturadas": 31, "melhor_sequencia": 5}
		_ok("viewport real %dx%d" % [_largura, _altura], root.size == Vector2i(_largura, _altura))
		_ok("dados: 13 naves / 19 tropas / 9 mapas / 17 skins / 22 conquistas", Dados.ORDEM_NAVES.size() == 13 and Dados.ORDEM_TODAS_TROPAS.size() == 19 and Dados.ORDEM_MAPAS.size() == 9 and Dados.ORDEM_SKINS.size() == 17 and Dados.ORDEM_CONQUISTAS.size() == 22)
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
			_estagio_menu_modos_editor()
		2:
			_estagio_loja_hangar()
		3:
			_estagio_telas()
		4:
			_estagio_batalha()
		5:
			_estagio_regressao()
		6:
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

func _mover_mouse(c: Control) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = root.get_final_transform() * c.get_global_rect().get_center()
	root.push_input(ev)

func _tecla(codigo: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = codigo
	ev.pressed = true
	root.push_input(ev)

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
	var caminho := "%s/%s-%dx%d-v18.png" % [_pasta_prints, nome, img.get_width(), img.get_height()]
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
	rolagem.scroll_vertical = maxi(0, rolagem.scroll_vertical + int(delta))

func _variante(b: Button) -> String:
	return String(b.get_meta("variante_ui", "")) if b != null else ""

## --- Menu / modos / editor ---
func _estagio_menu_modos_editor() -> void:
	match _etapa:
		0:
			_ok("menu: cena do menu", _script().contains("menu.gd"))
			_ok("menu: título AIRMECH 3D", _achar_nome(_cena(), "TituloAirMech") != null)
			_ok("menu: cartão de perfil", _achar_nome(_cena(), "CartaoPerfilV18") != null)
			var moedas := _achar_nome(_cena(), "RotuloMoedas") as Label
			_ok("menu: moedas no perfil (30000)", moedas != null and moedas.text.contains("30000"))
			_ok("menu: patente no perfil", _achar_nome(_cena(), "RotuloPatente") != null)
			_ok("menu: barra de XP no perfil", _achar_nome(_cena(), "BarraXpPerfilV18") != null)
			_ok("menu: rodapé v18", _rotulo_texto(_cena(), "v18") != null)
			_ok("menu: JOGAR primário", _variante(_botao_texto(_cena(), "JOGAR")) == "primario")
			_ok("menu: SAIR em perigo", _variante(_botao_texto(_cena(), "SAIR")) == "perigo")
			_ok("menu: painel de missões", _achar_nome(_cena(), "PainelMissoesDiarias") != null)
			_ok("menu: painel de desafio", _achar_nome(_cena(), "PainelDesafioSemanal") != null)
			var lista: Array = []
			_botoes(_cena(), lista)
			_ok("menu: 8 botões dentro da tela", lista.size() == 8 and _todos_dentro(lista))
			_foto("menu-principal")
			_mover_mouse(_botao_texto(_cena(), "LOJA"))
			_etapa = 1
			_espera = 0.4
		1:
			var b_loja := _botao_texto(_cena(), "LOJA")
			_ok("menu: hover anima escala do botão", b_loja != null and b_loja.scale.x > 1.015)
			_ok("menu: som de hover tocou", sons != null and sons.historico_tocados.has("hover"))
			_ok("menu: fade de transição presente", _achar_nome(root, "FadeTransicaoV18") != null)
			_clicar_texto("JOGAR")
			_etapa = 2
			_espera = 0.7
		2:
			_ok("modos: cena de modos", _script().contains("modos.gd"))
			_ok("modos: painel NOVO NA V18", _rotulo_texto(_cena(), "NOVO NA V18") != null)
			var lista: Array = []
			_botoes(_cena(), lista)
			_ok("modos: todos os botões dentro da tela (%d)" % lista.size(), lista.size() == 39 and _todos_dentro(lista))
			_foto("modos")
			_clicar_texto("DIFÍCIL")
			_etapa = 3
			_espera = 0.4
		3:
			_ok("modos: dificuldade mudou para difícil", jogo.dificuldade == "dificil")
			_clicar_texto("NORMAL")
			_etapa = 4
			_espera = 0.4
		4:
			_ok("modos: dificuldade voltou para normal", jogo.dificuldade == "normal")
			_clicar_texto("EDITOR DE MAPA")
			_etapa = 5
			_espera = 0.7
		5:
			_ok("editor: cena do editor", _script().contains("editor.gd"))
			_ok("editor: APAGAR em perigo", _variante(_achar_nome(_cena(), "BotaoApagarDecoracaoV16") as Button) == "perigo")
			_ok("editor: LIMPAR em perigo", _variante(_achar_nome(_cena(), "BotaoLimparDecoracoesV16") as Button) == "perigo")
			_ok("editor: JOGAR primário", _variante(_achar_nome(_cena(), "BotaoJogarEditorV16") as Button) == "primario")
			var lista: Array = []
			_botoes(_cena(), lista)
			_ok("editor: botões dentro da tela", _todos_dentro(lista))
			_foto("editor")
			_clicar_texto("Pedra")
			_etapa = 6
			_espera = 0.4
		6:
			var mapa := _achar_nome(_cena(), "MapaEditorV16") as Control
			_ok("editor: mapa clicável existe", mapa != null)
			_clicar(mapa)
			_etapa = 7
			_espera = 0.5
		7:
			var contagem := _achar_nome(_cena(), "ContagemDecoracoesV16") as Label
			_ok("editor: decoração colocada com clique", contagem != null and not contagem.text.contains("0 /"))
			_clicar(_achar_nome(_cena(), "BotaoVoltarEditorV16") as Button)
			_etapa = 8
			_espera = 0.7
		8:
			_ok("editor: VOLTAR leva aos modos", _script().contains("modos.gd"))
			_clicar_texto("VOLTAR")
			_etapa = 9
			_espera = 0.7
		9:
			_ok("modos: VOLTAR leva ao menu", _script().contains("menu.gd"))
			_avancar(2)

## --- Loja / hangar ---
func _estagio_loja_hangar() -> void:
	match _etapa:
		0:
			_clicar_texto("LOJA")
			_etapa = 1
			_espera = 0.8
		1:
			_ok("loja: cena da loja", _script().contains("loja.gd"))
			_ok("loja: selo EQUIPADO na nave atual", _achar_nome(_cena(), "Selo_EQUIPADO") != null)
			_ok("loja: vitrine 3D presente", _achar_nome(_cena(), "Vitrine3DLojaV15") != null)
			_foto("loja")
			_clicar_texto("SOLDADOS")
			_etapa = 2
			_espera = 0.6
		2:
			_rolar_loja_para("CartaoLoja_tropa_atirador_elite")
			_etapa = 3
			_espera = 0.5
		3:
			var cartao := _achar_nome(_cena(), "CartaoLoja_tropa_atirador_elite")
			_ok("loja: cartão do Atirador de Elite", cartao != null)
			_ok("loja: selo NOVO no Elite", cartao != null and _achar_nome(cartao, "Selo_NOVO") != null)
			var b_comprar := _botao_texto(cartao, "COMPRAR") if cartao != null else null
			_ok("loja: COMPRAR primário", _variante(b_comprar) == "primario")
			_moedas_antes = jogo.moedas
			_clicar(b_comprar)
			_etapa = 4
			_espera = 0.6
		4:
			_ok("loja: compra do Elite descontou moedas", jogo.moedas < _moedas_antes and jogo.tropas_possuidas.has("atirador_elite"))
			var cartao := _achar_nome(_cena(), "CartaoLoja_tropa_atirador_elite")
			_ok("loja: selo virou COMPRADA", cartao != null and _achar_nome(cartao, "Selo_COMPRADA") != null)
			_clicar_texto("SKINS")
			_etapa = 5
			_espera = 0.6
		5:
			_rolar_loja_para("CartaoLoja_skin_fogo")
			_etapa = 6
			_espera = 0.5
		6:
			var cartao := _achar_nome(_cena(), "CartaoLoja_skin_fogo")
			_ok("loja: selo NOVO na skin Fogo", cartao != null and _achar_nome(cartao, "Selo_NOVO") != null)
			_foto("loja-skins")
			_clicar_texto("MELHORIAS")
			_etapa = 7
			_espera = 0.6
		7:
			_ok("loja: selo de nível nas melhorias", _contar_nome(_cena(), "Selo_Nv") >= 1)
			_clicar_texto("VOLTAR")
			_etapa = 8
			_espera = 0.7
		8:
			_ok("loja: VOLTAR leva ao menu", _script().contains("menu.gd"))
			_clicar_texto("HANGAR")
			_etapa = 9
			_espera = 0.8
		9:
			_ok("hangar: cena do hangar", _script().contains("hangar.gd"))
			_ok("hangar: nave equipada dourada", _variante(_achar_nome(_cena(), "BotaoHangarNave_falcao") as Button) == "dourado")
			_ok("hangar: JOGAR primário", _variante(_achar_nome(_cena(), "BotaoJogar") as Button) == "primario")
			_ok("hangar: 3 selos NO DECK", _contar_nome(_cena(), "Selo_NO_DECK") >= 3)
			_foto("hangar")
			_clicar_texto("NO DECK")
			_etapa = 10
			_espera = 0.5
		10:
			_ok("hangar: tirou tropa do deck (2)", jogo.deck.size() == 2)
			_clicar_texto("ADICIONAR")
			_etapa = 11
			_espera = 0.5
		11:
			_ok("hangar: deck de volta a 3", jogo.deck.size() == 3)
			_clicar_texto("VOLTAR")
			_etapa = 12
			_espera = 0.7
		12:
			_ok("hangar: VOLTAR leva ao menu", _script().contains("menu.gd"))
			_avancar(3)

## --- Opções / conquistas / estatísticas / tutorial / missões ---
func _estagio_telas() -> void:
	match _etapa:
		0:
			_clicar_texto("OPÇÕES")
			_etapa = 1
			_espera = 0.8
		1:
			_ok("opções: cena de opções", _script().contains("opcoes.gd"))
			_ok("opções: sliders presentes", _achar_nome(_cena(), "SliderMusica") != null and _achar_nome(_cena(), "SliderEfeitos") != null)
			_ok("opções: RESTAURAR em perigo", _variante(_achar_nome(_cena(), "BotaoRestaurarPadrao") as Button) == "perigo")
			_foto("opcoes")
			_clicar(_achar_nome(_cena(), "Tecla_cima") as Button)
			_etapa = 2
			_espera = 0.4
		2:
			var b := _achar_nome(_cena(), "Tecla_cima") as Button
			_ok("opções: captura de tecla dourada", b != null and b.text.contains("Aperte") and _variante(b) == "dourado")
			_tecla(KEY_T)
			_etapa = 3
			_espera = 0.5
		3:
			var b := _achar_nome(_cena(), "Tecla_cima") as Button
			_ok("opções: tecla remapeada para T", b != null and b.text == "T" and _variante(b) == "secundario")
			_clicar(_achar_nome(_cena(), "BotaoRestaurarPadrao") as Button)
			_etapa = 4
			_espera = 0.5
		4:
			var b := _achar_nome(_cena(), "Tecla_cima") as Button
			_ok("opções: restaurar voltou ao padrão", b != null and b.text != "T")
			_clicar(_achar_nome(_cena(), "BotaoVoltar") as Button)
			_etapa = 5
			_espera = 0.7
		5:
			_ok("opções: VOLTAR leva ao menu", _script().contains("menu.gd"))
			_clicar_texto("CONQUISTAS")
			_etapa = 6
			_espera = 0.8
		6:
			_ok("conquistas: cena de conquistas", _script().contains("conquistas.gd"))
			_ok("conquistas: 22 linhas", _contar_nome(_cena(), "Conquista_") == 22)
			_ok("conquistas: barra de progresso", _achar_nome(_cena(), "BarraConquistasV18") != null)
			var lista: Array = []
			_botoes(_cena(), lista)
			_ok("conquistas: VOLTAR dentro da tela", _todos_dentro(lista))
			_foto("conquistas")
			_clicar_texto("VOLTAR")
			_etapa = 7
			_espera = 0.7
		7:
			_clicar_texto("ESTATÍSTICAS")
			_etapa = 8
			_espera = 0.8
		8:
			_ok("estatísticas: cena e recorde", _script().contains("estatisticas.gd") and _achar_nome(_cena(), "Recorde") != null)
			_foto("estatisticas")
			_clicar_texto("VOLTAR")
			_etapa = 9
			_espera = 0.7
		9:
			_clicar_texto("COMO JOGAR")
			_etapa = 10
			_espera = 0.8
		10:
			_ok("tutorial: cena do tutorial", _script().contains("tutorial.gd"))
			var lista: Array = []
			_botoes(_cena(), lista)
			_ok("tutorial: VOLTAR dentro da tela", _todos_dentro(lista))
			_foto("tutorial")
			_clicar_texto("VOLTAR")
			_etapa = 11
			_espera = 0.7
		11:
			_clicar_texto("JOGAR")
			_etapa = 12
			_espera = 0.7
		12:
			_clicar_texto("MISSÕES DA HISTÓRIA")
			_etapa = 13
			_espera = 0.8
		13:
			_ok("missões: cena de missões", _script().contains("missoes.gd"))
			var lista: Array = []
			_botoes(_cena(), lista)
			_ok("missões: capítulos dentro da tela", lista.size() == 11 and _todos_dentro(lista))
			_foto("missoes")
			_clicar_texto("VOLTAR")
			_etapa = 14
			_espera = 0.7
		14:
			_ok("missões: VOLTAR leva aos modos", _script().contains("modos.gd"))
			_clicar_texto("VOLTAR")
			_etapa = 15
			_espera = 0.7
		15:
			_ok("missões: de volta ao menu", _script().contains("menu.gd"))
			_avancar(4)

## --- Batalha + pausa ---
func _estagio_batalha() -> void:
	match _etapa:
		0:
			_clicar_texto("JOGAR")
			_etapa = 1
			_espera = 0.7
		1:
			_clicar_texto("RÁPIDA")
			_etapa = 2
			_espera = 1.2
		2:
			_ok("batalha: entrou na batalha rápida", _bat() != null)
			_clicar_ponto(Vector2(_largura * 0.5, _altura * 0.42))
			_etapa = 3
			_espera = 1.0
		3:
			var bat = _bat()
			_ok("batalha: HUD presente", bat != null and bat.hud != null)
			_ok("batalha: barra de energia", _achar_nome(_cena(), "BarraEnergiaGradienteV14") != null)
			_ok("batalha: transformar primário", bat != null and _variante(bat.hud._botao_transformar) == "primario")
			_ok("batalha: overlays de recarga nas cartas/poderes", _contar_nome(_cena(), "RecargaV18") >= 6)
			_foto("hud-batalha")
			_tropas_antes = jogo.tropas_invocadas
			if bat != null and bat.hud._cartoes.size() > 0:
				_clicar(bat.hud._cartoes[0])
			_etapa = 4
			_espera = 0.8
		4:
			_ok("batalha: carta invocou tropa", jogo.tropas_invocadas > _tropas_antes)
			var bat = _bat()
			if bat != null:
				_clicar(bat.hud._botao_transformar)
			_etapa = 5
			_espera = 1.4
		5:
			var bat = _bat()
			_ok("batalha: transformou em mech", bat != null and bat.nave_jogador != null and bat.nave_jogador.modo == "mech")
			_clicar_texto("PAUSA")
			_etapa = 6
			_espera = 0.7
		6:
			_ok("pausa: jogo pausado", paused)
			_ok("pausa: CONTINUAR primário", _variante(_botao_texto(_cena(), "CONTINUAR")) == "primario")
			_ok("pausa: SAIR em perigo", _variante(_botao_texto(_cena(), "SAIR PARA O MENU")) == "perigo")
			_foto("pausa")
			_clicar_texto("CONFIGURAÇÕES")
			_etapa = 7
			_espera = 0.6
		7:
			var b_fechar := _botao_texto(_cena(), "FECHAR")
			_ok("pausa: configurações abriram", b_fechar != null and b_fechar.is_visible_in_tree())
			_ok("pausa: FECHAR primário", _variante(b_fechar) == "primario")
			_clicar(b_fechar)
			_etapa = 8
			_espera = 0.5
		8:
			_clicar_texto("CONTINUAR")
			_etapa = 9
			_espera = 0.7
		9:
			_ok("pausa: CONTINUAR despausou", not paused)
			_clicar_texto("PAUSA")
			_etapa = 10
			_espera = 0.7
		10:
			_clicar_texto("SAIR PARA O MENU")
			_etapa = 11
			_espera = 0.8
		11:
			_ok("batalha: saiu para o menu", _script().contains("menu.gd") and not paused)
			_avancar(5)

## --- Regressão: Boss Rush, Bandeira, campanha/história ---
func _estagio_regressao() -> void:
	match _etapa:
		0:
			_clicar_texto("JOGAR")
			_etapa = 1
			_espera = 0.7
		1:
			_clicar_texto("BOSS RUSH")
			_etapa = 2
			_espera = 1.2
		2:
			_ok("boss rush: entrou no modo", _bat() != null and jogo.modo == "boss_rush")
			_clicar_ponto(Vector2(_largura * 0.5, _altura * 0.42))
			_etapa = 3
			_espera = 1.2
		3:
			var rot := _achar_nome(_cena(), "RotuloChefe") as Label
			_ok("boss rush: barra/nome do chefe no HUD", rot != null)
			_foto("boss-rush")
			_clicar_texto("PAUSA")
			_etapa = 4
			_espera = 0.7
		4:
			_clicar_texto("SAIR PARA O MENU")
			_etapa = 5
			_espera = 0.8
		5:
			_clicar_texto("JOGAR")
			_etapa = 6
			_espera = 0.7
		6:
			_clicar_texto("CAPTURA A BANDEIRA")
			_etapa = 7
			_espera = 1.2
		7:
			_ok("bandeira: entrou no modo", _bat() != null and jogo.modo == "bandeira")
			_clicar_ponto(Vector2(_largura * 0.5, _altura * 0.42))
			_etapa = 8
			_espera = 1.0
		8:
			var rot := _achar_nome(_cena(), "RotuloBandeiraV16") as Label
			_ok("bandeira: placar visível no HUD", rot != null and rot.visible)
			_foto("bandeira")
			_clicar_texto("PAUSA")
			_etapa = 9
			_espera = 0.7
		9:
			_clicar_texto("SAIR PARA O MENU")
			_etapa = 10
			_espera = 0.8
		10:
			_clicar_texto("JOGAR")
			_etapa = 11
			_espera = 0.7
		11:
			_clicar_texto("CAMPANHA 1")
			_etapa = 12
			_espera = 0.9
		12:
			_ok("história: cena de história da campanha", _script().contains("historia.gd"))
			_ok("história: CONTINUAR primário", _variante(_achar_nome(_cena(), "BotaoProximo") as Button) == "primario")
			_foto("historia")
			_clicar(_achar_nome(_cena(), "BotaoPular") as Button)
			_etapa = 13
			_espera = 1.2
		13:
			_ok("história: PULAR entra na batalha", _bat() != null)
			_clicar_ponto(Vector2(_largura * 0.5, _altura * 0.42))
			_etapa = 14
			_espera = 0.8
		14:
			_clicar_texto("PAUSA")
			_etapa = 15
			_espera = 0.7
		15:
			_clicar_texto("SAIR PARA O MENU")
			_etapa = 16
			_espera = 0.8
		16:
			_ok("regressão: de volta ao menu", _script().contains("menu.gd"))
			_avancar(6)

## --- Tela de fim ---
func _estagio_fim() -> void:
	match _etapa:
		0:
			jogo.modo = "rapida"
			jogo.ultimo_resultado = "vitoria"
			jogo.moedas_ganhas = 100
			jogo.tempo_partida = 125.0
			jogo.tropas_invocadas = 12
			jogo.bases_jogador = 2
			jogo.bases_inimigo = 0
			jogo.xp_ganho_partida = 50
			change_scene_to_file("res://fim.tscn")
			_etapa = 1
			_espera = 1.4
		1:
			_ok("fim: cena de fim de partida", _script().contains("fim.gd"))
			_ok("fim: título VITÓRIA", _rotulo_texto(_cena(), "VITÓRIA") != null)
			_ok("fim: JOGAR NOVAMENTE primário", _variante(_botao_texto(_cena(), "JOGAR NOVAMENTE")) == "primario")
			var lista: Array = []
			_botoes(_cena(), lista)
			_ok("fim: botões dentro da tela", _todos_dentro(lista))
			_foto("fim-de-partida")
			_clicar_texto("MENU PRINCIPAL")
			_etapa = 2
			_espera = 0.9
		2:
			_ok("fim: MENU PRINCIPAL volta ao menu", _script().contains("menu.gd"))
			var fade := _achar_nome(root, "FadeTransicaoV18") as ColorRect
			_ok("transição: fade terminou transparente", fade != null and fade.color.a < 0.05)
			_estagio = -1
			_resumo = _finalizar()

func _finalizar() -> String:
	var linhas: Array[String] = []
	linhas.append("[RESULTADO] AirMech 3D v18 %dx%d: %d PASS, %d FAIL, %d fotos" % [_largura, _altura, _pass, _fail, _fotos])
	for l in _log:
		if l.begins_with("[FAIL]"):
			linhas.append(l)
	var texto := "\n".join(linhas)
	print(texto)
	quit(0 if _fail == 0 else 1)
	return texto
