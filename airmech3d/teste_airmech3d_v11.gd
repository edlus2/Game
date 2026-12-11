## Teste automatizado do AirMech 3D v11 (Godot 4.6, headless Xvfb).
## Cobertura: chefes novos Leviatã do Pântano (veneno) e Núcleo
## Ômega (escudo regenerativo + invocação), Boss Rush com 5 chefes
## (+1000 moedas), ondas 25/30 da Sobrevivência, tropas Antiaérea e
## Médico de Combate, skins animadas Neon/Camuflagem/Galáxia,
## conquistas novas (Colecionador retroativo, Guardião, Rei do
## Torneio 2P, Exterminador de Chefes), torneio versus 2P melhor
## de 3 (placar, empate repete, campeão +200), regressão v10
## (Pântano, Relâmpago/Fortaleza, Sobrevivência 2P) e v9 (torneio,
## Tanque/Lança-chamas, skin por conquista, editor).
## Uso: xvfb-run -a Godot --path . --resolution 1152x648 -s
##   res://teste_airmech3d_v11.gd -- --res=1152x648
## Saída: [RESULTADO] e prints em workspace/airmech3d-prints/.
extends SceneTree

var _fotos := 0
var _log: Array[String] = []
var _pass := 0
var _fail := 0
var _pasta_prints := "/home/hatch/workspace/airmech3d-prints"
var _modo_inicio := 0.0
var _estagio := -1
var _etapa := 0
var _estagio_espera := 0.0
var _clique_pendente := Vector2(-1, -1)
var _clique_fase := 0
var _resumo := ""
var jogo: Node = null
var sons: Node = null
var _tempo_autoload := 0.0
var _cor_antes := Color(0, 0, 0)
var _hp_antes := 0.0
var _ref_a: Node = null
var _ref_b: Node = null
var _ref_c: Node = null

func _initialize() -> void:
	_modo_inicio = Time.get_ticks_msec() / 1000.0
	var args := OS.get_cmdline_user_args()
	var largura := 1152
	var altura := 648
	for a in args:
		if String(a).begins_with("--res="):
			var partes := String(a).trim_prefix("--res=").split("x")
			largura = int(partes[0])
			altura = int(partes[1])
	root.size = Vector2i(largura, altura)
	DirAccess.remove_absolute("user://airmech3d_config.cfg")
	_estagio = 0
	print("[TESTE] v11 iniciado (config zerada, res=%dx%d)" % [largura, altura])

func _process(delta: float) -> bool:
	if _estagio == -1:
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
	if _estagio_espera > 0.0:
		_estagio_espera -= delta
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
		var mapas_todos: Array[String] = ["mapa1", "mapa2", "mapa3", "mapa4", "mapa5", "mapa6"]
		jogo.mapas_desbloqueados = mapas_todos
		jogo.moedas = 30000
		# Colecionador retroativo (v11): já começa com 5 naves — a
		# conquista nova tem que desbloquear ao verificar (como no
		# load do jogo de quem já tinha 5 naves antes da v11).
		var naves5: Array[String] = ["falcao", "trovao", "tita", "vespa", "colosso"]
		jogo.naves_possuidas = naves5
		jogo.verificar_conquistas()
		print("[TESTE] autoload pronto: moedas=%d naves=%s" % [int(jogo.moedas), str(jogo.naves_possuidas)])
		var cena_menu: PackedScene = load("res://menu.tscn")
		var menu = cena_menu.instantiate()
		root.add_child(menu)
		current_scene = menu
		_estagio = 1
		_estagio_espera = 0.5
		return false
	match _estagio:
		1:
			_estagio_menu()
		2:
			_estagio_modos()
		3:
			_estagio_loja_tropas()
		4:
			_estagio_loja_skins()
		5:
			_estagio_hangar()
		6:
			_estagio_batalha_tropas_neon()
		7:
			_estagio_skins_batalha()
		8:
			_estagio_boss_rush_vitoria()
		9:
			_estagio_boss_rush_derrota()
		10:
			_estagio_sobrevivencia_ondas()
		11:
			_estagio_sobrevivencia_2p()
		12:
			_estagio_torneio_versus()
		13:
			_estagio_regressao()
		14:
			_estagio_conquistas()
		15:
			_estagio_fim()
		_:
			return false
	return false

# ---------- utilidades ----------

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
	var tela := root.get_final_transform()
	_clique_pendente = tela * c.get_global_rect().get_center()
	_clique_fase = 0

func _achar_por_nome(raiz: Node, nome: String) -> Node:
	if raiz == null:
		return null
	if raiz.name == nome:
		return raiz
	for f in raiz.get_children():
		var r := _achar_por_nome(f, nome)
		if r != null:
			return r
	return null

func _achar_por_texto(raiz: Node, texto: String) -> Node:
	if raiz == null:
		return null
	if raiz is Button and String((raiz as Button).text).contains(texto):
		return raiz
	if raiz is Label and String((raiz as Label).text).contains(texto):
		return raiz
	for f in raiz.get_children():
		var r := _achar_por_texto(f, texto)
		if r != null:
			return r
	return null

func _cena_atual() -> Node:
	return current_scene

func _batalha_atual() -> Node:
	var cena := _cena_atual()
	if cena == null or cena.get_script() == null:
		return null
	if String(cena.get_script().resource_path).contains("batalha.gd"):
		return cena
	return null

func _botao_da_carta(cena: Node, nome: String) -> Button:
	var rot := _achar_por_texto(cena, nome)
	if rot == null:
		return null
	var no := rot.get_parent()
	while no != null and not (no is PanelContainer):
		no = no.get_parent()
	if no == null:
		return null
	for f in no.get_children():
		if f is VBoxContainer:
			for g in f.get_children():
				if g is Button:
					return g as Button
	return null

func _foto(nome: String) -> void:
	_fotos += 1
	var tex := root.get_texture()
	if tex == null:
		print("[TESTE] foto pulada (sem renderizacao): " + nome)
		return
	var img := tex.get_image()
	if img == null or img.get_width() <= 0:
		print("[TESTE] foto pulada (imagem vazia): " + nome)
		return
	DirAccess.make_dir_recursive_absolute(_pasta_prints)
	var caminho := "%s/%s-%dx%d-v11.png" % [_pasta_prints, nome, img.get_width(), img.get_height()]
	var err := img.save_png(caminho)
	if err == OK:
		print("[FOTO] " + caminho)

func _avancar(novo: int, espera := 0.5) -> void:
	_estagio = novo
	_etapa = 0
	_estagio_espera = espera

func _ir_para_modos() -> bool:
	var cena := _cena_atual()
	if cena == null:
		return false
	var jogar := _achar_por_texto(cena, "JOGAR") as Button
	if jogar == null:
		return false
	_clicar(jogar)
	return true

func _neutralizar_ia(bat) -> void:
	if bat.nave_inimiga != null and is_instance_valid(bat.nave_inimiga):
		bat.nave_inimiga.global_position = Vector3(70, Terreno.altura(70, 0) + 7.0, 0)
		bat.nave_inimiga._tempo_decisao = 999.0
		bat.nave_inimiga._alvo_captura = null
		var wps: Array[Vector3] = [Vector3(70, 0, 0)]
		bat.nave_inimiga._waypoints = wps
		bat.nave_inimiga._wp_idx = 0
	bat._intervalo_ia = 9999.0
	for t in bat.tropas.duplicate():
		if is_instance_valid(t) and t.dono == 1:
			t.queue_free()

func _voltar_menu_do_fim() -> bool:
	var cena := _cena_atual()
	if cena == null:
		return false
	if cena.get_script() != null and String(cena.get_script().resource_path).contains("menu.gd"):
		return true
	var menu := _achar_por_texto(cena, "MENU PRINCIPAL") as Button
	if menu == null:
		return false
	_clicar(menu)
	return true

func _matar_inimigos_onda(bat) -> void:
	if bat == null:
		return
	for t in bat.tropas.duplicate():
		if is_instance_valid(t) and int(t.get("dono")) == 1:
			t.sofrer_dano(10000.0)
	if bat.chefe != null and is_instance_valid(bat.chefe) and not bat.chefe.esta_morto():
		bat.chefe.sofrer_dano(100000.0)

func _forcar_chefe_boss_rush(bat) -> void:
	if bat != null:
		bat.tempo_preparo = 0.05

func _rolar_loja(cena: Node, para_baixo: bool) -> void:
	var rol := _achar_por_nome(cena, "RolagemLoja") as ScrollContainer
	if rol != null:
		rol.scroll_vertical = 100000 if para_baixo else 0

# ---------- estágios v11 ----------

func _estagio_menu() -> void:
	var menu := _cena_atual()
	if menu == null:
		return
	_ok("menu: rodapé mostra v11", _achar_por_texto(menu, "v11") != null)
	_ok("totais: 9 naves, 15 tropas, 14 skins, 6 mapas, 5 chefes, 18 conquistas",
		Dados.ORDEM_NAVES.size() == 9 and Dados.ORDEM_TODAS_TROPAS.size() == 15
		and Dados.ORDEM_SKINS.size() == 14 and Dados.ORDEM_MAPAS.size() == 6
		and Dados.ORDEM_CHEFES.size() == 5 and Dados.ORDEM_CONQUISTAS.size() == 18)
	_ok("conquista: Colecionador (5 naves) retroativo desbloqueou", jogo.conquistas_desbloqueadas.has("colecionador_5"))
	_ok("conquista: Colecionador Iniciante (3 naves) também", jogo.conquistas_desbloqueadas.has("colecionador"))
	_foto("menu-v11")
	if not _ir_para_modos():
		_estagio = -1
		_resumo = _finalizar()
		return
	_avancar(2, 0.8)

func _estagio_modos() -> void:
	var modos := _cena_atual()
	if modos == null:
		return
	_ok("modos: botão TORNEIO VERSUS 2P existe", _achar_por_texto(modos, "TORNEIO VERSUS 2P") != null)
	_ok("modos: BOSS RUSH mostra 5 CHEFES", _achar_por_texto(modos, "BOSS RUSH  —  5 CHEFES") != null)
	_ok("modos: TORNEIO 1P existe (regressão v9)", _achar_por_texto(modos, "TORNEIO  —  5 BATALHAS") != null)
	var voltar := _achar_por_texto(modos, "VOLTAR") as Button
	_ok("modos: VOLTAR existe", voltar != null)
	if voltar != null:
		var fim_y := voltar.get_global_rect().end.y
		_ok("modos: tudo cabe em 648px com o torneio versus (fim=%.0f)" % fim_y, fim_y <= 648.0)
	_foto("modos-torneio-versus")
	if voltar == null:
		_estagio = -1
		_resumo = _finalizar()
		return
	_clicar(voltar)
	# Próximo estágio já começa no menu: vai à loja.
	_avancar(3, 0.8)

## Loja (Soldados): compra Antiaérea e Médico + Tanque/Lança (v9).
func _estagio_loja_tropas() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		var loja := _achar_por_texto(cena, "LOJA") as Button
		if loja == null:
			return
		_clicar(loja)
		_etapa = 1
		_estagio_espera = 0.8
	elif _etapa == 1:
		var soldados := _achar_por_texto(cena, "SOLDADOS") as Button
		if soldados == null:
			return
		_clicar(soldados)
		_etapa = 2
		_estagio_espera = 0.8
	elif _etapa == 2:
		_ok("loja: ANTIAÉREA existe", _achar_por_texto(cena, "ANTIAÉREA") != null)
		_ok("loja: MÉDICO DE COMBATE existe", _achar_por_texto(cena, "MÉDICO DE COMBATE") != null)
		var da: Dictionary = Dados.TROPAS["antiaerea"]
		_ok("antiaerea: 600 moedas, HP 60, dano 25, alcance 12, custo $40",
			int(da["preco_moedas"]) == 600 and int(da["hp"]) == 60 and int(da["dano"]) == 25
			and float(da["alcance"]) == 12.0 and int(da["custo"]) == 40)
		var dm: Dictionary = Dados.TROPAS["medico"]
		_ok("medico: 500 moedas, HP 50, dano 0, cura 8 HP/s, custo $30",
			int(dm["preco_moedas"]) == 500 and int(dm["hp"]) == 50 and int(dm["dano"]) == 0
			and float(dm["cura"]) == 8.0 and int(dm["custo"]) == 30)
		_rolar_loja(cena, true)
		_etapa = 3
		_estagio_espera = 0.4
	elif _etapa == 3:
		var b := _botao_da_carta(cena, "ANTIAÉREA")
		_ok("loja: botão Antiaérea COMPRAR — 600", b != null and String(b.text).contains("COMPRAR — 600"))
		if b == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(b)
		_etapa = 4
		_estagio_espera = 0.8
	elif _etapa == 4:
		_ok("loja: Antiaérea comprada", jogo.tropas_possuidas.has("antiaerea"))
		var b := _botao_da_carta(cena, "MÉDICO DE COMBATE")
		_ok("loja: botão Médico COMPRAR — 500", b != null and String(b.text).contains("COMPRAR — 500"))
		if b == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(b)
		_etapa = 5
		_estagio_espera = 0.8
	elif _etapa == 5:
		_ok("loja: Médico comprado", jogo.tropas_possuidas.has("medico"))
		_foto("loja-tropas-novas")
		var b := _botao_da_carta(cena, "TANQUE PESADO")
		if b == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(b)
		_etapa = 6
		_estagio_espera = 0.8
	elif _etapa == 6:
		_ok("loja: Tanque Pesado comprado (regressão v9)", jogo.tropas_possuidas.has("tanque_pesado"))
		var b := _botao_da_carta(cena, "LANÇA-CHAMAS")
		if b == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(b)
		_etapa = 7
		_estagio_espera = 0.8
	elif _etapa == 7:
		_ok("loja: Lança-chamas comprado (regressão v9)", jogo.tropas_possuidas.has("lanca_chamas"))
		_rolar_loja(cena, false)
		_etapa = 8
		_estagio_espera = 0.4
	elif _etapa == 8:
		var skins := _achar_por_texto(cena, "SKINS") as Button
		if skins == null:
			return
		_clicar(skins)
		_avancar(4, 0.8)

## Loja (Skins): compra Neon/Camuflagem/Galáxia e equipa a Neon.
func _estagio_loja_skins() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		_ok("loja: NEON, CAMUFLAGEM e GALÁXIA existem",
			_achar_por_texto(cena, "NEON") != null and _achar_por_texto(cena, "CAMUFLAGEM") != null
			and _achar_por_texto(cena, "GALÁXIA") != null)
		_ok("skins: preços 400/300/600",
			int(Dados.SKINS["neon"]["preco"]) == 400 and int(Dados.SKINS["camuflagem"]["preco"]) == 300
			and int(Dados.SKINS["galaxia"]["preco"]) == 600)
		var b_cac := _botao_da_carta(cena, "CAÇADOR")
		_ok("skins: Caçador ainda trancado antes do Boss Rush", b_cac != null and String(b_cac.text).contains("BLOQUEADA"))
		_rolar_loja(cena, true)
		_etapa = 1
		_estagio_espera = 0.4
	elif _etapa == 1:
		var b := _botao_da_carta(cena, "NEON")
		_ok("loja: botão Neon COMPRAR — 400", b != null and String(b.text).contains("COMPRAR — 400"))
		if b == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(b)
		_etapa = 2
		_estagio_espera = 0.8
	elif _etapa == 2:
		_ok("loja: Neon comprada", jogo.skins_possuidas.has("neon"))
		var b := _botao_da_carta(cena, "CAMUFLAGEM")
		if b == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(b)
		_etapa = 3
		_estagio_espera = 0.8
	elif _etapa == 3:
		_ok("loja: Camuflagem comprada", jogo.skins_possuidas.has("camuflagem"))
		var b := _botao_da_carta(cena, "GALÁXIA")
		if b == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(b)
		_etapa = 4
		_estagio_espera = 0.8
	elif _etapa == 4:
		_ok("loja: Galáxia comprada", jogo.skins_possuidas.has("galaxia"))
		_foto("loja-skins-novas")
		var b := _botao_da_carta(cena, "NEON")
		_ok("loja: Neon mostra EQUIPAR", b != null and String(b.text).contains("EQUIPAR"))
		if b == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(b)
		_etapa = 5
		_estagio_espera = 0.8
	elif _etapa == 5:
		_ok("loja: Neon equipada", jogo.skin_equipada == "neon")
		var voltar := _achar_por_texto(cena, "VOLTAR") as Button
		if voltar == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(voltar)
		_avancar(5, 0.8)

## Hangar: Antiaérea e Médico aparecem; deck vira
## [soldado, antiaerea, medico] com cliques reais.
func _estagio_hangar() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		var hangar := _achar_por_texto(cena, "HANGAR / TROPAS") as Button
		if hangar == null:
			return
		_clicar(hangar)
		_etapa = 1
		_estagio_espera = 0.8
	elif _etapa == 1:
		_ok("hangar: ANTIAÉREA aparece", _achar_por_texto(cena, "ANTIAÉREA") != null)
		_ok("hangar: MÉDICO DE COMBATE aparece", _achar_por_texto(cena, "MÉDICO DE COMBATE") != null)
		# Deck cheio [soldado, tanque, artilharia]: tira tanque e
		# artilharia para caber as tropas novas.
		var b := _botao_da_carta(cena, "TANQUE LEVE")
		if b == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(b)
		_etapa = 2
		_estagio_espera = 0.5
	elif _etapa == 2:
		var b := _botao_da_carta(cena, "ARTILHARIA")
		if b == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(b)
		_etapa = 3
		_estagio_espera = 0.5
	elif _etapa == 3:
		_ok("hangar: deck com 1 tropa após tirar 2", jogo.deck.size() == 1)
		var b := _botao_da_carta(cena, "ANTIAÉREA")
		if b == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(b)
		_etapa = 4
		_estagio_espera = 0.5
	elif _etapa == 4:
		var b := _botao_da_carta(cena, "MÉDICO DE COMBATE")
		if b == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(b)
		_etapa = 5
		_estagio_espera = 0.5
	elif _etapa == 5:
		_ok("hangar: deck [soldado, antiaerea, medico] (máx 3)",
			jogo.deck.size() == 3 and jogo.deck.has("antiaerea") and jogo.deck.has("medico"))
		_foto("hangar-tropas-novas")
		var voltar := _achar_por_texto(cena, "VOLTAR") as Button
		if voltar == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(voltar)
		_avancar(6, 0.8)

## Batalha: Antiaérea acerta o drone e ignora o soldado terrestre;
## Médico cura o aliado ferido e não ataca; skin Neon pulsa.
func _estagio_batalha_tropas_neon() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		if not _ir_para_modos():
			return
		_etapa = 1
		_estagio_espera = 0.8
	elif _etapa == 1:
		var rapida := _achar_por_texto(cena, "BATALHA RÁPIDA  —  MAPA 1") as Button
		if rapida == null:
			return
		_clicar(rapida)
		_etapa = 2
		_estagio_espera = 1.2
	elif _etapa == 2:
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			return
		_neutralizar_ia(bat)
		for g in bat.guardas.duplicate():
			if is_instance_valid(g):
				g.queue_free()
		for b in bat.bases:
			b.guardas_vivos = 0
		_ok("neon: nave do jogador com efeito neon", bat.nave_jogador._skin_efeito == "neon")
		_cor_antes = bat.nave_jogador.cor_principal
		# Invoca Antiaérea (deck 1) e Médico (deck 2).
		jogo.energia = 100.0
		bat.invocar_tropa(1)
		jogo.energia = 100.0
		bat.invocar_tropa(2)
		_etapa = 3
		_estagio_espera = 0.5
	elif _etapa == 3:
		var bat = _batalha_atual()
		if bat == null:
			return
		var antiaerea = null
		var medico = null
		for t in bat.tropas:
			if is_instance_valid(t) and int(t.get("dono")) == 0:
				if String(t.get("tipo")) == "antiaerea":
					antiaerea = t
				elif String(t.get("tipo")) == "medico":
					medico = t
		_ok("batalha: Antiaérea invocada do deck", antiaerea != null)
		_ok("batalha: Médico invocado do deck", medico != null)
		if antiaerea == null or medico == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		# Posições do teste: Antiaérea no centro; drone inimigo a 8 m
		# (voador, dentro do alcance 12); soldado inimigo a 5 m
		# (terrestre, mais perto — tem que ser ignorado); Médico e
		# aliado ferido à esquerda; nave do jogador longe.
		antiaerea.global_position = Vector3(0, Terreno.altura(0, 0), 0)
		medico.global_position = Vector3(-30, Terreno.altura(-30, 0), 0)
		var aliado = load("res://tropa.gd").new()
		aliado.dono = 0
		aliado.tipo = "soldado"
		bat.add_child(aliado)
		aliado.global_position = Vector3(-28, Terreno.altura(-28, 0), 0)
		aliado.hp = 10.0
		bat.tropas.append(aliado)
		var drone = load("res://tropa.gd").new()
		drone.dono = 1
		drone.tipo = "drone"
		bat.add_child(drone)
		drone.global_position = Vector3(8, Terreno.altura(8, 0) + 3.0, 0)
		bat.tropas.append(drone)
		var soldado_ini = load("res://tropa.gd").new()
		soldado_ini.dono = 1
		soldado_ini.tipo = "soldado"
		bat.add_child(soldado_ini)
		soldado_ini.global_position = Vector3(5, Terreno.altura(5, 0), 0)
		bat.tropas.append(soldado_ini)
		bat.nave_jogador.global_position = Vector3(-70, Terreno.altura(-70, 0) + 7.0, 0)
		_ref_a = drone
		_ref_b = soldado_ini
		_ref_c = aliado
		_etapa = 4
		_estagio_espera = 1.6
	elif _etapa == 4:
		var bat = _batalha_atual()
		if bat == null:
			return
		var drone_ok := _ref_a == null or not is_instance_valid(_ref_a) or float(_ref_a.get("hp")) < float(_ref_a.get("hp_max"))
		_ok("antiaerea: acertou o drone voador", drone_ok)
		var soldado_ok := _ref_b != null and is_instance_valid(_ref_b) and float(_ref_b.get("hp")) >= float(_ref_b.get("hp_max"))
		_ok("antiaerea: ignorou o soldado terrestre (HP cheio)", soldado_ok)
		var aliado_ok := _ref_c != null and is_instance_valid(_ref_c) and float(_ref_c.get("hp")) > 16.0
		_ok("medico: curou o aliado ferido (hp=%.0f > 16)" % (float(_ref_c.get("hp")) if _ref_c != null and is_instance_valid(_ref_c) else -1.0), aliado_ok)
		var medico = null
		for t in bat.tropas:
			if is_instance_valid(t) and String(t.get("tipo")) == "medico":
				medico = t
		_ok("medico: não tem alvo de ataque", medico != null and medico.alvo == null)
		_ok("neon: cor da nave pulsa (mudou em 1,6 s)", bat.nave_jogador.cor_principal != _cor_antes)
		# Foto com a nave perto da Antiaérea (skin Neon visível).
		bat.nave_jogador.global_position = Vector3(-7, Terreno.altura(-7, 0) + 7.0, 0)
		_etapa = 5
		_estagio_espera = 0.8
	elif _etapa == 5:
		_foto("batalha-skin-neon")
		var bat = _batalha_atual()
		if bat != null:
			bat.sair_para_menu()
		_avancar(7, 0.8)

## Skins Camuflagem e Galáxia equipadas pela loja e vistas na batalha.
func _estagio_skins_batalha() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		var loja := _achar_por_texto(cena, "LOJA") as Button
		if loja == null:
			return
		_clicar(loja)
		_etapa = 1
		_estagio_espera = 0.8
	elif _etapa == 1:
		var skins := _achar_por_texto(cena, "SKINS") as Button
		if skins == null:
			return
		_clicar(skins)
		_etapa = 2
		_estagio_espera = 0.8
	elif _etapa == 2:
		_rolar_loja(cena, true)
		_etapa = 3
		_estagio_espera = 0.4
	elif _etapa == 3:
		var b := _botao_da_carta(cena, "CAMUFLAGEM")
		if b == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(b)
		_etapa = 4
		_estagio_espera = 0.8
	elif _etapa == 4:
		_ok("loja: Camuflagem equipada", jogo.skin_equipada == "camuflagem")
		var voltar := _achar_por_texto(cena, "VOLTAR") as Button
		if voltar == null:
			return
		_clicar(voltar)
		_etapa = 5
		_estagio_espera = 0.8
	elif _etapa == 5:
		if not _ir_para_modos():
			return
		_etapa = 6
		_estagio_espera = 0.8
	elif _etapa == 6:
		var rapida := _achar_por_texto(cena, "BATALHA RÁPIDA  —  MAPA 1") as Button
		if rapida == null:
			return
		_clicar(rapida)
		_etapa = 7
		_estagio_espera = 1.2
	elif _etapa == 7:
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			return
		_ok("camuflagem: efeito ativo na nave", bat.nave_jogador._skin_efeito == "camuflagem")
		_cor_antes = bat.nave_jogador.cor_principal
		_etapa = 8
		_estagio_espera = 1.2
	elif _etapa == 8:
		var bat = _batalha_atual()
		if bat == null:
			return
		_ok("camuflagem: tom de verde alterna devagar", bat.nave_jogador.cor_principal != _cor_antes)
		bat.sair_para_menu()
		_etapa = 9
		_estagio_espera = 0.8
	elif _etapa == 9:
		var loja := _achar_por_texto(cena, "LOJA") as Button
		if loja == null:
			return
		_clicar(loja)
		_etapa = 10
		_estagio_espera = 0.8
	elif _etapa == 10:
		var skins := _achar_por_texto(cena, "SKINS") as Button
		if skins == null:
			return
		_clicar(skins)
		_etapa = 11
		_estagio_espera = 0.8
	elif _etapa == 11:
		_rolar_loja(cena, true)
		_etapa = 12
		_estagio_espera = 0.4
	elif _etapa == 12:
		var b := _botao_da_carta(cena, "GALÁXIA")
		if b == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(b)
		_etapa = 13
		_estagio_espera = 0.8
	elif _etapa == 13:
		_ok("loja: Galáxia equipada", jogo.skin_equipada == "galaxia")
		var voltar := _achar_por_texto(cena, "VOLTAR") as Button
		if voltar == null:
			return
		_clicar(voltar)
		_etapa = 14
		_estagio_espera = 0.8
	elif _etapa == 14:
		if not _ir_para_modos():
			return
		_etapa = 15
		_estagio_espera = 0.8
	elif _etapa == 15:
		var rapida := _achar_por_texto(cena, "BATALHA RÁPIDA  —  MAPA 1") as Button
		if rapida == null:
			return
		_clicar(rapida)
		_etapa = 16
		_estagio_espera = 1.2
	elif _etapa == 16:
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			return
		_ok("galaxia: efeito ativo na nave", bat.nave_jogador._skin_efeito == "galaxia")
		_ok("galaxia: estrelas cintilantes criadas (%d)" % bat.nave_jogador._estrelas.size(), bat.nave_jogador._estrelas.size() >= 10)
		bat.sair_para_menu()
		_avancar(8, 0.8)

## Boss Rush com 5 chefes: habilidades do Leviatã (veneno) e do
## Ômega (escudo regenerativo + invocação), prêmio +1000 no total.
func _estagio_boss_rush_vitoria() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		if not _ir_para_modos():
			return
		_etapa = 1
		_estagio_espera = 0.8
	elif _etapa == 1:
		var br := _achar_por_texto(cena, "BOSS RUSH") as Button
		if br == null:
			return
		_clicar(br)
		_etapa = 2
		_estagio_espera = 1.2
	elif _etapa == 2:
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			return
		_ok("boss rush: modo boss_rush sem neutras", jogo.modo == "boss_rush" and bat.bases.size() == 2)
		_forcar_chefe_boss_rush(bat)
		_etapa = 3
		_estagio_espera = 0.8
	elif _etapa == 3:
		var bat = _batalha_atual()
		if bat == null or bat.chefe == null or not is_instance_valid(bat.chefe):
			return
		_ok("boss rush: chefe 1 é o Destruidor", bat._chefe_tipo_atual == "destruidor")
		_ok("boss rush: HUD mostra CHEFE 1 / 5", _achar_por_texto(bat, "CHEFE 1 / 5") != null)
		bat.chefe.sofrer_dano(100000.0)
		_etapa = 4
		_estagio_espera = 1.0
	elif _etapa == 4:
		var bat = _batalha_atual()
		if bat == null:
			return
		_ok("boss rush: 1 chefe derrotado, preparo do próximo", jogo.boss_rush_derrotados == 1 and bat.em_preparo)
		_forcar_chefe_boss_rush(bat)
		_etapa = 5
		_estagio_espera = 0.8
	elif _etapa == 5:
		var bat = _batalha_atual()
		if bat == null or bat.chefe == null or not is_instance_valid(bat.chefe):
			return
		_ok("boss rush: chefe 2 é a Rainha da Colmeia", bat._chefe_tipo_atual == "rainha")
		bat.chefe.sofrer_dano(100000.0)
		_etapa = 6
		_estagio_espera = 1.0
	elif _etapa == 6:
		var bat = _batalha_atual()
		if bat == null:
			return
		_forcar_chefe_boss_rush(bat)
		_etapa = 7
		_estagio_espera = 0.8
	elif _etapa == 7:
		var bat = _batalha_atual()
		if bat == null or bat.chefe == null or not is_instance_valid(bat.chefe):
			return
		_ok("boss rush: chefe 3 é o Titã de Aço", bat._chefe_tipo_atual == "tita")
		bat.chefe.sofrer_dano(100000.0)
		_etapa = 8
		_estagio_espera = 1.0
	elif _etapa == 8:
		var bat = _batalha_atual()
		if bat == null:
			return
		_forcar_chefe_boss_rush(bat)
		_etapa = 9
		_estagio_espera = 0.8
	elif _etapa == 9:
		var bat = _batalha_atual()
		if bat == null or bat.chefe == null or not is_instance_valid(bat.chefe):
			return
		_ok("boss rush: chefe 4 é o Leviatã do Pântano", bat._chefe_tipo_atual == "leviata")
		_ok("leviata: HP 900 (Normal)", absf(bat.chefe.hp_max - 900.0) < 1.0)
		_ok("boss rush: HUD mostra CHEFE 4 / 5", _achar_por_texto(bat, "CHEFE 4 / 5") != null)
		# Fixa o Leviatã e a nave do jogador lado a lado para a foto
		# e para o teste do veneno (dano do chefe zerado: só o veneno
		# pode tirar HP da nave).
		bat.chefe.velocidade = 0.0
		bat.chefe.dano = 0.0
		bat.chefe.global_position = Vector3(20, Terreno.altura(20, 0) + 7.0, 0)
		bat.nave_jogador.global_position = Vector3(26, Terreno.altura(26, 0) + 7.0, 0)
		bat.nave_jogador.hp = bat.nave_jogador.hp_max
		_hp_antes = bat.nave_jogador.hp
		# Aliado longe da nuvem (fora do raio de 10): não pode tomar
		# dano de veneno.
		var aliado = load("res://tropa.gd").new()
		aliado.dono = 0
		aliado.tipo = "soldado"
		bat.add_child(aliado)
		aliado.global_position = Vector3(54, Terreno.altura(54, 0), 0)
		bat.tropas.append(aliado)
		_ref_a = aliado
		_etapa = 10
		_estagio_espera = 0.8
	elif _etapa == 10:
		var bat = _batalha_atual()
		if bat == null or bat.chefe == null or not is_instance_valid(bat.chefe):
			return
		_foto("leviata-batalha")
		bat.chefe._tempo_veneno = 0.05
		_etapa = 11
		_estagio_espera = 2.5
	elif _etapa == 11:
		var bat = _batalha_atual()
		if bat == null:
			return
		_ok("leviata: veneno causou dano contínuo na nave (hp %.0f -> %.0f)" % [_hp_antes, bat.nave_jogador.hp],
			bat.nave_jogador.hp <= _hp_antes - 8.0)
		var fora_ok := _ref_a != null and is_instance_valid(_ref_a) and float(_ref_a.get("hp")) >= float(_ref_a.get("hp_max"))
		_ok("leviata: aliado fora do raio não tomou veneno", fora_ok)
		bat.nave_jogador.global_position = Vector3(-60, Terreno.altura(-60, 0) + 7.0, 0)
		if bat.chefe != null and is_instance_valid(bat.chefe):
			bat.chefe.sofrer_dano(100000.0)
		_etapa = 12
		_estagio_espera = 1.0
	elif _etapa == 12:
		var bat = _batalha_atual()
		if bat == null:
			return
		_ok("boss rush: 4 chefes derrotados", jogo.boss_rush_derrotados == 4)
		_forcar_chefe_boss_rush(bat)
		_etapa = 13
		_estagio_espera = 0.8
	elif _etapa == 13:
		var bat = _batalha_atual()
		if bat == null or bat.chefe == null or not is_instance_valid(bat.chefe):
			return
		_ok("boss rush: chefe 5 é o Núcleo Ômega", bat._chefe_tipo_atual == "omega")
		_ok("omega: HP 1500 (Normal)", absf(bat.chefe.hp_max - 1500.0) < 1.0)
		_ok("omega: escudo regenerativo cheio (200)", bat.chefe.escudo_chefe_atual == 200.0)
		bat.chefe.velocidade = 0.0
		bat.chefe.global_position = Vector3(20, Terreno.altura(20, 0) + 7.0, 0)
		_hp_antes = bat.chefe.hp
		bat.chefe.sofrer_dano(150.0)
		_ok("omega: escudo absorveu 150 sem tocar no HP", bat.chefe.hp == _hp_antes and bat.chefe.escudo_chefe_atual == 50.0)
		bat.chefe.sofrer_dano(100.0)
		_ok("omega: escudo quebrou e o resto (50) foi pro HP",
			bat.chefe.escudo_chefe_atual == 0.0 and absf(bat.chefe.hp - (_hp_antes - 50.0)) < 0.1)
		# Regeneração: 8 s sem tomar dano (acelera o relógio).
		bat.chefe._tempo_sem_dano = 7.9
		_etapa = 14
		_estagio_espera = 0.6
	elif _etapa == 14:
		var bat = _batalha_atual()
		if bat == null or bat.chefe == null or not is_instance_valid(bat.chefe):
			return
		_ok("omega: escudo regenerou após 8 s sem dano", bat.chefe.escudo_chefe_atual == 200.0)
		# Invocação: 2 soldados a cada 10 s (acelera o relógio).
		var antes := 0
		for t in bat.tropas:
			if is_instance_valid(t) and int(t.get("dono")) == 1:
				antes += 1
		_ref_a = null
		_hp_antes = float(antes)
		bat.chefe._tempo_invocar = 0.05
		_etapa = 15
		_estagio_espera = 1.0
	elif _etapa == 15:
		var bat = _batalha_atual()
		if bat == null or bat.chefe == null or not is_instance_valid(bat.chefe):
			return
		var agora := 0
		for t in bat.tropas:
			if is_instance_valid(t) and int(t.get("dono")) == 1:
				agora += 1
		_ok("omega: invocou 2 soldados (%d -> %d)" % [int(_hp_antes), agora], agora >= int(_hp_antes) + 2)
		bat.nave_jogador.global_position = Vector3(8, Terreno.altura(8, 0) + 7.0, 0)
		_etapa = 16
		_estagio_espera = 0.8
	elif _etapa == 16:
		var bat = _batalha_atual()
		if bat == null or bat.chefe == null or not is_instance_valid(bat.chefe):
			return
		_foto("omega-batalha")
		bat.chefe.sofrer_dano(100000.0)
		_etapa = 17
		_estagio_espera = 1.8
	elif _etapa == 17:
		var fim := _cena_atual()
		_ok("boss rush: 5º chefe leva à tela de fim", fim != null and fim.get_script() != null and String(fim.get_script().resource_path).contains("fim.gd"))
		_ok("boss rush: fim mostra os 5 chefes", _achar_por_texto(fim, "derrotou os 5 chefes") != null)
		_ok("boss rush: moedas ganhas == 1000 (5x100 + 500)", jogo.moedas_ganhas == 1000)
		_ok("boss rush: conquista Caçador de Chefes Lendário", jogo.conquistas_desbloqueadas.has("cacador_lendario"))
		_ok("conquista: Exterminador de Chefes (5 tipos)", jogo.conquistas_desbloqueadas.has("exterminador_chefes") and jogo.chefes_tipos.size() == 5)
		_ok("boss rush: 1 Boss Rush vencido", jogo.boss_rush_vencidos == 1)
		_foto("fim-boss-rush-v11")
		_etapa = 18
		_estagio_espera = 0.5
	elif _etapa == 18:
		if _voltar_menu_do_fim():
			_etapa = 19
			_estagio_espera = 0.8
	elif _etapa == 19:
		var cena2 := _cena_atual()
		if cena2 != null and cena2.get_script() != null and String(cena2.get_script().resource_path).contains("menu.gd"):
			_avancar(9, 0.5)
			return
		_voltar_menu_do_fim()
		_estagio_espera = 0.8

## Boss Rush (derrota no 4º chefe): encerra mostrando o progresso.
func _estagio_boss_rush_derrota() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		if not _ir_para_modos():
			return
		_etapa = 1
		_estagio_espera = 0.8
	elif _etapa == 1:
		var br := _achar_por_texto(cena, "BOSS RUSH") as Button
		if br == null:
			return
		_clicar(br)
		_etapa = 2
		_estagio_espera = 1.2
	elif _etapa == 2:
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			return
		_forcar_chefe_boss_rush(bat)
		_etapa = 3
		_estagio_espera = 0.8
	elif _etapa >= 3 and _etapa <= 5:
		# Mata os chefes 1-3 um a um (preparo forçado entre eles).
		var bat = _batalha_atual()
		if bat == null:
			return
		if bat.em_preparo:
			_forcar_chefe_boss_rush(bat)
			_estagio_espera = 0.8
			return
		if bat.chefe == null or not is_instance_valid(bat.chefe):
			_estagio_espera = 0.5
			return
		bat.chefe.sofrer_dano(100000.0)
		_etapa += 1
		_estagio_espera = 1.0
	elif _etapa == 6:
		var bat = _batalha_atual()
		if bat == null:
			return
		if bat.em_preparo:
			_forcar_chefe_boss_rush(bat)
			_estagio_espera = 0.8
			return
		if bat.chefe == null or not is_instance_valid(bat.chefe):
			_estagio_espera = 0.5
			return
		_ok("boss rush derrota: chegou ao 4º chefe (Leviatã)", bat._chefe_tipo_atual == "leviata" and jogo.boss_rush_derrotados == 3)
		var base_jog = bat.base_principal(0)
		if base_jog != null:
			base_jog.sofrer_dano(10000.0)
		_etapa = 7
		_estagio_espera = 1.8
	elif _etapa == 7:
		var fim := _cena_atual()
		_ok("boss rush derrota: fim mostra 3 de 5 chefes", _achar_por_texto(fim, "3 de 5 chefes") != null)
		_ok("boss rush derrota: moedas ganhas == 300 (3 chefes)", jogo.moedas_ganhas == 300)
		_etapa = 8
		_estagio_espera = 0.5
	elif _etapa == 8:
		if _voltar_menu_do_fim():
			_etapa = 9
			_estagio_espera = 0.8
	elif _etapa == 9:
		var cena2 := _cena_atual()
		if cena2 != null and cena2.get_script() != null and String(cena2.get_script().resource_path).contains("menu.gd"):
			_avancar(10, 0.5)
			return
		_voltar_menu_do_fim()
		_estagio_espera = 0.8

## Sobrevivência infinita: Leviatã na onda 25, Ômega na 30 e o
## ciclo dos 5 chefes depois disso.
func _estagio_sobrevivencia_ondas() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		if not _ir_para_modos():
			return
		_etapa = 1
		_estagio_espera = 0.8
	elif _etapa == 1:
		var sob := _achar_por_texto(cena, "SOBREVIVÊNCIA  —  10 ONDAS") as Button
		if sob == null:
			return
		_clicar(sob)
		_etapa = 2
		_estagio_espera = 1.2
	elif _etapa == 2:
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			return
		_ok("ondas: tipo por onda (25 Leviatã, 30 Ômega, 35 Destruidor, 55 Ômega)",
			bat._tipo_chefe_onda(25) == "leviata" and bat._tipo_chefe_onda(30) == "omega"
			and bat._tipo_chefe_onda(35) == "destruidor" and bat._tipo_chefe_onda(55) == "omega")
		# Pula para a véspera da onda 25 no modo infinito.
		jogo.sobrevivencia_infinita = true
		bat.onda_atual = 24
		bat.em_preparo = true
		bat.tempo_preparo = 0.05
		_etapa = 3
		_estagio_espera = 1.0
	elif _etapa == 3:
		var bat = _batalha_atual()
		if bat == null:
			return
		if bat.em_preparo or bat.onda_atual < 25:
			bat.tempo_preparo = 0.05
			_estagio_espera = 0.8
			return
		_ok("ondas: onda 25 é do Leviatã", bat.onda_atual == 25 and bat._chefe_tipo_atual == "leviata"
			and bat.chefe != null and is_instance_valid(bat.chefe))
		_etapa = 4
		_estagio_espera = 0.5
	elif _etapa == 4:
		# Ondas 25-30: força o preparo, espera a fila spawnar, mata
		# tudo. Na onda 30 confere o Ômega e encerra destruindo a base.
		var bat = _batalha_atual()
		if bat == null:
			return
		if bat.onda_atual >= 30 and not bat.em_preparo and bat.chefe != null and is_instance_valid(bat.chefe):
			_ok("ondas: onda 30 é do Núcleo Ômega", bat._chefe_tipo_atual == "omega")
			_ok("ondas: Ômega da onda 30 com escudo 200", bat.chefe.escudo_chefe_atual == 200.0)
			var base_jog = bat.base_principal(0)
			if base_jog != null:
				base_jog.sofrer_dano(10000.0)
			_etapa = 5
			_estagio_espera = 1.8
			return
		if bat.em_preparo:
			bat.tempo_preparo = 0.05
			_estagio_espera = 0.8
			return
		if not bat._fila_onda.is_empty():
			bat._fila_onda.clear()
		_matar_inimigos_onda(bat)
		_estagio_espera = 1.0
	elif _etapa == 5:
		var fim := _cena_atual()
		_ok("ondas: base caída no infinito leva ao fim", fim != null and fim.get_script() != null and String(fim.get_script().resource_path).contains("fim.gd"))
		_etapa = 6
		_estagio_espera = 0.5
	elif _etapa == 6:
		if _voltar_menu_do_fim():
			_etapa = 7
			_estagio_espera = 0.8
	elif _etapa == 7:
		var cena2 := _cena_atual()
		if cena2 != null and cena2.get_script() != null and String(cena2.get_script().resource_path).contains("menu.gd"):
			_avancar(11, 0.5)
			return
		_voltar_menu_do_fim()
		_estagio_espera = 0.8

## Sobrevivência 2P (regressão v10) + conquista Guardião (v11).
func _estagio_sobrevivencia_2p() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		if not _ir_para_modos():
			return
		_etapa = 1
		_estagio_espera = 0.8
	elif _etapa == 1:
		var s2 := _achar_por_texto(cena, "SOBREVIVÊNCIA  —  2 JOGADORES") as Button
		if s2 == null:
			return
		_clicar(s2)
		_etapa = 2
		_estagio_espera = 1.2
	elif _etapa == 2:
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			return
		_ok("surv 2p: 2 jogadores defendendo juntos (regressão v10)",
			jogo.modo == "sobrevivencia" and jogo.dois_jogadores
			and bat.nave_jogador2 != null and is_instance_valid(bat.nave_jogador2))
		bat.tempo_preparo = 0.05
		_etapa = 3
		_estagio_espera = 1.0
	elif _etapa == 3:
		var bat = _batalha_atual()
		var fim := _cena_atual()
		if fim != null and fim.get_script() != null and String(fim.get_script().resource_path).contains("fim.gd"):
			_etapa = 4
			_estagio_espera = 0.5
			return
		if bat == null:
			return
		if bat.em_preparo:
			bat.tempo_preparo = 0.05
			_estagio_espera = 0.8
			return
		if not bat._fila_onda.is_empty():
			bat._fila_onda.clear()
		_matar_inimigos_onda(bat)
		_estagio_espera = 1.0
	elif _etapa == 4:
		var fim := _cena_atual()
		_ok("surv 2p: vitória na onda 10 (regressão v10)", jogo.ondas_sobrevividas == 10)
		_ok("conquista: Guardião desbloqueada", jogo.conquistas_desbloqueadas.has("guardiao") and jogo.sobrevivencia_2p_vencidas >= 1)
		_foto("fim-sobrevivencia-2p-v11")
		_etapa = 5
		_estagio_espera = 0.5
	elif _etapa == 5:
		if _voltar_menu_do_fim():
			_etapa = 6
			_estagio_espera = 0.8
	elif _etapa == 6:
		var cena2 := _cena_atual()
		if cena2 != null and cena2.get_script() != null and String(cena2.get_script().resource_path).contains("menu.gd"):
			_avancar(12, 0.5)
			return
		_voltar_menu_do_fim()
		_estagio_espera = 0.8

## Torneio versus 2P: P1 vence a 1ª, empate na 2ª (repete), P1
## vence a repetição e é campeão 2 × 0 (+200 moedas, conquista).
func _estagio_torneio_versus() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		if not _ir_para_modos():
			return
		_etapa = 1
		_estagio_espera = 0.8
	elif _etapa == 1:
		var tv := _achar_por_texto(cena, "TORNEIO VERSUS 2P") as Button
		if tv == null:
			return
		_clicar(tv)
		_etapa = 2
		_estagio_espera = 1.2
	elif _etapa == 2:
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			return
		_ok("torneio versus: modo torneio_versus com P1 e P2",
			jogo.modo == "torneio_versus" and jogo.versus and jogo.torneio_versus_ativo
			and bat.nave_jogador != null and bat.nave_jogador2 != null)
		_ok("torneio versus: placar nasce 0 × 0", jogo.torneio_versus_placar_p1 == 0 and jogo.torneio_versus_placar_p2 == 0)
		_ok("torneio versus: HUD mostra o placar", _achar_por_texto(bat, "TORNEIO VERSUS") != null)
		var base_p2 = bat.base_principal(1)
		if base_p2 != null:
			base_p2.sofrer_dano(10000.0)
		_etapa = 3
		_estagio_espera = 2.4
	elif _etapa == 3:
		var intervalo := _cena_atual()
		_ok("torneio versus: intervalo após a 1ª partida",
			intervalo != null and intervalo.get_script() != null and String(intervalo.get_script().resource_path).contains("torneio_versus.gd"))
		_ok("torneio versus: placar P1 1 × 0 P2", jogo.torneio_versus_placar_p1 == 1 and jogo.torneio_versus_placar_p2 == 0)
		_ok("torneio versus: intervalo mostra placar e partida 2 de até 3",
			_achar_por_texto(intervalo, "P1 1 × 0 P2") != null and _achar_por_texto(intervalo, "partida 2 de até 3") != null)
		_foto("intervalo-torneio-versus")
		var continuar := _achar_por_texto(intervalo, "CONTINUAR") as Button
		if continuar == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(continuar)
		_etapa = 4
		_estagio_espera = 1.2
	elif _etapa == 4:
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			return
		_ok("torneio versus: 2ª partida aberta, placar mantido",
			jogo.modo == "torneio_versus" and jogo.torneio_versus_placar_p1 == 1)
		# Empate: as duas bases principais caem juntas.
		var b0 = bat.base_principal(0)
		var b1 = bat.base_principal(1)
		if b0 != null:
			b0.sofrer_dano(10000.0)
		if b1 != null:
			b1.sofrer_dano(10000.0)
		_etapa = 5
		_estagio_espera = 2.6
	elif _etapa == 5:
		var intervalo := _cena_atual()
		_ok("torneio versus: empate volta ao intervalo",
			intervalo != null and intervalo.get_script() != null and String(intervalo.get_script().resource_path).contains("torneio_versus.gd"))
		_ok("torneio versus: empate não conta ponto (segue 1 × 0)",
			jogo.torneio_versus_empate and jogo.torneio_versus_placar_p1 == 1 and jogo.torneio_versus_placar_p2 == 0)
		_ok("torneio versus: intervalo avisa o empate", _achar_por_texto(intervalo, "Empate") != null)
		var continuar := _achar_por_texto(intervalo, "CONTINUAR") as Button
		if continuar == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(continuar)
		_etapa = 6
		_estagio_espera = 1.2
	elif _etapa == 6:
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			return
		_ok("torneio versus: partida repetida após o empate", jogo.modo == "torneio_versus" and jogo.torneio_versus_ativo)
		var base_p2 = bat.base_principal(1)
		if base_p2 != null:
			base_p2.sofrer_dano(10000.0)
		_etapa = 7
		_estagio_espera = 2.6
	elif _etapa == 7:
		var fim := _cena_atual()
		_ok("torneio versus: campeão leva à tela de fim",
			fim != null and fim.get_script() != null and String(fim.get_script().resource_path).contains("fim.gd"))
		_ok("torneio versus: P1 campeão com placar 2 × 0",
			jogo.torneio_versus_campeao == 1 and jogo.torneio_versus_placar_p1 == 2 and jogo.torneio_versus_placar_p2 == 0)
		_ok("torneio versus: fim mostra campeão e placar final",
			_achar_por_texto(fim, "CAMPEÃO") != null and _achar_por_texto(fim, "P1 2 × 0 P2") != null)
		_ok("torneio versus: prêmio +200 na partida final (moedas ganhas == 300)", jogo.moedas_ganhas == 300)
		_ok("conquista: Rei do Torneio 2P desbloqueada", jogo.conquistas_desbloqueadas.has("rei_torneio_2p") and jogo.torneios_versus_vencidos == 1)
		_foto("fim-torneio-versus")
		_etapa = 8
		_estagio_espera = 0.5
	elif _etapa == 8:
		if _voltar_menu_do_fim():
			_etapa = 9
			_estagio_espera = 0.8
	elif _etapa == 9:
		var cena2 := _cena_atual()
		if cena2 != null and cena2.get_script() != null and String(cena2.get_script().resource_path).contains("menu.gd"):
			_avancar(13, 0.5)
			return
		_voltar_menu_do_fim()
		_estagio_espera = 0.8

## Regressão v10/v9: Pântano, Relâmpago/Fortaleza, torneio 1P,
## editor e skin Caçador desbloqueada pelo Boss Rush.
func _estagio_regressao() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		if not _ir_para_modos():
			return
		_etapa = 1
		_estagio_espera = 0.8
	elif _etapa == 1:
		var pantano := _achar_por_texto(cena, "BATALHA RÁPIDA  —  MAPA 6: PÂNTANO") as Button
		if pantano == null:
			return
		_clicar(pantano)
		_etapa = 2
		_estagio_espera = 1.2
	elif _etapa == 2:
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			return
		_ok("regressao v10: batalha no Pântano (tema pantano)", jogo.mapa_id == "mapa6" and jogo.tema_batalha() == "pantano")
		bat.sair_para_menu()
		_etapa = 3
		_estagio_espera = 0.8
	elif _etapa == 3:
		var loja := _achar_por_texto(cena, "LOJA") as Button
		if loja == null:
			return
		_clicar(loja)
		_etapa = 4
		_estagio_espera = 0.8
	elif _etapa == 4:
		_rolar_loja(cena, true)
		_etapa = 5
		_estagio_espera = 0.4
	elif _etapa == 5:
		var b := _botao_da_carta(cena, "RELÂMPAGO")
		if b == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(b)
		_etapa = 6
		_estagio_espera = 0.8
	elif _etapa == 6:
		_ok("regressao v10: Relâmpago comprado", jogo.naves_possuidas.has("relampago"))
		var b := _botao_da_carta(cena, "FORTALEZA")
		if b == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(b)
		_etapa = 7
		_estagio_espera = 0.8
	elif _etapa == 7:
		_ok("regressao v10: Fortaleza comprada", jogo.naves_possuidas.has("fortaleza"))
		_rolar_loja(cena, false)
		_etapa = 8
		_estagio_espera = 0.4
	elif _etapa == 8:
		var skins := _achar_por_texto(cena, "SKINS") as Button
		if skins == null:
			return
		_clicar(skins)
		_etapa = 9
		_estagio_espera = 0.8
	elif _etapa == 9:
		_rolar_loja(cena, true)
		_etapa = 10
		_estagio_espera = 0.4
	elif _etapa == 10:
		var b_cac := _botao_da_carta(cena, "CAÇADOR")
		_ok("regressao v9: skin Caçador desbloqueada (EQUIPAR)", b_cac != null and String(b_cac.text).contains("EQUIPAR"))
		var voltar := _achar_por_texto(cena, "VOLTAR") as Button
		if voltar == null:
			return
		_clicar(voltar)
		_etapa = 11
		_estagio_espera = 0.8
	elif _etapa == 11:
		if not _ir_para_modos():
			return
		_etapa = 12
		_estagio_espera = 0.8
	elif _etapa == 12:
		var torneio := _achar_por_texto(cena, "TORNEIO  —  5 BATALHAS") as Button
		if torneio == null:
			return
		_clicar(torneio)
		_etapa = 13
		_estagio_espera = 1.2
	elif _etapa == 13:
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			return
		_ok("regressao v9: torneio 1P rodada 1", jogo.modo == "torneio" and jogo.torneio_rodada == 1)
		_neutralizar_ia(bat)
		var base_ini = bat.base_principal(1)
		if base_ini != null:
			base_ini.sofrer_dano(10000.0)
		_etapa = 14
		_estagio_espera = 1.8
	elif _etapa == 14:
		var intervalo := _cena_atual()
		_ok("regressao v9: intervalo do torneio 1P", intervalo != null and intervalo.get_script() != null and String(intervalo.get_script().resource_path).contains("torneio.gd"))
		var desistir := _achar_por_texto(intervalo, "DESISTIR") as Button
		if desistir == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(desistir)
		_etapa = 15
		_estagio_espera = 0.8
	elif _etapa == 15:
		_ok("regressao v9: desistir encerra o torneio 1P", not jogo.torneio_ativo)
		if not _ir_para_modos():
			return
		_etapa = 16
		_estagio_espera = 0.8
	elif _etapa == 16:
		var editor := _achar_por_texto(cena, "EDITOR DE MAPA") as Button
		if editor == null:
			return
		_clicar(editor)
		_etapa = 17
		_estagio_espera = 0.8
	elif _etapa == 17:
		var jogar := _achar_por_texto(cena, "JOGAR") as Button
		if jogar == null:
			return
		_clicar(jogar)
		_etapa = 18
		_estagio_espera = 1.2
	elif _etapa == 18:
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			return
		_ok("regressao v9: editor joga no mapa personalizado", jogo.modo == "personalizado")
		bat.sair_para_menu()
		_avancar(14, 0.8)

## Tela de conquistas: 18 no total, cabe em 648 px.
func _estagio_conquistas() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		var conquistas := _achar_por_texto(cena, "CONQUISTAS") as Button
		if conquistas == null:
			return
		_clicar(conquistas)
		_etapa = 1
		_estagio_espera = 0.8
	elif _etapa == 1:
		var total := _achar_por_nome(cena, "TotalConquistas") as Label
		_ok("conquistas: total mostra / 18", total != null and String(total.text).contains("/ 18"))
		_ok("conquistas: novas aparecem (Colecionador, Guardião, Rei, Exterminador)",
			_achar_por_texto(cena, "Guardião") != null and _achar_por_texto(cena, "Rei do Torneio 2P") != null
			and _achar_por_texto(cena, "Exterminador de Chefes") != null)
		var voltar := _achar_por_texto(cena, "VOLTAR") as Button
		_ok("conquistas: VOLTAR existe", voltar != null)
		if voltar != null:
			var fim_y := voltar.get_global_rect().end.y
			_ok("conquistas: tudo cabe em 648px com 18 conquistas (fim=%.0f)" % fim_y, fim_y <= 648.0)
		_foto("conquistas-v11")
		if voltar == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(voltar)
		_avancar(15, 0.8)

func _estagio_fim() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	var patente := _achar_por_nome(cena, "RotuloPatente") as Label
	_ok("final: menu mostra a patente", patente != null)
	_ok("final: XP persistido (> 0)", jogo.xp > 0)
	_ok("final: conquistas novas todas desbloqueadas",
		jogo.conquistas_desbloqueadas.has("colecionador_5") and jogo.conquistas_desbloqueadas.has("guardiao")
		and jogo.conquistas_desbloqueadas.has("rei_torneio_2p") and jogo.conquistas_desbloqueadas.has("exterminador_chefes"))
	_foto("menu-final-v11")
	_estagio = -1
	_resumo = _finalizar()

func _finalizar() -> String:
	var duracao := Time.get_ticks_msec() / 1000.0 - _modo_inicio
	print("[RESULTADO] %d PASS, %d FAIL, %d fotos, %.0fs" % [_pass, _fail, _fotos, duracao])
	for l in _log:
		print(l)
	quit()
	return "[RESULTADO] %d PASS, %d FAIL" % [_pass, _fail]
