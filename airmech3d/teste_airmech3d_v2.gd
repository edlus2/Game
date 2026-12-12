extends SceneTree
## Teste automatizado da v2 do AirMech 3D: bônus de lançamento, loja
## (bloqueio sem moedas, compras, equipar), desbloqueio sequencial
## dos mapas, batalhas nos 3 temas (nave equipada, skin, HP da IA),
## recompensa em moedas na tela de fim e tropa comprada no Hangar.
## Uso: xvfb-run godot --path <airmech3d> --script res://teste_airmech3d_v2.gd -- --res=1152x648
## Prints em ~/workspace/airmech3d-prints/<prefixo>-*-v2.png
## No fim o arquivo de config é apagado, para o jogo do usuário
## começar limpo (com o bônus de 150 moedas da v2).

const WS := "/home/hatch/workspace/airmech3d-prints/"
const CONFIG := "user://airmech3d_config.cfg"

var etapa := 0
var tempo_etapa := 0.0
var tempo_total := 0.0
var falhas: Array[String] = []
var acertos: Array[String] = []
var finalizado := false
var prefixo := "1152-"
var _clique_pendente := Vector2(-1, -1)
var _clique_fase := 0
var jogo: Node = null
var _terreno: GDScript = null

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var largura := 1152
	var altura := 648
	for a in args:
		if String(a).begins_with("--res="):
			var partes := String(a).trim_prefix("--res=").split("x")
			largura = int(partes[0])
			altura = int(partes[1])
	prefixo = "%dx%d-" % [largura, altura]
	root.size = Vector2i(largura, altura)
	DirAccess.make_dir_recursive_absolute(WS)
	if root.get_node_or_null("Jogo") == null:
		var j = load("res://game_manager.gd").new()
		j.name = "Jogo"
		root.add_child(j)
	jogo = root.get_node_or_null("Jogo")
	_terreno = load("res://terreno.gd")
	if root.get_node_or_null("Sons") == null:
		var s = load("res://sons.gd").new()
		s.name = "Sons"
		root.add_child(s)
	# Estado determinístico: apaga o config e recomeça do zero.
	DirAccess.remove_absolute(CONFIG)
	jogo.redefinir_progresso()
	jogo._carregar_config()
	print("[TESTE V2] inicio, res=%dx%d" % [largura, altura])
	var cena_menu: PackedScene = load("res://menu.tscn")
	var menu = cena_menu.instantiate()
	root.add_child(menu)
	current_scene = menu

func _process(delta: float) -> bool:
	if finalizado:
		return false
	tempo_total += delta
	if tempo_total > 420.0:
		falhas.append("tempo total excedido (420s)")
		_resumo()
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
	tempo_etapa += delta
	match etapa:
		0:
			if tempo_etapa >= 1.5:
				_check(jogo.moedas == 150, "bônus de lançamento da v2: +150 moedas (%d)" % jogo.moedas)
				_check(jogo.bonus_v2_recebido, "flag do bônus marcada (não repete)")
				jogo.moedas = 0
				jogo.salvar_config()
				var menu = _cena("Menu")
				_check(menu != null, "menu carregou")
				_check(_achar_botao(menu, "LOJA") != null, "botao LOJA existe no menu")
				_check(_achar_rotulo(menu, "MOEDAS: 150") != null, "menu mostra MOEDAS: 150 (bônus)")
				_foto("menu-v2.png")
				_clicar(_achar_botao(menu, "LOJA"))
				_avancar()
		1:
			if tempo_etapa >= 0.8:
				var loja = _cena("Loja")
				_check(loja != null, "loja carregou")
				_check(_achar_rotulo(loja, "MOEDAS: 0") != null, "loja mostra MOEDAS: 0")
				for txt in ["FALCÃO", "TROVÃO", "TITÃ"]:
					_check(_achar_rotulo(loja, txt) != null, "carta nave %s existe" % txt)
				var cartao_t := _achar_cartao(loja, "TROVÃO")
				var b_t := _achar_botao_prefixo(cartao_t, "Sem moedas")
				_check(b_t != null and not b_t.disabled, "Trovão sem moedas: botão clicável (erro sonoro na v4)")
				var cartao_f := _achar_cartao(loja, "FALCÃO")
				_check(_achar_botao(cartao_f, "EQUIPADA ✓") != null, "Falcão mostra EQUIPADA")
				_foto("loja-naves-v2.png")
				_clicar(_achar_botao(loja, "SKINS"))
				_avancar()
		2:
			if tempo_etapa >= 0.8:
				var loja = _cena("Loja")
				for txt in ["PADRÃO", "DOURADA", "CARMESIM", "ESMERALDA"]:
					_check(_achar_rotulo(loja, txt) != null, "skin %s existe" % txt)
				var cartao_d := _achar_cartao(loja, "DOURADA")
				var b_d := _achar_botao_prefixo(cartao_d, "Sem moedas")
				_check(b_d != null and not b_d.disabled, "skin Dourada sem moedas: botão clicável (erro sonoro na v4)")
				_foto("loja-skins-v2.png")
				_clicar(_achar_botao(loja, "SOLDADOS"))
				_avancar()
		3:
			if tempo_etapa >= 0.8:
				var loja = _cena("Loja")
				for txt in ["ATIRADOR", "FOGUETEIRO"]:
					_check(_achar_rotulo(loja, txt) != null, "tropa %s existe na loja" % txt)
				var cartao_a := _achar_cartao(loja, "ATIRADOR")
				var b_a := _achar_botao_prefixo(cartao_a, "Sem moedas")
				_check(b_a != null and not b_a.disabled, "Atirador sem moedas: botão clicável (erro sonoro na v4)")
				_foto("loja-soldados-v2.png")
				jogo.moedas = 1000
				jogo.salvar_config()
				_clicar(_achar_botao(loja, "VOLTAR"))
				_avancar()
		4:
			if tempo_etapa >= 0.8:
				var menu = _cena("Menu")
				_check(_achar_rotulo(menu, "MOEDAS: 1000") != null, "menu mostra MOEDAS: 1000")
				_clicar(_achar_botao(menu, "LOJA"))
				_avancar()
		5:
			if tempo_etapa >= 0.8:
				var loja = _cena("Loja")
				_check(_achar_rotulo(loja, "MOEDAS: 1000") != null, "loja mostra MOEDAS: 1000")
				var cartao_t := _achar_cartao(loja, "TROVÃO")
				_clicar(_achar_botao_prefixo(cartao_t, "COMPRAR"))
				_avancar()
		6:
			if tempo_etapa >= 0.7:
				_check(jogo.moedas == 700, "Trovão comprado: moedas 1000 -> 700 (%d)" % jogo.moedas)
				_check(jogo.naves_possuidas.has("trovao"), "Trovão na lista de possuidas")
				var loja = _cena("Loja")
				var cartao_t := _achar_cartao(loja, "TROVÃO")
				_clicar(_achar_botao(cartao_t, "EQUIPAR"))
				_avancar()
		7:
			if tempo_etapa >= 0.7:
				_check(jogo.nave_equipada == "trovao", "Trovão equipado")
				var loja = _cena("Loja")
				_clicar(_achar_botao(loja, "SKINS"))
				_avancar()
		8:
			if tempo_etapa >= 0.8:
				var loja = _cena("Loja")
				var cartao_d := _achar_cartao(loja, "DOURADA")
				_clicar(_achar_botao_prefixo(cartao_d, "COMPRAR"))
				_avancar()
		9:
			if tempo_etapa >= 0.7:
				_check(jogo.moedas == 550, "Dourada comprada: moedas 700 -> 550 (%d)" % jogo.moedas)
				_check(jogo.skins_possuidas.has("dourada"), "Dourada na lista de possuidas")
				var loja = _cena("Loja")
				var cartao_d := _achar_cartao(loja, "DOURADA")
				_clicar(_achar_botao(cartao_d, "EQUIPAR"))
				_avancar()
		10:
			if tempo_etapa >= 0.7:
				_check(jogo.skin_equipada == "dourada", "skin Dourada equipada")
				var loja = _cena("Loja")
				_clicar(_achar_botao(loja, "SOLDADOS"))
				_avancar()
		11:
			if tempo_etapa >= 0.8:
				var loja = _cena("Loja")
				var cartao_a := _achar_cartao(loja, "ATIRADOR")
				_clicar(_achar_botao_prefixo(cartao_a, "COMPRAR"))
				_avancar()
		12:
			if tempo_etapa >= 0.7:
				_check(jogo.moedas == 350, "Atirador comprado: moedas 550 -> 350 (%d)" % jogo.moedas)
				_check(jogo.tropas_possuidas.has("atirador"), "Atirador na lista de possuidas")
				var loja = _cena("Loja")
				_clicar(_achar_botao(loja, "VOLTAR"))
				_avancar()
		13:
			if tempo_etapa >= 0.8:
				var menu = _cena("Menu")
				_clicar(_achar_botao(menu, "HANGAR / TROPAS"))
				_avancar()
		14:
			if tempo_etapa >= 0.8:
				var hangar = _cena("Hangar")
				_check(hangar != null, "hangar carregou")
				_check(_achar_rotulo(hangar, "ATIRADOR") != null, "Atirador aparece no Hangar")
				_check(_achar_rotulo(hangar, "FOGUETEIRO") == null, "Fogueteiro não aparece (não comprado)")
				_check(_achar_rotulo(hangar, "Trovão") != null, "hangar mostra nave Trovão equipada")
				_check(_achar_rotulo(hangar, "Dourada") != null, "hangar mostra skin Dourada equipada")
				var cartao_art := _achar_cartao(hangar, "ARTILHARIA")
				_clicar(_achar_botao(cartao_art, "NO DECK ✓"))
				_avancar()
		15:
			if tempo_etapa >= 0.6:
				_check(not jogo.deck.has("artilharia"), "artilharia saiu do deck")
				var hangar = _cena("Hangar")
				var cartao_a := _achar_cartao(hangar, "ATIRADOR")
				_clicar(_achar_botao(cartao_a, "ADICIONAR"))
				_avancar()
		16:
			if tempo_etapa >= 0.6:
				_check(jogo.deck.has("atirador") and jogo.deck.size() == 3, "Atirador entrou no deck (3 tropas)")
				_foto("hangar-v2.png")
				var hangar = _cena("Hangar")
				_clicar(_achar_botao(hangar, "JOGAR COM ESTE DECK"))
				_avancar()
		17:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				_check(modos != null, "tela de modos carregou")
				var m2 := _achar_botao(modos, "🔒  MAPA 2: DESERTO  —  Vença o mapa Planície")
				_check(m2 != null and m2.disabled, "Mapa 2 trancado antes da vitória no Mapa 1")
				var m3 := _achar_botao(modos, "🔒  MAPA 3: NEVE  —  Vença o mapa Deserto")
				_check(m3 != null and m3.disabled, "Mapa 3 trancado")
				_foto("modos-v2.png")
				_clicar(_achar_botao(modos, "CAMPANHA  —  MAPA 1: PLANÍCIE"))
				_avancar()
		18:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(jogo.modo == "campanha" and jogo.mapa_id == "mapa1", "campanha Mapa 1 ativa")
				_check(_terreno.tema_atual == "planicie", "tema da batalha é Planície")
				_check(batalha.bases.size() == 4, "4 bases no Mapa 1")
				var nave = batalha.nave_jogador
				_check(absf(nave.velocidade - 28.0) < 0.5, "nave Trovão: velocidade 28 (%.1f)" % nave.velocidade)
				_check(absf(nave.hp_max - 90.0) < 0.5, "nave Trovão: HP máx 90 (%.1f)" % nave.hp_max)
				_check(nave.cor_principal == Color(1.0, 0.8, 0.2), "skin Dourada aplicada na nave")
				jogo.energia = 100.0
				Input.action_press("invocar_3")
				_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha Mapa 1 não ficou pronta em 40s")
				_resumo()
		19:
			if tempo_etapa >= 0.5:
				Input.action_release("invocar_3")
				var batalha = _cena("Batalha")
				var tem_atirador := false
				for t in batalha.tropas:
					if is_instance_valid(t) and t.dono == 0 and t.tipo == "atirador":
						tem_atirador = true
				_check(tem_atirador, "atalho 3 invocou o Atirador")
				_foto("batalha-trovao-v2.png")
				var inimiga = batalha.base_principal(1)
				inimiga.sofrer_dano(9999.0)
				_avancar()
		20:
			if tempo_etapa >= 1.8:
				var fim = _cena("Fim")
				_check(fim != null, "tela de fim carregou após vencer o Mapa 1")
				_check(_achar_rotulo(fim, "VITÓRIA!") != null, "tela mostra VITÓRIA!")
				_check(_achar_rotulo(fim, "Moedas ganhas: +100") != null, "fim mostra +100 moedas")
				_check(_achar_rotulo(fim, "Novo mapa desbloqueado: Deserto!") != null, "fim anuncia Deserto desbloqueado")
				_check(jogo.moedas == 450, "moedas 350 -> 450 após vitória (%d)" % jogo.moedas)
				_check(jogo.mapas_desbloqueados.has("mapa2"), "Mapa 2 desbloqueado no progresso")
				_foto("fim-moedas-v2.png")
				_clicar(_achar_botao(fim, "MENU PRINCIPAL"))
				_avancar()
		21:
			if tempo_etapa >= 0.8:
				var menu = _cena("Menu")
				_clicar(_achar_botao(menu, "JOGAR"))
				_avancar()
		22:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				var m2 := _achar_botao(modos, "CAMPANHA  —  MAPA 2: DESERTO")
				_check(m2 != null and not m2.disabled, "Mapa 2 destrancado após vencer o Mapa 1")
				var m3 := _achar_botao(modos, "🔒  MAPA 3: NEVE  —  Vença o mapa Deserto")
				_check(m3 != null and m3.disabled, "Mapa 3 ainda trancado")
				_clicar(m2)
				_avancar()
		23:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(jogo.mapa_id == "mapa2", "campanha Mapa 2 ativa")
				_check(_terreno.tema_atual == "deserto", "tema da batalha é Deserto")
				_check(absf(batalha._intervalo_ia - 8.0) < 0.1, "IA do Deserto a cada 8 s")
				_check(batalha.bases.size() == 4, "4 bases no Mapa 2")
				batalha._spawn_ia()
				var tropa_ini = null
				for t in batalha.tropas:
					if is_instance_valid(t) and t.dono == 1:
						tropa_ini = t
						break
				_check(tropa_ini != null and absf(tropa_ini.hp_max - 44.0) < 0.5, "tropa inimiga do Deserto com HP +10%% (%.1f)" % (tropa_ini.hp_max if tropa_ini != null else -1.0))
				_check(absf(batalha.nave_inimiga.hp_max - 132.0) < 0.5, "nave inimiga do Deserto com HP 132 (%.1f)" % batalha.nave_inimiga.hp_max)
				_foto("batalha-deserto-v2.png")
				var inimiga = batalha.base_principal(1)
				inimiga.sofrer_dano(9999.0)
				_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha Mapa 2 não ficou pronta em 40s")
				_resumo()
		24:
			if tempo_etapa >= 1.8:
				var fim = _cena("Fim")
				_check(fim != null, "tela de fim carregou após vencer o Mapa 2")
				_check(_achar_rotulo(fim, "Novo mapa desbloqueado: Neve!") != null, "fim anuncia Neve desbloqueada")
				_check(jogo.moedas == 550, "moedas 450 -> 550 após vitória no Deserto (%d)" % jogo.moedas)
				_check(jogo.mapas_desbloqueados.has("mapa3"), "Mapa 3 desbloqueado no progresso")
				_clicar(_achar_botao(fim, "MENU PRINCIPAL"))
				_avancar()
		25:
			if tempo_etapa >= 0.8:
				var menu = _cena("Menu")
				_clicar(_achar_botao(menu, "JOGAR"))
				_avancar()
		26:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				var m3 := _achar_botao(modos, "CAMPANHA  —  MAPA 3: NEVE")
				_check(m3 != null and not m3.disabled, "Mapa 3 destrancado após vencer o Mapa 2")
				_clicar(m3)
				_avancar()
		27:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(jogo.mapa_id == "mapa3", "campanha Mapa 3 ativa")
				_check(_terreno.tema_atual == "neve", "tema da batalha é Neve")
				_check(absf(batalha._intervalo_ia - 7.0) < 0.1, "IA da Neve a cada 7 s")
				batalha._spawn_ia()
				var tropa_ini = null
				for t in batalha.tropas:
					if is_instance_valid(t) and t.dono == 1:
						tropa_ini = t
						break
				_check(tropa_ini != null and absf(tropa_ini.hp_max - 48.0) < 0.5, "tropa inimiga da Neve com HP +20%% (%.1f)" % (tropa_ini.hp_max if tropa_ini != null else -1.0))
				_foto("batalha-neve-v2.png")
				var inimiga = batalha.base_principal(1)
				inimiga.sofrer_dano(9999.0)
				_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha Mapa 3 não ficou pronta em 40s")
				_resumo()
		28:
			if tempo_etapa >= 1.8:
				var fim = _cena("Fim")
				_check(fim != null, "tela de fim carregou após vencer o Mapa 3")
				_check(jogo.moedas == 650, "moedas 550 -> 650 após vitória na Neve (%d)" % jogo.moedas)
				_check(_achar_botao(fim, "LOJA") != null, "botao LOJA existe na tela de fim")
				_clicar(_achar_botao(fim, "LOJA"))
				_avancar()
		29:
			if tempo_etapa >= 0.8:
				var loja = _cena("Loja")
				_check(loja != null, "loja abriu a partir da tela de fim")
				_clicar(_achar_botao(loja, "SOLDADOS"))
				_avancar()
		30:
			if tempo_etapa >= 0.8:
				var loja = _cena("Loja")
				var cartao_f := _achar_cartao(loja, "FOGUETEIRO")
				_clicar(_achar_botao_prefixo(cartao_f, "COMPRAR"))
				_avancar()
		31:
			if tempo_etapa >= 0.7:
				_check(jogo.moedas == 300, "Fogueteiro comprado: moedas 650 -> 300 (%d)" % jogo.moedas)
				_check(jogo.tropas_possuidas.has("fogueteiro"), "Fogueteiro na lista de possuidas")
				var loja = _cena("Loja")
				_clicar(_achar_botao(loja, "VOLTAR"))
				_avancar()
		32:
			if tempo_etapa >= 0.8:
				var menu = _cena("Menu")
				_clicar(_achar_botao(menu, "HANGAR / TROPAS"))
				_avancar()
		33:
			if tempo_etapa >= 0.8:
				var hangar = _cena("Hangar")
				_check(_achar_rotulo(hangar, "FOGUETEIRO") != null, "Fogueteiro aparece no Hangar")
				var cartao_t := _achar_cartao(hangar, "TANQUE LEVE")
				_clicar(_achar_botao(cartao_t, "NO DECK ✓"))
				_avancar()
		34:
			if tempo_etapa >= 0.6:
				var hangar = _cena("Hangar")
				var cartao_f := _achar_cartao(hangar, "FOGUETEIRO")
				_clicar(_achar_botao(cartao_f, "ADICIONAR"))
				_avancar()
		35:
			if tempo_etapa >= 0.6:
				_check(jogo.deck.has("fogueteiro") and jogo.deck.size() == 3, "Fogueteiro entrou no deck (3 tropas)")
				_foto("hangar-fogueteiro-v2.png")
				var hangar = _cena("Hangar")
				_clicar(_achar_botao(hangar, "JOGAR COM ESTE DECK"))
				_avancar()
		36:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				_clicar(_achar_botao(modos, "BATALHA RÁPIDA  —  MAPA 1: PLANÍCIE"))
				_avancar()
		37:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(jogo.modo == "rapida" and jogo.mapa_id == "mapa1", "batalha rápida no Mapa 1")
				jogo.energia = 100.0
				Input.action_press("invocar_3")
				_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha rápida não ficou pronta em 40s")
				_resumo()
		38:
			if tempo_etapa >= 0.5:
				Input.action_release("invocar_3")
				var batalha = _cena("Batalha")
				var tem_fog := false
				for t in batalha.tropas:
					if is_instance_valid(t) and t.dono == 0 and t.tipo == "fogueteiro":
						tem_fog = true
				_check(tem_fog, "atalho 3 invocou o Fogueteiro")
				var inimiga = batalha.base_principal(1)
				inimiga.sofrer_dano(9999.0)
				_avancar()
		39:
			if tempo_etapa >= 1.8:
				var fim = _cena("Fim")
				_check(fim != null, "tela de fim carregou após a batalha rápida")
				_check(jogo.moedas == 400, "moedas 300 -> 400 após vitória rápida (%d)" % jogo.moedas)
				_resumo()
	return false

func _avancar() -> void:
	etapa += 1
	tempo_etapa = 0.0

func _cena(nome: String) -> Node:
	return root.get_node_or_null(nome)

func _achar_botao(no: Node, texto: String) -> Button:
	if no == null:
		return null
	for f in no.get_children():
		if f is Button and (f as Button).text == texto:
			return f
		var achado := _achar_botao(f, texto)
		if achado != null:
			return achado
	return null

func _achar_botao_prefixo(no: Node, prefixo_txt: String) -> Button:
	if no == null:
		return null
	for f in no.get_children():
		if f is Button and (f as Button).text.begins_with(prefixo_txt):
			return f
		var achado := _achar_botao_prefixo(f, prefixo_txt)
		if achado != null:
			return achado
	return null

func _achar_rotulo(no: Node, pedaco: String) -> Label:
	if no == null:
		return null
	for f in no.get_children():
		if f is Label and (f as Label).text.contains(pedaco):
			return f
		var achado := _achar_rotulo(f, pedaco)
		if achado != null:
			return achado
	return null

func _achar_cartao(no: Node, nome: String) -> PanelContainer:
	if no == null:
		return null
	for f in no.get_children():
		if f is PanelContainer and _achar_rotulo(f, nome) != null:
			return f
		var achado := _achar_cartao(f, nome)
		if achado != null:
			return achado
	return null

func _clicar(controle: Control) -> void:
	if controle == null:
		falhas.append("tentativa de clicar em controle nulo (etapa %d)" % etapa)
		return
	var centro_canvas := controle.get_global_rect().get_center()
	_clique_pendente = root.get_canvas_transform() * centro_canvas
	_clique_fase = 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		acertos.append(msg)
		print("[TESTE V2] OK: " + msg)
	else:
		falhas.append(msg)
		print("[TESTE V2] FALHOU: " + msg)

func _foto(nome: String) -> void:
	var tex := root.get_texture()
	if tex == null:
		print("[TESTE V2] foto pulada (sem renderizacao): " + nome)
		return
	var img := tex.get_image()
	if img == null or img.get_width() <= 0:
		print("[TESTE V2] foto pulada (imagem vazia): " + nome)
		return
	var caminho := WS + prefixo + nome
	var err := img.save_png(caminho)
	if err == OK:
		print("[TESTE V2] print salvo: " + caminho)
	else:
		print("[TESTE V2] ERRO ao salvar print " + caminho + " (" + str(err) + ")")
		falhas.append("salvar print " + nome)

func _resumo() -> void:
	if finalizado:
		return
	finalizado = true
	# Limpa o config de teste: o jogo do usuário começa do zero
	# (e ganha o bônus de 150 moedas da v2 na primeira abertura).
	DirAccess.remove_absolute(CONFIG)
	print("[TESTE V2] ---------------- RESUMO ----------------")
	print("[TESTE V2] acertos: %d | falhas: %d" % [acertos.size(), falhas.size()])
	for f in falhas:
		print("[TESTE V2] FALHA: " + f)
	print("[TESTE V2] fim")
	quit()
