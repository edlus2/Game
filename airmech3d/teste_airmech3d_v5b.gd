extends SceneTree
## Teste automatizado da v5 do AirMech 3D (resto): tutorial, estatísticas,
## IA mais esperta (foco/defesa/captura), poderes especiais (Q/E/F),
## chefe Destruidor no Sobrevivência (onda 10 e 15), Mapa 5 - Selva,
## nave Sentinela, Drone de Combate e skin Selva, mais regressão da
## v5 (1º corte: dano flutuante + zoom 0,87) e da v4.
## Uso: xvfb-run godot --path <airmech3d> \
## --script res://teste_airmech3d_v5b.gd -- --res=1152x648
## Prints em ~/workspace/airmech3d-prints/<prefixo>-*-v5b.png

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
var _dist_nave := 0.0
var _hp_antes := 0.0
var _tropa_alvo: Node = null
var _base_jogador: Node = null
var _missil_preparado := false
var _aguardando_erro := false # Ouvindo o som de erro (polling por frame).
var _erro_ouvido := false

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
	if root.get_node_or_null("Sons") == null:
		var s = load("res://sons.gd").new()
		s.name = "Sons"
		root.add_child(s)
	sons = root.get_node_or_null("Sons")
	DirAccess.remove_absolute(CONFIG)
	jogo.redefinir_progresso()
	jogo._carregar_config()
	print("[TESTE V5B] inicio, res=%dx%d" % [largura, altura])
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
	# Polling do som de erro: ultimo_tocado é "último som" e um tiro
	# qualquer o sobrescreve; então escuta a cada frame logo após a
	# tecla e registra se "erro" tocou, mesmo que outro som venha depois.
	if _aguardando_erro and sons != null and sons.ultimo_tocado == "erro":
		_erro_ouvido = true
		_aguardando_erro = false
	tempo_etapa += delta
	match etapa:
		0:
			if tempo_etapa >= 1.5:
				var menu = _cena("Menu")
				_check(menu != null, "menu carregou")
				_check(_achar_botao(menu, "COMO JOGAR") != null, "botão COMO JOGAR no menu")
				_check(_achar_botao(menu, "ESTATÍSTICAS") != null, "botão ESTATÍSTICAS no menu")
				_check(_achar_rotulo(menu, "MISSÕES DIÁRIAS") != null, "painel de missões no menu (regressão v4)")
				_foto("menu-v5b.png")
				_clicar(_achar_botao(menu, "COMO JOGAR"))
				_avancar()
		1:
			if tempo_etapa >= 0.8:
				var tut = _cena("Tutorial")
				_check(tut != null, "tutorial abriu (clique real)")
				_check(_achar_rotulo(tut, "ESPAÇO") != null, "tutorial mostra o controle ESPAÇO")
				_check(_achar_rotulo(tut, "Míssil Teleguiado") != null, "tutorial mostra os poderes (Míssil Teleguiado)")
				_check(_achar_rotulo(tut, "Destruidor") != null, "tutorial mostra o chefe Destruidor")
				_foto("tutorial-v5b.png")
				_clicar(_achar_botao(tut, "VOLTAR"))
				_avancar()
		2:
			if tempo_etapa >= 0.8:
				var menu = _cena("Menu")
				_check(menu != null, "voltou ao menu do tutorial")
				_clicar(_achar_botao(menu, "ESTATÍSTICAS"))
				_avancar()
		3:
			if tempo_etapa >= 0.8:
				var est = _cena("Estatisticas")
				_check(est != null, "tela de estatísticas abriu (clique real)")
				_check(_achar_rotulo(est, "Partidas jogadas: 0") != null, "estatísticas zeradas no início (Partidas: 0)")
				_check(_achar_rotulo(est, "RECORDE") != null, "tela de estatísticas mostra o recorde")
				_foto("estatisticas-v5b.png")
				_clicar(_achar_botao(est, "VOLTAR"))
				_avancar()
		4:
			if tempo_etapa >= 0.8:
				var menu = _cena("Menu")
				_clicar(_achar_botao(menu, "JOGAR"))
				_avancar()
		5:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				_check(modos != null, "tela de modos carregou")
				var b5 := _achar_botao_prefixo(modos, "🔒  MAPA 5")
				_check(b5 != null and b5.disabled, "Mapa 5 - Selva trancado no início (🔒)")
				_clicar(_achar_botao(modos, "CAMPANHA  —  MAPA 1: PLANÍCIE"))
				_avancar()
		6:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				if not _missil_preparado:
					_check(jogo.modo == "campanha" and jogo.mapa_id == "mapa1", "campanha Mapa 1 ativa")
					# Poderes no HUD (botões clicáveis Q/E/F).
					_check(_achar_botao_prefixo(batalha, "MÍSSIL") != null, "botão MÍSSIL no HUD")
					_check(_achar_botao_prefixo(batalha, "ESCUDO") != null, "botão ESCUDO no HUD")
					_check(_achar_botao_prefixo(batalha, "REPARO") != null, "botão REPARO no HUD")
					_foto("poderes-v5b.png")
					# Alvo para o míssil: tropa inimiga ao lado da nave.
					batalha._spawn_ia()
					_tropa_alvo = null
					for t in batalha.tropas:
						if is_instance_valid(t) and t.dono == 1:
							_tropa_alvo = t
							break
					_check(_tropa_alvo != null, "tropa inimiga spawnada para o teste de poderes")
					if _tropa_alvo != null:
						_tropa_alvo.global_position = Vector3(-50, Terreno.altura(-50, 0), 0)
						_hp_antes = float(_tropa_alvo.get("hp"))
					jogo.energia = 100.0
					_missil_preparado = true
					tempo_etapa = 0.0 # Espera a Area3D da nave registrar o alvo teleportado.
					return false
				if tempo_etapa >= 1.0:
					# Diagnóstico do clique: a nave já vê o alvo?
					var nave_dbg = batalha.nave_jogador
					print("[TESTE V5B] antes do clique MÍSSIL: inimigos_perto=%d energia=%.0f" % [nave_dbg._inimigos_perto.size(), jogo.energia])
					_clicar(_achar_botao_prefixo(batalha, "MÍSSIL"))
					_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha Mapa 1 não ficou pronta em 40s")
				_resumo()
		7:
			if tempo_etapa >= 0.8:
				var batalha = _cena("Batalha")
				var nave = batalha.nave_jogador
				# Dica da primeira batalha (agora já teve tempo de aparecer;
				# a primeira dica é "Mova com A/D", a do ESPAÇO vem depois).
				_check(_achar_rotulo(batalha, "Mova com A/D") != null, "dica da primeira batalha no topo")
				print("[TESTE V5B] apos clique MÍSSIL: energia=%.0f cd=%.1f ultimo_som=%s" % [jogo.energia, nave.cd_poder("missil"), sons.ultimo_tocado])
				# Míssil pelo botão: gastou 30 de energia e entrou em cooldown.
				_check(jogo.energia > 60.0 and jogo.energia < 80.0, "míssil gastou 30 de energia (energia %.0f)" % jogo.energia)
				_check(nave.cd_poder("missil") > 10.0, "míssil em cooldown (%.1fs)" % nave.cd_poder("missil"))
				# O míssil (60 de dano) tem que ter MATADO o soldado (40 HP):
				# os tiros da nave (10 de dano, 1 a cada 0,8 s) não matam
				# sozinhos nesse intervalo — morte aqui prova o acerto.
				_check(_tropa_alvo == null or not is_instance_valid(_tropa_alvo), "míssil matou o alvo (HP %.0f -> %s)" % [_hp_antes, str(float(_tropa_alvo.get("hp"))) if _tropa_alvo != null and is_instance_valid(_tropa_alvo) else "morto"])
				# Escudo pela tecla E.
				nave.hp = 50.0
				Input.action_press("poder_escudo")
				_avancar()
		8:
			if tempo_etapa >= 0.3:
				Input.action_release("poder_escudo")
				var batalha = _cena("Batalha")
				var nave = batalha.nave_jogador
				_check(float(nave.get("_escudo_ativo")) > 0.0, "escudo ativo após tecla E (%.1fs)" % float(nave.get("_escudo_ativo")))
				nave.sofrer_dano(20.0)
				_check(nave.hp == 50.0, "escudo bloqueou 20 de dano (HP segue 50)")
				nave.set("_escudo_ativo", 0.0)
				# Reparo pela tecla F.
				nave.hp = 40.0
				Input.action_press("poder_reparo")
				_avancar()
		9:
			if tempo_etapa >= 0.3:
				Input.action_release("poder_reparo")
				var batalha = _cena("Batalha")
				var nave = batalha.nave_jogador
				_check(nave.hp >= 79.0, "reparo curou +40 HP (HP %.0f)" % nave.hp)
				# F de novo, em cooldown: som de erro (ouvido por polling).
				Input.action_press("poder_reparo")
				_erro_ouvido = false
				_aguardando_erro = true
				_avancar()
		10:
			# Espera 0,8 s (não 0,3): em 1600x900 o headless roda a poucos
			# FPS e a batalha pode não ter processado a tecla ainda.
			if tempo_etapa >= 0.8:
				Input.action_release("poder_reparo")
				print("[TESTE V5B] apos F em cooldown: erro_ouvido=%s ultimo_som=%s" % [str(_erro_ouvido), sons.ultimo_tocado])
				_check(_erro_ouvido, "poder em cooldown toca o som de erro")
				# Sem energia: zera os cooldowns e a energia, tenta o míssil.
				var batalha = _cena("Batalha")
				batalha.nave_jogador.set("_cd_poderes", {"missil": 0.0, "escudo": 0.0, "reparo": 0.0})
				jogo.energia = 0.0
				Input.action_press("poder_missil")
				_erro_ouvido = false
				_aguardando_erro = true
				_avancar()
		11:
			if tempo_etapa >= 0.8:
				Input.action_release("poder_missil")
				print("[TESTE V5B] apos Q sem energia: erro_ouvido=%s ultimo_som=%s energia=%.1f" % [str(_erro_ouvido), sons.ultimo_tocado, jogo.energia])
				_check(_erro_ouvido, "poder sem energia toca o som de erro")
				# Energia segue ~0 (só a regeneração de 0,8 s, ~1,4 no máximo).
				_check(jogo.energia < 2.0, "energia segue ~0 após tentar sem saldo (%.1f)" % jogo.energia)
				jogo.energia = 100.0
				_avancar()
		12:
			# IA mais esperta: dificuldade Difícil, base do jogador fraca.
			jogo.dificuldade = "dificil"
			var batalha = _cena("Batalha")
			_base_jogador = batalha.base_principal(0)
			_base_jogador.hp = 60.0
			batalha._spawn_ia()
			print("[TESTE V5B] apos _spawn_ia (estagio 12): tropas=%d" % batalha.tropas.size())
			_avancar()
		13:
			if tempo_etapa >= 1.5:
				var batalha = _cena("Batalha")
				print("[TESTE V5B] estagio 13: tropas=%d" % batalha.tropas.size())
				for t in batalha.tropas:
					print("[TESTE V5B]   tropa dono=%d tipo=%s pos=%s valida=%s" % [int(t.dono), String(t.tipo), str(t.global_position), str(is_instance_valid(t))])
				var tropa_ia: Node = null
				for t in batalha.tropas:
					if is_instance_valid(t) and t.dono == 1:
						tropa_ia = t
				_check(tropa_ia != null, "tropa da IA spawnada para o teste de foco")
				if tropa_ia != null:
					_check(tropa_ia.objetivo == _base_jogador, "IA marcha para a base mais fraca do jogador (HP 60/300)")
				# A nave inimiga patrulha perto da base fraca.
				var ni = batalha.nave_inimiga
				if ni != null and is_instance_valid(ni) and ni._waypoints.size() > 0:
					var wp: Vector3 = ni._waypoints[0]
					_check(wp.distance_to(_base_jogador.global_position) < 25.0, "nave inimiga patrulha perto da base fraca (dist %.0f)" % wp.distance_to(_base_jogador.global_position))
				# Defesa: 2 tropas do jogador atacam a base inimiga.
				# (load().new(): Tropa.new() direto falha no script de teste.)
				var base_ini = batalha.base_principal(1)
				var scr_tropa: GDScript = load("res://tropa.gd")
				for i in range(2):
					var tp = scr_tropa.new()
					tp.dono = 0
					tp.tipo = "soldado"
					batalha.add_child(tp)
					tp.global_position = base_ini.global_position + Vector3(-6.0 + float(i) * 4.0, 0, 3.0)
					tp.global_position.y = Terreno.altura(tp.global_position.x, tp.global_position.z)
					batalha.tropas.append(tp)
				_avancar()
		14:
			if tempo_etapa >= 1.5:
				var batalha = _cena("Batalha")
				batalha._spawn_ia()
				_avancar()
		15:
			if tempo_etapa >= 1.2:
				var batalha = _cena("Batalha")
				var tropa_nova: Node = null
				for t in batalha.tropas:
					if is_instance_valid(t) and t.dono == 1:
						tropa_nova = t
				_check(tropa_nova != null, "tropa nova da IA spawnada para o teste de defesa")
				if tropa_nova != null:
					_check(tropa_nova.objetivo == batalha.base_principal(1), "IA manda tropa de volta para defender a própria base")
				batalha.sair_para_menu()
				_avancar()
		16:
			if tempo_etapa >= 1.0:
				var menu = _cena("Menu")
				_check(menu != null, "voltou ao menu da batalha de campanha")
				_clicar(_achar_botao(menu, "JOGAR"))
				_avancar()
		17:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				_clicar(_achar_botao(modos, "SOBREVIVÊNCIA  —  10 ONDAS"))
				_avancar()
		18:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(jogo.modo == "sobrevivencia", "modo Sobrevivência ativo")
				jogo.dificuldade = "normal"
				batalha._iniciar_onda(10)
				var chefe = batalha.chefe
				_check(chefe != null and is_instance_valid(chefe), "onda 10 traz o chefe Destruidor")
				if chefe != null and is_instance_valid(chefe):
					_check(chefe.hp_max == 800.0, "chefe com HP 800 (Normal)")
					_check(chefe.global_position.x > 40.0, "chefe surge à direita (x=%.0f)" % chefe.global_position.x)
				_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha Sobrevivência não ficou pronta em 40s")
				_resumo()
		19:
			if tempo_etapa >= 0.5:
				var batalha = _cena("Batalha")
				_check(batalha.hud._painel_chefe.visible, "barra grande do Destruidor visível no topo")
				_check(_achar_rotulo(batalha, "DESTRUIDOR") != null, "rótulo DESTRUIDOR no HUD")
				_foto("chefe-v5b.png")
				# Mata o chefe e a escolta: a onda 10 tem de vencer.
				var chefe = batalha.chefe
				if chefe != null and is_instance_valid(chefe):
					chefe.sofrer_dano(10000.0)
				for t in batalha.tropas:
					if is_instance_valid(t) and t.dono == 1:
						t.sofrer_dano(10000.0)
				batalha._fila_onda.clear()
				_avancar()
		20:
			if tempo_etapa >= 2.5:
				var fim = _cena("Fim")
				_check(fim != null, "tela de fim após matar o Destruidor")
				_check(jogo.ultimo_resultado == "vitoria", "matar o Destruidor vence o Sobrevivência")
				_check(jogo.ondas_sobrevividas == 10, "10 ondas sobrevividas na vitória")
				_check(_achar_rotulo(fim, "Partidas:") != null, "tela de fim mostra as estatísticas (Partidas)")
				_check(_achar_rotulo(fim, "Recorde:") != null, "tela de fim mostra o recorde")
				_foto("fim-estatisticas-v5b.png")
				_clicar(_achar_botao(fim, "CONTINUAR (INFINITO)"))
				_avancar()
		21:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(jogo.sobrevivencia_infinita, "modo infinito ativo após a vitória")
				# Chefe de novo na onda 15 do infinito.
				batalha._iniciar_onda(15)
				_check(batalha.chefe != null and is_instance_valid(batalha.chefe), "chefe aparece de novo na onda 15 (infinito)")
				# Derrota forçada: destrói a base do jogador.
				batalha.base_principal(0).sofrer_dano(10000.0)
				_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha infinita não ficou pronta em 40s")
				_resumo()
		22:
			if tempo_etapa >= 2.5:
				var fim = _cena("Fim")
				_check(fim != null, "tela de fim após a derrota")
				_check(jogo.ultimo_resultado == "derrota", "base destruída = derrota")
				_clicar(_achar_botao(fim, "MENU PRINCIPAL"))
				_avancar()
		23:
			if tempo_etapa >= 1.0:
				var menu = _cena("Menu")
				_check(menu != null, "voltou ao menu após a derrota")
				var e: Dictionary = jogo.estatisticas
				_check(int(e.get("partidas", 0)) == 2, "estatísticas: 2 partidas (%d)" % int(e.get("partidas", 0)))
				_check(int(e.get("vitorias", 0)) == 1, "estatísticas: 1 vitória")
				_check(int(e.get("derrotas", 0)) == 1, "estatísticas: 1 derrota")
				_check(int(e.get("melhor_onda", 0)) == 10, "estatísticas: melhor onda 10")
				_check(int(e.get("moedas_totais", 0)) > 0, "estatísticas: moedas totais > 0 (%d)" % int(e.get("moedas_totais", 0)))
				_clicar(_achar_botao(menu, "ESTATÍSTICAS"))
				_avancar()
		24:
			if tempo_etapa >= 0.8:
				var est = _cena("Estatisticas")
				_check(_achar_rotulo(est, "Vitórias: 1") != null, "tela de estatísticas mostra 1 vitória")
				_check(_achar_rotulo(est, "Melhor onda (Sobrevivência): 10") != null, "tela de estatísticas mostra melhor onda 10")
				_foto("estatisticas-fim-v5b.png")
				_clicar(_achar_botao(est, "VOLTAR"))
				_avancar()
		25:
			if tempo_etapa >= 0.8:
				var menu = _cena("Menu")
				jogo.moedas = 5000
				_clicar(_achar_botao(menu, "LOJA"))
				_avancar()
		26:
			if tempo_etapa >= 0.8:
				var loja = _cena("Loja")
				_check(loja != null, "loja abriu (clique real)")
				_clicar(_achar_botao(loja, "SOLDADOS"))
				_avancar()
		27:
			if tempo_etapa >= 0.8:
				var loja = _cena("Loja")
				var cartao := _achar_cartao(loja, "DRONE DE COMBATE")
				_check(cartao != null, "cartão do Drone de Combate na loja")
				_clicar(_botao_do_cartao(cartao))
				_avancar()
		28:
			if tempo_etapa >= 0.6:
				_check(jogo.tropas_possuidas.has("drone"), "Drone comprado (300 moedas)")
				var loja = _cena("Loja")
				_clicar(_achar_botao(loja, "NAVES"))
				_avancar()
		29:
			if tempo_etapa >= 0.8:
				var loja = _cena("Loja")
				var cartao := _achar_cartao(loja, "SENTINELA")
				_check(cartao != null, "cartão da Sentinela na loja")
				_clicar(_botao_do_cartao(cartao))
				_avancar()
		30:
			if tempo_etapa >= 0.6:
				_check(jogo.naves_possuidas.has("sentinela"), "Sentinela comprada (1100 moedas)")
				var loja = _cena("Loja")
				var cartao := _achar_cartao(loja, "SENTINELA")
				_clicar(_botao_do_cartao(cartao))
				_avancar()
		31:
			if tempo_etapa >= 0.6:
				_check(jogo.nave_equipada == "sentinela", "Sentinela equipada")
				var loja = _cena("Loja")
				_clicar(_achar_botao(loja, "SKINS"))
				_avancar()
		32:
			if tempo_etapa >= 0.8:
				var loja = _cena("Loja")
				var cartao := _achar_cartao(loja, "SELVA")
				_check(cartao != null, "cartão da skin Selva na loja")
				_clicar(_botao_do_cartao(cartao))
				_avancar()
		33:
			if tempo_etapa >= 0.6:
				_check(jogo.skins_possuidas.has("selva"), "skin Selva comprada (250 moedas)")
				var loja = _cena("Loja")
				var cartao := _achar_cartao(loja, "SELVA")
				_clicar(_botao_do_cartao(cartao))
				_avancar()
		34:
			if tempo_etapa >= 0.6:
				_check(jogo.skin_equipada == "selva", "skin Selva equipada")
				var loja = _cena("Loja")
				_clicar(_achar_botao(loja, "VOLTAR"))
				_avancar()
		35:
			if tempo_etapa >= 0.8:
				var menu = _cena("Menu")
				_clicar(_achar_botao(menu, "HANGAR / TROPAS"))
				_avancar()
		36:
			if tempo_etapa >= 0.8:
				var hangar = _cena("Hangar")
				_check(_achar_rotulo(hangar, "DRONE DE COMBATE") != null, "Drone aparece no Hangar após a compra")
				_clicar(_achar_botao(hangar, "VOLTAR"))
				_avancar()
		37:
			if tempo_etapa >= 0.8:
				var menu = _cena("Menu")
				_clicar(_achar_botao(menu, "JOGAR"))
				_avancar()
		38:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				var b5 := _achar_botao_prefixo(modos, "🔒  MAPA 5")
				_check(b5 != null and b5.disabled, "Mapa 5 ainda trancado antes de vencer o Vulcão")
				# Desbloqueia o Vulcão direto no progresso (o desbloqueio
				# de mapa por vitória já é coberto pela regressão v2/v4).
				# (Array literal precisa ser tipado: atribuição dinâmica
				# de Array sem tipo para Array[String] falha.)
				var mapas_novos: Array[String] = ["mapa1", "mapa2", "mapa3", "mapa4"]
				jogo.mapas_desbloqueados = mapas_novos
				_clicar(_achar_botao(modos, "VOLTAR"))
				_avancar()
		39:
			if tempo_etapa >= 0.8:
				var menu = _cena("Menu")
				_clicar(_achar_botao(menu, "JOGAR"))
				_avancar()
		40:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				_clicar(_achar_botao(modos, "CAMPANHA  —  MAPA 4: VULCÃO"))
				_avancar()
		41:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(jogo.mapa_id == "mapa4", "campanha Mapa 4 - Vulcão ativa")
				# Regressão v5 (1º corte): constante do zoom suavizado.
				var scr_batalha = load("res://batalha.gd")
				_check(absf(float(scr_batalha.ZOOM_MECH) - 0.87) < 0.001, "ZOOM_MECH == 0,87 (atual %.2f)" % float(scr_batalha.ZOOM_MECH))
				_foto("batalha-vulcao-v5b.png")
				_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha Vulcão não ficou pronta em 40s")
				_resumo()
		42:
			if tempo_etapa >= 1.5:
				var batalha = _cena("Batalha")
				_dist_nave = batalha.distancia_camera()
				# Regressão v5: sofrer_dano gera número de dano flutuante.
				batalha._spawn_ia()
				var tropa_ini = null
				for t in batalha.tropas:
					if is_instance_valid(t) and t.dono == 1:
						tropa_ini = t
						break
				if tropa_ini != null:
					tropa_ini.global_position = Vector3(3, Terreno.altura(3, 0), 0)
					tropa_ini.sofrer_dano(7.0)
					_check(_contar_labels_dano(batalha) >= 1, "sofrer_dano gerou número de dano (regressão v5)")
				Input.action_press("transformar")
				_avancar()
		43:
			if tempo_etapa >= 0.3:
				Input.action_release("transformar")
				_avancar()
		44:
			if tempo_etapa >= 2.5:
				var batalha = _cena("Batalha")
				var nave = batalha.nave_jogador
				_check(nave.modo == "mech", "ESPAÇO transformou em MECH (regressão v3)")
				var dist_mech: float = batalha.distancia_camera()
				var razao: float = dist_mech / _dist_nave if _dist_nave > 0.0 else -1.0
				_check(razao > 0.80 and razao < 0.96, "zoom do mech ~13%% mais perto (razão %.2f)" % razao)
				# Vitória forçada no Vulcão: destrói a base inimiga.
				batalha.base_principal(1).sofrer_dano(10000.0)
				_avancar()
		45:
			if tempo_etapa >= 2.5:
				var fim = _cena("Fim")
				_check(fim != null, "tela de fim após vencer o Vulcão")
				_check(jogo.desbloqueou_mapa == "mapa5", "vencer o Vulcão desbloqueia o Mapa 5 - Selva")
				_check(jogo.mapas_desbloqueados.has("mapa5"), "Mapa 5 no progresso desbloqueado")
				_clicar(_achar_botao(fim, "MENU PRINCIPAL"))
				_avancar()
		46:
			if tempo_etapa >= 1.0:
				var menu = _cena("Menu")
				_clicar(_achar_botao(menu, "JOGAR"))
				_avancar()
		47:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				var b5 := _achar_botao(modos, "CAMPANHA  —  MAPA 5: SELVA")
				_check(b5 != null and not b5.disabled, "Mapa 5 - Selva destrancado após vencer o Vulcão")
				_clicar(b5)
				_avancar()
		48:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(jogo.mapa_id == "mapa5", "campanha Mapa 5 - Selva ativa")
				_check(Terreno.tema_atual == "selva", "tema Selva ativo na batalha")
				_foto("selva-v5b.png")
				batalha.sair_para_menu()
				_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha Selva não ficou pronta em 40s")
				_resumo()
		49:
			if tempo_etapa >= 1.0:
				var menu = _cena("Menu")
				_check(menu != null, "voltou ao menu após a Selva")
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

func _botao_do_cartao(no: Node) -> Button:
	if no == null:
		return null
	for f in no.get_children():
		if f.is_queued_for_deletion():
			continue
		if f is Button:
			return f
		var achado := _botao_do_cartao(f)
		if achado != null:
			return achado
	return null

func _contar_labels_dano(no: Node) -> int:
	if no == null:
		return 0
	var total := 0
	for f in no.get_children():
		if f.is_queued_for_deletion():
			continue
		if f is Label3D:
			total += 1
		total += _contar_labels_dano(f)
	return total

func _clicar(controle: Control) -> void:
	if controle == null:
		falhas.append("tentativa de clicar em controle nulo (etapa %d)" % etapa)
		return
	var centro_canvas := controle.get_global_rect().get_center()
	_clique_pendente = root.get_final_transform() * centro_canvas
	_clique_fase = 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		acertos.append(msg)
		print("[TESTE V5B] OK: " + msg)
	else:
		falhas.append(msg)
		print("[TESTE V5B] FALHOU: " + msg)

func _foto(nome: String) -> void:
	var tex := root.get_texture()
	if tex == null:
		print("[TESTE V5B] foto pulada (sem renderizacao): " + nome)
		return
	var img := tex.get_image()
	if img == null or img.get_width() <= 0:
		print("[TESTE V5B] foto pulada (imagem vazia): " + nome)
		return
	var caminho := WS + prefixo + nome
	var err := img.save_png(caminho)
	if err == OK:
		print("[TESTE V5B] print salvo: " + caminho)
	else:
		print("[TESTE V5B] ERRO ao salvar print " + caminho + " (" + str(err) + ")")
		falhas.append("salvar print " + nome)

func _resumo() -> void:
	if finalizado:
		return
	finalizado = true
	DirAccess.remove_absolute(CONFIG)
	print("[TESTE V5B] ---------------- RESUMO ----------------")
	print("[TESTE V5B] acertos: %d | falhas: %d" % [acertos.size(), falhas.size()])
	for f in falhas:
		print("[TESTE V5B] FALHA: " + f)
	print("[TESTE V5B] fim")
	quit()
