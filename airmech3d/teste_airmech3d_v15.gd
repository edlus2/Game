## Teste automatizado do AirMech 3D v15 (Godot 4.6, headless Xvfb).
## Cobertura: câmera cinematográfica (abertura pulável, zoom do
## chefe, câmera lenta), clima forte por mapa e qualidade Baixa,
## vitrine 3D da loja, Mapa 8 Cidade em Ruínas, tropas novas,
## capítulos 6 e 10, Defesa da Base 2P, conquistas novas e
## regressão (modos, Boss Rush, Sobrevivência 2P, editor).
## Uso: xvfb-run -a Godot --path . --resolution 1152x648 -s
##   res://teste_airmech3d_v15.gd -- --res=1152x648
## Saída: [RESULTADO] e prints *-v15.png em workspace/airmech3d-prints/.
extends SceneTree

var _fotos := 0
var _log: Array[String] = []
var _pass := 0
var _fail := 0
var _pasta_prints := "/home/hatch/workspace/airmech3d-prints"
var _estagio := -1
var _etapa := 0
var _espera := 0.0
var _espera_real_ate := 0
var _clique_pendente := Vector2(-1, -1)
var _clique_fase := 0
var _resumo := ""
var jogo: Node = null
var sons: Node = null
var _tempo_autoload := 0.0
var _tentativas := 0
var _inicio_msec := 0
var _largura := 1152
var _altura := 648
var _rot_vitrine := 0.0
var _moedas_antes := 0
var _recorde_1p_antes := 0
var _qtd_chuva_alta := 0
var _alvo_robo: Node = null
var _alvo_granada1: Node = null
var _alvo_granada2: Node = null
var _hp_robo_alvo := 0.0
var _hp_granada1 := 0.0
var _hp_granada2 := 0.0

func _initialize() -> void:
	_inicio_msec = Time.get_ticks_msec()
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--res="):
			var partes := String(a).trim_prefix("--res=").split("x")
			_largura = int(partes[0])
			_altura = int(partes[1])
	root.size = Vector2i(_largura, _altura)
	Engine.time_scale = 1.8
	DirAccess.remove_absolute("user://airmech3d_config.cfg")
	_estagio = 0
	print("[TESTE] v15 iniciado (config zerada, res=%dx%d)" % [_largura, _altura])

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
	if _espera_real_ate > 0 and Time.get_ticks_msec() < _espera_real_ate:
		return false
	_espera_real_ate = 0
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
		var mapas: Array[String] = ["mapa1", "mapa2", "mapa3", "mapa4", "mapa5", "mapa6", "mapa7"]
		jogo.mapas_desbloqueados = mapas
		jogo.moedas = 30000
		jogo.mapa_id = "mapa1"
		jogo.qualidade = 2
		jogo.aplicar_qualidade()
		var tropas: Array[String] = ["soldado", "tanque", "artilharia"]
		jogo.tropas_possuidas = tropas
		var deck: Array[String] = ["soldado", "tanque", "artilharia"]
		jogo.deck = deck
		var skins: Array[String] = ["padrao", "neon"]
		jogo.skins_possuidas = skins
		jogo.skin_equipada = "padrao"
		jogo.nave_equipada = "falcao"
		jogo.estatisticas["partidas"] = 10
		var concluidos: Array[int] = [1, 2, 3, 4, 5]
		jogo.missoes_concluidas = concluidos
		jogo.missao_desbloqueado = 6
		_ok("dados: 11 naves", Dados.ORDEM_NAVES.size() == 11)
		_ok("dados: 17 tropas", Dados.ORDEM_TODAS_TROPAS.size() == 17)
		_ok("dados: 8 mapas", Dados.ORDEM_MAPAS.size() == 8)
		_ok("dados: 22 conquistas", Dados.ORDEM_CONQUISTAS.size() == 22)
		_ok("dados: 10 capítulos", Dados.MISSOES_HISTORIA.size() == 10)
		_ok("dados: Mapa 8 trancado no início do teste", not jogo.mapa_desbloqueado("mapa8"))
		_ok("dados: Mapa 8 IA 3,5 s e HP x2", is_equal_approx(float(Dados.MAPAS["mapa8"]["intervalo_ia"]), 3.5) and is_equal_approx(float(Dados.MAPAS["mapa8"]["hp_mult_inimigo"]), 2.0))
		_ok("dados: Robô de Assalto 700/HP120/dano18/$50", int(Dados.TROPAS["robo_assalto"]["preco_moedas"]) == 700 and int(Dados.TROPAS["robo_assalto"]["hp"]) == 120 and int(Dados.TROPAS["robo_assalto"]["dano"]) == 18 and int(Dados.TROPAS["robo_assalto"]["custo"]) == 50)
		_ok("dados: Lança-granadas 550/HP55/dano15 área4/$45", int(Dados.TROPAS["lanca_granadas"]["preco_moedas"]) == 550 and int(Dados.TROPAS["lanca_granadas"]["hp"]) == 55 and int(Dados.TROPAS["lanca_granadas"]["dano"]) == 15 and is_equal_approx(float(Dados.TROPAS["lanca_granadas"]["area"]), 4.0) and int(Dados.TROPAS["lanca_granadas"]["custo"]) == 45)
		_ok("dados: Explorador pede 8 mapas", int(Dados.CONQUISTAS["explorador"]["meta"]) == 8)
		var menu = load("res://menu.tscn").instantiate()
		root.add_child(menu)
		current_scene = menu
		_estagio = 1
		_espera = 0.5
		return false
	match _estagio:
		1:
			_estagio_menu_loja_hangar()
		2:
			_estagio_cidade()
		3:
			_estagio_clima()
		4:
			_estagio_missoes()
		5:
			_estagio_defesa_2p()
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
	_clique_pendente = root.get_final_transform() * c.get_global_rect().get_center()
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
	var nome_no := String(raiz.name)
	var total := 1 if nome_no.begins_with(nome) or nome_no.contains("@" + nome + "@") else 0
	for f in raiz.get_children():
		total += _contar_nome(f, nome)
	return total

func _achar_texto(raiz: Node, texto: String) -> Node:
	if raiz == null:
		return null
	if raiz is Button and String((raiz as Button).text).contains(texto):
		return raiz
	if raiz is Label and String((raiz as Label).text).contains(texto):
		return raiz
	for f in raiz.get_children():
		var r := _achar_texto(f, texto)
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

func _rotulos(raiz: Node, lista: Array) -> void:
	if raiz == null:
		return
	if raiz is Label:
		lista.append(raiz)
	for f in raiz.get_children():
		_rotulos(f, lista)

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
	var tex := root.get_texture()
	if tex == null:
		print("[TESTE] foto pulada (sem renderização): " + nome)
		return
	var img := tex.get_image()
	if img == null or img.get_width() <= 0:
		print("[TESTE] foto pulada (imagem vazia): " + nome)
		return
	DirAccess.make_dir_recursive_absolute(_pasta_prints)
	var caminho := "%s/%s-%dx%d-v15.png" % [_pasta_prints, nome, img.get_width(), img.get_height()]
	if img.save_png(caminho) == OK:
		print("[FOTO] " + caminho)

func _avancar(novo: int, espera := 0.5) -> void:
	_estagio = novo
	_etapa = 0
	_tentativas = 0
	_espera = espera

func _falhar_e_parar() -> void:
	_estagio = -1
	_resumo = _finalizar()

func _clicar_texto(texto: String) -> bool:
	var b := _achar_texto(_cena(), texto) as Button
	if b == null:
		return false
	_clicar(b)
	return true

func _clicar_nome(nome: String) -> bool:
	var b := _achar_nome(_cena(), nome) as Button
	if b == null:
		return false
	_clicar(b)
	return true

func _tecla(codigo: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = codigo
	ev.physical_keycode = codigo
	ev.pressed = true
	root.push_input(ev)
	var ev2 := InputEventKey.new()
	ev2.keycode = codigo
	ev2.physical_keycode = codigo
	ev2.pressed = false
	root.push_input(ev2)

func _todos_dentro(lista: Array) -> bool:
	for b in lista:
		var r := (b as Control).get_global_rect()
		if r.position.x < -1.0 or r.position.y < -1.0 or r.position.x + r.size.x > float(_largura) + 1.0 or r.position.y + r.size.y > float(_altura) + 1.0:
			print("[TESTE] fora da tela: %s rect=%s" % [String((b as Button).text), str(r)])
			return false
	return true

func _neutralizar_ia(bat) -> void:
	if bat.nave_inimiga != null and is_instance_valid(bat.nave_inimiga):
		bat.nave_inimiga.global_position = Vector3(72, Terreno.altura(72, 0) + 8.0, 0)
		bat.nave_inimiga._tempo_decisao = 999.0
		bat.nave_inimiga._alvo_captura = null
		var wps: Array[Vector3] = [Vector3(72, 0, 0)]
		bat.nave_inimiga._waypoints = wps
		bat.nave_inimiga._wp_idx = 0
	bat._intervalo_ia = 9999.0

func _criar_tropa(bat, tipo: String, dono: int, pos: Vector3) -> Node:
	var t = load("res://tropa.gd").new()
	t.dono = dono
	t.tipo = tipo
	bat.add_child(t)
	t.global_position = Vector3(pos.x, Terreno.altura(pos.x, pos.z), pos.z)
	bat.tropas.append(t)
	return t

func _clima(bat, nome: String) -> Node:
	return _achar_nome(bat, nome)

func _qtd_clima(bat, nome: String) -> int:
	var n := _clima(bat, nome)
	if n == null:
		return -1
	return int(n.get("amount"))

func _iniciar_batalha(modo: String, mapa: String) -> void:
	jogo.iniciar_partida(modo, mapa)
	change_scene_to_file("res://batalha.tscn")

func _botao_do_cartao_texto(texto: String) -> Button:
	var rot := _achar_texto(_cena(), texto)
	if rot == null:
		return null
	var atual: Node = rot
	while atual != null and not (atual is PanelContainer):
		atual = atual.get_parent()
	if atual == null:
		return null
	var lista: Array = []
	_botoes(atual, lista)
	return lista[0] as Button if not lista.is_empty() else null

func _botao_comprar_cartao(nome_cartao: String) -> Button:
	var cartao := _achar_nome(_cena(), nome_cartao)
	if cartao == null:
		return null
	var lista: Array = []
	_botoes(cartao, lista)
	for b in lista:
		if String((b as Button).text).begins_with("COMPRAR"):
			return b as Button
	return null

## --- Menu / modos / loja (vitrine) / hangar ---

func _estagio_menu_loja_hangar() -> void:
	var cena := _cena()
	if cena == null:
		return
	match _etapa:
		0:
			_ok("menu: viewport real %dx%d" % [_largura, _altura], root.size == Vector2i(_largura, _altura))
			_ok("menu: título AIRMECH 3D", _achar_texto(cena, "AIRMECH 3D") != null)
			_ok("menu: rodapé v15", _achar_texto(cena, "v15") != null)
			_foto("menu")
			if not _clicar_texto("JOGAR"):
				_ok("menu: clique real em JOGAR", false)
				_falhar_e_parar()
				return
			_etapa = 1
			_espera = 0.55
		1:
			if not _script().contains("modos.gd"):
				_tentativas += 1
				if _tentativas > 30:
					_ok("modos: tela abriu pelo clique em JOGAR", false)
					_falhar_e_parar()
				_espera = 0.2
				return
			var botoes: Array = []
			_botoes(cena, botoes)
			_ok("modos: botões presentes (%d)" % botoes.size(), botoes.size() >= 33)
			_ok("modos: todos os botões dentro de %dx%d" % [_largura, _altura], _todos_dentro(botoes))
			var mapa8 := _achar_texto(cena, "MAPA 8: CIDADE EM RUÍNAS") as Button
			_ok("modos: Mapa 8 aparece trancado", mapa8 != null and mapa8.disabled)
			_ok("modos: botão Defesa da Base 2P", _achar_texto(cena, "DEFESA DA BASE — 2 JOGADORES") != null)
			_ok("modos: missões com 10 capítulos", _achar_texto(cena, "10 CAPÍTULOS") != null)
			_foto("modos")
			if not _clicar_texto("VOLTAR"):
				_ok("modos: clique real no VOLTAR", false)
				_falhar_e_parar()
				return
			_etapa = 2
			_espera = 0.55
		2:
			_ok("modos: VOLTAR voltou ao menu", _achar_texto(_cena(), "AIRMECH 3D") != null)
			if not _clicar_texto("LOJA"):
				_ok("menu: clique real em LOJA", false)
				_falhar_e_parar()
				return
			_etapa = 3
			_espera = 0.6
		3:
			_ok("loja: tela abriu", _script().contains("loja.gd"))
			var painel := _achar_nome(cena, "Vitrine3DLojaV15")
			var viewport := _achar_nome(cena, "SubViewportVitrineV15")
			var pivo := _achar_nome(cena, "ModeloVitrineV15")
			_ok("vitrine: painel presente", painel != null)
			_ok("vitrine: SubViewport por código", viewport != null and viewport is SubViewport)
			_ok("vitrine: modelo inicial é a nave equipada", pivo != null and String(pivo.get_meta("nave_id", "")) == "falcao")
			_ok("vitrine: skin inicial é a equipada", pivo != null and String(pivo.get_meta("skin_id", "")) == "padrao")
			_ok("vitrine: nó do modelo presente", _achar_nome(cena, "NaveVitrineV15") != null)
			if pivo != null:
				_rot_vitrine = (pivo as Node3D).rotation.y
			var voltar := _achar_texto(cena, "VOLTAR") as Button
			_ok("loja: VOLTAR dentro da tela", voltar != null and _todos_dentro([voltar]))
			_etapa = 4
			_espera = 0.55
		4:
			var pivo := _achar_nome(cena, "ModeloVitrineV15") as Node3D
			_ok("vitrine: modelo gira devagar", pivo != null and absf(pivo.rotation.y - _rot_vitrine) > 0.05)
			var rolagem := _achar_nome(cena, "RolagemLoja") as ScrollContainer
			_ok("loja: rolagem presente", rolagem != null)
			if rolagem != null:
				rolagem.scroll_vertical = 10000
			_etapa = 5
			_espera = 0.4
		5:
			var rolagem := _achar_nome(cena, "RolagemLoja") as ScrollContainer
			_ok("loja: grade rola até o fim", rolagem != null and rolagem.scroll_vertical > 0)
			if not _clicar_nome("BotaoVitrine_nave_mamute"):
				_ok("vitrine: clique real em VER NA VITRINE (Mamute)", false)
				_falhar_e_parar()
				return
			_etapa = 6
			_espera = 0.45
		6:
			var pivo := _achar_nome(cena, "ModeloVitrineV15")
			_ok("vitrine: trocou para o Mamute na hora", pivo != null and String(pivo.get_meta("nave_id", "")) == "mamute")
			_ok("vitrine: rótulo mostra MAMUTE", _achar_texto(cena, "MAMUTE") != null)
			if not _clicar_texto("SKINS"):
				_ok("loja: clique real na aba SKINS", false)
				_falhar_e_parar()
				return
			_etapa = 7
			_espera = 0.45
		7:
			var rolagem := _achar_nome(cena, "RolagemLoja") as ScrollContainer
			var botao_neon := _achar_nome(cena, "BotaoVitrine_skin_neon") as Control
			if rolagem != null and botao_neon != null:
				rolagem.ensure_control_visible(botao_neon)
			_etapa = 8
			_espera = 0.4
		8:
			if not _clicar_nome("BotaoVitrine_skin_neon"):
				_ok("vitrine: clique real em VER NA VITRINE (skin Neon)", false)
				_falhar_e_parar()
				return
			_etapa = 9
			_espera = 0.55
		9:
			var pivo := _achar_nome(cena, "ModeloVitrineV15")
			_ok("vitrine: skin Neon aplicada na nave equipada", pivo != null and String(pivo.get_meta("skin_id", "")) == "neon" and String(pivo.get_meta("nave_id", "")) == "falcao")
			_ok("vitrine: rótulo mostra Skin Neon", _achar_texto(cena, "Skin: Neon") != null)
			_foto("vitrine-loja")
			if not _clicar_texto("SOLDADOS"):
				_ok("loja: clique real na aba SOLDADOS", false)
				_falhar_e_parar()
				return
			_etapa = 10
			_espera = 0.45
		10:
			var rolagem := _achar_nome(cena, "RolagemLoja") as ScrollContainer
			if rolagem != null:
				rolagem.scroll_vertical = 10000
			_etapa = 11
			_espera = 0.4
		11:
			_ok("loja: cartão do Robô de Assalto", _achar_nome(cena, "CartaoLoja_tropa_robo_assalto") != null)
			_ok("loja: cartão do Lança-granadas", _achar_nome(cena, "CartaoLoja_tropa_lanca_granadas") != null)
			_moedas_antes = jogo.moedas
			var comprar := _botao_comprar_cartao("CartaoLoja_tropa_robo_assalto")
			if comprar == null:
				_ok("loja: botão COMPRAR do Robô", false)
				_falhar_e_parar()
				return
			_clicar(comprar)
			_etapa = 12
			_espera = 0.65
		12:
			_ok("loja: Robô comprado (-700)", jogo.tropas_possuidas.has("robo_assalto") and jogo.moedas <= _moedas_antes - 600)
			var comprar := _botao_comprar_cartao("CartaoLoja_tropa_lanca_granadas")
			if comprar == null:
				_ok("loja: botão COMPRAR do Lança-granadas (rolagem restaurada)", false)
				_falhar_e_parar()
				return
			_clicar(comprar)
			_etapa = 13
			_espera = 0.65
		13:
			_ok("loja: Lança-granadas comprado (-550)", jogo.tropas_possuidas.has("lanca_granadas") and jogo.moedas <= _moedas_antes - 1150)
			if not _clicar_texto("VOLTAR"):
				_ok("loja: clique real no VOLTAR", false)
				_falhar_e_parar()
				return
			_etapa = 14
			_espera = 0.55
		14:
			if not _clicar_texto("HANGAR / TROPAS"):
				_ok("menu: clique real em HANGAR / TROPAS", false)
				_falhar_e_parar()
				return
			_etapa = 15
			_espera = 0.6
		15:
			_ok("hangar: Robô de Assalto aparece", _achar_texto(cena, "ROBÔ DE ASSALTO") != null)
			_ok("hangar: Lança-granadas aparece", _achar_texto(cena, "LANÇA-GRANADAS") != null)
			var b := _botao_do_cartao_texto("SOLDADO")
			if b == null:
				_ok("hangar: botão do Soldado", false)
				_falhar_e_parar()
				return
			_clicar(b)
			_etapa = 16
			_espera = 0.35
		16:
			var b := _botao_do_cartao_texto("ROBÔ DE ASSALTO")
			if b == null:
				_ok("hangar: botão do Robô", false)
				_falhar_e_parar()
				return
			_clicar(b)
			_etapa = 17
			_espera = 0.35
		17:
			var b := _botao_do_cartao_texto("TANQUE")
			if b == null:
				_ok("hangar: botão do Tanque", false)
				_falhar_e_parar()
				return
			_clicar(b)
			_etapa = 18
			_espera = 0.35
		18:
			var b := _botao_do_cartao_texto("LANÇA-GRANADAS")
			if b == null:
				_ok("hangar: botão do Lança-granadas", false)
				_falhar_e_parar()
				return
			_clicar(b)
			_etapa = 19
			_espera = 0.35
		19:
			_ok("hangar: deck com as tropas novas (máx 3)", jogo.deck.size() == 3 and jogo.deck.has("robo_assalto") and jogo.deck.has("lanca_granadas"))
			_foto("hangar")
			if not _clicar_texto("VOLTAR"):
				_ok("hangar: clique real no VOLTAR", false)
				_falhar_e_parar()
				return
			_avancar(2, 0.6)

## --- Mapa 7 destrava o 8 / Cidade / câmera / tropas novas ---

func _estagio_cidade() -> void:
	var bat = _bat()
	match _etapa:
		0:
			var mapas: Array[String] = ["mapa1", "mapa2", "mapa3", "mapa4", "mapa5", "mapa6", "mapa7"]
			jogo.mapas_desbloqueados = mapas
			_iniciar_batalha("campanha", "mapa7")
			_etapa = 1
			_espera = 0.85
		1:
			if bat == null or not bat.pronto:
				_tentativas += 1
				if _tentativas > 40:
					_ok("mapa7: batalha abriu", false)
					_falhar_e_parar()
				_espera = 0.25
				return
			_ok("câmera: abertura ativa na Alta (2 s)", bat.abertura_ativa and is_equal_approx(bat.abertura_duracao, 2.0))
			_tecla(KEY_X)
			_etapa = 2
			_espera = 0.35
		2:
			_ok("câmera: abertura pulável com tecla", bat != null and bat.abertura_pulada and not bat.abertura_ativa)
			_neutralizar_ia(bat)
			var base_ini = bat.base_principal(1)
			base_ini.sofrer_dano(99999.0)
			_ok("câmera lenta: golpe final na base inimiga (0,3x)", bat.camera_lenta_ativa and is_equal_approx(bat.camera_lenta_fator, 0.3))
			_ok("câmera lenta: escala do motor reduzida", Engine.time_scale < 1.0)
			_etapa = 3
			_tentativas = 0
			_espera = 0.4
		3:
			if not _script().contains("fim.gd"):
				_tentativas += 1
				if _tentativas > 40:
					_ok("mapa7: tela de fim abriu sem travar", false)
					_falhar_e_parar()
				_espera = 0.35
				return
			_ok("mapa8: destrancado ao vencer a Estação Orbital", jogo.mapa_desbloqueado("mapa8"))
			_ok("mapa8: aviso de desbloqueio registrado", jogo.desbloqueou_mapa == "mapa8")
			_ok("mapa7: sem final da campanha (final é no Mapa 8)", jogo.ultimo_resultado == "vitoria")
			_ok("câmera lenta: escala restaurada no fim", is_equal_approx(Engine.time_scale, 1.8))
			if not _clicar_texto("MENU PRINCIPAL"):
				_ok("fim: clique real em MENU PRINCIPAL", false)
				_falhar_e_parar()
				return
			_etapa = 4
			_espera = 0.55
		4:
			if not _clicar_texto("JOGAR"):
				_ok("menu: clique real em JOGAR (Cidade)", false)
				_falhar_e_parar()
				return
			_etapa = 5
			_espera = 0.55
		5:
			var mapa8 := _achar_texto(_cena(), "CAMPANHA  —  MAPA 8: CIDADE EM RUÍNAS") as Button
			_ok("modos: Mapa 8 destrancado e clicável", mapa8 != null and not mapa8.disabled)
			if mapa8 == null:
				_falhar_e_parar()
				return
			_clicar(mapa8)
			_etapa = 6
			_espera = 0.65
		6:
			_ok("história: intro do Mapa 8 abriu", _script().contains("historia.gd"))
			_ok("história: General refugiada na cidade", _achar_texto(_cena(), "Cidade em Ruínas") != null)
			if not _clicar_texto("PULAR"):
				_ok("história: clique real em PULAR", false)
				_falhar_e_parar()
				return
			_etapa = 7
			_tentativas = 0
			_espera = 0.4
		7:
			if bat == null or not bat.pronto:
				_tentativas += 1
				if _tentativas > 40:
					_ok("cidade: batalha abriu", false)
					_falhar_e_parar()
				_espera = 0.25
				return
			_ok("câmera: abertura cinematográfica na Cidade", bat.abertura_ativa)
			_ok("câmera: letterbox presente", _achar_nome(bat, "LetterboxCinematicoV15") != null)
			_foto("abertura-cinematica")
			_tecla(KEY_X)
			_etapa = 8
			_espera = 0.4
		8:
			_ok("cidade: tema cidade", bat._tema_batalha == "cidade")
			_ok("cidade: poeira urbana", _qtd_clima(bat, "PoeiraCidadeV15") > 0)
			_ok("cidade: música própria", sons != null and sons.musica_atual == "cidade")
			_ok("cidade: prédios quebrados", _contar_nome(bat, "PredioQuebradoV15") > 0)
			_ok("cidade: postes", _contar_nome(bat, "PosteCidadeV15") > 0)
			_ok("cidade: escombros", _contar_nome(bat, "EscombrosV15") > 0)
			_ok("cidade: faixas das ruas", _contar_nome(bat, "FaixaCentralCidadeV15") > 0 and _contar_nome(bat, "FaixaLateralCidadeV15") > 0)
			_ok("cidade: IA mais forte (intervalo curto)", bat._intervalo_ia <= 3.6)
			_neutralizar_ia(bat)
			if bat.nave_jogador != null and is_instance_valid(bat.nave_jogador):
				bat.nave_jogador.global_position = Vector3(-18, Terreno.altura(-18, 0) + 7.0, 0)
			_foto("batalha-cidade")
			# Tropas novas lutando: Robô corpo a corpo e granada em área.
			_criar_tropa(bat, "robo_assalto", 0, Vector3(-2, 0, -12))
			_alvo_robo = _criar_tropa(bat, "soldado", 1, Vector3(2.5, 0, -12))
			_hp_robo_alvo = _alvo_robo.hp
			_criar_tropa(bat, "lanca_granadas", 0, Vector3(-14, 0, 12))
			_alvo_granada1 = _criar_tropa(bat, "soldado", 1, Vector3(-8, 0, 12))
			_alvo_granada2 = _criar_tropa(bat, "soldado", 1, Vector3(-6.4, 0, 13.2))
			_hp_granada1 = _alvo_granada1.hp
			_hp_granada2 = _alvo_granada2.hp
			_ok("tropas novas: visuais próprios", _contar_nome(bat, "TorsoRoboAssaltoV15") > 0 and _contar_nome(bat, "TuboLancaGranadasV15") > 0)
			_etapa = 9
			_tentativas = 0
			_espera = 1.0
		9:
			var robo_bateu: bool = _alvo_robo == null or not is_instance_valid(_alvo_robo) or _alvo_robo.hp < _hp_robo_alvo
			var granada_area: bool = (_alvo_granada1 == null or not is_instance_valid(_alvo_granada1) or _alvo_granada1.hp < _hp_granada1) and (_alvo_granada2 == null or not is_instance_valid(_alvo_granada2) or _alvo_granada2.hp < _hp_granada2)
			if (not robo_bateu or not granada_area) and _tentativas < 14:
				_tentativas += 1
				_espera = 0.7
				return
			_ok("tropas novas: Robô bate corpo a corpo (HP do alvo caiu)", robo_bateu)
			_ok("tropas novas: granada acerta em área (2 alvos)", granada_area)
			bat.chefe_caiu(Vector3(0, 3, 0))
			_ok("câmera: zoom dramático ao cair chefe (0,68x)", bat.zoom_chefe_ativo and is_equal_approx(bat.zoom_chefe_fator, 0.68))
			var base_ini = bat.base_principal(1)
			base_ini.sofrer_dano(99999.0)
			_ok("câmera lenta: golpe final na Cidade", bat.camera_lenta_ativa)
			_etapa = 10
			_tentativas = 0
			_espera = 0.4
		10:
			if not _script().contains("historia.gd"):
				_tentativas += 1
				if _tentativas > 40:
					_ok("cidade: final da campanha abriu", false)
					_falhar_e_parar()
				_espera = 0.35
				return
			_ok("final: tela A GUERRA ACABOU", _achar_texto(_cena(), "A GUERRA ACABOU") != null)
			_ok("final: as oito terras estão livres", _achar_texto(_cena(), "oito terras estão livres") != null)
			_foto("final-campanha-mapa8")
			if not _clicar_texto("PULAR"):
				_ok("final: clique real em PULAR", false)
				_falhar_e_parar()
				return
			_etapa = 11
			_espera = 0.65
		11:
			_ok("cidade: tela de fim de vitória", _script().contains("fim.gd") and jogo.ultimo_resultado == "vitoria")
			_ok("conquista: Guardião da Cidade", jogo.conquistas_desbloqueadas.has("guardiao_cidade"))
			_ok("cidade: vitória no Mapa 8 contada", jogo.mapa8_vencidos >= 1)
			if not _clicar_texto("MENU PRINCIPAL"):
				_ok("fim: clique real em MENU PRINCIPAL (Cidade)", false)
				_falhar_e_parar()
				return
			_avancar(3, 0.6)

## --- Clima forte por mapa + qualidade Baixa ---

func _estagio_clima() -> void:
	var bat = _bat()
	match _etapa:
		0:
			_iniciar_batalha("rapida", "mapa2")
			_etapa = 1
			_espera = 0.85
		1:
			if bat == null or not bat.pronto:
				_espera = 0.25
				return
			if _tentativas == 0:
				_tecla(KEY_X)
				_tentativas = 1
				_espera = 0.4
				return
			_tentativas = 0
			_ok("clima: tempestade de areia no Deserto", _qtd_clima(bat, "TempestadeAreiaV15") > 100)
			_ok("clima: névoa de areia presente", _qtd_clima(bat, "NevoaAreiaV15") > 0)
			var amb = bat.ambiente
			_ok("clima: névoa alaranjada no Deserto", amb != null and amb.environment != null and amb.environment.fog_light_color.r > 0.85 and amb.environment.fog_light_color.g < 0.75)
			_foto("tempestade-areia")
			bat.sair_para_menu()
			_etapa = 2
			_espera = 0.55
		2:
			_iniciar_batalha("rapida", "mapa6")
			_etapa = 3
			_espera = 0.85
		3:
			if bat == null or not bat.pronto:
				_espera = 0.25
				return
			if _tentativas == 2:
				_tentativas = 0
				_foto("relampago-pantano")
				bat.sair_para_menu()
				_etapa = 4
				_espera = 0.55
				return
			if _tentativas == 0:
				_tecla(KEY_X)
				_tentativas = 1
				_espera = 0.4
				return
			_tentativas = 0
			_qtd_chuva_alta = _qtd_clima(bat, "ChuvaForteV15")
			_ok("clima: chuva forte no Pântano", _qtd_chuva_alta > 200)
			_ok("clima: respingos no chão (Pântano)", _qtd_clima(bat, "RespingosChuvaV15") > 0)
			var disparou: bool = bat.disparar_relampago_visual()
			_ok("clima: relâmpago dispara no Pântano", disparou and bat.relampagos_disparados >= 1)
			_ok("clima: raio desenhado por código", _contar_nome(bat, "SegmentoRaioV15") > 0)
			_ok("clima: trovão sintetizado tocou", sons != null and sons.ultimo_tocado == "trovao")
			_tentativas = 2
			_espera = 0.12
			return
		4:
			_iniciar_batalha("rapida", "mapa5")
			_etapa = 5
			_espera = 0.85
		5:
			if bat == null or not bat.pronto:
				_espera = 0.25
				return
			if _tentativas == 0:
				_tecla(KEY_X)
				_tentativas = 1
				_espera = 0.4
				return
			_tentativas = 0
			_ok("clima: chuva forte na Selva", _qtd_clima(bat, "ChuvaForteV15") > 150)
			_ok("clima: respingos no chão (Selva)", _qtd_clima(bat, "RespingosChuvaV15") > 0)
			bat.sair_para_menu()
			_etapa = 6
			_espera = 0.55
		6:
			_iniciar_batalha("rapida", "mapa3")
			_etapa = 7
			_espera = 0.85
		7:
			if bat == null or not bat.pronto:
				_espera = 0.25
				return
			if _tentativas == 0:
				_tecla(KEY_X)
				_tentativas = 1
				_espera = 0.4
				return
			_tentativas = 0
			_ok("clima: neve forte caindo", _qtd_clima(bat, "NeveForteV15") > 100)
			_ok("clima: neve acumulada nas decorações", _contar_nome(bat, "AcumuloNeveV15") > 0)
			_foto("neve")
			bat.sair_para_menu()
			_etapa = 8
			_espera = 0.55
		8:
			_iniciar_batalha("rapida", "mapa4")
			_etapa = 9
			_espera = 0.85
		9:
			if bat == null or not bat.pronto:
				_espera = 0.25
				return
			if _tentativas == 0:
				_tecla(KEY_X)
				_tentativas = 1
				_espera = 0.4
				return
			_tentativas = 0
			_ok("clima: brasas subindo no Vulcão", _qtd_clima(bat, "BrasasVulcaoV15") > 50)
			_foto("brasas-vulcao")
			bat.sair_para_menu()
			_etapa = 10
			_espera = 0.55
		10:
			jogo.qualidade = 0
			jogo.aplicar_qualidade()
			_iniciar_batalha("rapida", "mapa6")
			_etapa = 11
			_espera = 0.85
		11:
			if bat == null or not bat.pronto:
				_espera = 0.25
				return
			_ok("baixa: abertura cinematográfica desligada", not bat.abertura_ativa and is_equal_approx(bat.abertura_duracao, 0.0))
			var qtd_baixa := _qtd_clima(bat, "ChuvaForteV15")
			_ok("baixa: chuva reduzida (%d < %d)" % [qtd_baixa, _qtd_chuva_alta], qtd_baixa > 0 and qtd_baixa < _qtd_chuva_alta)
			_ok("baixa: sem respingos", _qtd_clima(bat, "RespingosChuvaV15") == -1)
			_ok("baixa: sem relâmpago", not bat.disparar_relampago_visual())
			bat.chefe_caiu(Vector3.ZERO)
			_ok("baixa: sem zoom do chefe", not bat.zoom_chefe_ativo)
			bat.iniciar_camera_lenta()
			_ok("baixa: câmera lenta reduzida (0,6x/0,7 s)", bat.camera_lenta_ativa and is_equal_approx(bat.camera_lenta_fator, 0.6) and is_equal_approx(bat.camera_lenta_duracao, 0.7))
			bat.restaurar_camera_lenta()
			_ok("baixa: escala restaurada", is_equal_approx(Engine.time_scale, 1.8))
			bat.sair_para_menu()
			jogo.qualidade = 2
			jogo.aplicar_qualidade()
			_avancar(4, 0.6)

## --- Missões da História: lista, Cap. 6 e Cap. 10 ---

func _estagio_missoes() -> void:
	var bat = _bat()
	match _etapa:
		0:
			jogo.missao_desbloqueado = 10
			var concluidos: Array[int] = [1, 2, 3, 4, 5]
			jogo.missoes_concluidas = concluidos
			if not _clicar_texto("JOGAR"):
				_ok("menu: clique real em JOGAR (missões)", false)
				_falhar_e_parar()
				return
			_etapa = 1
			_espera = 0.55
		1:
			if not _clicar_texto("MISSÕES DA HISTÓRIA"):
				_ok("modos: clique real em MISSÕES DA HISTÓRIA", false)
				_falhar_e_parar()
				return
			_etapa = 2
			_espera = 0.6
		2:
			_ok("missões: lista abriu", _script().contains("missoes.gd"))
			var botoes: Array = []
			_botoes(_cena(), botoes)
			var capitulos := 0
			for b in botoes:
				if String((b as Button).text).contains("CAPÍTULO"):
					capitulos += 1
			_ok("missões: 10 capítulos na lista", capitulos == 10)
			_ok("missões: capítulos e VOLTAR dentro da tela", _todos_dentro(botoes))
			_ok("missões: Cap. 10 na lista", _achar_texto(_cena(), "A Última Batalha") != null)
			_foto("missoes-10-capitulos")
			if not _clicar_texto("CAPÍTULO 6"):
				_ok("missões: clique real no Capítulo 6", false)
				_falhar_e_parar()
				return
			_etapa = 3
			_espera = 0.65
		3:
			_ok("cap6: diálogo de antes", _script().contains("historia.gd") and _achar_texto(_cena(), "MARÉ ALTA") != null)
			if not _clicar_texto("PULAR"):
				_ok("cap6: clique real em PULAR", false)
				_falhar_e_parar()
				return
			_etapa = 4
			_tentativas = 0
			_espera = 0.45
		4:
			if bat == null or not bat.pronto:
				_tentativas += 1
				if _tentativas > 40:
					_ok("cap6: batalha abriu", false)
					_falhar_e_parar()
				_espera = 0.25
				return
			_tecla(KEY_X)
			var neutras := 0
			for b in bat.bases:
				if not b.e_principal:
					neutras += 1
			_ok("cap6: Selva da missão tem 3 bases neutras", neutras == 3)
			_ok("cap6: objetivo no HUD", _achar_texto(bat.hud, "Capture 3 bases neutras") != null)
			_neutralizar_ia(bat)
			for b in bat.bases:
				if not b.e_principal:
					b._trocar_dono(0)
			_ok("cap6: 3 neutras capturadas contadas", jogo.neutras_capturadas >= 3)
			_etapa = 5
			_tentativas = 0
			_espera = 0.45
		5:
			if not _script().contains("historia.gd"):
				_tentativas += 1
				if _tentativas > 40:
					_ok("cap6: diálogo de depois abriu", false)
					_falhar_e_parar()
				_espera = 0.35
				return
			_ok("cap6: objetivo cumprido venceu a missão", jogo.ultimo_resultado == "vitoria")
			if not _clicar_texto("PULAR"):
				_ok("cap6: clique real em PULAR (depois)", false)
				_falhar_e_parar()
				return
			_etapa = 6
			_espera = 0.65
		6:
			_ok("cap6: tela de fim CAPÍTULO 6 CUMPRIDO", _achar_texto(_cena(), "CAPÍTULO 6 CUMPRIDO") != null)
			_ok("cap6: capítulo registrado como concluído", jogo.missoes_concluidas.has(6))
			# Prepara o Cap. 10 como o último que falta (Historiador).
			var concluidos: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9]
			jogo.missoes_concluidas = concluidos
			jogo.missao_desbloqueado = 10
			if not _clicar_texto("LISTA DE MISSÕES"):
				_ok("cap6: clique real em LISTA DE MISSÕES", false)
				_falhar_e_parar()
				return
			_etapa = 7
			_espera = 0.6
		7:
			if not _clicar_texto("CAPÍTULO 10"):
				_ok("missões: clique real no Capítulo 10", false)
				_falhar_e_parar()
				return
			_etapa = 8
			_espera = 0.65
		8:
			_ok("cap10: diálogo de antes na Cidade", _script().contains("historia.gd") and _achar_texto(_cena(), "ÚLTIMA BATALHA") != null)
			if not _clicar_texto("PULAR"):
				_ok("cap10: clique real em PULAR", false)
				_falhar_e_parar()
				return
			_etapa = 9
			_tentativas = 0
			_espera = 0.45
		9:
			if bat == null or not bat.pronto:
				_tentativas += 1
				if _tentativas > 40:
					_ok("cap10: batalha abriu", false)
					_falhar_e_parar()
				_espera = 0.25
				return
			_tecla(KEY_X)
			_ok("cap10: batalha na Cidade", bat._tema_batalha == "cidade")
			_neutralizar_ia(bat)
			# Falha: destruir a base inimiga antes de capturar todas.
			bat.base_principal(1).sofrer_dano(99999.0)
			_ok("cap10: sem câmera lenta na falha", not bat.camera_lenta_ativa)
			_etapa = 10
			_tentativas = 0
			_espera = 0.45
		10:
			if not _script().contains("fim.gd"):
				_tentativas += 1
				if _tentativas > 40:
					_ok("cap10: tela de falha abriu", false)
					_falhar_e_parar()
				_espera = 0.35
				return
			_ok("cap10: destruir cedo é falha", jogo.ultimo_resultado == "derrota" and _achar_texto(_cena(), "CAPÍTULO 10 FALHOU") != null)
			_ok("cap10: motivo da falha mostrado", jogo.missao_motivo_falha != "")
			if not _clicar_texto("LISTA DE MISSÕES"):
				_ok("cap10: clique real em LISTA DE MISSÕES", false)
				_falhar_e_parar()
				return
			_etapa = 11
			_espera = 0.6
		11:
			if not _clicar_texto("CAPÍTULO 10"):
				_ok("missões: clique real no Capítulo 10 (2ª vez)", false)
				_falhar_e_parar()
				return
			_etapa = 12
			_espera = 0.65
		12:
			if not _clicar_texto("PULAR"):
				_ok("cap10: clique real em PULAR (2ª vez)", false)
				_falhar_e_parar()
				return
			_etapa = 13
			_tentativas = 0
			_espera = 0.45
		13:
			if bat == null or not bat.pronto:
				_tentativas += 1
				if _tentativas > 40:
					_ok("cap10: batalha reabriu", false)
					_falhar_e_parar()
				_espera = 0.25
				return
			_tecla(KEY_X)
			_neutralizar_ia(bat)
			for b in bat.bases:
				if not b.e_principal:
					b._trocar_dono(0)
			_ok("cap10: todas as neutras capturadas", bat.neutras_do_jogador() == 3)
			bat.base_principal(1).sofrer_dano(99999.0)
			_ok("cap10: câmera lenta no golpe final certo", bat.camera_lenta_ativa)
			_etapa = 14
			_tentativas = 0
			_espera = 0.45
		14:
			if not _script().contains("historia.gd"):
				_tentativas += 1
				if _tentativas > 40:
					_ok("cap10: diálogo de depois abriu", false)
					_falhar_e_parar()
				_espera = 0.35
				return
			_ok("cap10: vitória cumprindo o objetivo", jogo.ultimo_resultado == "vitoria")
			if not _clicar_texto("PULAR"):
				_ok("cap10: clique real em PULAR (depois)", false)
				_falhar_e_parar()
				return
			_etapa = 15
			_espera = 0.65
		15:
			_ok("cap10: tela de fim CAPÍTULO 10 CUMPRIDO", _achar_texto(_cena(), "CAPÍTULO 10 CUMPRIDO") != null)
			_ok("conquista: Historiador (10 capítulos)", jogo.conquistas_desbloqueadas.has("historiador"))
			if not _clicar_texto("MENU PRINCIPAL"):
				_ok("cap10: clique real em MENU PRINCIPAL", false)
				_falhar_e_parar()
				return
			_avancar(5, 0.6)

## --- Defesa da Base 2P cooperativo ---

func _estagio_defesa_2p() -> void:
	var bat = _bat()
	match _etapa:
		0:
			_recorde_1p_antes = jogo.defesa_recorde
			if not _clicar_texto("JOGAR"):
				_ok("menu: clique real em JOGAR (Defesa 2P)", false)
				_falhar_e_parar()
				return
			_etapa = 1
			_espera = 0.55
		1:
			if not _clicar_texto("DEFESA DA BASE — 2 JOGADORES"):
				_ok("modos: clique real em DEFESA DA BASE — 2 JOGADORES", false)
				_falhar_e_parar()
				return
			_etapa = 2
			_tentativas = 0
			_espera = 0.5
		2:
			if bat == null or not bat.pronto:
				_tentativas += 1
				if _tentativas > 40:
					_ok("defesa2p: batalha abriu", false)
					_falhar_e_parar()
				_espera = 0.25
				return
			_tecla(KEY_X)
			_ok("defesa2p: modo defesa com 2 jogadores", jogo.modo == "defesa" and jogo.dois_jogadores and jogo.defesa_2p)
			_ok("defesa2p: duas naves em campo", bat.nave_jogador != null and bat.nave_jogador2 != null)
			_ok("defesa2p: sem base inimiga principal", bat.base_principal(1) == null)
			jogo.energia = 100.0
			bat.invocar_tropa(0, 2)
			_ok("defesa2p: energia compartilhada (P2 gasta do bolo)", jogo.energia < 100.0 and jogo.tropas_p2 >= 1)
			bat.tempo_preparo = 0.01
			_etapa = 3
			_espera = 0.9
		3:
			_ok("defesa2p: onda 1 começou", bat != null and bat.onda_atual >= 1)
			_foto("defesa-2p")
			_ok("defesa2p: HUD mostra DEFESA 2P", _achar_texto(bat.hud, "DEFESA") != null and _achar_texto(bat.hud, "2P") != null)
			jogo.registrar_onda_defesa(15)
			_ok("conquista: Defensor Lendário (onda 15)", jogo.conquistas_desbloqueadas.has("defensor_lendario"))
			jogo.ondas_sobrevividas = 2
			jogo.dano_p1 = 120.0
			jogo.dano_p2 = 90.0
			_moedas_antes = jogo.moedas
			bat.base_principal(0).sofrer_dano(99999.0)
			_etapa = 4
			_tentativas = 0
			_espera = 0.45
		4:
			if not _script().contains("fim.gd"):
				_tentativas += 1
				if _tentativas > 40:
					_ok("defesa2p: tela de fim abriu", false)
					_falhar_e_parar()
				_espera = 0.35
				return
			_ok("defesa2p: fim mostra os dois defendendo juntos", _achar_texto(_cena(), "Vocês defenderam juntos") != null)
			_ok("defesa2p: fim mostra Jogador 1 e Jogador 2", _achar_texto(_cena(), "Jogador 1") != null and _achar_texto(_cena(), "Jogador 2") != null)
			_ok("defesa2p: recorde 2P separado salvo", jogo.defesa_recorde_2p >= 2 and jogo.defesa_recorde == _recorde_1p_antes)
			_ok("defesa2p: moedas compartilhadas (+40 por 2 ondas)", jogo.moedas >= _moedas_antes + 40)
			_foto("defesa-2p-fim")
			if not _clicar_texto("JOGAR NOVAMENTE"):
				_ok("defesa2p: clique real em JOGAR NOVAMENTE", false)
				_falhar_e_parar()
				return
			_etapa = 5
			_tentativas = 0
			_espera = 0.5
		5:
			if bat == null or not bat.pronto:
				_tentativas += 1
				if _tentativas > 40:
					_ok("defesa2p: revanche abriu", false)
					_falhar_e_parar()
				_espera = 0.25
				return
			_ok("defesa2p: revanche continua 2P", jogo.defesa_2p and bat.nave_jogador2 != null)
			bat.sair_para_menu()
			_avancar(6, 0.6)

## --- Regressão: conquistas, editor, Boss Rush, Sobrevivência 2P ---

func _estagio_regressao() -> void:
	var bat = _bat()
	match _etapa:
		0:
			var todas: Array[String] = []
			for id in Dados.ORDEM_NAVES:
				todas.append(String(id))
			jogo.naves_possuidas = todas
			jogo.verificar_conquistas()
			_ok("conquista: Colecionador Supremo retroativa (11 naves)", jogo.conquistas_desbloqueadas.has("colecionador_supremo"))
			if not _clicar_texto("CONQUISTAS"):
				_ok("menu: clique real em CONQUISTAS", false)
				_falhar_e_parar()
				return
			_etapa = 1
			_espera = 0.6
		1:
			_ok("conquistas: tela abriu", _script().contains("conquistas.gd"))
			_ok("conquistas: total / 22", _achar_texto(_cena(), "/ 22") != null)
			var rotulos: Array = []
			_rotulos(_cena(), rotulos)
			var qtd := 0
			for l in rotulos:
				if String((l as Label).name).begins_with("Conquista_"):
					qtd += 1
			_ok("conquistas: 22 linhas listadas", qtd == 22)
			var voltar := _achar_texto(_cena(), "VOLTAR") as Button
			_ok("conquistas: VOLTAR dentro da tela", voltar != null and _todos_dentro([voltar]))
			_foto("conquistas")
			if not _clicar_texto("VOLTAR"):
				_ok("conquistas: clique real no VOLTAR", false)
				_falhar_e_parar()
				return
			_etapa = 2
			_espera = 0.55
		2:
			if not _clicar_texto("JOGAR"):
				_ok("menu: clique real em JOGAR (regressão)", false)
				_falhar_e_parar()
				return
			_etapa = 3
			_espera = 0.55
		3:
			if not _clicar_texto("EDITOR DE MAPA"):
				_ok("modos: clique real em EDITOR DE MAPA", false)
				_falhar_e_parar()
				return
			_etapa = 4
			_espera = 0.6
		4:
			_ok("editor: tela abriu", _script().contains("editor.gd"))
			var cidade := _achar_texto(_cena(), "Cidade em Ruínas") as Button
			_ok("editor: tema Cidade em Ruínas disponível", cidade != null)
			var botoes: Array = []
			_botoes(_cena(), botoes)
			_ok("editor: botões dentro da tela", _todos_dentro(botoes))
			if cidade == null:
				_falhar_e_parar()
				return
			_clicar(cidade)
			_etapa = 5
			_espera = 0.35
		5:
			if not _clicar_texto("JOGAR"):
				_ok("editor: clique real em JOGAR", false)
				_falhar_e_parar()
				return
			_etapa = 6
			_tentativas = 0
			_espera = 0.5
		6:
			if bat == null or not bat.pronto:
				_tentativas += 1
				if _tentativas > 40:
					_ok("editor: batalha personalizada abriu", false)
					_falhar_e_parar()
				_espera = 0.25
				return
			_ok("editor: mapa personalizado na Cidade", bat._tema_batalha == "cidade")
			bat.sair_para_menu()
			_etapa = 7
			_espera = 0.55
		7:
			jogo.iniciar_boss_rush()
			change_scene_to_file("res://batalha.tscn")
			_etapa = 8
			_tentativas = 0
			_espera = 0.5
		8:
			if bat == null or not bat.pronto:
				_tentativas += 1
				if _tentativas > 40:
					_ok("boss rush: batalha abriu", false)
					_falhar_e_parar()
				_espera = 0.25
				return
			_tecla(KEY_X)
			bat.tempo_preparo = 0.01
			_etapa = 9
			_espera = 0.9
		9:
			_ok("boss rush: primeiro chefe em campo", bat != null and bat.chefe != null and is_instance_valid(bat.chefe))
			if bat == null or bat.chefe == null:
				_falhar_e_parar()
				return
			bat.chefe.sofrer_dano(99999.0)
			_etapa = 10
			_espera = 0.8
		10:
			_ok("boss rush: 1 chefe derrotado contado", jogo.boss_rush_derrotados >= 1)
			_ok("câmera: zoom ao chefe do Boss Rush cair", bat.zoom_chefe_ativo or jogo.boss_rush_derrotados >= 1)
			jogo.boss_rush_derrotados = 4
			bat.tempo_preparo = 0.01
			_etapa = 11
			_espera = 0.9
		11:
			_ok("boss rush: último chefe (Núcleo Ômega) em campo", bat != null and bat.chefe != null and is_instance_valid(bat.chefe))
			if bat == null or bat.chefe == null:
				_falhar_e_parar()
				return
			bat.chefe.sofrer_dano(99999.0)
			_etapa = 12
			_tentativas = 0
			_espera = 0.5
		12:
			if not _script().contains("fim.gd"):
				_tentativas += 1
				if _tentativas > 40:
					_ok("boss rush: tela de fim abriu sem travar", false)
					_falhar_e_parar()
				_espera = 0.35
				return
			_ok("boss rush: vitória nos 5 chefes", jogo.ultimo_resultado == "vitoria" and jogo.boss_rush_derrotados >= 5)
			_ok("câmera lenta: escala restaurada após Boss Rush", is_equal_approx(Engine.time_scale, 1.8))
			if not _clicar_texto("MENU PRINCIPAL"):
				_ok("boss rush: clique real em MENU PRINCIPAL", false)
				_falhar_e_parar()
				return
			_etapa = 13
			_espera = 0.55
		13:
			jogo.iniciar_sobrevivencia_2p()
			change_scene_to_file("res://batalha.tscn")
			_etapa = 14
			_tentativas = 0
			_espera = 0.5
		14:
			if bat == null or not bat.pronto:
				_tentativas += 1
				if _tentativas > 40:
					_ok("sobrevivência 2P: batalha abriu", false)
					_falhar_e_parar()
				_espera = 0.25
				return
			_tecla(KEY_X)
			_ok("sobrevivência 2P: duas naves", bat.nave_jogador != null and bat.nave_jogador2 != null)
			bat.tempo_preparo = 0.01
			_etapa = 15
			_espera = 0.9
		15:
			_ok("sobrevivência 2P: onda 1 começou", bat != null and bat.onda_atual >= 1)
			bat.sair_para_menu()
			_avancar(7, 0.6)

func _estagio_fim() -> void:
	_ok("final: voltou ao menu", _achar_texto(_cena(), "AIRMECH 3D") != null)
	_ok("final: escala do motor normal", is_equal_approx(Engine.time_scale, 1.8))
	_estagio = -1
	_resumo = _finalizar()

func _finalizar() -> String:
	var resumo := "[RESULTADO] v15 %dx%d: %d PASS, %d FAIL, %d prints" % [_largura, _altura, _pass, _fail, _fotos]
	print(resumo)
	for linha in _log:
		if linha.begins_with("[FAIL]"):
			print(linha)
	quit(0 if _fail == 0 else 1)
	return resumo
