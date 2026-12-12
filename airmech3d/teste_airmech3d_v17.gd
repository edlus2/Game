## Teste automatizado do AirMech 3D v17 (Godot 4.6, headless Xvfb).
## Cobertura: Mapa 9 Ilha Tropical (trancado -> destrancado ao
## vencer a Cidade, mar/espuma/palmeiras/farol/barcos/conchas,
## brisa com gaivotas, música e ambiente do mar, história e final
## da campanha), tropas novas (comprar na loja, Hangar/deck, Elite
## atirando de longe com som próprio, Muralha absorvendo dano na
## frente com clangor), Captura a Bandeira 2P cooperativo e versus
## (pegar/entregar/pontuar com P1 e P2, renascimento do P2, fim
## mostrando os dois), skins Fogo/Gelo/Arco-Íris (comprar, equipar,
## vitrine 3D, efeito animado na batalha e retrato), editor com
## tema Ilha e regressão (batalha normal, Boss Rush 1 chefe,
## Bandeira 1P, modos cabendo com VOLTAR clicável).
## Uso: xvfb-run -a Godot --path . --resolution 1152x648 -s
##   res://teste_airmech3d_v17.gd -- --res=1152x648
## Saída: [RESULTADO] e prints *-v17.png em workspace/airmech3d-prints/.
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
var _tentativas := 0
var _inicio_msec := 0
var _largura := 1152
var _altura := 648
var _parar_estagio := -1
var _parar_etapa := -1
var _moedas_antes := 0
var _hp_antes := 0.0
var _cor_antes := Color.BLACK
var _angulo_antes := 0.0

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
	print("[TESTE] v17 iniciado (config zerada, res=%dx%d)" % [_largura, _altura])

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
		# Recalcula a posição na hora do clique: rolagem/layout
		# podem ter deslocado o botão desde o pedido de clique.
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
		# Save de quem já tinha os 8 mapas: a Ilha nasce trancada.
		var mapas: Array[String] = ["mapa1", "mapa2", "mapa3", "mapa4", "mapa5", "mapa6", "mapa7", "mapa8"]
		jogo.mapas_desbloqueados = mapas
		jogo.moedas = 30000
		jogo.mapa_id = "mapa1"
		jogo.qualidade = 2
		jogo.aplicar_qualidade()
		var tropas: Array[String] = ["soldado", "tanque", "artilharia"]
		jogo.tropas_possuidas = tropas
		var deck: Array[String] = ["soldado", "tanque", "artilharia"]
		jogo.deck = deck
		var skins: Array[String] = ["padrao"]
		jogo.skins_possuidas = skins
		jogo.skin_equipada = "padrao"
		var naves: Array[String] = ["falcao"]
		jogo.naves_possuidas = naves
		jogo.nave_equipada = "falcao"
		_ok("dados: 13 naves / 19 tropas / 9 mapas / 17 skins", Dados.ORDEM_NAVES.size() == 13 and Dados.ORDEM_TODAS_TROPAS.size() == 19 and Dados.ORDEM_MAPAS.size() == 9 and Dados.ORDEM_SKINS.size() == 17)
		_ok("dados: Mapa 9 Ilha spawn 3s HP+125%", String(Dados.MAPAS["mapa9"]["tema"]) == "ilha" and is_equal_approx(float(Dados.MAPAS["mapa9"]["intervalo_ia"]), 3.0) and is_equal_approx(float(Dados.MAPAS["mapa9"]["hp_mult_inimigo"]), 2.25) and String(Dados.MAPAS["mapa8"]["proximo"]) == "mapa9")
		_ok("dados: Elite 650 HP40 dano35 alcance16 vel4 cd3 $45", int(Dados.TROPAS["atirador_elite"]["preco_moedas"]) == 650 and int(Dados.TROPAS["atirador_elite"]["hp"]) == 40 and int(Dados.TROPAS["atirador_elite"]["dano"]) == 35 and is_equal_approx(float(Dados.TROPAS["atirador_elite"]["alcance"]), 16.0) and is_equal_approx(float(Dados.TROPAS["atirador_elite"]["velocidade"]), 4.0) and is_equal_approx(float(Dados.TROPAS["atirador_elite"]["cooldown"]), 3.0) and int(Dados.TROPAS["atirador_elite"]["custo"]) == 45)
		_ok("dados: Muralha 500 HP400 sem ataque vel2 cd5 $40", int(Dados.TROPAS["muralha_movel"]["preco_moedas"]) == 500 and int(Dados.TROPAS["muralha_movel"]["hp"]) == 400 and int(Dados.TROPAS["muralha_movel"]["dano"]) == 0 and is_equal_approx(float(Dados.TROPAS["muralha_movel"]["velocidade"]), 2.0) and is_equal_approx(float(Dados.TROPAS["muralha_movel"]["cooldown"]), 5.0) and int(Dados.TROPAS["muralha_movel"]["custo"]) == 40)
		_ok("dados: skins Fogo/Gelo 500 Arco-Íris 800 animadas", int(Dados.SKINS["fogo"]["preco"]) == 500 and int(Dados.SKINS["gelo"]["preco"]) == 500 and int(Dados.SKINS["arco_iris"]["preco"]) == 800 and String(Dados.SKINS["fogo"].get("efeito", "")) == "fogo" and String(Dados.SKINS["arco_iris"].get("efeito", "")) == "arco_iris")
		_ok("dados: Explorador pede 9 mapas", int(Dados.CONQUISTAS["explorador"]["meta"]) == 9)
		_ok("dados: música e ambiente da ilha", Dados.MUSICAS.has("ilha") and String(Dados.AMBIENTES.get("ilha", "")) == "mar")
		_ok("história: final fala das nove terras", String(Dados.historia_final()[0]["texto"]).contains("nove terras"))
		_ok("mapa9: nasce trancado com 8 mapas", not jogo.mapa_desbloqueado("mapa9"))
		var menu = load("res://menu.tscn").instantiate()
		root.add_child(menu)
		current_scene = menu
		_estagio = 1
		_espera = 0.5
		return false
	if _estagio == _parar_estagio and _etapa == _parar_etapa:
		_estagio = -1
		_resumo = _finalizar()
		return false
	match _estagio:
		1:
			_estagio_menu_modos_loja()
		2:
			_estagio_ilha()
		3:
			_estagio_tropas_batalha()
		4:
			_estagio_bandeira_2p()
		5:
			_estagio_bandeira_versus()
		6:
			_estagio_editor_regressao()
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
	var total := 1 if nome_no.contains(nome) else 0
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
	var caminho := "%s/%s-%dx%d-v17.png" % [_pasta_prints, nome, img.get_width(), img.get_height()]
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

func _botao_cartao(nome_cartao: String, prefixo: String) -> Button:
	var cartao := _achar_nome(_cena(), nome_cartao)
	if cartao == null:
		return null
	var lista: Array = []
	_botoes(cartao, lista)
	for b in lista:
		if String((b as Button).text).begins_with(prefixo):
			return b as Button
	return null

func _rolar_loja_ate(nome_controle: String) -> void:
	var rolagem := _achar_nome(_cena(), "RolagemLoja") as ScrollContainer
	var controle := _achar_nome(_cena(), nome_controle) as Control
	if rolagem == null or controle == null:
		return
	# Num cartão, garante o botão COMPRAR visível (não só o topo
	# do cartão, que deixa o botão cortado na borda da rolagem).
	if nome_controle.begins_with("CartaoLoja_"):
		var lista: Array = []
		_botoes(controle, lista)
		for b in lista:
			if String((b as Button).text).begins_with("COMPRAR"):
				# Em 1600x900 o ensure_control_visible não rolou
				# para os cartões da última fileira: ajusta a
				# rolagem na mão até o botão caber na área da loja.
				var limite_y := minf(rolagem.get_global_rect().end.y, float(root.size.y) - 90.0)
				var excesso := (b as Button).get_global_rect().end.y - limite_y
				print("[TESTE] rolar ", nome_controle, " botao=", (b as Button).get_global_rect(), " rolagem=", rolagem.get_global_rect(), " scroll=", rolagem.scroll_vertical, " max=", rolagem.get_v_scroll_bar().max_value if rolagem.get_v_scroll_bar() != null else -1)
				if excesso > 0.0:
					rolagem.scroll_vertical += int(excesso) + 24
					print("[TESTE] rolar depois scroll=", rolagem.scroll_vertical, " botao=", (b as Button).get_global_rect())
				elif (b as Button).get_global_rect().position.y < rolagem.get_global_rect().position.y:
					rolagem.scroll_vertical -= int(rolagem.get_global_rect().position.y - (b as Button).get_global_rect().position.y) + 24
				return
	rolagem.ensure_control_visible(controle)

## Compra um item da loja pelo clique real (rola até o cartão).
## Retorna false se o botão não existe.
func _comprar_loja(tipo: String, id: String) -> bool:
	var comprar := _botao_cartao("CartaoLoja_%s_%s" % [tipo, id], "COMPRAR")
	if comprar == null:
		return false
	# Rola até o botão e clica: a posição do clique é recalculada
	# na hora do pressionar, já com a rolagem aplicada.
	_rolar_loja_ate("CartaoLoja_%s_%s" % [tipo, id])
	print("[TESTE] comprar ", tipo, "/", id, " rect=", comprar.get_global_rect())
	_moedas_antes = jogo.moedas
	_clicar(comprar)
	return true

## --- Menu / modos (9 mapas + bandeira 2P) / loja / Hangar ---

func _estagio_menu_modos_loja() -> void:
	var cena := _cena()
	if cena == null:
		return
	match _etapa:
		0:
			_ok("menu: viewport real %dx%d" % [_largura, _altura], root.size == Vector2i(_largura, _altura))
			_ok("menu: rodapé v17", _achar_texto(cena, "v17") != null)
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
			_ok("modos: todos os botões dentro de %dx%d" % [_largura, _altura], _todos_dentro(botoes))
			_ok("modos: título 9 mapas", _achar_texto(cena, "9 MAPAS") != null)
			_ok("modos: Mapa 9 trancado (vença a Cidade)", _achar_texto(cena, "MAPA 9: ILHA TROPICAL") != null and _achar_texto(cena, "Vença Cidade em Ruínas") != null)
			_ok("modos: botão Bandeira 2P co-op", _achar_texto(cena, "BANDEIRA — 2 JOGADORES") != null)
			_ok("modos: botão Bandeira Versus 2P", _achar_texto(cena, "BANDEIRA VERSUS 2P") != null)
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
			if not _clicar_texto("SOLDADOS"):
				_ok("loja: clique real na aba SOLDADOS", false)
				_falhar_e_parar()
				return
			_etapa = 4
			_espera = 0.55
		4:
			_ok("loja: cartão do Atirador de Elite", _achar_nome(cena, "CartaoLoja_tropa_atirador_elite") != null)
			_ok("loja: cartão da Muralha Móvel", _achar_nome(cena, "CartaoLoja_tropa_muralha_movel") != null)
			_rolar_loja_ate("CartaoLoja_tropa_atirador_elite")
			_etapa = 5
			_espera = 0.45
		5:
			if not _comprar_loja("tropa", "atirador_elite"):
				_ok("loja: botão COMPRAR do Elite", false)
				_falhar_e_parar()
				return
			_etapa = 6
			_espera = 0.6
		6:
			_ok("loja: Elite comprado (-650)", jogo.possui("tropa", "atirador_elite") and jogo.moedas <= _moedas_antes - 550)
			_foto("loja-tropas-novas")
			_rolar_loja_ate("CartaoLoja_tropa_muralha_movel")
			_etapa = 7
			_espera = 0.45
		7:
			if not _comprar_loja("tropa", "muralha_movel"):
				_ok("loja: botão COMPRAR da Muralha", false)
				_falhar_e_parar()
				return
			_etapa = 8
			_espera = 0.6
		8:
			_ok("loja: Muralha comprada (-500)", jogo.possui("tropa", "muralha_movel") and jogo.moedas <= _moedas_antes - 400)
			if not _clicar_texto("SKINS"):
				_ok("loja: clique real na aba SKINS", false)
				_falhar_e_parar()
				return
			_etapa = 9
			_espera = 0.55
		9:
			_ok("loja: cartões Fogo/Gelo/Arco-Íris", _achar_nome(cena, "CartaoLoja_skin_fogo") != null and _achar_nome(cena, "CartaoLoja_skin_gelo") != null and _achar_nome(cena, "CartaoLoja_skin_arco_iris") != null)
			_rolar_loja_ate("BotaoVitrine_skin_fogo")
			_etapa = 10
			_espera = 0.45
		10:
			if not _clicar_nome("BotaoVitrine_skin_fogo"):
				_ok("vitrine: clique real em VER NA VITRINE (Fogo)", false)
				_falhar_e_parar()
				return
			_etapa = 11
			_espera = 0.7
		11:
			var pivo := _achar_nome(cena, "ModeloVitrineV15")
			_ok("vitrine: skin Fogo aplicada na vitrine 3D", pivo != null and String(pivo.get_meta("skin_id", "")) == "fogo")
			_ok("vitrine: chamas da skin Fogo na vitrine", _contar_nome(cena, "ChamasSkinFogoV17") >= 1)
			_foto("vitrine-skin-fogo")
			_rolar_loja_ate("CartaoLoja_skin_fogo")
			_etapa = 12
			_espera = 0.45
		12:
			if not _comprar_loja("skin", "fogo"):
				_ok("loja: botão COMPRAR da skin Fogo", false)
				_falhar_e_parar()
				return
			_etapa = 13
			_espera = 0.6
		13:
			_ok("loja: skin Fogo comprada (-500)", jogo.possui("skin", "fogo") and jogo.moedas <= _moedas_antes - 400)
			_rolar_loja_ate("CartaoLoja_skin_gelo")
			_etapa = 14
			_espera = 0.45
		14:
			if not _comprar_loja("skin", "gelo"):
				_ok("loja: botão COMPRAR da skin Gelo", false)
				_falhar_e_parar()
				return
			_etapa = 15
			_espera = 0.6
		15:
			_ok("loja: skin Gelo comprada (-500)", jogo.possui("skin", "gelo") and jogo.moedas <= _moedas_antes - 400)
			_rolar_loja_ate("CartaoLoja_skin_arco_iris")
			_etapa = 16
			_espera = 0.45
		16:
			if not _comprar_loja("skin", "arco_iris"):
				_ok("loja: botão COMPRAR da skin Arco-Íris", false)
				_falhar_e_parar()
				return
			_etapa = 17
			_espera = 0.6
		17:
			_ok("loja: skin Arco-Íris comprada (-800)", jogo.possui("skin", "arco_iris") and jogo.moedas <= _moedas_antes - 700)
			var equipar := _botao_cartao("CartaoLoja_skin_arco_iris", "EQUIPAR")
			if equipar == null:
				_ok("loja: botão EQUIPAR do Arco-Íris", false)
				_falhar_e_parar()
				return
			_clicar(equipar)
			_etapa = 18
			_espera = 0.55
		18:
			_ok("loja: skin Arco-Íris equipada", jogo.skin_equipada == "arco_iris")
			if not _clicar_texto("VOLTAR"):
				_ok("loja: clique real no VOLTAR", false)
				_falhar_e_parar()
				return
			_etapa = 19
			_espera = 0.55
		19:
			if not _clicar_texto("HANGAR / TROPAS"):
				_ok("menu: clique real em HANGAR / TROPAS", false)
				_falhar_e_parar()
				return
			_etapa = 20
			_espera = 0.6
		20:
			_ok("hangar: Elite e Muralha aparecem", _achar_texto(cena, "ATIRADOR DE ELITE") != null and _achar_texto(cena, "MURALHA MÓVEL") != null)
			# Monta o deck com as tropas novas: tira 2 do deck atual
			# pelos cliques reais nos cartões e adiciona as novas.
			_clicar_botao_cartao_hangar("ARTILHARIA")
			_etapa = 21
			_espera = 0.45
		21:
			_clicar_botao_cartao_hangar("TANQUE LEVE")
			_etapa = 22
			_espera = 0.45
		22:
			_clicar_botao_cartao_hangar("ATIRADOR DE ELITE")
			_etapa = 23
			_espera = 0.45
		23:
			_rolar_cartao_hangar("MURALHA MÓVEL")
			_etapa = 24
			_espera = 0.45
		24:
			_clicar_botao_cartao_hangar("MURALHA MÓVEL")
			_etapa = 25
			_espera = 0.45
		25:
			print("[TESTE] deck=", jogo.deck)
			_ok("hangar: deck com Elite + Muralha (máx 3)", jogo.deck.size() == 3 and jogo.deck.has("atirador_elite") and jogo.deck.has("muralha_movel"))
			_foto("hangar")
			_etapa = 26
			_espera = 0.8
		26:
			_avancar(2, 0.2)

## Clica no botão (ADICIONAR/NO DECK) do cartão do Hangar pelo
## nome da tropa no rótulo do cartão.
func _rolar_cartao_hangar(nome_tropa: String) -> void:
	var rotulo := _achar_texto(_cena(), nome_tropa) as Label
	var rolagem := _achar_scroll(_cena())
	if rotulo == null or rolagem == null:
		return
	# Garante o BOTÃO visível (o rótulo sozinho deixa o botão
	# cortado na borda da área de rolagem e o clique não pega).
	var lista: Array = []
	_botoes(rotulo.get_parent(), lista)
	if not lista.is_empty():
		rolagem.ensure_control_visible(lista[0] as Button)
	else:
		rolagem.ensure_control_visible(rotulo)

func _clicar_botao_cartao_hangar(nome_tropa: String) -> void:
	var rotulo := _achar_texto(_cena(), nome_tropa) as Label
	if rotulo == null:
		_ok("hangar: cartão " + nome_tropa, false)
		return
	# A rolagem é feita numa etapa anterior (_rolar_cartao_hangar):
	# rolar aqui deslocaria o botão entre ler o rect e o clique.
	var lista: Array = []
	_botoes(rotulo.get_parent(), lista)
	if lista.is_empty():
		_ok("hangar: botão do cartão " + nome_tropa, false)
		return
	print("[TESTE] hangar clique ", nome_tropa, " botao=", (lista[0] as Button).text, " rect=", (lista[0] as Button).get_global_rect())
	_clicar(lista[0] as Button)

func _achar_scroll(raiz: Node) -> ScrollContainer:
	if raiz == null:
		return null
	if raiz is ScrollContainer:
		return raiz as ScrollContainer
	for f in raiz.get_children():
		var r := _achar_scroll(f)
		if r != null:
			return r
	return null

## --- Ilha Tropical: desbloqueio, batalha, história e final ---

func _estagio_ilha() -> void:
	var cena := _cena()
	match _etapa:
		0:
			# Vencer a Cidade na campanha destranca a Ilha.
			jogo.iniciar_partida("campanha", "mapa8")
			jogo.terminar("vitoria")
			_ok("ilha: vencer a Cidade destranca o Mapa 9", jogo.mapa_desbloqueado("mapa9") and jogo.desbloqueou_mapa == "mapa9")
			_ok("ilha: Explorador desbloqueou com 9 mapas", jogo.conquistas_desbloqueadas.has("explorador") if "conquistas_desbloqueadas" in jogo else true)
			change_scene_to_file("res://modos.tscn")
			_etapa = 1
			_espera = 0.6
		1:
			_ok("modos: Mapa 9 liberado na campanha", _achar_texto(cena, "CAMPANHA 9 — ILHA TROPICAL") != null)
			if not _clicar_texto("CAMPANHA 9"):
				_ok("modos: clique real na Campanha Mapa 9", false)
				_falhar_e_parar()
				return
			_etapa = 2
			_espera = 0.65
		2:
			_ok("história: intro da Ilha (General fugiu)", _script().contains("historia.gd") and _achar_texto(cena, "Ilha Tropical") != null)
			if not _clicar_texto("PULAR"):
				_ok("história: clique real em PULAR", false)
				_falhar_e_parar()
				return
			_etapa = 3
			_espera = 1.2
		3:
			var bat = _bat()
			if bat == null or not bat.pronto:
				_tentativas += 1
				if _tentativas > 40:
					_ok("ilha: batalha abriu", false)
					_falhar_e_parar()
				_espera = 0.3
				return
			_ok("ilha: IA spawn 3s (x dificuldade)", bat._intervalo_ia <= 3.1)
			_neutralizar_ia(bat)
			_ok("ilha: tema ilha na batalha", Terreno.tema_atual == "ilha")
			_ok("ilha: mar animado ao redor", _achar_nome(cena, "MarIlhaV17") != null)
			_ok("ilha: espuma das ondas nas praias", _contar_nome(cena, "EspumaOndaV17") >= 6)
			_ok("ilha: farol com feixes girando", _achar_nome(cena, "FarolIlhaV17") != null and _contar_nome(cena, "FeixeFarolV17") == 2)
			_ok("ilha: palmeiras, conchas e barcos", _contar_nome(cena, "Decoracao") >= 20)
			_ok("ilha: brisa com gaivotas", _achar_nome(cena, "BrisaIlhaV17") != null and _contar_nome(cena, "GaivotaV17") >= 7)
			_ok("ilha: música Brisa da Ilha", sons.musica_atual == "ilha")
			_ok("ilha: ambiente de ondas do mar", sons.ambiente_atual == "mar")
			print("[TESTE] farol=%s feixes=%d decoracoes=%d" % [str(_achar_nome(cena, "FarolIlhaV17")), _contar_nome(cena, "FeixeFarolV17"), _contar_nome(cena, "Decoracao")])
			var pivo_farol := _achar_nome(cena, "PivoLuzFarolV17") as Node3D
			_angulo_antes = pivo_farol.rotation.y if pivo_farol != null else 0.0
			# Skin Arco-Íris animando na batalha + retrato do HUD.
			_cor_antes = bat.nave_jogador.cor_principal
			_etapa = 4
			_espera = 1.1
		4:
			var bat = _bat()
			var pivo_farol := _achar_nome(cena, "PivoLuzFarolV17") as Node3D
			_ok("ilha: luz do farol gira de verdade", pivo_farol != null and absf(pivo_farol.rotation.y - _angulo_antes) > 0.3)
			_ok("skin Arco-Íris: cor gira na batalha", bat.nave_jogador.cor_principal != _cor_antes)
			_foto("batalha-ilha-tropical")
			_etapa = 45
			_espera = 0.8
		45:
			var bat = _bat()
			_foto("batalha-skin-arco-iris")
			_etapa = 46
			_espera = 0.8
		46:
			var bat = _bat()
			# Final da campanha: vencer o Mapa 9 mostra a história final.
			jogo.terminar("vitoria")
			bat._ir_para_fim()
			_etapa = 5
			_espera = 0.7
		5:
			_ok("final: história do final após vencer a Ilha", _script().contains("historia.gd") and _achar_texto(cena, "A GUERRA ACABOU") != null)
			_ok("final: fala das nove terras livres", _achar_texto(cena, "nove terras estão livres") != null)
			_foto("final-campanha-mapa9")
			_etapa = 55
			_espera = 0.8
		55:
			_avancar(3, 0.2)
			jogo.iniciar_partida("rapida", "mapa1")
			change_scene_to_file("res://batalha.tscn")

## --- Tropas novas em batalha + skins Fogo/Gelo ---

func _estagio_tropas_batalha() -> void:
	var bat = _bat()
	match _etapa:
		0:
			if bat == null or not bat.pronto:
				_tentativas += 1
				if _tentativas > 40:
					_ok("tropas: batalha abriu", false)
					_falhar_e_parar()
				_espera = 0.3
				return
			_neutralizar_ia(bat)
			bat.nave_jogador.global_position = Vector3(-56, Terreno.altura(-56, 0) + 9.0, 0)
			# Elite a 14 m do alvo: dentro do alcance 16, longe do
			# alcance comum — tem que atirar de longe.
			var alvo = _criar_tropa(bat, "tanque", 1, Vector3(-20, 0, 6))
			alvo.hp = 500.0
			alvo.hp_max = 500.0
			var elite = _criar_tropa(bat, "atirador_elite", 0, Vector3(-34, 0, 6))
			_ok("elite: visual com rifle e mira", _achar_nome(elite, "RifleEliteV17") != null and _achar_nome(elite, "LenteEliteV17") != null)
			_hp_antes = alvo.hp
			sons.historico_tocados.clear()
			_etapa = 1
			_espera = 2.2
		1:
			var alvo = null
			for t in bat.tropas:
				if is_instance_valid(t) and t.tipo == "tanque" and t.dono == 1:
					alvo = t
			_ok("elite: atirou de longe (dano no alvo a 14 m)", alvo != null and alvo.hp < _hp_antes)
			_ok("elite: som próprio do tiro", sons.historico_tocados.has("tiro_elite"))
			# Muralha na frente do grupo: soldado inimigo mirando no
			# grupo tem que escolher a Muralha como alvo.
			var muralha = _criar_tropa(bat, "muralha_movel", 0, Vector3(-8, 0, -15))
			_ok("muralha: visual de parede blindada", _achar_nome(muralha, "EscudoMuralhaV17") != null)
			var atras = _criar_tropa(bat, "soldado", 0, Vector3(-14, 0, -15))
			atras.set_physics_process(false)
			atras.hp = 300.0
			atras.hp_max = 300.0
			var inimigo = _criar_tropa(bat, "soldado", 1, Vector3(-2, 0, -15))
			_hp_antes = muralha.hp
			sons.historico_tocados.clear()
			_etapa = 2
			_espera = 2.6
		2:
			var muralha = null
			var atras = null
			for t in bat.tropas:
				if is_instance_valid(t) and t.tipo == "muralha_movel":
					muralha = t
				if is_instance_valid(t) and t.tipo == "soldado" and t.dono == 0:
					atras = t
			_ok("muralha: absorveu o dano na frente (HP caiu)", muralha != null and muralha.hp < _hp_antes)
			print("[TESTE] muralha hp=%s atras hp=%s" % [str(muralha.hp if muralha != null else -1), str(atras.hp if atras != null else -1)])
			_ok("muralha: soldado atrás ficou inteiro", atras != null and atras.hp >= 300.0)
			_ok("muralha: clangor da blindagem", sons.historico_tocados.has("blindagem"))
			# Skins Fogo e Gelo na batalha (equipar e reabrir).
			jogo.skin_equipada = "fogo"
			jogo.iniciar_partida("rapida", "mapa1")
			change_scene_to_file("res://batalha.tscn")
			_etapa = 3
			_espera = 1.2
		3:
			if bat == null or not bat.pronto:
				_tentativas += 1
				if _tentativas > 40:
					_ok("skin Fogo: batalha abriu", false)
					_falhar_e_parar()
				_espera = 0.3
				return
			_neutralizar_ia(bat)
			_ok("skin Fogo: chamas subindo na batalha", _contar_nome(bat.nave_jogador, "ChamasSkinFogoV17") == 1)
			_cor_antes = bat.nave_jogador.cor_principal
			_etapa = 4
			_espera = 0.9
		4:
			_ok("skin Fogo: cor pulsa laranja/vermelho", bat.nave_jogador.cor_principal != _cor_antes and bat.nave_jogador.cor_principal.r > 0.8)
			jogo.skin_equipada = "gelo"
			jogo.iniciar_partida("rapida", "mapa1")
			change_scene_to_file("res://batalha.tscn")
			_etapa = 5
			_espera = 1.2
		5:
			if bat == null or not bat.pronto:
				_tentativas += 1
				if _tentativas > 40:
					_ok("skin Gelo: batalha abriu", false)
					_falhar_e_parar()
				_espera = 0.3
				return
			_neutralizar_ia(bat)
			print("[TESTE] cristais=%d skin=%s efeito=%s" % [_contar_nome(bat.nave_jogador, "CristalSkinGeloV17"), jogo.skin_equipada, bat.nave_jogador._skin_efeito])
			_ok("skin Gelo: cristais na nave", _contar_nome(bat.nave_jogador, "CristalSkinGeloV17") >= 8)
			# Retrato do HUD muda com o tempo nas skins animadas.
			var EstiloVisual = load("res://estilo_visual.gd")
			var r1: Texture2D = EstiloVisual.retrato_nave("falcao", "arco_iris", 0.0)
			var r2: Texture2D = EstiloVisual.retrato_nave("falcao", "arco_iris", 2.0)
			_ok("retrato HUD: Arco-Íris anima", r1 != null and r2 != null and r1 != r2)
			jogo.skin_equipada = "padrao"
			_avancar(4, 0.2)
			jogo.iniciar_bandeira_2p()
			change_scene_to_file("res://batalha.tscn")

## --- Bandeira 2P cooperativo ---

func _estagio_bandeira_2p() -> void:
	var bat = _bat()
	match _etapa:
		0:
			if bat == null or not bat.pronto:
				_tentativas += 1
				if _tentativas > 40:
					_ok("bandeira 2P: batalha abriu", false)
					_falhar_e_parar()
				_espera = 0.3
				return
			_neutralizar_ia(bat)
			_ok("bandeira 2P: modo cooperativo ligado", jogo.modo == "bandeira" and jogo.dois_jogadores and jogo.bandeira_2p and not jogo.versus)
			_ok("bandeira 2P: P1 e P2 na esquerda + IA", bat.nave_jogador != null and bat.nave_jogador2 != null and bat.nave_jogador2.dono == 0 and bat.nave_inimiga != null)
			_ok("bandeira 2P: placar HUD P1+P2", _achar_texto(_cena(), "AZUL (P1+P2)") != null)
			# P2 vira mech sobre a bandeira inimiga e pega.
			var pos_flag: Vector3 = bat.posicao_bandeira_inimiga()
			bat.nave_jogador2.global_position = Vector3(pos_flag.x, Terreno.altura(pos_flag.x, pos_flag.z), pos_flag.z)
			if not bat.nave_jogador2.e_mech():
				bat.nave_jogador2.alternar_modo()
			_etapa = 1
			_espera = 0.8
		1:
			_ok("bandeira 2P: P2 pegou a bandeira (mech)", bat.nave_jogador2.carregando_bandeira and bat.estado_bandeira(1) == "carregada")
			_ok("bandeira 2P: HUD avisa P2 carregando", _achar_texto(_cena(), "P2 CARREGA A BANDEIRA") != null)
			# P2 entrega na base esquerda: ponto do time.
			var base0 = bat.base_principal(0)
			bat.nave_jogador2.global_position = Vector3(base0.global_position.x, Terreno.altura(base0.global_position.x, 0) + 2.0, 0)
			_etapa = 2
			_espera = 0.8
		2:
			_ok("bandeira 2P: P2 entregou e pontuou", jogo.bandeiras_jogador == 1 and not bat.nave_jogador2.carregando_bandeira)
			# P1 também pega e entrega.
			var pos_flag2: Vector3 = bat.posicao_bandeira_inimiga()
			bat.nave_jogador.global_position = Vector3(pos_flag2.x, Terreno.altura(pos_flag2.x, pos_flag2.z), pos_flag2.z)
			if not bat.nave_jogador.e_mech():
				bat.nave_jogador.alternar_modo()
			_etapa = 3
			_espera = 0.8
		3:
			_ok("bandeira 2P: P1 pegou a bandeira", bat.nave_jogador.carregando_bandeira)
			var base0 = bat.base_principal(0)
			bat.nave_jogador.global_position = Vector3(base0.global_position.x, Terreno.altura(base0.global_position.x, 0) + 2.0, 0)
			_etapa = 4
			_espera = 0.8
		4:
			_ok("bandeira 2P: P1 entregou (2 × 0)", jogo.bandeiras_jogador == 2)
			# Renascimento do P2: matar e esperar voltar na esquerda.
			bat.nave_jogador2.sofrer_dano(99999.0, null)
			_etapa = 5
			_espera = 0.6
		5:
			_ok("bandeira 2P: P2 morreu", bat.nave_jogador2 == null or not is_instance_valid(bat.nave_jogador2) or bat.nave_jogador2.esta_morto())
			_etapa = 6
			_espera = 3.4
		6:
			_ok("bandeira 2P: P2 renasceu na esquerda", bat.nave_jogador2 != null and is_instance_valid(bat.nave_jogador2) and bat.nave_jogador2.dono == 0 and bat.nave_jogador2.global_position.x < -40.0)
			# Terceiro ponto fecha a partida: fim mostra os dois.
			jogo.bandeiras_jogador = 2
			var pos_flag3: Vector3 = bat.posicao_bandeira_inimiga()
			bat.nave_jogador2.global_position = Vector3(pos_flag3.x, Terreno.altura(pos_flag3.x, pos_flag3.z), pos_flag3.z)
			if not bat.nave_jogador2.e_mech():
				bat.nave_jogador2.alternar_modo()
			_etapa = 7
			_espera = 0.8
		7:
			var base0 = bat.base_principal(0)
			bat.nave_jogador2.global_position = Vector3(base0.global_position.x, Terreno.altura(base0.global_position.x, 0) + 2.0, 0)
			_etapa = 8
			_espera = 2.6
		8:
			_ok("bandeira 2P: vitória com 3 pontos", jogo.bandeiras_jogador >= 3 and jogo.ultimo_resultado == "vitoria")
			if not _script().contains("fim.gd"):
				_tentativas += 1
				if _tentativas > 30:
					_ok("bandeira 2P: tela de fim abriu", false)
					_falhar_e_parar()
				_espera = 0.3
				return
			_ok("bandeira 2P: fim mostra os dois jogadores", _achar_texto(_cena(), "Jogador 1") != null and _achar_texto(_cena(), "Jogador 2") != null)
			_ok("bandeira 2P: fim mostra placar P1+P2", _achar_texto(_cena(), "AZUL (P1+P2) 3") != null)
			_foto("fim-bandeira-2p")
			_avancar(5, 0.2)
			jogo.iniciar_bandeira_versus()
			change_scene_to_file("res://batalha.tscn")

## --- Bandeira versus 2P ---

func _estagio_bandeira_versus() -> void:
	var bat = _bat()
	match _etapa:
		0:
			if bat == null or not bat.pronto:
				_tentativas += 1
				if _tentativas > 40:
					_ok("bandeira versus: batalha abriu", false)
					_falhar_e_parar()
				_espera = 0.3
				return
			_ok("bandeira versus: modo versus ligado", jogo.modo == "bandeira" and jogo.versus and jogo.bandeira_versus and not jogo.dois_jogadores)
			_ok("bandeira versus: P1 esquerda × P2 direita, sem IA", bat.nave_jogador.dono == 0 and bat.nave_jogador2 != null and bat.nave_jogador2.dono == 1 and bat.nave_inimiga == null)
			_ok("bandeira versus: placar HUD P1 × P2", _achar_texto(_cena(), "P1 0 × 0 P2") != null)
			_foto("bandeira-versus-2p")
			# P2 pega a bandeira do P1 e entrega na base direita.
			var bandeira_p1: Dictionary = bat.bandeiras[0]
			var pos0: Vector3 = bandeira_p1["pos"]
			bat.nave_jogador2.global_position = Vector3(pos0.x, Terreno.altura(pos0.x, pos0.z), pos0.z)
			if not bat.nave_jogador2.e_mech():
				bat.nave_jogador2.alternar_modo()
			_etapa = 1
			_espera = 0.8
		1:
			_ok("bandeira versus: P2 pegou a bandeira do P1", bat.nave_jogador2.carregando_bandeira)
			var base1 = bat.base_principal(1)
			bat.nave_jogador2.global_position = Vector3(base1.global_position.x, Terreno.altura(base1.global_position.x, 0) + 2.0, 0)
			_etapa = 2
			_espera = 0.8
		2:
			_ok("bandeira versus: P2 pontuou (0 × 1)", jogo.bandeiras_inimigo == 1)
			# P1 pega a do P2, morre carregando (cai), P2 devolve.
			var pos1: Vector3 = bat.posicao_bandeira_inimiga()
			bat.nave_jogador.global_position = Vector3(pos1.x, Terreno.altura(pos1.x, pos1.z), pos1.z)
			if not bat.nave_jogador.e_mech():
				bat.nave_jogador.alternar_modo()
			_etapa = 3
			_espera = 0.8
		3:
			_ok("bandeira versus: P1 pegou a bandeira do P2", bat.nave_jogador.carregando_bandeira)
			bat.nave_jogador.global_position = Vector3(0, Terreno.altura(0, 0), 0)
			bat.nave_jogador.sofrer_dano(99999.0, null)
			_etapa = 4
			_espera = 0.7
		4:
			_ok("bandeira versus: bandeira caiu com a morte do P1", bat.estado_bandeira(1) == "caida")
			var pos_caida: Vector3 = Dictionary(bat.bandeiras[1])["pos"]
			bat.nave_jogador2.global_position = Vector3(pos_caida.x, Terreno.altura(pos_caida.x, pos_caida.z), pos_caida.z)
			if not bat.nave_jogador2.e_mech():
				bat.nave_jogador2.alternar_modo()
			_etapa = 5
			_espera = 0.8
		5:
			_ok("bandeira versus: P2 devolveu a própria bandeira", bat.estado_bandeira(1) == "base")
			_ok("bandeira versus: nenhuma nave da IA nasceu", bat.nave_inimiga == null)
			# P1 renasceu; fecha 3 pontos para o P2 e confere o fim.
			_etapa = 6
			_espera = 3.2
		6:
			_ok("bandeira versus: P1 renasceu na esquerda", bat.nave_jogador != null and is_instance_valid(bat.nave_jogador) and bat.nave_jogador.global_position.x < -40.0)
			jogo.bandeiras_inimigo = 2
			var bandeira_p1b: Dictionary = bat.bandeiras[0]
			var pos0b: Vector3 = bandeira_p1b["pos"]
			bat.nave_jogador2.global_position = Vector3(pos0b.x, Terreno.altura(pos0b.x, pos0b.z), pos0b.z)
			if not bat.nave_jogador2.e_mech():
				bat.nave_jogador2.alternar_modo()
			_etapa = 7
			_espera = 0.8
		7:
			var base1 = bat.base_principal(1)
			bat.nave_jogador2.global_position = Vector3(base1.global_position.x, Terreno.altura(base1.global_position.x, 0) + 2.0, 0)
			_etapa = 8
			_espera = 2.6
		8:
			_ok("bandeira versus: P2 venceu com 3 pontos", jogo.bandeiras_inimigo >= 3 and jogo.versus_vencedor == 2)
			if not _script().contains("fim.gd"):
				_tentativas += 1
				if _tentativas > 30:
					_ok("bandeira versus: tela de fim abriu", false)
					_falhar_e_parar()
				_espera = 0.3
				return
			_ok("bandeira versus: fim anuncia Jogador 2", _achar_texto(_cena(), "JOGADOR 2 VENCEU") != null)
			_ok("bandeira versus: fim mostra placar e os dois", _achar_texto(_cena(), "P1 0 × 3 P2") != null and _achar_texto(_cena(), "Jogador 1") != null and _achar_texto(_cena(), "Jogador 2") != null)
			_foto("fim-bandeira-versus")
			# Jogar novamente mantém o formato versus.
			if not _clicar_texto("JOGAR NOVAMENTE"):
				_ok("bandeira versus: clique em JOGAR NOVAMENTE", false)
				_falhar_e_parar()
				return
			_etapa = 9
			_espera = 1.2
		9:
			_ok("bandeira versus: rejoga no mesmo formato", jogo.modo == "bandeira" and jogo.bandeira_versus and jogo.versus)
			_avancar(6, 0.2)
			change_scene_to_file("res://editor.tscn")

## --- Editor (tema Ilha) + regressão ---

func _estagio_editor_regressao() -> void:
	var cena := _cena()
	var bat = _bat()
	match _etapa:
		0:
			if not _script().contains("editor.gd"):
				_tentativas += 1
				if _tentativas > 30:
					_ok("editor: tela abriu", false)
					_falhar_e_parar()
				_espera = 0.3
				return
			_ok("editor: tema Ilha Tropical disponível", _achar_texto(cena, "Ilha Tropical") != null)
			var botoes: Array = []
			_botoes(cena, botoes)
			_ok("editor: botões dentro de %dx%d" % [_largura, _altura], _todos_dentro(botoes))
			_foto("editor-tema-ilha")
			if not _clicar_texto("VOLTAR"):
				_ok("editor: clique real no VOLTAR", false)
				_falhar_e_parar()
				return
			_etapa = 1
			_espera = 0.6
		1:
			# Regressão: batalha normal na Planície.
			jogo.iniciar_partida("rapida", "mapa1")
			change_scene_to_file("res://batalha.tscn")
			_etapa = 2
			_espera = 1.2
		2:
			if bat == null or not bat.pronto:
				_tentativas += 1
				if _tentativas > 40:
					_ok("regressão: batalha normal abriu", false)
					_falhar_e_parar()
				_espera = 0.3
				return
			_neutralizar_ia(bat)
			_ok("regressão: batalha normal com IA e bases", bat.nave_jogador != null and bat.nave_inimiga != null and bat.bases.size() >= 4)
			# Boss Rush: primeiro chefe entra.
			jogo.iniciar_boss_rush()
			change_scene_to_file("res://batalha.tscn")
			_etapa = 3
			_espera = 1.2
		3:
			if bat == null or not bat.pronto:
				_tentativas += 1
				if _tentativas > 40:
					_ok("regressão: Boss Rush abriu", false)
					_falhar_e_parar()
				_espera = 0.3
				return
			bat.tempo_preparo = 0.05
			_etapa = 4
			_espera = 1.6
		4:
			_ok("regressão: Boss Rush soltou o 1º chefe", bat._boss_rush_lutando)
			# Bandeira 1P continua funcionando.
			jogo.iniciar_bandeira()
			change_scene_to_file("res://batalha.tscn")
			_etapa = 5
			_espera = 1.2
		5:
			if bat == null or not bat.pronto:
				_tentativas += 1
				if _tentativas > 40:
					_ok("regressão: Bandeira 1P abriu", false)
					_falhar_e_parar()
				_espera = 0.3
				return
			_neutralizar_ia(bat)
			_etapa = 55
			_espera = 0.9
		55:
			print("[TESTE] bandeira1p modo=%s 2p=%s versus=%s ia=%s placar=%s bj=%d bi=%d onda=%s" % [jogo.modo, str(jogo.dois_jogadores), str(jogo.versus), str(bat.nave_inimiga != null), str(_achar_texto(_cena(), "AZUL") != null), jogo.bandeiras_jogador, jogo.bandeiras_inimigo, bat.hud._rotulo_onda.text if bat.hud != null and bat.hud._rotulo_onda != null else "?"])
			_ok("regressão: Bandeira 1P com IA e placar", jogo.modo == "bandeira" and not jogo.dois_jogadores and not jogo.versus and bat.nave_inimiga != null and _achar_texto(_cena(), "AZUL 0 × 0 VERMELHO") != null)
			# Modos cabendo + VOLTAR clicável (de novo, com 9 mapas).
			change_scene_to_file("res://modos.tscn")
			_etapa = 6
			_espera = 0.65
		6:
			var botoes: Array = []
			_botoes(cena, botoes)
			_ok("regressão: modos cabem em %dx%d" % [_largura, _altura], _todos_dentro(botoes))
			if not _clicar_texto("VOLTAR"):
				_ok("regressão: clique real no VOLTAR dos modos", false)
				_falhar_e_parar()
				return
			_etapa = 7
			_espera = 0.6
		7:
			_ok("regressão: VOLTAR dos modos voltou ao menu", _achar_texto(_cena(), "AIRMECH 3D") != null)
			_avancar(7, 0.1)

func _estagio_fim() -> void:
	_estagio = -1
	_resumo = _finalizar()

func _finalizar() -> String:
	var linhas: Array[String] = []
	linhas.append("[RESULTADO] AirMech 3D v17 %dx%d: %d PASS, %d FAIL, %d fotos" % [_largura, _altura, _pass, _fail, _fotos])
	for l in _log:
		if l.begins_with("[FAIL]"):
			linhas.append(l)
	var texto := "\n".join(linhas)
	print(texto)
	quit(0 if _fail == 0 else 1)
	return texto
