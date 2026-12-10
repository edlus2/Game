extends SceneTree
## Teste automatizado da v3 do AirMech 3D: vista de lado (base do
## jogador à esquerda, inimiga à direita), movimento A/D + altitude
## W/S, transformação nave <-> mech (captura só de mech, IA que
## transforma), Sobrevivência (preparo, ondas, vitória na 10ª,
## infinito, derrota), loja ampliada (Vespa, Colosso, Cerco,
## Engenheiro, Sombra, Oceano), dificuldade da IA e regressão
## (campanha, desbloqueio, moedas).
## Uso: xvfb-run godot --path <airmech3d> --script res://teste_airmech3d_v3.gd -- --res=1152x648
## Prints em ~/workspace/airmech3d-prints/<prefixo>-*-v3.png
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
var _y_antes := 0.0
var _x_antes := 0.0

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
	DirAccess.remove_absolute(CONFIG)
	jogo.redefinir_progresso()
	jogo._carregar_config()
	print("[TESTE V3] inicio, res=%dx%d" % [largura, altura])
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
				_check(_achar_botao(menu, "LOJA") != null, "botao LOJA existe no menu")
				_foto("menu-v3.png")
				_clicar(_achar_botao(menu, "JOGAR"))
				_avancar()
		1:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				_check(modos != null, "tela de modos carregou")
				for txt in ["FÁCIL", "NORMAL", "DIFÍCIL"]:
					_check(_achar_botao(modos, txt) != null, "seletor de dificuldade tem %s" % txt)
				var b_normal := _achar_botao(modos, "NORMAL")
				_check(b_normal != null and b_normal.button_pressed, "dificuldade Normal marcada por padrão")
				_check(_achar_botao(modos, "SOBREVIVÊNCIA  —  10 ONDAS") != null, "Sobrevivência ativa (não mais 'Em breve')")
				_check(_achar_botao(modos, "BATALHA RÁPIDA  —  MAPA 1: PLANÍCIE") != null, "Batalha Rápida no Mapa 1")
				_foto("modos-v3.png")
				_clicar(_achar_botao(modos, "DIFÍCIL"))
				_avancar()
		2:
			if tempo_etapa >= 0.6:
				_check(jogo.dificuldade == "dificil", "dificuldade Difícil selecionada")
				var modos = _cena("Modos")
				_clicar(_achar_botao(modos, "FÁCIL"))
				_avancar()
		3:
			if tempo_etapa >= 0.6:
				_check(jogo.dificuldade == "facil", "dificuldade Fácil selecionada")
				var modos = _cena("Modos")
				_clicar(_achar_botao(modos, "NORMAL"))
				_avancar()
		4:
			if tempo_etapa >= 0.6:
				_check(jogo.dificuldade == "normal", "dificuldade Normal selecionada de novo")
				var modos = _cena("Modos")
				_clicar(_achar_botao(modos, "SOBREVIVÊNCIA  —  10 ONDAS"))
				_avancar()
		5:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(jogo.modo == "sobrevivencia", "modo sobrevivência ativo")
				_check(batalha.bases.size() == 1, "sobrevivência tem só a base do jogador (%d)" % batalha.bases.size())
				_check(batalha.nave_inimiga == null, "sobrevivência sem nave inimiga")
				_check(batalha.em_preparo, "onda 1 em preparo (10 s)")
				_check(_achar_rotulo(batalha, "PREPARO") != null, "HUD mostra PREPARO")
				_foto("sobrevivencia-preparo-v3.png")
				batalha.tempo_preparo = 0.3
				_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha sobrevivência não ficou pronta em 40s")
				_resumo()
		6:
			if tempo_etapa >= 1.2:
				var batalha = _cena("Batalha")
				_check(batalha.onda_atual == 1, "onda 1 começou")
				_check(not batalha.em_preparo, "preparo acabou, onda em curso")
				_check(_achar_rotulo(batalha, "ONDA 1 / 10") != null, "HUD mostra ONDA 1 / 10")
				batalha._intervalo_spawn_onda = 0.05
				_avancar()
		7:
			if tempo_etapa >= 1.0:
				var batalha = _cena("Batalha")
				var vivos := 0
				for t in batalha.tropas:
					if is_instance_valid(t) and t.dono == 1:
						vivos += 1
				_check(vivos >= 3, "onda 1 spawnou tropas da direita (%d)" % vivos)
				var spawn_direita := true
				for t in batalha.tropas:
					if is_instance_valid(t) and t.dono == 1 and t.global_position.x < 40.0:
						spawn_direita = false
				_check(spawn_direita, "tropas da onda vêm da direita (x > 40)")
				_foto("sobrevivencia-onda-v3.png")
				_matar_inimigos(batalha)
				_avancar()
		8:
			if tempo_etapa >= 1.5:
				var batalha = _cena("Batalha")
				_check(jogo.ondas_sobrevividas == 1, "onda 1 sobrevivida")
				_check(batalha.em_preparo, "preparo da onda 2 começou")
				_check(jogo.moedas == 150, "sem moedas antes do fim (pagamento é no fim da partida)")
				# Força a onda 10 para testar a vitória.
				batalha._iniciar_onda(10)
				batalha._intervalo_spawn_onda = 0.05
				_avancar()
		9:
			if tempo_etapa >= 3.0:
				var batalha = _cena("Batalha")
				_check(batalha.onda_atual == 10, "onda 10 em curso")
				_matar_inimigos(batalha)
				_avancar()
		10:
			if tempo_etapa >= 2.0:
				var fim = _cena("Fim")
				_check(fim != null, "tela de fim carregou após vencer a onda 10")
				_check(_achar_rotulo(fim, "VITÓRIA!") != null, "sobrevivência mostra VITÓRIA!")
				_check(_achar_rotulo(fim, "Ondas sobrevividas: 10") != null, "fim mostra 10 ondas")
				_check(_achar_rotulo(fim, "Moedas ganhas: +300") != null, "fim mostra +300 moedas (10 ondas + vitória)")
				# v4: vencer a Sobrevivência com 10 ondas completa as
				# missões 1 (+50) e 3 (+100) -> 150 + 300 + 150 = 600.
				_check(jogo.moedas == 600, "moedas 150 -> 600 (300 da partida + 150 de missões) (%d)" % jogo.moedas)
				_check(_achar_botao(fim, "CONTINUAR (INFINITO)") != null, "botão CONTINUAR (INFINITO) existe")
				_foto("fim-sobrevivencia-v3.png")
				_clicar(_achar_botao(fim, "CONTINUAR (INFINITO)"))
				_avancar()
		11:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(jogo.sobrevivencia_infinita, "modo infinito ativo")
				_check(batalha.onda_atual == 10, "infinito recomeça na onda 10 (próxima: 11)")
				_check(batalha.em_preparo, "infinito começa em preparo")
				var base_j = batalha.base_principal(0)
				base_j.sofrer_dano(9999.0)
				_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha infinito não ficou pronta em 40s")
				_resumo()
		12:
			if tempo_etapa >= 1.8:
				var fim = _cena("Fim")
				_check(fim != null, "tela de fim carregou após derrota no infinito")
				_check(_achar_rotulo(fim, "DERROTA") != null, "infinito mostra DERROTA")
				_check(_achar_rotulo(fim, "Ondas sobrevividas: 10") != null, "fim do infinito mostra 10 ondas")
				_check(_achar_rotulo(fim, "Moedas ganhas: +200") != null, "fim do infinito mostra +200 moedas")
				# v4: as missões 1 e 3 já foram resgatadas; só somam os
				# +200 da derrota -> 600 + 200 = 800.
				_check(jogo.moedas == 800, "moedas 600 -> 800 (%d)" % jogo.moedas)
				_clicar(_achar_botao(fim, "MENU PRINCIPAL"))
				_avancar()
		13:
			if tempo_etapa >= 0.8:
				var menu = _cena("Menu")
				jogo.moedas = 3000
				jogo.salvar_config()
				_clicar(_achar_botao(menu, "LOJA"))
				_avancar()
		14:
			if tempo_etapa >= 0.8:
				var loja = _cena("Loja")
				_check(loja != null, "loja carregou")
				for txt in ["FALCÃO", "TROVÃO", "TITÃ", "VESPA", "COLOSSO"]:
					_check(_achar_rotulo(loja, txt) != null, "nave %s existe na loja" % txt)
				_foto("loja-naves-v3.png")
				var cartao_v := _achar_cartao(loja, "VESPA")
				_clicar(_achar_botao_prefixo(cartao_v, "COMPRAR"))
				_avancar()
		15:
			if tempo_etapa >= 0.7:
				_check(jogo.moedas == 2820, "Vespa comprada: 3000 -> 2820 (%d)" % jogo.moedas)
				_check(jogo.naves_possuidas.has("vespa"), "Vespa na lista de possuidas")
				var loja = _cena("Loja")
				var cartao_v := _achar_cartao(loja, "VESPA")
				_clicar(_achar_botao(cartao_v, "EQUIPAR"))
				_avancar()
		16:
			if tempo_etapa >= 0.7:
				_check(jogo.nave_equipada == "vespa", "Vespa equipada")
				var loja = _cena("Loja")
				var cartao_c := _achar_cartao(loja, "COLOSSO")
				_clicar(_achar_botao_prefixo(cartao_c, "COMPRAR"))
				_avancar()
		17:
			if tempo_etapa >= 0.7:
				_check(jogo.moedas == 2120, "Colosso comprado: 2820 -> 2120 (%d)" % jogo.moedas)
				var loja = _cena("Loja")
				_clicar(_achar_botao(loja, "SOLDADOS"))
				_avancar()
		18:
			if tempo_etapa >= 0.8:
				var loja = _cena("Loja")
				for txt in ["ATIRADOR", "FOGUETEIRO", "CANHÃO DE CERCO", "ENGENHEIRO"]:
					_check(_achar_rotulo(loja, txt) != null, "tropa %s existe na loja" % txt)
				_foto("loja-soldados-v3.png")
				var cartao_c := _achar_cartao(loja, "CANHÃO DE CERCO")
				_clicar(_achar_botao_prefixo(cartao_c, "COMPRAR"))
				_avancar()
		19:
			if tempo_etapa >= 0.7:
				_check(jogo.moedas == 1670, "Canhão comprado: 2120 -> 1670 (%d)" % jogo.moedas)
				var loja = _cena("Loja")
				var cartao_e := _achar_cartao(loja, "ENGENHEIRO")
				_clicar(_achar_botao_prefixo(cartao_e, "COMPRAR"))
				_avancar()
		20:
			if tempo_etapa >= 0.7:
				_check(jogo.moedas == 1420, "Engenheiro comprado: 1670 -> 1420 (%d)" % jogo.moedas)
				_check(jogo.tropas_possuidas.has("engenheiro"), "Engenheiro na lista de possuidas")
				var loja = _cena("Loja")
				_clicar(_achar_botao(loja, "SKINS"))
				_avancar()
		21:
			if tempo_etapa >= 0.8:
				var loja = _cena("Loja")
				for txt in ["PADRÃO", "DOURADA", "CARMESIM", "ESMERALDA", "SOMBRA", "OCEANO"]:
					_check(_achar_rotulo(loja, txt) != null, "skin %s existe" % txt)
				_foto("loja-skins-v3.png")
				var cartao_s := _achar_cartao(loja, "SOMBRA")
				_clicar(_achar_botao_prefixo(cartao_s, "COMPRAR"))
				_avancar()
		22:
			if tempo_etapa >= 0.7:
				_check(jogo.moedas == 1220, "Sombra comprada: 1420 -> 1220 (%d)" % jogo.moedas)
				var loja = _cena("Loja")
				var cartao_o := _achar_cartao(loja, "OCEANO")
				_clicar(_achar_botao_prefixo(cartao_o, "COMPRAR"))
				_avancar()
		23:
			if tempo_etapa >= 0.7:
				_check(jogo.moedas == 1020, "Oceano comprado: 1220 -> 1020 (%d)" % jogo.moedas)
				var loja = _cena("Loja")
				var cartao_o := _achar_cartao(loja, "OCEANO")
				_clicar(_achar_botao(cartao_o, "EQUIPAR"))
				_avancar()
		24:
			if tempo_etapa >= 0.7:
				_check(jogo.skin_equipada == "oceano", "skin Oceano equipada")
				var loja = _cena("Loja")
				_clicar(_achar_botao(loja, "VOLTAR"))
				_avancar()
		25:
			if tempo_etapa >= 0.8:
				var menu = _cena("Menu")
				_clicar(_achar_botao(menu, "HANGAR / TROPAS"))
				_avancar()
		26:
			if tempo_etapa >= 0.8:
				var hangar = _cena("Hangar")
				_check(hangar != null, "hangar carregou")
				_check(_achar_rotulo(hangar, "CANHÃO DE CERCO") != null, "Canhão aparece no Hangar")
				_check(_achar_rotulo(hangar, "ENGENHEIRO") != null, "Engenheiro aparece no Hangar")
				_check(_achar_rotulo(hangar, "Vespa") != null, "hangar mostra nave Vespa equipada")
				_check(_achar_rotulo(hangar, "Oceano") != null, "hangar mostra skin Oceano equipada")
				var cartao_a := _achar_cartao(hangar, "ARTILHARIA")
				_clicar(_achar_botao(cartao_a, "NO DECK ✓"))
				_avancar()
		27:
			if tempo_etapa >= 0.6:
				var hangar = _cena("Hangar")
				var cartao_e := _achar_cartao(hangar, "ENGENHEIRO")
				_clicar(_achar_botao(cartao_e, "ADICIONAR"))
				_avancar()
		28:
			if tempo_etapa >= 0.6:
				_check(jogo.deck.has("engenheiro") and jogo.deck.size() == 3, "Engenheiro entrou no deck (3 tropas)")
				_foto("hangar-v3.png")
				var hangar = _cena("Hangar")
				_clicar(_achar_botao(hangar, "JOGAR COM ESTE DECK"))
				_avancar()
		29:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				_clicar(_achar_botao(modos, "CAMPANHA  —  MAPA 1: PLANÍCIE"))
				_avancar()
		30:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(jogo.modo == "campanha" and jogo.mapa_id == "mapa1", "campanha Mapa 1 ativa")
				_check(_terreno.tema_atual == "planicie", "tema da batalha é Planície")
				_check(batalha.bases.size() == 4, "4 bases no Mapa 1")
				var nave = batalha.nave_jogador
				_check(absf(nave.velocidade - 34.0) < 0.5, "nave Vespa: velocidade 34 (%.1f)" % nave.velocidade)
				_check(absf(nave.hp_max - 72.0) < 0.5, "nave Vespa: HP máx 72 (%.1f)" % nave.hp_max)
				_check(nave.cor_principal == Color(0.1, 0.6, 0.9), "skin Oceano aplicada na nave")
				# Leva a nave para o meio do mapa (câmera acompanha).
				nave.global_position = Vector3(0, Terreno.altura(0, 0) + 7.0, 0)
				_x_antes = nave.global_position.x
				_y_antes = nave.global_position.y
				_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha Mapa 1 não ficou pronta em 40s")
				_resumo()
		31:
			if tempo_etapa >= 1.5:
				var batalha = _cena("Batalha")
				var cam: Camera3D = batalha.camera
				var b_j = batalha.base_principal(0)
				var b_i = batalha.base_principal(1)
				var tx_j := cam.unproject_position(b_j.global_position).x
				var tx_i := cam.unproject_position(b_i.global_position).x
				_check(tx_j >= 0.0 and tx_j <= root.size.x, "base do jogador visível na tela (x=%.0f)" % tx_j)
				_check(tx_i >= 0.0 and tx_i <= root.size.x, "base inimiga visível na tela (x=%.0f)" % tx_i)
				_check(tx_j < tx_i, "base do jogador à ESQUERDA da inimiga (%.0f < %.0f)" % [tx_j, tx_i])
				var nave = batalha.nave_jogador
				var tx_n := cam.unproject_position(nave.global_position).x
				_check(tx_n >= 0.0 and tx_n <= root.size.x, "nave do jogador visível na tela (x=%.0f)" % tx_n)
				_foto("batalha-lado-nave-v3.png")
				# Movimento A/D: anda para a direita.
				Input.action_press("mover_direita")
				_avancar()
		32:
			if tempo_etapa >= 1.0:
				Input.action_release("mover_direita")
				var batalha = _cena("Batalha")
				var nave = batalha.nave_jogador
				_check(nave.global_position.x > _x_antes + 10.0, "A/D move a nave em X (%.1f -> %.1f)" % [_x_antes, nave.global_position.x])
				_y_antes = nave.global_position.y
				Input.action_press("mover_cima")
				_avancar()
		33:
			if tempo_etapa >= 1.0:
				Input.action_release("mover_cima")
				var batalha = _cena("Batalha")
				var nave = batalha.nave_jogador
				_check(nave.global_position.y > _y_antes + 2.0, "W/S ajusta a altitude (%.1f -> %.1f)" % [_y_antes, nave.global_position.y])
				_check(_achar_botao(batalha, "TRANSFORMAR\nESPAÇO  •  NAVE") != null or _achar_botao_prefixo(batalha, "TRANSFORMAR") != null, "botão TRANSFORMAR existe no HUD")
				# A nave NÃO captura: fica parada na base neutra 1 (guardas mortos).
				_matar_guardas(batalha, batalha.bases[2])
				nave.global_position = Vector3(-20, Terreno.altura(-20, 0) + 7.0, 0)
				_avancar()
		34:
			if tempo_etapa >= 6.0:
				var batalha = _cena("Batalha")
				_check(batalha.bases[2].dono == 2, "nave voando NÃO captura a base neutra (ainda neutra)")
				# ESPAÇO vira mech.
				Input.action_press("transformar")
				_avancar()
		35:
			if tempo_etapa >= 0.3:
				Input.action_release("transformar")
				_avancar()
		36:
			if tempo_etapa >= 0.8:
				var batalha = _cena("Batalha")
				var nave = batalha.nave_jogador
				_check(nave.modo == "mech", "ESPAÇO transformou em MECH")
				_check(nave.global_position.y < Terreno.altura(nave.global_position.x, nave.global_position.z) + 1.0, "mech anda no chão")
				_matar_inimigos(batalha)
				_avancar()
		37:
			if tempo_etapa >= 6.0:
				var batalha = _cena("Batalha")
				_check(batalha.bases[2].dono == 0, "mech parado captura a base neutra (dono jogador)")
				_check(jogo.neutras_capturadas == 1, "neutra capturada contada (+15 moedas no fim)")
				_foto("batalha-lado-mech-v3.png")
				# IA transforma: limpa tropas e spawns para o teste ser
				# determinístico, mata os guardas da outra neutra e
				# teleporta a nave inimiga para perto dela.
				_matar_inimigos(batalha)
				batalha._intervalo_ia = 9999.0
				batalha.bases[3].progresso_captura = 0.0
				_matar_guardas(batalha, batalha.bases[3])
				var ni = batalha.nave_inimiga
				ni.global_position = Vector3(28, Terreno.altura(28, 0) + 7.0, 0)
				_avancar()
		38:
			if tempo_etapa >= 4.0:
				var batalha = _cena("Batalha")
				var ni = batalha.nave_inimiga
				_check(ni != null and ni.modo == "mech", "IA virou MECH perto da base neutra")
				_avancar()
		39:
			if tempo_etapa >= 6.5:
				var batalha = _cena("Batalha")
				_check(batalha.bases[3].dono == 1, "IA em mech capturou a base neutra (dono inimigo)")
				_check(jogo.neutras_capturadas == 1, "sem recaptura da própria base (ainda 1 neutra, sem farm de moedas)")
				# Volta a nave (botão do HUD) e vence a partida.
				var b_t := _achar_botao_prefixo(batalha, "TRANSFORMAR")
				_clicar(b_t)
				_avancar()
		40:
			if tempo_etapa >= 1.2:
				var batalha = _cena("Batalha")
				_check(batalha.nave_jogador.modo == "nave", "botão do HUD voltou a nave")
				var inimiga = batalha.base_principal(1)
				inimiga.sofrer_dano(9999.0)
				_avancar()
		41:
			if tempo_etapa >= 1.8:
				var fim = _cena("Fim")
				_check(fim != null, "tela de fim carregou após vencer o Mapa 1")
				_check(_achar_rotulo(fim, "VITÓRIA!") != null, "tela mostra VITÓRIA!")
				_check(_achar_rotulo(fim, "Moedas ganhas: +115") != null, "fim mostra +115 moedas (100 + 15 neutra)")
				_check(jogo.moedas == 1135, "moedas 1020 -> 1135 (%d)" % jogo.moedas)
				_check(_achar_rotulo(fim, "Novo mapa desbloqueado: Deserto!") != null, "fim anuncia Deserto desbloqueado")
				_check(_achar_rotulo(fim, "Dificuldade: Normal") != null, "fim mostra a dificuldade")
				_clicar(_achar_botao(fim, "MENU PRINCIPAL"))
				_avancar()
		42:
			if tempo_etapa >= 0.8:
				var menu = _cena("Menu")
				_clicar(_achar_botao(menu, "JOGAR"))
				_avancar()
		43:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				var m2 := _achar_botao(modos, "CAMPANHA  —  MAPA 2: DESERTO")
				_check(m2 != null and not m2.disabled, "Mapa 2 destrancado")
				_clicar(m2)
				_avancar()
		44:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(jogo.mapa_id == "mapa2", "campanha Mapa 2 ativa")
				_check(_terreno.tema_atual == "deserto", "tema da batalha é Deserto")
				_foto("batalha-deserto-v3.png")
				var inimiga = batalha.base_principal(1)
				inimiga.sofrer_dano(9999.0)
				_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha Mapa 2 não ficou pronta em 40s")
				_resumo()
		45:
			if tempo_etapa >= 1.8:
				var fim = _cena("Fim")
				_check(fim != null, "tela de fim carregou após vencer o Mapa 2")
				_check(jogo.moedas == 1235, "moedas 1135 -> 1235 (%d)" % jogo.moedas)
				_clicar(_achar_botao(fim, "MENU PRINCIPAL"))
				_avancar()
		46:
			if tempo_etapa >= 0.8:
				var menu = _cena("Menu")
				_clicar(_achar_botao(menu, "JOGAR"))
				_avancar()
		47:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				var m3 := _achar_botao(modos, "CAMPANHA  —  MAPA 3: NEVE")
				_check(m3 != null and not m3.disabled, "Mapa 3 destrancado")
				_clicar(m3)
				_avancar()
		48:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(jogo.mapa_id == "mapa3", "campanha Mapa 3 ativa")
				_check(_terreno.tema_atual == "neve", "tema da batalha é Neve")
				_foto("batalha-neve-v3.png")
				var inimiga = batalha.base_principal(1)
				inimiga.sofrer_dano(9999.0)
				_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha Mapa 3 não ficou pronta em 40s")
				_resumo()
		49:
			if tempo_etapa >= 1.8:
				var fim = _cena("Fim")
				_check(fim != null, "tela de fim carregou após vencer o Mapa 3")
				_check(jogo.moedas == 1335, "moedas 1235 -> 1335 (%d)" % jogo.moedas)
				_clicar(_achar_botao(fim, "MENU PRINCIPAL"))
				_avancar()
		50:
			if tempo_etapa >= 0.8:
				var menu = _cena("Menu")
				_clicar(_achar_botao(menu, "JOGAR"))
				_avancar()
		51:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				_clicar(_achar_botao(modos, "DIFÍCIL"))
				_avancar()
		52:
			if tempo_etapa >= 0.6:
				_check(jogo.dificuldade == "dificil", "dificuldade Difícil selecionada")
				var modos = _cena("Modos")
				_clicar(_achar_botao(modos, "BATALHA RÁPIDA  —  MAPA 1: PLANÍCIE"))
				_avancar()
		53:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(absf(batalha._intervalo_ia - 4.2) < 0.1, "IA Difícil a cada 4,2 s (%.1f)" % batalha._intervalo_ia)
				_check(absf(batalha.nave_inimiga.hp_max - 150.0) < 0.5, "nave inimiga Difícil com HP 150 (%.1f)" % batalha.nave_inimiga.hp_max)
				batalha._spawn_ia()
				var tropa_ini = null
				for t in batalha.tropas:
					if is_instance_valid(t) and t.dono == 1:
						tropa_ini = t
						break
				_check(tropa_ini != null and absf(tropa_ini.hp_max - 50.0) < 0.5, "tropa inimiga Difícil com HP 50 (%.1f)" % (tropa_ini.hp_max if tropa_ini != null else -1.0))
				batalha.sair_para_menu()
				_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha rápida Difícil não ficou pronta em 40s")
				_resumo()
		54:
			if tempo_etapa >= 0.8:
				var menu = _cena("Menu")
				_clicar(_achar_botao(menu, "JOGAR"))
				_avancar()
		55:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				_clicar(_achar_botao(modos, "FÁCIL"))
				_avancar()
		56:
			if tempo_etapa >= 0.6:
				_check(jogo.dificuldade == "facil", "dificuldade Fácil selecionada")
				var modos = _cena("Modos")
				_clicar(_achar_botao(modos, "BATALHA RÁPIDA  —  MAPA 1: PLANÍCIE"))
				_avancar()
		57:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(absf(batalha._intervalo_ia - 9.0) < 0.1, "IA Fácil a cada 9,0 s (%.1f)" % batalha._intervalo_ia)
				_check(absf(batalha.nave_inimiga.hp_max - 96.0) < 0.5, "nave inimiga Fácil com HP 96 (%.1f)" % batalha.nave_inimiga.hp_max)
				batalha._spawn_ia()
				var tropa_ini = null
				for t in batalha.tropas:
					if is_instance_valid(t) and t.dono == 1:
						tropa_ini = t
						break
				_check(tropa_ini != null and absf(tropa_ini.hp_max - 32.0) < 0.5, "tropa inimiga Fácil com HP 32 (%.1f)" % (tropa_ini.hp_max if tropa_ini != null else -1.0))
				_resumo()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha rápida Fácil não ficou pronta em 40s")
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
		print("[TESTE V3] OK: " + msg)
	else:
		falhas.append(msg)
		print("[TESTE V3] FALHOU: " + msg)

func _foto(nome: String) -> void:
	var tex := root.get_texture()
	if tex == null:
		print("[TESTE V3] foto pulada (sem renderizacao): " + nome)
		return
	var img := tex.get_image()
	if img == null or img.get_width() <= 0:
		print("[TESTE V3] foto pulada (imagem vazia): " + nome)
		return
	var caminho := WS + prefixo + nome
	var err := img.save_png(caminho)
	if err == OK:
		print("[TESTE V3] print salvo: " + caminho)
	else:
		print("[TESTE V3] ERRO ao salvar print " + caminho + " (" + str(err) + ")")
		falhas.append("salvar print " + nome)

func _resumo() -> void:
	if finalizado:
		return
	finalizado = true
	DirAccess.remove_absolute(CONFIG)
	print("[TESTE V3] ---------------- RESUMO ----------------")
	print("[TESTE V3] acertos: %d | falhas: %d" % [acertos.size(), falhas.size()])
	for f in falhas:
		print("[TESTE V3] FALHA: " + f)
	print("[TESTE V3] fim")
	quit()
