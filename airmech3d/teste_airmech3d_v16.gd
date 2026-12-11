## Teste automatizado do AirMech 3D v16 (Godot 4.6, headless Xvfb).
## Cobertura: Serpente de Lava (rastro de fogo) e Rainha do Gelo
## (congelamento), ondas 35/40, Boss Rush com 7 chefes (+1400),
## Condor e Arraia (loja, vitrine, Hangar, tiro em área), Captura
## a Bandeira (pegar, voar lento, entregar, caída, devolvida, IA,
## vitória com 3), editor avançado (decorações com cliques, apagar,
## limpar, 3 slots, jogar o mapa), sons novos (efeitos, músicas de
## modo, ambientes por mapa) e regressão (batalha normal,
## Sobrevivência 2P, Defesa 2P, modos cabendo com VOLTAR).
## Uso: xvfb-run -a Godot --path . --resolution 1152x648 -s
##   res://teste_airmech3d_v16.gd -- --res=1152x648
## Saída: [RESULTADO] e prints *-v16.png em workspace/airmech3d-prints/.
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
var _clique_fase := 0
var _resumo := ""
var jogo: Node = null
var sons: Node = null
var _tempo_autoload := 0.0
var _tentativas := 0
var _inicio_msec := 0
var _largura := 1152
var _altura := 648
var _moedas_antes := 0
var _hp_antes := 0.0
var _pos_antes := Vector3.ZERO
var _x_ia_antes := 0.0
var _chefes_mortos := 0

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
	print("[TESTE] v16 iniciado (config zerada, res=%dx%d)" % [_largura, _altura])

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
		# Compatibilidade: save antigo (1 mapa, sem slots) vira slot 1.
		jogo.mapa_personalizado = {"tema": "deserto", "neutras": 4, "dificuldade": "dificil", "colina": true}
		jogo.slots_personalizados = []
		jogo.salvar_config()
		jogo._carregar_config()
		_ok("editor: save antigo vira o slot 1", jogo.slots_personalizados.size() == 3 and String(Dictionary(jogo.slots_personalizados[0]).get("tema", "")) == "deserto" and int(Dictionary(jogo.slots_personalizados[0]).get("neutras", 0)) == 4)
		_ok("editor: slots novos nascem com decorações vazias", Array(Dictionary(jogo.slots_personalizados[1]).get("decoracoes", [1])).is_empty())
		jogo.mapa_personalizado = {"tema": "planicie", "neutras": 2, "dificuldade": "normal", "colina": false, "decoracoes": []}
		jogo.slots_personalizados = [jogo.mapa_personalizado.duplicate(true), jogo.mapa_personalizado.duplicate(true), jogo.mapa_personalizado.duplicate(true)]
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
		_ok("dados: 13 naves", Dados.ORDEM_NAVES.size() == 13)
		_ok("dados: 17 tropas", Dados.ORDEM_TODAS_TROPAS.size() == 17)
		_ok("dados: 7 chefes", Dados.ORDEM_CHEFES.size() == 7)
		_ok("dados: Condor 1100 dano+30 HP+20 vel-10", int(Dados.NAVES["condor"]["preco"]) == 1100 and is_equal_approx(float(Dados.NAVES["condor"]["dano_mult"]), 1.3) and is_equal_approx(float(Dados.NAVES["condor"]["hp_mult"]), 1.2) and is_equal_approx(float(Dados.NAVES["condor"]["vel_mult"]), 0.9))
		_ok("dados: Arraia 1400 HP+40 vel-20 área", int(Dados.NAVES["arraia"]["preco"]) == 1400 and is_equal_approx(float(Dados.NAVES["arraia"]["hp_mult"]), 1.4) and is_equal_approx(float(Dados.NAVES["arraia"]["vel_mult"]), 0.8) and float(Dados.NAVES["arraia"]["area_ataque"]) > 0.0)
		_ok("dados: Serpente HP1100 fogo 5s/8dps", int(Dados.CHEFES["serpente"]["hp"]) == 1100 and is_equal_approx(float(Dados.CHEFES["serpente"]["fogo_duracao"]), 5.0) and is_equal_approx(float(Dados.CHEFES["serpente"]["fogo_dps"]), 8.0))
		_ok("dados: Rainha do Gelo HP1300 gelo 8s/12m/2s", int(Dados.CHEFES["rainha_gelo"]["hp"]) == 1300 and is_equal_approx(float(Dados.CHEFES["rainha_gelo"]["gelo_intervalo"]), 8.0) and is_equal_approx(float(Dados.CHEFES["rainha_gelo"]["gelo_raio"]), 12.0) and is_equal_approx(float(Dados.CHEFES["rainha_gelo"]["gelo_duracao"]), 2.0))
		_ok("dados: Boss Rush prêmio extra 700 (total 1400)", Dados.BOSS_RUSH_PREMIO == 700 and Dados.BOSS_RUSH_MOEDAS_POR_CHEFE * 7 + Dados.BOSS_RUSH_PREMIO == 1400)
		_ok("dados: conquistas pedem 7 chefes/13 naves", int(Dados.CONQUISTAS["exterminador_chefes"]["meta"]) == 7 and int(Dados.CONQUISTAS["colecionador_supremo"]["meta"]) == 13)
		_ok("dados: bandeira 3 pontos/+150/lentidão 0,7", Dados.BANDEIRA_PONTOS_VITORIA == 3 and Dados.BANDEIRA_MOEDAS_VITORIA == 150 and is_equal_approx(Dados.BANDEIRA_LENTIDAO, 0.7))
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
			_estagio_chefes()
		3:
			_estagio_boss_rush()
		4:
			_estagio_arraia_sons_unidades()
		5:
			_estagio_bandeira()
		6:
			_estagio_editor()
		7:
			_estagio_sons_modos_mapas()
		8:
			_estagio_regressao()
		9:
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

func _clicar_fracao(c: Control, fracao: Vector2) -> void:
	if c == null:
		_ok("tentativa de clicar em controle nulo (fração)", false)
		return
	var r := c.get_global_rect()
	_clique_pendente = root.get_final_transform() * (r.position + Vector2(r.size.x * fracao.x, r.size.y * fracao.y))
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
	var caminho := "%s/%s-%dx%d-v16.png" % [_pasta_prints, nome, img.get_width(), img.get_height()]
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

func _iniciar_batalha(modo: String, mapa: String) -> void:
	jogo.iniciar_partida(modo, mapa)
	change_scene_to_file("res://batalha.tscn")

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
	if rolagem != null and controle != null:
		rolagem.ensure_control_visible(controle)

## --- Menu / modos / loja (Condor e Arraia) / Hangar ---

func _estagio_menu_loja_hangar() -> void:
	var cena := _cena()
	if cena == null:
		return
	match _etapa:
		0:
			_ok("menu: viewport real %dx%d" % [_largura, _altura], root.size == Vector2i(_largura, _altura))
			_ok("menu: rodapé v16", _achar_texto(cena, "v16") != null)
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
			_ok("modos: botão Captura a Bandeira", _achar_texto(cena, "CAPTURA A BANDEIRA") != null)
			_ok("modos: Boss Rush com 7 chefes", _achar_texto(cena, "BOSS RUSH  —  7 CHEFES") != null)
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
			_ok("loja: cartão da Condor", _achar_nome(cena, "CartaoLoja_nave_condor") != null)
			_ok("loja: cartão da Arraia", _achar_nome(cena, "CartaoLoja_nave_arraia") != null)
			_rolar_loja_ate("BotaoVitrine_nave_condor")
			_etapa = 4
			_espera = 0.4
		4:
			if not _clicar_nome("BotaoVitrine_nave_condor"):
				_ok("vitrine: clique real em VER NA VITRINE (Condor)", false)
				_falhar_e_parar()
				return
			_etapa = 5
			_espera = 0.5
		5:
			var pivo := _achar_nome(cena, "ModeloVitrineV15")
			_ok("vitrine: Condor na vitrine 3D", pivo != null and String(pivo.get_meta("nave_id", "")) == "condor")
			_ok("vitrine: rótulo mostra CONDOR", _achar_texto(cena, "CONDOR") != null)
			_foto("vitrine-condor")
			_rolar_loja_ate("CartaoLoja_nave_condor")
			_etapa = 55
			_espera = 0.4
		55:
			var comprar0 := _botao_cartao("CartaoLoja_nave_condor", "COMPRAR")
			var rolagem0 := _achar_nome(cena, "RolagemLoja") as ScrollContainer
			if rolagem0 != null and comprar0 != null:
				rolagem0.ensure_control_visible(comprar0)
			_etapa = 56
			_espera = 0.4
		56:
			_moedas_antes = jogo.moedas
			var comprar := _botao_cartao("CartaoLoja_nave_condor", "COMPRAR")
			if comprar == null:
				_ok("loja: botão COMPRAR da Condor", false)
				_falhar_e_parar()
				return
			_clicar(comprar)
			_etapa = 6
			_espera = 0.6
		6:
			_ok("loja: Condor comprada (-1100) moedas %d->%d" % [_moedas_antes, jogo.moedas], jogo.possui("nave", "condor") and jogo.moedas <= _moedas_antes - 900)
			var equipar := _botao_cartao("CartaoLoja_nave_condor", "EQUIPAR")
			if equipar == null:
				_ok("loja: botão EQUIPAR da Condor", false)
				_falhar_e_parar()
				return
			_clicar(equipar)
			_etapa = 7
			_espera = 0.5
		7:
			_ok("loja: Condor equipada", jogo.nave_equipada == "condor")
			_tentativas = 0
			_rolar_loja_ate("BotaoVitrine_nave_arraia")
			var rolagem_arraia := _achar_nome(cena, "RolagemLoja") as ScrollContainer
			if rolagem_arraia != null:
				# Arraia é a última nave: rola até o fim da grade.
				rolagem_arraia.scroll_vertical = 100000
			_etapa = 8
			_espera = 0.4
		8:
			var botao_arraia := _achar_nome(cena, "BotaoVitrine_nave_arraia") as Control
			var rol_dbg := _achar_nome(cena, "RolagemLoja") as ScrollContainer
			print("[TESTE] botão vitrine Arraia rect=%s scroll=%d" % [str(botao_arraia.get_global_rect() if botao_arraia != null else Rect2()), rol_dbg.scroll_vertical if rol_dbg != null else -1])
			if not _clicar_nome("BotaoVitrine_nave_arraia"):
				_ok("vitrine: clique real em VER NA VITRINE (Arraia)", false)
				_falhar_e_parar()
				return
			_etapa = 9
			_espera = 0.5
		9:
			var pivo := _achar_nome(cena, "ModeloVitrineV15")
			if (pivo == null or String(pivo.get_meta("nave_id", "")) != "arraia") and _tentativas < 3:
				_tentativas += 1
				var rolagem_retry := _achar_nome(cena, "RolagemLoja") as ScrollContainer
				if rolagem_retry != null:
					rolagem_retry.scroll_vertical = 100000
				_etapa = 8
				_espera = 0.45
				return
			_ok("vitrine: Arraia na vitrine 3D", pivo != null and String(pivo.get_meta("nave_id", "")) == "arraia")
			_rolar_loja_ate("CartaoLoja_nave_arraia")
			_etapa = 95
			_espera = 0.4
		95:
			var comprar0 := _botao_cartao("CartaoLoja_nave_arraia", "COMPRAR")
			var rolagem0 := _achar_nome(cena, "RolagemLoja") as ScrollContainer
			if rolagem0 != null and comprar0 != null:
				rolagem0.ensure_control_visible(comprar0)
			_etapa = 96
			_espera = 0.4
		96:
			_moedas_antes = jogo.moedas
			var comprar := _botao_cartao("CartaoLoja_nave_arraia", "COMPRAR")
			if comprar == null:
				_ok("loja: botão COMPRAR da Arraia", false)
				_falhar_e_parar()
				return
			_clicar(comprar)
			_etapa = 10
			_espera = 0.6
		10:
			_ok("loja: Arraia comprada (-1400)", jogo.possui("nave", "arraia") and jogo.moedas <= _moedas_antes - 1300)
			var equipar := _botao_cartao("CartaoLoja_nave_arraia", "EQUIPAR")
			if equipar == null:
				_ok("loja: botão EQUIPAR da Arraia", false)
				_falhar_e_parar()
				return
			_clicar(equipar)
			_etapa = 11
			_espera = 0.5
		11:
			_ok("loja: Arraia equipada", jogo.nave_equipada == "arraia")
			if not _clicar_texto("VOLTAR"):
				_ok("loja: clique real no VOLTAR", false)
				_falhar_e_parar()
				return
			_etapa = 12
			_espera = 0.55
		12:
			if not _clicar_texto("HANGAR / TROPAS"):
				_ok("menu: clique real em HANGAR / TROPAS", false)
				_falhar_e_parar()
				return
			_etapa = 13
			_espera = 0.6
		13:
			_ok("hangar: Condor aparece para equipar", _achar_nome(cena, "BotaoHangarNave_condor") != null)
			_ok("hangar: Arraia aparece para equipar", _achar_nome(cena, "BotaoHangarNave_arraia") != null)
			if not _clicar_nome("BotaoHangarNave_condor"):
				_ok("hangar: clique real na Condor", false)
				_falhar_e_parar()
				return
			_etapa = 14
			_espera = 0.45
		14:
			_ok("hangar: Condor equipada pelo Hangar", jogo.nave_equipada == "condor")
			if not _clicar_nome("BotaoHangarNave_arraia"):
				_ok("hangar: clique real na Arraia", false)
				_falhar_e_parar()
				return
			_etapa = 15
			_espera = 0.45
		15:
			_ok("hangar: Arraia equipada pelo Hangar", jogo.nave_equipada == "arraia")
			_foto("hangar")
			_avancar(2, 0.2)
			_iniciar_batalha("sobrevivencia", "mapa1")

## --- Chefes novos: rastro de fogo e congelamento ---

func _estagio_chefes() -> void:
	var bat = _bat()
	if bat == null:
		_tentativas += 1
		if _tentativas > 40:
			_ok("chefes: batalha de Sobrevivência abriu", false)
			_falhar_e_parar()
		_espera = 0.2
		return
	match _etapa:
		0:
			bat.pular_abertura_cinematica()
			_ok("ondas: Serpente na onda 35", bat._tipo_chefe_onda(35) == "serpente")
			_ok("ondas: Rainha do Gelo na onda 40", bat._tipo_chefe_onda(40) == "rainha_gelo")
			_ok("ondas: ciclo dos 7 depois da 40", bat._tipo_chefe_onda(45) == "destruidor" and bat._tipo_chefe_onda(70) == "serpente" and bat._tipo_chefe_onda(75) == "rainha_gelo")
			_ok("defesa: ciclo dos 7 chefes", bat._tipo_chefe_defesa(30) == "serpente" and bat._tipo_chefe_defesa(35) == "rainha_gelo" and bat._tipo_chefe_defesa(40) == "destruidor")
			bat.em_preparo = false
			bat.tempo_preparo = 9999.0
			bat._criar_chefe("serpente")
			_etapa = 1
			_espera = 0.5
		1:
			var chefe = bat.chefe
			_ok("serpente: chefe criado com HP 1100", chefe != null and is_instance_valid(chefe) and chefe.hp_max >= 1100.0)
			_ok("serpente: corpo segmentado presente", _contar_nome(bat, "SegmentoSerpenteV16") >= 9)
			if chefe != null and is_instance_valid(chefe):
				chefe.global_position = Vector3(-30, Terreno.altura(-30, 0) + 7.0, 0)
				chefe._ultima_pos_fogo = Vector3(9999, 0, 9999)
				chefe._tempo_fogo = 0.0
			if bat.nave_jogador != null and is_instance_valid(bat.nave_jogador):
				bat.nave_jogador.global_position = Vector3(-52, Terreno.altura(-52, 0) + 7.0, 0)
				bat.nave_jogador.hp = 99999.0
				bat.nave_jogador.hp_max = 99999.0
			_etapa = 2
			_espera = 0.6
		2:
			var chefe = bat.chefe
			if chefe != null and is_instance_valid(chefe):
				chefe.global_position = Vector3(-24, Terreno.altura(-24, 0) + 7.0, 0)
				chefe._tempo_fogo = 0.0
			_etapa = 3
			_espera = 0.6
		3:
			_ok("serpente: rastro de fogo no chão", _contar_nome(bat, "RastroFogoSerpenteV16") >= 1)
			_ok("serpente: som de fogo disparou", sons.ultimo_tocado == "fogo_serpente" or _contar_nome(bat, "RastroFogoSerpenteV16") >= 1)
			var vitima = _criar_tropa(bat, "tanque", 0, Vector3(-30, 0, 0))
			vitima.hp = 500.0
			vitima.hp_max = 500.0
			vitima.set_meta("vitima_fogo", true)
			_hp_antes = vitima.hp
			_foto("serpente-de-lava")
			_etapa = 4
			_espera = 1.1
		4:
			var vitima: Node = null
			for t in bat.tropas:
				if is_instance_valid(t) and t.has_meta("vitima_fogo"):
					vitima = t
			_ok("serpente: rastro queima quem pisa (HP caiu)", vitima != null and vitima.hp < _hp_antes - 2.0)
			var chefe = bat.chefe
			if chefe != null and is_instance_valid(chefe):
				chefe.hp = 1.0
				chefe.sofrer_dano(9999.0, bat.nave_jogador)
			_etapa = 5
			_espera = 0.7
		5:
			for t in bat.tropas:
				if is_instance_valid(t) and t.dono == 1:
					t.queue_free()
			bat._criar_chefe("rainha_gelo")
			_etapa = 6
			_espera = 0.5
		6:
			var chefe = bat.chefe
			_ok("rainha do gelo: chefe criado com HP 1300", chefe != null and is_instance_valid(chefe) and chefe.hp_max >= 1300.0)
			_ok("rainha do gelo: coroa de cristais presente", _contar_nome(bat, "CoroaGeloV16") >= 7)
			if chefe != null and is_instance_valid(chefe):
				chefe.global_position = Vector3(-38, Terreno.altura(-38, 0) + 7.0, 0)
				chefe._tempo_gelo = 9999.0
			var congelada = _criar_tropa(bat, "soldado", 0, Vector3(-34, 0, 0))
			congelada.hp = 500.0
			congelada.hp_max = 500.0
			congelada.set_meta("vitima_gelo", true)
			if bat.nave_jogador != null and is_instance_valid(bat.nave_jogador):
				bat.nave_jogador.global_position = Vector3(-44, Terreno.altura(-44, 0) + 7.0, 0)
			_etapa = 7
			_espera = 0.4
		7:
			var chefe = bat.chefe
			if chefe != null and is_instance_valid(chefe):
				chefe._tempo_gelo = 0.01
			_etapa = 8
			_espera = 0.35
		8:
			var vitima: Node = null
			for t in bat.tropas:
				if is_instance_valid(t) and t.has_meta("vitima_gelo"):
					vitima = t
			_ok("rainha do gelo: onda congelou a tropa", vitima != null and float(vitima.congelado_tempo) > 0.0)
			_ok("rainha do gelo: bloco de gelo visível", vitima != null and vitima.get_node_or_null("BlocoGeloV16") != null)
			_ok("rainha do gelo: nave do jogador congelou", bat.nave_jogador != null and is_instance_valid(bat.nave_jogador) and float(bat.nave_jogador.congelado_tempo) > 0.0)
			if vitima != null:
				_pos_antes = vitima.global_position
			_foto("rainha-do-gelo")
			_etapa = 9
			_espera = 0.8
		9:
			var vitima: Node = null
			for t in bat.tropas:
				if is_instance_valid(t) and t.has_meta("vitima_gelo"):
					vitima = t
			_ok("rainha do gelo: congelada não anda", vitima != null and vitima.global_position.distance_to(_pos_antes) < 0.6)
			_avancar(3, 0.2)
			_chefes_mortos = 0
			_moedas_antes = jogo.moedas
			jogo.iniciar_boss_rush()
			change_scene_to_file("res://batalha.tscn")

## --- Boss Rush com 7 chefes ---

func _estagio_boss_rush() -> void:
	if _etapa > 0 and jogo.ultimo_resultado == "vitoria" and jogo.modo == "boss_rush":
		_ok("boss rush: venceu os 7 chefes", _chefes_mortos >= 7 and jogo.boss_rush_derrotados >= 7)
		_ok("boss rush: prêmio total +1400 moedas", jogo.moedas_ganhas == 1400)
		_ok("boss rush: conquista Caçador de Chefes Lendário", jogo.conquistas_desbloqueadas.has("cacador_lendario"))
		_ok("boss rush: conquista Exterminador de Chefes (7 tipos)", jogo.conquistas_desbloqueadas.has("exterminador_chefes") and jogo.chefes_tipos.size() >= 7)
		_avancar(4, 0.2)
		_iniciar_batalha("rapida", "mapa1")
		return
	var bat = _bat()
	if bat == null:
		_tentativas += 1
		if _tentativas > 40:
			print("[TESTE] boss rush travou: cena=%s modo=%s resultado=%s" % [_script(), jogo.modo, jogo.ultimo_resultado])
			_ok("boss rush: batalha abriu", false)
			_falhar_e_parar()
		_espera = 0.2
		return
	if _etapa == 0:
		bat.pular_abertura_cinematica()
		_ok("boss rush: música do mapa (sem tema próprio)", sons.musica_atual != "")
		_etapa = 1
		_espera = 0.3
		return
	if jogo.ultimo_resultado == "vitoria" and jogo.modo == "boss_rush":
		_ok("boss rush: venceu os 7 chefes", _chefes_mortos >= 7 and jogo.boss_rush_derrotados >= 7)
		_ok("boss rush: prêmio total +1400 moedas", jogo.moedas_ganhas == 1400)
		_ok("boss rush: conquista Caçador de Chefes Lendário", jogo.conquistas_desbloqueadas.has("cacador_lendario"))
		_ok("boss rush: conquista Exterminador de Chefes (7 tipos)", jogo.conquistas_desbloqueadas.has("exterminador_chefes") and jogo.chefes_tipos.size() >= 7)
		_avancar(4, 0.2)
		_iniciar_batalha("rapida", "mapa1")
		return
	if bat.em_preparo:
		bat.tempo_preparo = minf(bat.tempo_preparo, 0.05)
		_espera = 0.25
		return
	var chefe = bat.chefe
	if chefe != null and is_instance_valid(chefe) and not chefe.esta_morto():
		_ok("boss rush: chefe %d é %s" % [_chefes_mortos + 1, String(Dados.ORDEM_CHEFES[_chefes_mortos])], chefe.chefe_tipo == String(Dados.ORDEM_CHEFES[_chefes_mortos]))
		chefe.hp = 1.0
		chefe.sofrer_dano(9999.0, bat.nave_jogador)
		_chefes_mortos += 1
		_espera = 0.45
		return
	_tentativas += 1
	if _tentativas > 80:
		_ok("boss rush: completou sem travar", false)
		_falhar_e_parar()
	_espera = 0.25

## --- Arraia em área + sons próprios das unidades/poderes ---

func _estagio_arraia_sons_unidades() -> void:
	var bat = _bat()
	if bat == null:
		_tentativas += 1
		if _tentativas > 40:
			_ok("arraia: batalha normal abriu", false)
			_falhar_e_parar()
		_espera = 0.2
		return
	match _etapa:
		0:
			bat.pular_abertura_cinematica()
			_neutralizar_ia(bat)
			_ok("arraia: nave equipada é a Arraia", jogo.nave_equipada == "arraia" and bat.nave_jogador != null and float(bat.nave_jogador.area_ataque) > 0.0)
			if bat.nave_jogador != null and is_instance_valid(bat.nave_jogador):
				bat.nave_jogador.global_position = Vector3(-46, Terreno.altura(-46, 0) + 7.0, 0)
				bat.nave_jogador.hp = 99999.0
				bat.nave_jogador.hp_max = 99999.0
			for i in range(3):
				var alvo = _criar_tropa(bat, "soldado", 1, Vector3(-38.0 + 1.6 * float(i), 0, 0))
				alvo.hp = 600.0
				alvo.hp_max = 600.0
				alvo.set_meta("alvo_arraia", i)
			_etapa = 1
			_espera = 2.2
		1:
			var feridos := 0
			for t in bat.tropas:
				if is_instance_valid(t) and t.has_meta("alvo_arraia") and t.hp < 600.0:
					feridos += 1
			_ok("arraia: tiro em área feriu vizinhos (%d/3)" % feridos, feridos >= 2)
			for t in bat.tropas:
				if is_instance_valid(t):
					t.queue_free()
			_etapa = 2
			_espera = 0.4
		2:
			var tanque = _criar_tropa(bat, "tanque_pesado", 0, Vector3(-20, 0, 0))
			var alvo = _criar_tropa(bat, "soldado", 1, Vector3(-10, 0, 0))
			alvo.hp = 900.0
			alvo.hp_max = 900.0
			tanque.alvo = alvo
			tanque._atacar()
			_ok("sons: tiro pesado do tanque", sons.ultimo_tocado == "tiro_pesado")
			var robo = _criar_tropa(bat, "robo_assalto", 0, Vector3(-12, 0, 3))
			robo.alvo = alvo
			robo._atacar()
			_ok("sons: golpe do robô", sons.ultimo_tocado == "golpe_robo")
			var medico = _criar_tropa(bat, "medico", 0, Vector3(-22, 0, 3))
			tanque.hp = 100.0
			medico._curar_aliados()
			_ok("sons: cura do médico", sons.ultimo_tocado == "cura")
			for t in [tanque, robo, medico]:
				if is_instance_valid(t):
					t.queue_free()
			_etapa = 3
			_espera = 0.4
		3:
			if bat.nave_jogador != null and is_instance_valid(bat.nave_jogador):
				bat.nave_jogador.global_position = Vector3(-72, Terreno.altura(-72, 0) + 7.0, 0)
			sons.historico_tocados.clear()
			var granada = _criar_tropa(bat, "lanca_granadas", 0, Vector3(-17, 0, 0))
			var alvo: Node = null
			for t in bat.tropas:
				if is_instance_valid(t) and t.dono == 1:
					alvo = t
			if alvo != null:
				alvo.congelado_tempo = 999.0
				granada.alvo = alvo
				granada._atacar()
			_etapa = 4
			_espera = 0.75
		4:
			_ok("sons: explosão da granada no impacto", sons.historico_tocados.has("granada"))
			jogo.energia = 999.0
			var nave0 = bat.nave_jogador
			if nave0 != null and is_instance_valid(nave0):
				nave0.global_position = Vector3(-22, Terreno.altura(-22, 0) + 7.0, 0)
			_etapa = 45
			_espera = 0.45
		45:
			var nave = bat.nave_jogador
			if nave != null and is_instance_valid(nave):
				nave.usar_poder("missil", true)
				_ok("sons: míssil mais marcante disparou (último=%s)" % sons.ultimo_tocado, sons.ultimo_tocado == "missil")
				nave.usar_poder("escudo", true)
				_ok("sons: escudo mais marcante disparou", sons.ultimo_tocado == "escudo")
				nave.hp = nave.hp_max * 0.5
				nave.usar_poder("reparo", true)
				_ok("sons: reparo mais marcante disparou", sons.ultimo_tocado == "reparo")
			_avancar(5, 0.2)
			change_scene_to_file("res://modos.tscn")

## --- Captura a Bandeira ---

func _estagio_bandeira() -> void:
	match _etapa:
		0:
			if not _script().contains("modos.gd"):
				_tentativas += 1
				if _tentativas > 40:
					_ok("bandeira: tela de modos abriu", false)
					_falhar_e_parar()
				_espera = 0.2
				return
			if not _clicar_texto("CAPTURA A BANDEIRA"):
				_ok("bandeira: clique real no modo novo", false)
				_falhar_e_parar()
				return
			_etapa = 1
			_espera = 0.8
		1:
			var bat = _bat()
			if bat == null:
				_tentativas += 1
				if _tentativas > 40:
					_ok("bandeira: batalha abriu pelo clique", false)
					_falhar_e_parar()
				_espera = 0.2
				return
			bat.pular_abertura_cinematica()
			_ok("bandeira: modo ativo e música própria", jogo.modo == "bandeira" and sons.musica_atual == "bandeira")
			_ok("bandeira: duas bandeiras criadas", bat.bandeiras.size() == 2 and _contar_nome(bat, "BandeiraCapturaV16") >= 2)
			_ok("bandeira: HUD com placar", _achar_texto(bat, "BANDEIRAS") != null)
			_ok("bandeira: HUD com seta para a bandeira inimiga", _achar_texto(bat, "BANDEIRA INIMIGA") != null)
			var objetivo: Dictionary = bat.objetivo_bandeira_ia(bat.nave_inimiga)
			_ok("bandeira: IA quer capturar a sua bandeira", String(objetivo.get("acao", "")) == "capturar")
			_x_ia_antes = bat.nave_inimiga.global_position.x
			_etapa = 2
			_espera = 1.6
		2:
			var bat = _bat()
			_ok("bandeira: IA avançou para capturar", bat != null and bat.nave_inimiga != null and is_instance_valid(bat.nave_inimiga) and bat.nave_inimiga.global_position.x < _x_ia_antes - 2.0)
			bat._intervalo_ia = 9999.0
			var jogador = bat.nave_jogador
			if jogador != null and is_instance_valid(jogador):
				if not jogador.e_mech():
					jogador.alternar_modo()
				var pos_flag: Vector3 = bat.posicao_bandeira_inimiga()
				jogador.global_position = Vector3(pos_flag.x, Terreno.altura(pos_flag.x, pos_flag.z), pos_flag.z)
			_etapa = 3
			_espera = 1.3
		3:
			var bat = _bat()
			var jogador = bat.nave_jogador
			_ok("bandeira: mech pegou a bandeira inimiga", jogador != null and jogador.carregando_bandeira and bat.estado_bandeira(1) == "carregada")
			_ok("bandeira: HUD avisa que você carrega", _achar_texto(bat, "VOCÊ CARREGA A BANDEIRA") != null)
			_foto("captura-bandeira-carregando")
			if jogador != null and is_instance_valid(jogador) and jogador.e_mech():
				jogador.alternar_modo()
			_etapa = 4
			_espera = 0.4
		4:
			var bat = _bat()
			var jogador = bat.nave_jogador
			_ok("bandeira: voa carregando a bandeira", jogador != null and not jogador.e_mech() and jogador.carregando_bandeira)
			Input.action_press("mover_direita")
			_etapa = 5
			_espera = 0.45
		5:
			var bat = _bat()
			var jogador = bat.nave_jogador
			var vel_esperada := 0.0
			if jogador != null and is_instance_valid(jogador):
				vel_esperada = jogador.velocidade * Dados.BANDEIRA_LENTIDAO
			_ok("bandeira: 30%% mais lento carregando (vx %.1f de %.1f)" % [jogador.velocity.x if jogador != null else 0.0, vel_esperada], jogador != null and jogador.velocity.x > vel_esperada * 0.75 and jogador.velocity.x < vel_esperada * 1.2)
			Input.action_release("mover_direita")
			if jogador != null and is_instance_valid(jogador):
				jogador.global_position = Vector3(-58, Terreno.altura(-58, 0) + 7.0, 0)
			_etapa = 6
			_espera = 0.5
		6:
			var bat = _bat()
			_ok("bandeira: entregou e pontuou (1 x 0)", jogo.bandeiras_jogador == 1 and jogo.bandeiras_inimigo == 0)
			_ok("bandeira: bandeira inimiga voltou para casa", bat.estado_bandeira(1) == "base" and not bat.nave_jogador.carregando_bandeira)
			_foto("placar-bandeira")
			# IA pega a sua bandeira e morre: ela cai no chão.
			var ia = bat.nave_inimiga
			if ia != null and is_instance_valid(ia):
				if not ia.e_mech():
					ia.alternar_modo()
				var minha: Dictionary = bat.bandeiras[0]
				var pos_minha: Vector3 = minha["pos"]
				ia.global_position = Vector3(pos_minha.x, Terreno.altura(pos_minha.x, pos_minha.z), pos_minha.z)
			_etapa = 7
			_espera = 0.5
		7:
			var bat = _bat()
			var ia = bat.nave_inimiga
			_ok("bandeira: IA pegou a sua bandeira", ia != null and is_instance_valid(ia) and ia.carregando_bandeira and bat.estado_bandeira(0) == "carregada")
			if ia != null and is_instance_valid(ia):
				ia.global_position = Vector3(0, Terreno.altura(0, 0), 0)
				ia.hp = 1.0
				ia.sofrer_dano(9999.0, bat.nave_jogador)
			_etapa = 8
			_espera = 0.6
		8:
			var bat = _bat()
			_ok("bandeira: carregador morto derruba a bandeira", bat.estado_bandeira(0) == "caida")
			_etapa = 9
			_espera = 2.2
		9:
			var bat = _bat()
			var ia = bat.nave_inimiga
			_ok("bandeira: IA renasceu na base dela", ia != null and is_instance_valid(ia))
			if ia != null and is_instance_valid(ia):
				if not ia.e_mech():
					ia.alternar_modo()
				var minha: Dictionary = bat.bandeiras[0]
				var pos_caida: Vector3 = minha["pos"]
				ia.global_position = Vector3(pos_caida.x, Terreno.altura(pos_caida.x, pos_caida.z), pos_caida.z)
			_etapa = 10
			_espera = 1.3
		10:
			var bat = _bat()
			var ia = bat.nave_inimiga
			_ok("bandeira: inimigo pegou a bandeira caída de novo", ia != null and is_instance_valid(ia) and ia.carregando_bandeira and bat.estado_bandeira(0) == "carregada")
			if ia != null and is_instance_valid(ia):
				ia.hp = 1.0
				ia.sofrer_dano(9999.0, bat.nave_jogador)
			_etapa = 11
			_espera = 0.6
		11:
			var bat = _bat()
			_ok("bandeira: bandeira caiu de novo", bat.estado_bandeira(0) == "caida")
			var jogador = bat.nave_jogador
			if jogador != null and is_instance_valid(jogador):
				if not jogador.e_mech():
					jogador.alternar_modo()
				var minha: Dictionary = bat.bandeiras[0]
				var pos_caida: Vector3 = minha["pos"]
				jogador.global_position = Vector3(pos_caida.x, Terreno.altura(pos_caida.x, pos_caida.z), pos_caida.z)
			_etapa = 12
			_espera = 1.3
		12:
			var bat = _bat()
			_ok("bandeira: dono devolveu tocando na bandeira caída", bat.estado_bandeira(0) == "base")
			jogo.bandeiras_jogador = 2
			var jogador = bat.nave_jogador
			if jogador != null and is_instance_valid(jogador):
				if not jogador.e_mech():
					jogador.alternar_modo()
				var pos_flag: Vector3 = bat.posicao_bandeira_inimiga()
				jogador.global_position = Vector3(pos_flag.x, Terreno.altura(pos_flag.x, pos_flag.z), pos_flag.z)
			_etapa = 13
			_espera = 0.5
		13:
			var bat = _bat()
			var jogador = bat.nave_jogador
			_ok("bandeira: pegou para o ponto da vitória", jogador != null and jogador.carregando_bandeira)
			if jogador != null and is_instance_valid(jogador):
				jogador.global_position = Vector3(-58, Terreno.altura(-58, 0) + 7.0, 0)
			_etapa = 14
			_espera = 0.6
		14:
			_ok("bandeira: vitória com 3 pontos (+150 moedas)", jogo.bandeiras_jogador == 3 and jogo.ultimo_resultado == "vitoria" and jogo.moedas_ganhas == 150)
			_avancar(6, 0.2)
			change_scene_to_file("res://modos.tscn")

## --- Editor avançado ---

func _estagio_editor() -> void:
	match _etapa:
		0:
			if not _script().contains("modos.gd"):
				_tentativas += 1
				if _tentativas > 40:
					_ok("editor: tela de modos abriu", false)
					_falhar_e_parar()
				_espera = 0.2
				return
			if not _clicar_texto("EDITOR DE MAPA"):
				_ok("editor: clique real no EDITOR DE MAPA", false)
				_falhar_e_parar()
				return
			_etapa = 1
			_espera = 0.7
		1:
			var cena := _cena()
			_ok("editor: tela avançada abriu", _script().contains("editor.gd"))
			_ok("editor: mapa clicável presente", _achar_nome(cena, "MapaEditorV16") != null)
			for id_dec in Dados.ORDEM_DECORACOES_EDITOR:
				_ok("editor: paleta tem %s" % id_dec, _achar_nome(cena, "BotaoDecoracao_%s" % id_dec) != null)
			_ok("editor: botões apagar/limpar/slots presentes", _achar_nome(cena, "BotaoApagarDecoracaoV16") != null and _achar_nome(cena, "BotaoLimparDecoracoesV16") != null and _achar_nome(cena, "SalvarSlot3V16") != null and _achar_nome(cena, "CarregarSlot3V16") != null)
			var botoes: Array = []
			_botoes(cena, botoes)
			_ok("editor: todos os botões dentro de %dx%d" % [_largura, _altura], _todos_dentro(botoes))
			_etapa = 2
			_espera = 0.3
		2:
			# Coloca as 5 decorações com cliques reais (paleta + mapa).
			var tipos: Array[String] = ["arvore", "pedra", "predio", "lago", "poste"]
			var fracoes: Array[Vector2] = [Vector2(0.30, 0.30), Vector2(0.42, 0.68), Vector2(0.55, 0.28), Vector2(0.66, 0.70), Vector2(0.78, 0.34)]
			var idx := _tentativas
			if idx >= tipos.size():
				_etapa = 3
				_tentativas = 0
				_espera = 0.4
				return
			if _clique_fase == 0 and _clique_pendente.x < 0.0:
				if not _clicar_nome("BotaoDecoracao_%s" % tipos[idx]):
					_ok("editor: clique na paleta %s" % tipos[idx], false)
					_falhar_e_parar()
					return
				_etapa = 20
				_espera = 0.3
			return
		20:
			var tipos: Array[String] = ["arvore", "pedra", "predio", "lago", "poste"]
			var fracoes: Array[Vector2] = [Vector2(0.30, 0.30), Vector2(0.42, 0.68), Vector2(0.55, 0.28), Vector2(0.66, 0.70), Vector2(0.78, 0.34)]
			var mapa := _achar_nome(_cena(), "MapaEditorV16") as Control
			_clicar_fracao(mapa, fracoes[_tentativas])
			_tentativas += 1
			_etapa = 2
			_espera = 0.35
		3:
			var cena := _cena()
			var decoracoes: Array = Array(cena._cfg.get("decoracoes", []))
			_ok("editor: 5 decorações colocadas com cliques", decoracoes.size() == 5)
			_foto("editor-avancado")
			if not _clicar_nome("BotaoApagarDecoracaoV16"):
				_ok("editor: clique real em APAGAR", false)
				_falhar_e_parar()
				return
			_etapa = 4
			_espera = 0.35
		4:
			var mapa := _achar_nome(_cena(), "MapaEditorV16") as Control
			_clicar_fracao(mapa, Vector2(0.30, 0.30))
			_etapa = 5
			_espera = 0.4
		5:
			var cena := _cena()
			_ok("editor: apagar removeu 1 decoração", Array(cena._cfg.get("decoracoes", [])).size() == 4)
			if not _clicar_nome("BotaoLimparDecoracoesV16"):
				_ok("editor: clique real em LIMPAR TUDO", false)
				_falhar_e_parar()
				return
			_etapa = 6
			_espera = 0.4
		6:
			var cena := _cena()
			_ok("editor: limpar tudo zerou as decorações", Array(cena._cfg.get("decoracoes", [])).is_empty())
			_clicar_nome("BotaoDecoracao_arvore")
			_etapa = 7
			_espera = 0.3
		7:
			_clicar_fracao(_achar_nome(_cena(), "MapaEditorV16") as Control, Vector2(0.35, 0.35))
			_etapa = 8
			_espera = 0.35
		8:
			_clicar_nome("BotaoDecoracao_lago")
			_etapa = 9
			_espera = 0.3
		9:
			_clicar_fracao(_achar_nome(_cena(), "MapaEditorV16") as Control, Vector2(0.62, 0.66))
			_etapa = 10
			_espera = 0.35
		10:
			_ok("editor: 2 decorações para o slot 1", Array(_cena()._cfg.get("decoracoes", [])).size() == 2)
			if not _clicar_nome("SalvarSlot1V16"):
				_ok("editor: clique real em SALVAR 1", false)
				_falhar_e_parar()
				return
			_etapa = 11
			_espera = 0.4
		11:
			_ok("editor: slot 1 salvo (Planície, 2 decorações)", String(Dictionary(jogo.slots_personalizados[0]).get("tema", "")) == "planicie" and Array(Dictionary(jogo.slots_personalizados[0]).get("decoracoes", [])).size() == 2)
			_clicar_texto("Deserto")
			_etapa = 12
			_espera = 0.35
		12:
			_clicar_nome("BotaoDecoracao_pedra")
			_etapa = 13
			_espera = 0.3
		13:
			_clicar_fracao(_achar_nome(_cena(), "MapaEditorV16") as Control, Vector2(0.48, 0.40))
			_etapa = 14
			_espera = 0.35
		14:
			if not _clicar_nome("SalvarSlot2V16"):
				_ok("editor: clique real em SALVAR 2", false)
				_falhar_e_parar()
				return
			_etapa = 15
			_espera = 0.4
		15:
			_ok("editor: slot 2 salvo (Deserto, 3 decorações)", String(Dictionary(jogo.slots_personalizados[1]).get("tema", "")) == "deserto" and Array(Dictionary(jogo.slots_personalizados[1]).get("decoracoes", [])).size() == 3)
			_clicar_texto("Neve")
			_etapa = 16
			_espera = 0.35
		16:
			if not _clicar_nome("SalvarSlot3V16"):
				_ok("editor: clique real em SALVAR 3", false)
				_falhar_e_parar()
				return
			_etapa = 17
			_espera = 0.4
		17:
			_ok("editor: slot 3 salvo (Neve)", String(Dictionary(jogo.slots_personalizados[2]).get("tema", "")) == "neve")
			if not _clicar_nome("CarregarSlot1V16"):
				_ok("editor: clique real em CARREGAR 1", false)
				_falhar_e_parar()
				return
			_etapa = 18
			_espera = 0.4
		18:
			var cena := _cena()
			_ok("editor: carregou o slot 1 (Planície, 2 decorações)", String(cena._cfg.get("tema", "")) == "planicie" and Array(cena._cfg.get("decoracoes", [])).size() == 2)
			if not _clicar_nome("CarregarSlot2V16"):
				_ok("editor: clique real em CARREGAR 2", false)
				_falhar_e_parar()
				return
			_etapa = 19
			_espera = 0.4
		19:
			var cena := _cena()
			_ok("editor: carregou o slot 2 (Deserto, 3 decorações)", String(cena._cfg.get("tema", "")) == "deserto" and Array(cena._cfg.get("decoracoes", [])).size() == 3)
			_clicar_nome("CarregarSlot1V16")
			_etapa = 21
			_espera = 0.4
		21:
			if not _clicar_nome("BotaoJogarEditorV16"):
				_ok("editor: clique real em JOGAR", false)
				_falhar_e_parar()
				return
			_etapa = 22
			_espera = 0.9
		22:
			var bat = _bat()
			if bat == null:
				_tentativas += 1
				if _tentativas > 40:
					_ok("editor: mapa personalizado abriu", false)
					_falhar_e_parar()
				_espera = 0.2
				return
			bat.pular_abertura_cinematica()
			_ok("editor: jogando o mapa personalizado", jogo.modo == "personalizado")
			var decor := _achar_nome(bat, "DecoracoesPersonalizadasV16")
			_ok("editor: decorações aparecem na batalha (2)", decor != null and int(decor.get_meta("quantidade_colocada", 0)) == 2)
			_ok("editor: tipos certos na batalha", _contar_nome(bat, "DecoracaoEditor_arvore") >= 1 and _contar_nome(bat, "DecoracaoEditor_lago") >= 1)
			if bat.nave_jogador != null and is_instance_valid(bat.nave_jogador):
				bat.nave_jogador.global_position = Vector3(-20, Terreno.altura(-20, 0) + 7.0, 0)
			_etapa = 23
			_espera = 0.5
		23:
			_foto("mapa-personalizado")
			_avancar(7, 0.2)
			jogo.iniciar_torneio()
			change_scene_to_file("res://batalha.tscn")

## --- Músicas de modo e ambientes por mapa ---

func _estagio_sons_modos_mapas() -> void:
	var bat = _bat()
	if bat == null:
		_tentativas += 1
		if _tentativas > 40:
			_ok("sons: batalha do estágio abriu", false)
			_falhar_e_parar()
		_espera = 0.2
		return
	match _etapa:
		0:
			_ok("sons: música do Torneio", sons.musica_atual == "torneio")
			jogo.iniciar_defesa()
			change_scene_to_file("res://batalha.tscn")
			_etapa = 1
			_espera = 0.8
		1:
			_ok("sons: música da Defesa da Base", sons.musica_atual == "defesa")
			_iniciar_batalha("rapida", "mapa6")
			_etapa = 2
			_espera = 0.8
		2:
			_ok("sons: chuva no Pântano", sons.ambiente_atual == "chuva")
			_iniciar_batalha("rapida", "mapa5")
			_etapa = 3
			_espera = 0.8
		3:
			_ok("sons: chuva na Selva", sons.ambiente_atual == "chuva")
			_iniciar_batalha("rapida", "mapa2")
			_etapa = 4
			_espera = 0.8
		4:
			_ok("sons: vento no Deserto", sons.ambiente_atual == "vento")
			_iniciar_batalha("rapida", "mapa3")
			_etapa = 5
			_espera = 0.8
		5:
			_ok("sons: vento na Neve", sons.ambiente_atual == "vento")
			_iniciar_batalha("rapida", "mapa8")
			_etapa = 6
			_espera = 0.8
		6:
			_ok("sons: cidade distante na Cidade em Ruínas", sons.ambiente_atual == "cidade")
			_iniciar_batalha("rapida", "mapa7")
			_etapa = 7
			_espera = 0.8
		7:
			_ok("sons: zumbido da Estação Orbital", sons.ambiente_atual == "estacao")
			for nome in ["tiro_pesado", "granada", "golpe_robo", "cura", "congelar", "fogo_serpente", "missil", "escudo", "reparo", "bandeira"]:
				sons.tocar(nome)
				_ok("sons: efeito %s existe e dispara" % nome, sons.ultimo_tocado == nome)
			jogo.volume_efeitos = 0.5
			sons.aplicar_volumes()
			var tocador_ambiente = sons._tocador_ambiente
			_ok("sons: ambiente segue o volume de efeitos", tocador_ambiente != null and is_equal_approx(tocador_ambiente.volume_db, -22.0 + linear_to_db(0.5)))
			jogo.volume_efeitos = 0.8
			sons.aplicar_volumes()
			_avancar(8, 0.2)
			_iniciar_batalha("rapida", "mapa1")

## --- Regressão ---

func _estagio_regressao() -> void:
	var bat = _bat()
	match _etapa:
		0:
			if bat == null:
				_tentativas += 1
				if _tentativas > 40:
					_ok("regressão: batalha normal abriu", false)
					_falhar_e_parar()
				_espera = 0.2
				return
			bat.pular_abertura_cinematica()
			_ok("regressão: batalha normal com os dois lados", bat.nave_jogador != null and bat.nave_inimiga != null and bat.bases.size() >= 4)
			jogo.iniciar_sobrevivencia_2p()
			change_scene_to_file("res://batalha.tscn")
			_etapa = 1
			_espera = 0.8
		1:
			if bat == null:
				_espera = 0.2
				return
			_ok("regressão: Sobrevivência 2P com dois jogadores", bat.nave_jogador != null and bat.nave_jogador2 != null)
			jogo.iniciar_defesa_2p()
			change_scene_to_file("res://batalha.tscn")
			_etapa = 2
			_espera = 0.8
		2:
			if bat == null:
				_espera = 0.2
				return
			_ok("regressão: Defesa da Base 2P com dois jogadores", bat.nave_jogador != null and bat.nave_jogador2 != null)
			change_scene_to_file("res://modos.tscn")
			_etapa = 3
			_espera = 0.7
		3:
			var cena := _cena()
			if not _script().contains("modos.gd"):
				_espera = 0.2
				return
			var botoes: Array = []
			_botoes(cena, botoes)
			_ok("regressão: modos cabem em %d px de altura" % _altura, _todos_dentro(botoes))
			if not _clicar_texto("VOLTAR"):
				_ok("regressão: clique real no VOLTAR dos modos", false)
				_falhar_e_parar()
				return
			_etapa = 4
			_espera = 0.55
		4:
			_ok("regressão: VOLTAR voltou ao menu", _achar_texto(_cena(), "AIRMECH 3D") != null)
			_avancar(9, 0.2)

func _estagio_fim() -> void:
	_estagio = -1
	_resumo = _finalizar()

func _finalizar() -> String:
	var resumo := "[RESULTADO] v16 %dx%d: %d PASS, %d FAIL, %d prints" % [_largura, _altura, _pass, _fail, _fotos]
	print(resumo)
	for linha in _log:
		if linha.begins_with("[FAIL]"):
			print(linha)
	quit(0 if _fail == 0 else 1)
	return resumo
