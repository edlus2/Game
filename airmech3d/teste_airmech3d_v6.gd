extends SceneTree
## Teste automatizado da v6 do AirMech 3D: conquistas e troféus (10),
## melhorias permanentes da nave (Blindagem/Canhões/Reator), torres
## defensivas (construir, atirar, sumir na troca de dono, IA),
## modo 2 jogadores cooperativo (controles separados, câmera
## dinâmica, captura por jogador, fim com os dois) e clima e música
## por mapa (Selva com chuva, Vulcão com cinzas, menu com o tema do
## último mapa), mais regressão da v5 e da v4.
## Uso: xvfb-run godot --path <airmech3d> --resolution 1152x648 \
## --script res://teste_airmech3d_v6.gd -- --res=1152x648
## (1600x900 real exige --resolution na linha de comando.)
## Prints em ~/workspace/airmech3d-prints/<prefixo>-*-v6.png

const WS := "/home/hatch/workspace/airmech3d-prints/"
const CONFIG := "user://airmech3d_config.cfg"

var etapa := 0
var tempo_etapa := 0.0
var tempo_total := 0.0
var falhas: Array[String] = []
var acertos: Array[String] = []
var finalizado := false
var prefixo := "1152-"
var altura_janela := 648
var _clique_pendente := Vector2(-1, -1)
var _clique_fase := 0
var jogo: Node = null
var sons: Node = null
var _aguardando_erro := false
var _erro_ouvido := false
var _x1_antes := 0.0
var _x2_antes := 0.0
var _dist_nave := 0.0
var _tropa_alvo: Node = null
var _torreta_teste: Node = null
var _neutra_teste: Node = null
var _pronto_visto := false
var _tempo_pronto := 0.0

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
	altura_janela = altura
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
	print("[TESTE V6] inicio, res=%dx%d" % [largura, altura])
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
	if _aguardando_erro and sons != null and sons.ultimo_tocado == "erro":
		_erro_ouvido = true
		_aguardando_erro = false
	tempo_etapa += delta
	match etapa:
		0:
			if tempo_etapa >= 1.5:
				var menu = _cena("Menu")
				_check(menu != null, "menu carregou")
				_check(_achar_botao(menu, "JOGAR") != null, "botão JOGAR no menu")
				_check(_achar_botao(menu, "CONQUISTAS") != null, "botão CONQUISTAS no menu (v6)")
				_check(_achar_botao(menu, "LOJA") != null, "botão LOJA no menu")
				var b_sair := _achar_botao(menu, "SAIR")
				_check(b_sair != null and b_sair.get_global_rect().end.y <= float(altura_janela) + 1.0, "menu com 8 botões cabe na janela (SAIR em y=%.0f)" % (b_sair.get_global_rect().end.y if b_sair != null else -1.0))
				_foto("menu-v6.png")
				_clicar(_achar_botao(menu, "CONQUISTAS"))
				_avancar()
		1:
			if tempo_etapa >= 0.8:
				var conq = _cena("Conquistas")
				_check(conq != null, "tela de conquistas abriu (clique real)")
				_check(_achar_rotulo(conq, "Primeira Vitória") != null, "conquista Primeira Vitória listada")
				_check(_achar_rotulo(conq, "Magnata") != null, "conquista Magnata listada")
				_check(_achar_rotulo(conq, "Desbloqueadas: 0 / 10") != null, "0/10 conquistas no início")
				_foto("conquistas-v6.png")
				_clicar(_achar_botao(conq, "VOLTAR"))
				_avancar()
		2:
			if tempo_etapa >= 1.5:
				var menu = _cena("Menu")
				_check(menu != null, "menu voltou após VOLTAR das conquistas")
				jogo.moedas = 1500
				_clicar(_achar_botao(menu, "LOJA"))
				_avancar()
		3:
			if tempo_etapa >= 0.8:
				var loja = _cena("Loja")
				_check(loja != null, "loja abriu (clique real)")
				_clicar(_achar_botao(loja, "MELHORIAS"))
				_avancar()
		4:
			if tempo_etapa >= 0.8:
				var loja = _cena("Loja")
				var cartao := _achar_cartao(loja, "BLINDAGEM")
				_check(cartao != null, "cartão da Blindagem na aba MELHORIAS")
				_check(_achar_rotulo(loja, "Nível atual: 0 / 5") != null, "Blindagem mostra Nv 0/5")
				_foto("loja-melhorias-v6.png")
				_clicar(_botao_do_cartao(cartao))
				_avancar()
		5:
			if tempo_etapa >= 0.6:
				_check(jogo.nivel_melhoria("blindagem") == 1, "Blindagem comprada (Nv 1, -100 moedas)")
				_check(jogo.moedas == 1400, "moedas 1500 -> 1400 após a Blindagem (%d)" % jogo.moedas)
				var loja = _cena("Loja")
				_clicar(_botao_do_cartao(_achar_cartao(loja, "BLINDAGEM")))
				_avancar()
		6:
			if tempo_etapa >= 0.6:
				_check(jogo.nivel_melhoria("blindagem") == 2, "Blindagem Nv 2 (-200 moedas)")
				_check(jogo.moedas == 1200, "moedas 1400 -> 1200 após a Blindagem Nv 2 (%d)" % jogo.moedas)
				var loja = _cena("Loja")
				_clicar(_botao_do_cartao(_achar_cartao(loja, "REATOR")))
				_avancar()
		7:
			if tempo_etapa >= 0.6:
				_check(jogo.nivel_melhoria("reator") == 1, "Reator comprado (Nv 1, -80 moedas)")
				_check(absf(jogo.energia_max() - 120.0) < 0.01, "Reator Nv 1: energia máx 120 (%.0f)" % jogo.energia_max())
				# As naves ficam na aba NAVES; a aba atual é MELHORIAS.
				var loja = _cena("Loja")
				_clicar(_achar_botao(loja, "NAVES"))
				_avancar()
		8:
			if tempo_etapa >= 0.6:
				var loja = _cena("Loja")
				_clicar(_botao_do_cartao(_achar_cartao(loja, "VESPA")))
				_avancar()
		9:
			if tempo_etapa >= 0.6:
				_check(jogo.naves_possuidas.has("vespa"), "Vespa comprada (180 moedas)")
				var loja = _cena("Loja")
				_clicar(_botao_do_cartao(_achar_cartao(loja, "TROVÃO")))
				_avancar()
		10:
			if tempo_etapa >= 0.6:
				_check(jogo.naves_possuidas.has("trovao"), "Trovão comprado (300 moedas)")
				_check(jogo.conquistas_desbloqueadas.has("colecionador"), "conquista Colecionador (3 naves) desbloqueada")
				_check(jogo.moedas == 690, "moedas após as compras: 690 (%d)" % jogo.moedas)
				# Magnata: juntar 2000 moedas de uma vez.
				jogo.moedas = 2000
				jogo.verificar_conquistas()
				_check(jogo.conquistas_desbloqueadas.has("magnata"), "conquista Magnata (2000 moedas) desbloqueada")
				_check(jogo.moedas == 2100, "Magnata pagou +100 (moedas 2100, %d)" % jogo.moedas)
				jogo.moedas = 0
				# O cartão dos Canhões fica na aba MELHORIAS.
				var loja = _cena("Loja")
				_clicar(_achar_botao(loja, "MELHORIAS"))
				_avancar()
		11:
			if tempo_etapa >= 0.6:
				var loja = _cena("Loja")
				_clicar(_botao_do_cartao(_achar_cartao(loja, "CANHÕES")))
				_erro_ouvido = false
				_aguardando_erro = true
				_avancar()
		12:
			if tempo_etapa >= 0.8:
				print("[TESTE V6] apos comprar sem moedas: erro_ouvido=%s ultimo_som=%s" % [str(_erro_ouvido), sons.ultimo_tocado])
				_check(_erro_ouvido, "comprar melhoria sem moedas toca o som de erro")
				_check(jogo.nivel_melhoria("canhoes") == 0, "Canhões segue Nv 0 sem moedas")
				jogo.moedas = 5000
				var loja = _cena("Loja")
				_clicar(_achar_botao(loja, "VOLTAR"))
				_avancar()
		13:
			if tempo_etapa >= 1.0:
				var menu = _cena("Menu")
				_check(menu != null, "voltou ao menu da loja")
				_clicar(_achar_botao(menu, "JOGAR"))
				_avancar()
		14:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				_check(modos != null, "tela de modos carregou")
				_check(_achar_botao_prefixo(modos, "2 JOGADORES") != null, "botão 2 JOGADORES — CO-OP nos modos (v6)")
				_clicar(_achar_botao(modos, "CAMPANHA  —  MAPA 1: PLANÍCIE"))
				_avancar()
		15:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(jogo.modo == "campanha" and jogo.mapa_id == "mapa1", "campanha Mapa 1 ativa")
				_check(sons.musica_atual == "planicie", "música da Planície tocando (tema '%s')" % sons.musica_atual)
				_check(batalha._clima != null and batalha._clima.get_child_count() == 0, "Planície sem clima (céu limpo)")
				_check(_achar_botao_prefixo(batalha, "TORRETA") != null, "botão TORRETA no HUD (v6)")
				jogo.energia = 100.0
				_clicar(_achar_botao_prefixo(batalha, "TORRETA"))
				_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha Mapa 1 não ficou pronta em 40s")
				_resumo()
		16:
			if tempo_etapa >= 0.8:
				var batalha = _cena("Batalha")
				_check(batalha.torretas.size() == 1, "1 torreta construída na base (custo 40 de energia)")
				_check(jogo.energia > 55.0 and jogo.energia < 65.0, "torreta custou 40 de energia (energia %.0f)" % jogo.energia)
				_clicar(_achar_botao_prefixo(batalha, "TORRETA"))
				_avancar()
		17:
			if tempo_etapa >= 0.8:
				var batalha = _cena("Batalha")
				_check(batalha.torretas.size() == 2, "2 torretas na base (máximo por base)")
				jogo.energia = 100.0
				_clicar(_achar_botao_prefixo(batalha, "TORRETA"))
				_erro_ouvido = false
				_aguardando_erro = true
				_avancar()
		18:
			if tempo_etapa >= 0.8:
				var batalha = _cena("Batalha")
				print("[TESTE V6] apos 3a torreta: erro_ouvido=%s torretas=%d" % [str(_erro_ouvido), batalha.torretas.size()])
				_check(_erro_ouvido, "3ª torreta na mesma base toca o som de erro (base cheia)")
				_check(batalha.torretas.size() == 2, "3ª torreta recusada (seguem 2)")
				# A torreta atira: tropa inimiga ao lado dela.
				batalha._spawn_ia()
				_tropa_alvo = null
				for t in batalha.tropas:
					if is_instance_valid(t) and t.dono == 1:
						_tropa_alvo = t
						break
				_check(_tropa_alvo != null, "tropa inimiga spawnada para o teste da torreta")
				if _tropa_alvo != null:
					_torreta_teste = batalha.torretas[0]
					_tropa_alvo.global_position = Vector3(float(_torreta_teste.global_position.x) + 10.0, Terreno.altura(float(_torreta_teste.global_position.x) + 10.0, 0), 0)
				_avancar()
		19:
			if tempo_etapa >= 2.5:
				var batalha = _cena("Batalha")
				var tiros_torreta := 0
				if _torreta_teste != null and is_instance_valid(_torreta_teste):
					tiros_torreta = int(_torreta_teste.get("tiros"))
				_check(tiros_torreta >= 1, "torreta disparou na tropa inimiga (%d tiros)" % tiros_torreta)
				var dano_feito := _tropa_alvo == null or not is_instance_valid(_tropa_alvo) or float(_tropa_alvo.get("hp")) < float(_tropa_alvo.get("hp_max"))
				_check(dano_feito, "torreta atirou na tropa (HP caiu ou morreu)")
				_foto("batalha-torreta-v6.png")
				# Torreta na base neutra: captura a neutra da esquerda
				# (guardas ignorados pelo teste: _trocar_dono direto).
				_neutra_teste = null
				for b in batalha.bases:
					if is_instance_valid(b) and not b.e_principal and b.dono == 2 and b.global_position.x < 0.0:
						_neutra_teste = b
						break
				_check(_neutra_teste != null, "base neutra da esquerda encontrada")
				if _neutra_teste != null:
					_neutra_teste._trocar_dono(0)
					batalha.nave_jogador.global_position = Vector3(-20, Terreno.altura(-20, 0) + 7.0, 0)
					jogo.energia = 100.0
				_avancar()
		20:
			if tempo_etapa >= 0.8:
				var batalha = _cena("Batalha")
				_clicar(_achar_botao_prefixo(batalha, "TORRETA"))
				_avancar()
		21:
			if tempo_etapa >= 0.8:
				var batalha = _cena("Batalha")
				_check(batalha.torretas.size() == 3, "torreta construída na base neutra (total 3)")
				var na_neutra := false
				for t in batalha.torretas:
					if is_instance_valid(t) and t.base == _neutra_teste:
						na_neutra = true
				_check(na_neutra, "a 3ª torreta está na base neutra")
				# A base troca de dono: a torreta some.
				_neutra_teste._trocar_dono(1)
				_avancar()
		22:
			if tempo_etapa >= 0.8:
				var batalha = _cena("Batalha")
				_check(batalha.torretas.size() == 2, "torreta sumiu quando a base trocou de dono (voltaram 2)")
				# Torreta da IA: construída direto na base inimiga.
				batalha._construir_torreta_em(batalha.base_principal(1), 1)
				_check(batalha.torretas.size() == 3, "torreta da IA construída na base inimiga")
				var ultima = batalha.torretas[batalha.torretas.size() - 1]
				_check(int(ultima.get("dono")) == 1, "torreta da IA é do inimigo (dono 1)")
				batalha.sair_para_menu()
				_avancar()
		23:
			if tempo_etapa >= 1.0:
				var menu = _cena("Menu")
				_check(menu != null, "voltou ao menu da batalha 1P")
				_clicar(_achar_botao(menu, "JOGAR"))
				_avancar()
		24:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				_clicar(_achar_botao_prefixo(modos, "2 JOGADORES"))
				_avancar()
		25:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(jogo.modo == "cooperativo", "modo cooperativo ativo")
				_check(jogo.dois_jogadores, "flag dois_jogadores ligada")
				var n2 = batalha.nave_jogador2
				_check(n2 != null and is_instance_valid(n2), "nave do jogador 2 criada")
				if n2 != null and is_instance_valid(n2):
					_check(int(n2.get("dono")) == 0, "nave do P2 é do jogador (dono 0)")
					_check(n2.global_position.x > -56.0, "nave do P2 nasce ao lado da do P1 (x=%.0f)" % n2.global_position.x)
				_check(_achar_rotulo(batalha, "P2: SETAS") != null, "dica dos controles do P2 no HUD")
				_check(_achar_botao_prefixo(batalha, "TRANSFORMAR P2") != null, "botão TRANSFORMAR P2 no HUD")
				_foto("batalha-2p-v6.png")
				_x1_antes = batalha.nave_jogador.global_position.x
				_x2_antes = n2.global_position.x
				Input.action_press("p2_direita")
				_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha cooperativo não ficou pronta em 40s")
				_resumo()
		26:
			if tempo_etapa >= 0.7:
				Input.action_release("p2_direita")
				var batalha = _cena("Batalha")
				var dx2: float = batalha.nave_jogador2.global_position.x - _x2_antes
				var dx1: float = batalha.nave_jogador.global_position.x - _x1_antes
				_check(dx2 > 3.0, "P2 move com as setas (dx=%.1f)" % dx2)
				_check(absf(dx1) < 1.0, "setas do P2 não movem o P1 (dx=%.1f)" % dx1)
				_x1_antes = batalha.nave_jogador.global_position.x
				Input.action_press("p1_direita")
				_avancar()
		27:
			if tempo_etapa >= 0.7:
				Input.action_release("p1_direita")
				var batalha = _cena("Batalha")
				var dx1: float = batalha.nave_jogador.global_position.x - _x1_antes
				_check(dx1 > 3.0, "P1 move com WASD (dx=%.1f)" % dx1)
				# A nave inimiga atrapalharia o teste de captura: fora.
				var ni = batalha.nave_inimiga
				if ni != null and is_instance_valid(ni):
					ni.sofrer_dano(10000.0)
				# Câmera dinâmica: P2 longe do P1 -> a câmera afasta.
				batalha.nave_jogador2.global_position = Vector3(60, Terreno.altura(60, 0) + 7.0, 0)
				_avancar()
		28:
			if tempo_etapa >= 2.5:
				var batalha = _cena("Batalha")
				print("[TESTE V6] zoom cooperativo: _zoom_atual=%.2f" % float(batalha.get("_zoom_atual")))
				_check(float(batalha.get("_zoom_atual")) > 1.2, "câmera afastou com os jogadores separados (zoom %.2f)" % float(batalha.get("_zoom_atual")))
				batalha.nave_jogador2.global_position = Vector3(-48, Terreno.altura(-48, -8) + 7.0, -8)
				Input.action_press("p2_transformar")
				_avancar()
		29:
			if tempo_etapa >= 1.0:
				Input.action_release("p2_transformar")
				var batalha = _cena("Batalha")
				_check(batalha.nave_jogador2.modo == "mech", "ENTER transformou o P2 em MECH")
				Input.action_press("transformar")
				_avancar()
		30:
			if tempo_etapa >= 1.0:
				Input.action_release("transformar")
				var batalha = _cena("Batalha")
				_check(batalha.nave_jogador.modo == "mech", "ESPAÇO transformou o P1 em MECH")
				# Captura pelo P2: mata os guardas da neutra da esquerda
				# e as tropas inimigas por perto, e deixa o mech do P2
				# parado nela por 6,5 s.
				_neutra_teste = null
				for b in batalha.bases:
					if is_instance_valid(b) and not b.e_principal and b.dono == 2 and b.global_position.x < 0.0:
						_neutra_teste = b
						break
				if _neutra_teste != null:
					for g in batalha.guardas:
						if is_instance_valid(g) and g.base == _neutra_teste:
							g.sofrer_dano(10000.0)
					for t in batalha.tropas:
						if is_instance_valid(t) and t.dono == 1:
							t.sofrer_dano(10000.0)
					batalha.nave_jogador2.global_position = _neutra_teste.global_position + Vector3(0, 0, 0)
					batalha.nave_jogador2.global_position.y = Terreno.altura(-20, 0)
				_avancar()
		31:
			if tempo_etapa >= 6.5:
				var batalha = _cena("Batalha")
				_check(_neutra_teste != null and is_instance_valid(_neutra_teste) and _neutra_teste.dono == 0, "mech do P2 capturou a base neutra")
				_check(jogo.capturas_p2 == 1, "captura contada para o Jogador 2 (capturas_p2=%d)" % jogo.capturas_p2)
				_check(jogo.capturas_p1 == 0, "captura não contada para o Jogador 1")
				# Tropas dos dois: P1 usa 1, P2 usa 8 (tanque).
				jogo.energia = 100.0
				Input.action_press("invocar_1")
				_avancar()
		32:
			if tempo_etapa >= 0.5:
				Input.action_release("invocar_1")
				var batalha = _cena("Batalha")
				var qtd := 0
				for t in batalha.tropas:
					if is_instance_valid(t) and t.dono == 0:
						qtd += 1
				_check(qtd >= 1, "P1 lançou tropa com a tecla 1 (%d tropas)" % qtd)
				Input.action_press("p2_invocar_2")
				_avancar()
		33:
			if tempo_etapa >= 0.5:
				Input.action_release("p2_invocar_2")
				var batalha = _cena("Batalha")
				var qtd := 0
				for t in batalha.tropas:
					if is_instance_valid(t) and t.dono == 0:
						qtd += 1
				_check(qtd >= 2, "P2 lançou tropa com a tecla 8 (%d tropas)" % qtd)
				# Poder do P2: míssil com a vírgula.
				batalha._spawn_ia()
				_tropa_alvo = null
				for t in batalha.tropas:
					if is_instance_valid(t) and t.dono == 1:
						_tropa_alvo = t
						break
				if _tropa_alvo != null:
					_tropa_alvo.global_position = batalha.nave_jogador2.global_position + Vector3(10, 0, 0)
					_tropa_alvo.global_position.y = Terreno.altura(_tropa_alvo.global_position.x, _tropa_alvo.global_position.z)
				jogo.energia = 100.0
				_avancar()
		34:
			if tempo_etapa >= 1.0:
				var batalha = _cena("Batalha")
				Input.action_press("p2_poder_missil")
				_avancar()
		35:
			if tempo_etapa >= 1.2:
				Input.action_release("p2_poder_missil")
				var batalha = _cena("Batalha")
				var n2 = batalha.nave_jogador2
				var alvo_morto := _tropa_alvo == null or not is_instance_valid(_tropa_alvo)
				_check(n2.cd_poder("missil") > 10.0 or alvo_morto, "míssil do P2 usado (cd %.1fs, alvo %s)" % [n2.cd_poder("missil"), "morto" if alvo_morto else "vivo"])
				# Vitória cooperativa: destrói a base inimiga.
				batalha.base_principal(1).sofrer_dano(10000.0)
				_avancar()
		36:
			if tempo_etapa >= 2.5:
				var fim = _cena("Fim")
				_check(fim != null, "tela de fim após a vitória cooperativa")
				_check(jogo.ultimo_resultado == "vitoria", "vitória cooperativa registrada")
				_check(_achar_rotulo(fim, "Jogador 1") != null, "tela de fim mostra o Jogador 1")
				_check(_achar_rotulo(fim, "Jogador 2") != null, "tela de fim mostra o Jogador 2")
				_check(_achar_rotulo(fim, "Primeira Vitória") != null, "tela de fim mostra a conquista Primeira Vitória")
				_check(jogo.conquistas_desbloqueadas.has("primeira_vitoria"), "conquista Primeira Vitória desbloqueada")
				_foto("fim-2p-v6.png")
				_clicar(_achar_botao(fim, "MENU PRINCIPAL"))
				_avancar()
		37:
			if tempo_etapa >= 1.0:
				var menu = _cena("Menu")
				_clicar(_achar_botao(menu, "CONQUISTAS"))
				_avancar()
		38:
			if tempo_etapa >= 0.8:
				var conq = _cena("Conquistas")
				_check(_achar_rotulo(conq, "Desbloqueadas: 3 / 10") != null, "3 conquistas desbloqueadas (Colecionador, Magnata, Primeira Vitória)")
				_check(_achar_rotulo(conq, "🏆 Primeira Vitória") != null, "Primeira Vitória em dourado na lista")
				_foto("conquistas-3-v6.png")
				_clicar(_achar_botao(conq, "VOLTAR"))
				_avancar()
		39:
			if tempo_etapa >= 0.8:
				var menu = _cena("Menu")
				_clicar(_achar_botao(menu, "JOGAR"))
				_avancar()
		40:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				_clicar(_achar_botao(modos, "SOBREVIVÊNCIA  —  10 ONDAS"))
				_avancar()
		41:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(jogo.modo == "sobrevivencia", "modo Sobrevivência ativo")
				batalha._iniciar_onda(10)
				var chefe = batalha.chefe
				_check(chefe != null and is_instance_valid(chefe), "onda 10 traz o chefe Destruidor")
				if chefe != null and is_instance_valid(chefe):
					chefe.sofrer_dano(10000.0)
				for t in batalha.tropas:
					if is_instance_valid(t) and t.dono == 1:
						t.sofrer_dano(10000.0)
				batalha._fila_onda.clear()
				_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha Sobrevivência não ficou pronta em 40s")
				_resumo()
		42:
			if tempo_etapa >= 2.5:
				var fim = _cena("Fim")
				_check(fim != null, "tela de fim após matar o Destruidor")
				_check(jogo.ultimo_resultado == "vitoria", "matar o Destruidor vence o Sobrevivência")
				_check(jogo.conquistas_desbloqueadas.has("cacador_chefes"), "conquista Caçador de Chefes desbloqueada")
				_check(jogo.conquistas_desbloqueadas.has("sobrevivente"), "conquista Sobrevivente (onda 10) desbloqueada")
				_clicar(_achar_botao(fim, "MENU PRINCIPAL"))
				_avancar()
		43:
			if tempo_etapa >= 1.0:
				var menu = _cena("Menu")
				var mapas_todos: Array[String] = ["mapa1", "mapa2", "mapa3", "mapa4", "mapa5"]
				jogo.mapas_desbloqueados = mapas_todos
				_clicar(_achar_botao(menu, "JOGAR"))
				_avancar()
		44:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				_clicar(_achar_botao(modos, "CAMPANHA  —  MAPA 5: SELVA"))
				_avancar()
		45:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(jogo.mapa_id == "mapa5", "campanha Mapa 5 - Selva ativa")
				_check(Terreno.tema_atual == "selva", "tema Selva ativo na batalha")
				_check(sons.musica_atual == "selva", "música da Selva tocando (tema '%s')" % sons.musica_atual)
				_check(batalha._clima != null and batalha._clima.get_child_count() >= 2, "Selva com clima (chuva + folhas, %d sistemas)" % batalha._clima.get_child_count())
				_foto("selva-chuva-v6.png")
				batalha.sair_para_menu()
				_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha Selva não ficou pronta em 40s")
				_resumo()
		46:
			if tempo_etapa >= 1.0:
				var menu = _cena("Menu")
				_check(menu != null, "voltou ao menu após a Selva")
				_check(Terreno.tema_atual == "selva", "menu usa o tema do último mapa (Selva)")
				_check(sons.musica_atual == "selva", "menu toca a música da Selva")
				_clicar(_achar_botao(menu, "JOGAR"))
				_avancar()
		47:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				_clicar(_achar_botao(modos, "CAMPANHA  —  MAPA 4: VULCÃO"))
				_avancar()
		48:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				if not _pronto_visto:
					_pronto_visto = true
					_tempo_pronto = tempo_etapa
				# A câmera nasce em (0,0,0) e desliza até a posição da
				# nave: só mede a distância depois de 1,5 s de batalha
				# pronta, com ela já assentada (antes disso a medida
				# saía perto demais e a razão do zoom invertia).
				if tempo_etapa - _tempo_pronto >= 1.5:
					_check(jogo.mapa_id == "mapa4", "campanha Mapa 4 - Vulcão ativa")
					_check(sons.musica_atual == "vulcao", "música do Vulcão tocando (tema '%s')" % sons.musica_atual)
					_check(batalha._clima != null and batalha._clima.get_child_count() >= 2, "Vulcão com clima (cinzas + brasas, %d sistemas)" % batalha._clima.get_child_count())
					_foto("vulcao-cinzas-v6.png")
					# Regressão v5/v6: Blindagem Nv 2 dá +30% de HP na nave.
					_check(absf(float(batalha.nave_jogador.hp_max) - 156.0) < 0.01, "Blindagem Nv 2: HP da nave 156 (%.0f)" % float(batalha.nave_jogador.hp_max))
					_dist_nave = batalha.distancia_camera()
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
					_pronto_visto = false
					_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha Vulcão não ficou pronta em 40s")
				_resumo()
		49:
			if tempo_etapa >= 0.3:
				Input.action_release("transformar")
				_avancar()
		50:
			if tempo_etapa >= 2.5:
				var batalha = _cena("Batalha")
				var nave = batalha.nave_jogador
				_check(nave.modo == "mech", "ESPAÇO transformou em MECH (regressão v3)")
				var dist_mech: float = batalha.distancia_camera()
				var razao: float = dist_mech / _dist_nave if _dist_nave > 0.0 else -1.0
				_check(razao > 0.80 and razao < 0.96, "zoom do mech ~13%% mais perto (razão %.2f)" % razao)
				batalha.sair_para_menu()
				_avancar()
		51:
			if tempo_etapa >= 1.0:
				var menu = _cena("Menu")
				_clicar(_achar_botao(menu, "COMO JOGAR"))
				_avancar()
		52:
			if tempo_etapa >= 0.8:
				var tut = _cena("Tutorial")
				_check(tut != null, "tutorial abriu (regressão v5)")
				_check(_achar_rotulo(tut, "ESPAÇO") != null, "tutorial mostra o controle ESPAÇO")
				_clicar(_achar_botao(tut, "VOLTAR"))
				_avancar()
		53:
			if tempo_etapa >= 0.8:
				var menu = _cena("Menu")
				_clicar(_achar_botao(menu, "ESTATÍSTICAS"))
				_avancar()
		54:
			if tempo_etapa >= 0.8:
				var est = _cena("Estatisticas")
				_check(_achar_rotulo(est, "Partidas jogadas: 2") != null, "estatísticas: 2 partidas (co-op + sobrevivência)")
				_check(_achar_rotulo(est, "Vitórias: 2") != null, "estatísticas: 2 vitórias")
				_check(_achar_rotulo(est, "RECORDE") != null, "estatísticas mostram o recorde")
				_clicar(_achar_botao(est, "VOLTAR"))
				_avancar()
		55:
			if tempo_etapa >= 0.8:
				var menu = _cena("Menu")
				_check(menu != null, "voltou ao menu no fim do teste")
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
		print("[TESTE V6] OK: " + msg)
	else:
		falhas.append(msg)
		print("[TESTE V6] FALHOU: " + msg)

func _foto(nome: String) -> void:
	var tex := root.get_texture()
	if tex == null:
		print("[TESTE V6] foto pulada (sem renderizacao): " + nome)
		return
	var img := tex.get_image()
	if img == null or img.get_width() <= 0:
		print("[TESTE V6] foto pulada (imagem vazia): " + nome)
		return
	var caminho := WS + prefixo + nome
	var err := img.save_png(caminho)
	if err == OK:
		print("[TESTE V6] print salvo: " + caminho)
	else:
		print("[TESTE V6] ERRO ao salvar print " + caminho + " (" + str(err) + ")")
		falhas.append("salvar print " + nome)

func _resumo() -> void:
	if finalizado:
		return
	finalizado = true
	DirAccess.remove_absolute(CONFIG)
	print("[TESTE V6] ---------------- RESUMO ----------------")
	print("[TESTE V6] acertos: %d | falhas: %d" % [acertos.size(), falhas.size()])
	for f in falhas:
		print("[TESTE V6] FALHA: " + f)
	print("[TESTE V6] fim")
	quit()
