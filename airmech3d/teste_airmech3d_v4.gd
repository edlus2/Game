extends SceneTree
## Teste automatizado da v4 do AirMech 3D: zoom da câmera no modo
## mech (~25% mais perto), sons distintos (comprar/equipar/erro/onda/
## desbloqueio), missões diárias de moedas (progresso, recompensa,
## reset por data), Mapa 4 - Vulcão, nave Fênix (regenera HP), tropa
## Lança-mísseis e skin Vulcão, mais regressão da v3.
## Uso: xvfb-run godot --path <airmech3d> --script res://teste_airmech3d_v4.gd -- --res=1152x648
## Prints em ~/workspace/airmech3d-prints/<prefixo>-*-v4.png
## No fim o arquivo de config é apagado, para o jogo do usuário
## começar limpo (com o bônus de 150 moedas da v2).
## O som de verdade não dá para ouvir no headless: o teste valida
## que o efeito CERTO é chamado (Sons.ultimo_tocado).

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
var sons: Node = null
var _terreno: GDScript = null
var _dist_nave := 0.0
var _passo10 := false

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
	sons = root.get_node_or_null("Sons")
	DirAccess.remove_absolute(CONFIG)
	jogo.redefinir_progresso()
	jogo._carregar_config()
	print("[TESTE V4] inicio, res=%dx%d" % [largura, altura])
	var cena_menu: PackedScene = load("res://menu.tscn")
	var menu = cena_menu.instantiate()
	root.add_child(menu)
	current_scene = menu

func _process(delta: float) -> bool:
	if finalizado:
		return false
	tempo_total += delta
	if tempo_total > 600.0:
		falhas.append("tempo total excedido (600s)")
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
				_check(jogo.moedas == 150, "bônus de lançamento: +150 moedas (%d)" % jogo.moedas)
				var menu = _cena("Menu")
				_check(menu != null, "menu carregou")
				_check(_achar_rotulo(menu, "v4") != null, "menu mostra v4")
				_check(_achar_rotulo(menu, "MISSÕES DIÁRIAS") != null, "painel de missões diárias existe no menu")
				_check(_achar_rotulo(menu, "Vença 1 batalha — 0/1") != null, "missão 1 no menu (0/1)")
				_check(_achar_rotulo(menu, "Capture 2 bases neutras numa partida — 0/2") != null, "missão 2 no menu (0/2)")
				_check(_achar_rotulo(menu, "Sobreviva até a onda 5 no Sobrevivência — 0/5") != null, "missão 3 no menu (0/5)")
				_foto("menu-v4.png")
				_clicar(_achar_botao(menu, "JOGAR"))
				_avancar()
		1:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				_check(modos != null, "tela de modos carregou")
				var m4 := _achar_botao(modos, "🔒  MAPA 4: VULCÃO  —  Vença o mapa Neve")
				_check(m4 != null and m4.disabled, "Mapa 4 trancado (vencer a Neve)")
				_check(_achar_botao(modos, "CAMPANHA  —  MAPA 1: PLANÍCIE") != null, "Campanha Mapa 1 existe")
				_foto("modos-v4.png")
				_clicar(_achar_botao(modos, "VOLTAR"))
				_avancar()
		2:
			if tempo_etapa >= 0.8:
				var menu = _cena("Menu")
				jogo.moedas = 5000
				jogo.salvar_config()
				_clicar(_achar_botao(menu, "LOJA"))
				_avancar()
		3:
			if tempo_etapa >= 0.8:
				var loja = _cena("Loja")
				_check(loja != null, "loja carregou")
				_check(_achar_rotulo(loja, "FÊNIX") != null, "nave Fênix existe na loja")
				_foto("loja-naves-v4.png")
				var cartao_f := _achar_cartao(loja, "FÊNIX")
				_clicar(_achar_botao_prefixo(cartao_f, "COMPRAR"))
				_avancar()
		4:
			if tempo_etapa >= 0.7:
				_check(jogo.moedas == 4100, "Fênix comprada: 5000 -> 4100 (%d)" % jogo.moedas)
				_check(jogo.naves_possuidas.has("fenix"), "Fênix na lista de possuidas")
				_check(sons.ultimo_tocado == "comprar", "som de COMPRA tocou (ultimo=%s)" % sons.ultimo_tocado)
				var loja = _cena("Loja")
				var cartao_f := _achar_cartao(loja, "FÊNIX")
				_clicar(_achar_botao(cartao_f, "EQUIPAR"))
				_avancar()
		5:
			if tempo_etapa >= 0.7:
				_check(jogo.nave_equipada == "fenix", "Fênix equipada")
				_check(sons.ultimo_tocado == "equipar", "som de EQUIPAR tocou (ultimo=%s)" % sons.ultimo_tocado)
				var loja = _cena("Loja")
				_clicar(_achar_botao(loja, "SOLDADOS"))
				_avancar()
		6:
			if tempo_etapa >= 0.8:
				var loja = _cena("Loja")
				_check(_achar_rotulo(loja, "LANÇA-MÍSSEIS") != null, "tropa Lança-mísseis existe na loja")
				_foto("loja-soldados-v4.png")
				var cartao_l := _achar_cartao(loja, "LANÇA-MÍSSEIS")
				_clicar(_achar_botao_prefixo(cartao_l, "COMPRAR"))
				_avancar()
		7:
			if tempo_etapa >= 0.7:
				_check(jogo.moedas == 3550, "Lança-mísseis comprado: 4100 -> 3550 (%d)" % jogo.moedas)
				_check(jogo.tropas_possuidas.has("lanca_misseis"), "Lança-mísseis na lista de possuidas")
				_check(sons.ultimo_tocado == "comprar", "som de COMPRA tocou de novo (ultimo=%s)" % sons.ultimo_tocado)
				var loja = _cena("Loja")
				_clicar(_achar_botao(loja, "SKINS"))
				_avancar()
		8:
			if tempo_etapa >= 0.8:
				var loja = _cena("Loja")
				_check(_achar_rotulo(loja, "VULCÃO") != null, "skin Vulcão existe na loja")
				_foto("loja-skins-v4.png")
				var cartao_v := _achar_cartao(loja, "VULCÃO")
				_clicar(_achar_botao_prefixo(cartao_v, "COMPRAR"))
				_avancar()
		9:
			if tempo_etapa >= 0.7:
				_check(jogo.moedas == 3300, "skin Vulcão comprada: 3550 -> 3300 (%d)" % jogo.moedas)
				var loja = _cena("Loja")
				var cartao_v := _achar_cartao(loja, "VULCÃO")
				_clicar(_achar_botao(cartao_v, "EQUIPAR"))
				_avancar()
		10:
			if tempo_etapa >= 0.7 and not _passo10:
				_check(jogo.skin_equipada == "vulcao", "skin Vulcão equipada")
				_check(sons.ultimo_tocado == "equipar", "som de EQUIPAR tocou na skin (ultimo=%s)" % sons.ultimo_tocado)
				# Tentar comprar sem saldo: o botão "Sem moedas" é
				# clicável e toca o som de erro sem descontar nada.
				# A loja está na aba SKINS: usa a Dourada (150).
				jogo.moedas = 0
				jogo.salvar_config()
				var loja = _cena("Loja")
				loja._atualizar()
				_passo10 = true
			elif tempo_etapa >= 1.4 and _passo10:
				# Esperar um quadro para o container posicionar as
				# cartas novas antes de calcular o centro do botão.
				var loja = _cena("Loja")
				var cartao_c := _achar_cartao(loja, "DOURADA")
				_clicar(_achar_botao_prefixo(cartao_c, "Sem moedas"))
				_avancar()
		11:
			if tempo_etapa >= 0.7:
				_check(jogo.moedas == 0, "tentativa sem saldo não descontou nada (%d)" % jogo.moedas)
				_check(not jogo.skins_possuidas.has("dourada"), "Dourada NÃO foi comprada sem saldo")
				_check(sons.ultimo_tocado == "erro", "som de ERRO tocou ao tentar comprar sem saldo (ultimo=%s)" % sons.ultimo_tocado)
				jogo.moedas = 5000
				jogo.salvar_config()
				var loja = _cena("Loja")
				_clicar(_achar_botao(loja, "VOLTAR"))
				_avancar()
		12:
			if tempo_etapa >= 0.8:
				var menu = _cena("Menu")
				_clicar(_achar_botao(menu, "HANGAR / TROPAS"))
				_avancar()
		13:
			if tempo_etapa >= 0.8:
				var hangar = _cena("Hangar")
				_check(hangar != null, "hangar carregou")
				_check(_achar_rotulo(hangar, "LANÇA-MÍSSEIS") != null, "Lança-mísseis aparece no Hangar")
				_check(_achar_rotulo(hangar, "Fênix") != null, "hangar mostra nave Fênix equipada")
				_check(_achar_rotulo(hangar, "Vulcão") != null, "hangar mostra skin Vulcão equipada")
				var cartao_a := _achar_cartao(hangar, "ARTILHARIA")
				_clicar(_achar_botao(cartao_a, "NO DECK ✓"))
				_avancar()
		14:
			if tempo_etapa >= 0.6:
				var hangar = _cena("Hangar")
				var cartao_l := _achar_cartao(hangar, "LANÇA-MÍSSEIS")
				_clicar(_achar_botao(cartao_l, "ADICIONAR"))
				_avancar()
		15:
			if tempo_etapa >= 0.6:
				_check(jogo.deck.has("lanca_misseis") and jogo.deck.size() == 3, "Lança-mísseis entrou no deck (3 tropas)")
				_foto("hangar-v4.png")
				var hangar = _cena("Hangar")
				_clicar(_achar_botao(hangar, "JOGAR COM ESTE DECK"))
				_avancar()
		16:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				_clicar(_achar_botao(modos, "CAMPANHA  —  MAPA 1: PLANÍCIE"))
				_avancar()
		17:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(jogo.modo == "campanha" and jogo.mapa_id == "mapa1", "campanha Mapa 1 ativa")
				_check(_terreno.tema_atual == "planicie", "tema da batalha é Planície")
				_check(batalha.bases.size() == 4, "4 bases no Mapa 1")
				var nave = batalha.nave_jogador
				_check(absf(nave.hp_max - 132.0) < 0.5, "nave Fênix: HP máx 132 (%.1f)" % nave.hp_max)
				_check(absf(nave.get("_regen") - 2.0) < 0.1, "Fênix regenera 2 HP/s (%.1f)" % nave.get("_regen"))
				_check(nave.cor_principal == Color(0.9, 0.25, 0.1), "skin Vulcão aplicada na nave")
				# Leva a nave para o meio do mapa e machuca um pouco
				# para medir a regeneração.
				nave.global_position = Vector3(0, Terreno.altura(0, 0) + 7.0, 0)
				nave.hp = 100.0
				_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha Mapa 1 não ficou pronta em 40s")
				_resumo()
		18:
			if tempo_etapa >= 1.5:
				var batalha = _cena("Batalha")
				var nave = batalha.nave_jogador
				_check(nave.hp > 100.0, "Fênix regenerou HP sozinha (%.1f > 100)" % nave.hp)
				_dist_nave = batalha.distancia_camera()
				_check(_dist_nave > 50.0, "distância da câmera na nave: %.1f" % _dist_nave)
				_foto("batalha-nave-v4.png")
				Input.action_press("transformar")
				_avancar()
		19:
			if tempo_etapa >= 0.3:
				Input.action_release("transformar")
				_avancar()
		20:
			if tempo_etapa >= 1.2:
				var batalha = _cena("Batalha")
				var nave = batalha.nave_jogador
				_check(nave.modo == "mech", "ESPAÇO transformou em MECH")
				var dist_mech: float = batalha.distancia_camera()
				var razao: float = dist_mech / _dist_nave
				# v5: o zoom do mech foi suavizado de 0,75 para 0,87
				# (centros das bases na tela em 1152x648), então a razão
				# esperada subiu de ~0,75 para ~0,89-0,91.
				_check(razao > 0.65 and razao < 0.95, "câmera mais perto no mech (razão %.2f, esperado ~0,89)" % razao)
				var cam: Camera3D = batalha.camera
				var b_j = batalha.base_principal(0)
				var b_i = batalha.base_principal(1)
				var tx_j := cam.unproject_position(b_j.global_position).x
				var tx_i := cam.unproject_position(b_i.global_position).x
				_check(tx_j >= -100.0 and tx_j <= root.size.x + 100.0, "base do jogador segue no campo de visão no zoom (x=%.0f)" % tx_j)
				_check(tx_i >= -100.0 and tx_i <= root.size.x + 100.0, "base inimiga segue no campo de visão no zoom (x=%.0f)" % tx_i)
				var ex_j := cam.unproject_position(b_j.global_position + Vector3(8, 0, 0)).x
				var ex_i := cam.unproject_position(b_i.global_position + Vector3(-8, 0, 0)).x
				_check(ex_j >= 0.0 and ex_j <= root.size.x, "borda da base do jogador visível no zoom (x=%.0f)" % ex_j)
				_check(ex_i >= 0.0 and ex_i <= root.size.x, "borda da base inimiga visível no zoom (x=%.0f)" % ex_i)
				_foto("batalha-mech-zoom-v4.png")
				Input.action_press("transformar")
				_avancar()
		21:
			if tempo_etapa >= 0.3:
				Input.action_release("transformar")
				_avancar()
		22:
			if tempo_etapa >= 1.2:
				var batalha = _cena("Batalha")
				var nave = batalha.nave_jogador
				_check(nave.modo == "nave", "ESPAÇO voltou a nave")
				var dist_volta: float = batalha.distancia_camera()
				_check(absf(dist_volta - _dist_nave) < _dist_nave * 0.1, "câmera afastou de volta na nave (%.1f -> %.1f)" % [dist_volta, _dist_nave])
				# Missão 2: matar guardas das 2 neutras, matar a nave
				# inimiga e parar os spawns da IA para o teste ser
				# determinístico; depois capturar as 2 de mech.
				_matar_inimigos(batalha)
				batalha._intervalo_ia = 9999.0
				_matar_guardas(batalha, batalha.bases[2])
				_matar_guardas(batalha, batalha.bases[3])
				batalha.nave_inimiga.sofrer_dano(9999.0)
				Input.action_press("transformar")
				_avancar()
		23:
			if tempo_etapa >= 0.3:
				Input.action_release("transformar")
				_avancar()
		24:
			if tempo_etapa >= 0.8:
				var batalha = _cena("Batalha")
				var nave = batalha.nave_jogador
				_check(nave.modo == "mech", "mech de novo para capturar")
				var p1: Vector3 = batalha.bases[2].global_position
				nave.global_position = Vector3(p1.x, Terreno.altura(p1.x, p1.z), p1.z)
				_avancar()
		25:
			if tempo_etapa >= 6.0:
				var batalha = _cena("Batalha")
				_check(batalha.bases[2].dono == 0, "mech capturou a 1ª base neutra")
				var nave = batalha.nave_jogador
				var p2: Vector3 = batalha.bases[3].global_position
				nave.global_position = Vector3(p2.x, Terreno.altura(p2.x, p2.z), p2.z)
				_avancar()
		26:
			if tempo_etapa >= 6.0:
				var batalha = _cena("Batalha")
				_check(batalha.bases[3].dono == 0, "mech capturou a 2ª base neutra")
				_check(jogo.neutras_capturadas == 2, "2 neutras capturadas na partida")
				var inimiga = batalha.base_principal(1)
				inimiga.sofrer_dano(9999.0)
				_avancar()
		27:
			if tempo_etapa >= 1.8:
				var fim = _cena("Fim")
				_check(fim != null, "tela de fim carregou após vencer o Mapa 1")
				_check(_achar_rotulo(fim, "VITÓRIA!") != null, "tela mostra VITÓRIA!")
				_check(_achar_rotulo(fim, "Moedas ganhas: +130") != null, "fim mostra +130 moedas (100 + 2x15)")
				_check(_achar_rotulo(fim, "Missão cumprida: Vença 1 batalha +50 moedas") != null, "fim avisa missão 1 cumprida (+50)")
				_check(_achar_rotulo(fim, "Missão cumprida: Capture 2 bases neutras numa partida +75 moedas") != null, "fim avisa missão 2 cumprida (+75)")
				_check(jogo.moedas == 5255, "moedas 5000 -> 5255 (%d)" % jogo.moedas)
				_check(jogo.missoes_resgatadas.has("vencer_batalha") and jogo.missoes_resgatadas.has("capturar_neutras"), "missões 1 e 2 resgatadas")
				_foto("fim-missoes-v4.png")
				_clicar(_achar_botao(fim, "MENU PRINCIPAL"))
				_avancar()
		28:
			if tempo_etapa >= 0.8:
				var menu = _cena("Menu")
				_check(_achar_rotulo(menu, "Vença 1 batalha — 1/1") != null, "menu mostra missão 1 como 1/1")
				_check(_achar_rotulo(menu, "Capture 2 bases neutras numa partida — 2/2") != null, "menu mostra missão 2 como 2/2")
				_foto("menu-missoes-v4.png")
				_clicar(_achar_botao(menu, "JOGAR"))
				_avancar()
		29:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				_clicar(_achar_botao(modos, "SOBREVIVÊNCIA  —  10 ONDAS"))
				_avancar()
		30:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(jogo.modo == "sobrevivencia", "modo sobrevivência ativo")
				_check(batalha.em_preparo, "onda 1 em preparo (10 s)")
				batalha.tempo_preparo = 0.3
				_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha sobrevivência não ficou pronta em 40s")
				_resumo()
		31:
			if tempo_etapa >= 1.2:
				var batalha = _cena("Batalha")
				_check(batalha.onda_atual == 1, "onda 1 começou")
				_check(sons.ultimo_tocado == "onda", "som de ONDA tocou no início da onda (ultimo=%s)" % sons.ultimo_tocado)
				_check(_achar_rotulo(batalha, "ONDA 1 / 10") != null, "HUD mostra ONDA 1 / 10")
				batalha._intervalo_spawn_onda = 0.05
				_avancar()
		32:
			if tempo_etapa >= 1.0:
				var batalha = _cena("Batalha")
				var vivos := 0
				for t in batalha.tropas:
					if is_instance_valid(t) and t.dono == 1:
						vivos += 1
				_check(vivos >= 3, "onda 1 spawnou tropas da direita (%d)" % vivos)
				_matar_inimigos(batalha)
				batalha._iniciar_onda(5)
				batalha._intervalo_spawn_onda = 0.05
				_avancar()
		33:
			if tempo_etapa >= 3.0:
				var batalha = _cena("Batalha")
				_check(batalha.onda_atual == 5, "onda 5 em curso")
				_check(sons.ultimo_tocado == "onda", "som de ONDA tocou na onda 5 (ultimo=%s)" % sons.ultimo_tocado)
				_matar_inimigos(batalha)
				_avancar()
		34:
			if tempo_etapa >= 1.5:
				var batalha = _cena("Batalha")
				_check(jogo.ondas_sobrevividas == 5, "onda 5 sobrevivida")
				var base_j = batalha.base_principal(0)
				base_j.sofrer_dano(9999.0)
				_avancar()
		35:
			if tempo_etapa >= 1.8:
				var fim = _cena("Fim")
				_check(fim != null, "tela de fim carregou após derrota na onda 5")
				_check(_achar_rotulo(fim, "DERROTA") != null, "sobrevivência mostra DERROTA")
				_check(_achar_rotulo(fim, "Missão cumprida: Sobreviva até a onda 5 no Sobrevivência +100 moedas") != null, "fim avisa missão 3 cumprida (+100)")
				_check(jogo.moedas == 5455, "moedas 5255 -> 5455 (100 da derrota + 100 da missão) (%d)" % jogo.moedas)
				_clicar(_achar_botao(fim, "MENU PRINCIPAL"))
				_avancar()
		36:
			if tempo_etapa >= 0.8:
				var menu = _cena("Menu")
				_check(_achar_rotulo(menu, "Sobreviva até a onda 5 no Sobrevivência — 5/5") != null, "menu mostra missão 3 como 5/5")
				# Virada de dia simulada: outra data reseta tudo.
				jogo.data_forcada = "2099-01-01"
				jogo.verificar_missoes_dia()
				_check(jogo.missoes_data == "2099-01-01", "nova data assumida")
				_check(jogo.progresso_missao("vencer_batalha") == 0 and jogo.progresso_missao("capturar_neutras") == 0 and jogo.progresso_missao("onda5") == 0, "progresso zerado no novo dia")
				_check(jogo.missoes_resgatadas.is_empty(), "recompensas zeradas no novo dia")
				jogo.data_forcada = ""
				jogo.verificar_missoes_dia()
				_check(jogo.missoes_data == Time.get_date_string_from_system(), "volta para a data real")
				_clicar(_achar_botao(menu, "JOGAR"))
				_avancar()
		37:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				_clicar(_achar_botao(modos, "CAMPANHA  —  MAPA 2: DESERTO"))
				_avancar()
		38:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(jogo.mapa_id == "mapa2", "campanha Mapa 2 ativa")
				_check(_terreno.tema_atual == "deserto", "tema da batalha é Deserto")
				var inimiga = batalha.base_principal(1)
				inimiga.sofrer_dano(9999.0)
				_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha Mapa 2 não ficou pronta em 40s")
				_resumo()
		39:
			if tempo_etapa >= 1.8:
				var fim = _cena("Fim")
				_check(fim != null, "tela de fim carregou após vencer o Mapa 2")
				_check(_achar_rotulo(fim, "Novo mapa desbloqueado: Neve!") != null, "fim anuncia Neve desbloqueada")
				_check(sons.ultimo_tocado == "desbloqueio", "som de DESBLOQUEIO tocou (ultimo=%s)" % sons.ultimo_tocado)
				_check(jogo.moedas == 5605, "moedas 5455 -> 5605 (100 + missão 1 de novo) (%d)" % jogo.moedas)
				_clicar(_achar_botao(fim, "MENU PRINCIPAL"))
				_avancar()
		40:
			if tempo_etapa >= 0.8:
				var menu = _cena("Menu")
				_clicar(_achar_botao(menu, "JOGAR"))
				_avancar()
		41:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				_clicar(_achar_botao(modos, "CAMPANHA  —  MAPA 3: NEVE"))
				_avancar()
		42:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(jogo.mapa_id == "mapa3", "campanha Mapa 3 ativa")
				_check(_terreno.tema_atual == "neve", "tema da batalha é Neve")
				var inimiga = batalha.base_principal(1)
				inimiga.sofrer_dano(9999.0)
				_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha Mapa 3 não ficou pronta em 40s")
				_resumo()
		43:
			if tempo_etapa >= 1.8:
				var fim = _cena("Fim")
				_check(fim != null, "tela de fim carregou após vencer o Mapa 3")
				_check(_achar_rotulo(fim, "Novo mapa desbloqueado: Vulcão!") != null, "fim anuncia Vulcão desbloqueado")
				_check(sons.ultimo_tocado == "desbloqueio", "som de DESBLOQUEIO tocou de novo (ultimo=%s)" % sons.ultimo_tocado)
				_clicar(_achar_botao(fim, "MENU PRINCIPAL"))
				_avancar()
		44:
			if tempo_etapa >= 0.8:
				var menu = _cena("Menu")
				_clicar(_achar_botao(menu, "JOGAR"))
				_avancar()
		45:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				var m4 := _achar_botao(modos, "CAMPANHA  —  MAPA 4: VULCÃO")
				_check(m4 != null and not m4.disabled, "Mapa 4 destrancado após vencer a Neve")
				_foto("modos-mapa4-v4.png")
				_clicar(m4)
				_avancar()
		46:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(jogo.mapa_id == "mapa4", "campanha Mapa 4 ativa")
				_check(_terreno.tema_atual == "vulcao", "tema da batalha é Vulcão")
				_check(absf(batalha._intervalo_ia - 6.0) < 0.1, "IA do Vulcão a cada 6,0 s (%.1f)" % batalha._intervalo_ia)
				_foto("batalha-vulcao-v4.png")
				batalha._spawn_ia()
				var tropa_ini = null
				for t in batalha.tropas:
					if is_instance_valid(t) and t.dono == 1:
						tropa_ini = t
						break
				var hp_esperado := -1.0
				if tropa_ini != null:
					hp_esperado = float(Dados.TROPAS[tropa_ini.tipo]["hp"]) * 1.3
				_check(tropa_ini != null and absf(tropa_ini.hp_max - hp_esperado) < 0.5, "tropa inimiga do Vulcão com HP x1,3 (%s: %.1f, esperado %.1f)" % [tropa_ini.tipo if tropa_ini != null else "?", tropa_ini.hp_max if tropa_ini != null else -1.0, hp_esperado])
				batalha.sair_para_menu()
				_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha Mapa 4 não ficou pronta em 40s")
				_resumo()
		47:
			if tempo_etapa >= 0.8:
				var menu = _cena("Menu")
				_check(_achar_rotulo(menu, "v4") != null, "menu final mostra v4")
				_check(_achar_rotulo(menu, "MISSÕES DIÁRIAS") != null, "painel de missões segue no menu final")
				_resumo()
	return false

func _avancar() -> void:
	etapa += 1
	tempo_etapa = 0.0

func _cena(nome: String) -> Node:
	return root.get_node_or_null(nome)

func _matar_inimigos(batalha: Node) -> void:
	for t in batalha.tropas:
		if is_instance_valid(t) and t.dono == 1:
			t.sofrer_dano(9999.0)

func _matar_guardas(batalha: Node, base: Node) -> void:
	for g in batalha.guardas:
		if is_instance_valid(g) and g.base == base:
			g.sofrer_dano(9999.0)

func _achar_botao(no: Node, texto: String) -> Button:
	if no == null:
		return null
	for f in no.get_children():
		if f.is_queued_for_deletion():
			continue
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
		if f.is_queued_for_deletion():
			continue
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
		if f.is_queued_for_deletion():
			continue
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
		if f.is_queued_for_deletion():
			continue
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
		print("[TESTE V4] OK: " + msg)
	else:
		falhas.append(msg)
		print("[TESTE V4] FALHOU: " + msg)

func _foto(nome: String) -> void:
	var tex := root.get_texture()
	if tex == null:
		print("[TESTE V4] foto pulada (sem renderizacao): " + nome)
		return
	var img := tex.get_image()
	if img == null or img.get_width() <= 0:
		print("[TESTE V4] foto pulada (imagem vazia): " + nome)
		return
	var caminho := WS + prefixo + nome
	var err := img.save_png(caminho)
	if err == OK:
		print("[TESTE V4] print salvo: " + caminho)
	else:
		print("[TESTE V4] ERRO ao salvar print " + caminho + " (" + str(err) + ")")
		falhas.append("salvar print " + nome)

func _resumo() -> void:
	if finalizado:
		return
	finalizado = true
	DirAccess.remove_absolute(CONFIG)
	print("[TESTE V4] ---------------- RESUMO ----------------")
	print("[TESTE V4] acertos: %d | falhas: %d" % [acertos.size(), falhas.size()])
	for f in falhas:
		print("[TESTE V4] FALHA: " + f)
	print("[TESTE V4] fim")
	quit()
