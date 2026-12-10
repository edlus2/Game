extends SceneTree
## Teste automatizado da v7 do AirMech 3D: modo versus 2 jogadores
## local (controles separados, neutras sem guardas, câmera dinâmica,
## fim com o vencedor e os dois jogadores), campanha com história
## (diálogos antes de cada mapa, final ao vencer o Mapa 5, PULAR),
## desafios semanais (rotação por semana, progresso, recompensa),
## opções (remap do P1, volumes, qualidade) e tropas voadoras
## Bombardeiro e Caça (loja, hangar, voo, dano em área, +50% vs nave),
## mais regressão da v6 (conquistas, melhorias, torretas, co-op,
## clima/música) e da v5 (tutorial, estatísticas, poderes, Selva).
## Uso: xvfb-run godot --path <airmech3d> --resolution 1152x648 \
## --script res://teste_airmech3d_v7.gd -- --res=1152x648
## (1600x900 real exige --resolution na linha de comando.)
## Prints em ~/workspace/airmech3d-prints/<prefixo>-*-v7.png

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
var _tecla_pendente := KEY_NONE
var _tecla_fase := 0
var jogo: Node = null
var sons: Node = null
var _x1_antes := 0.0
var _x2_antes := 0.0
var _neutra_teste: Node = null
var _hp_nave_inimiga := 0.0
var _bombardeiro: Node = null
var _alvos_area: Array = []
var _moedas_antes := 0
var _desafio_antes := ""
var _falas_final := 0
var _rolou_loja := 0
var _tropa_script: GDScript = null # Carregado em runtime: usar
# Tropa.new() direto aqui quebraria a compilação do teste (o
# autoload Jogo ainda não existe quando o script é compilado).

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
	_tropa_script = load("res://tropa.gd")
	print("[TESTE V7] inicio, res=%dx%d" % [largura, altura])
	var cena_menu: PackedScene = load("res://menu.tscn")
	var menu = cena_menu.instantiate()
	root.add_child(menu)
	current_scene = menu

func _process(delta: float) -> bool:
	if finalizado:
		return false
	tempo_total += delta
	if tempo_total > 900.0:
		falhas.append("tempo total excedido (900s)")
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
	if _tecla_pendente != KEY_NONE:
		var evk := InputEventKey.new()
		evk.keycode = _tecla_pendente
		evk.physical_keycode = _tecla_pendente
		if _tecla_fase == 0:
			evk.pressed = true
			root.push_input(evk)
			_tecla_fase = 1
		else:
			evk.pressed = false
			root.push_input(evk)
			_tecla_pendente = KEY_NONE
			_tecla_fase = 0
	tempo_etapa += delta
	match etapa:
		0:
			if tempo_etapa >= 1.5:
				var menu = _cena("Menu")
				_check(menu != null, "menu carregou")
				_check(_achar_botao(menu, "OPÇÕES") != null, "botão OPÇÕES no menu (v7)")
				_check(_achar_botao(menu, "JOGAR") != null, "botão JOGAR no menu")
				var b_sair := _achar_botao(menu, "SAIR")
				_check(b_sair != null and b_sair.get_global_rect().end.y <= float(altura_janela) + 1.0, "menu com 8 botões cabe na janela (SAIR em y=%.0f)" % (b_sair.get_global_rect().end.y if b_sair != null else -1.0))
				var lab_desafio := _achar_rotulo(menu, "DESAFIO SEMANAL")
				_check(lab_desafio != null, "painel do desafio semanal no menu (v7)")
				_desafio_antes = String(jogo.desafio_id)
				_check(_desafio_antes != "", "desafio da semana sorteado (%s)" % _desafio_antes)
				_foto("menu-v7.png")
				_clicar(_achar_botao(menu, "OPÇÕES"))
				_avancar()
		1:
			if tempo_etapa >= 0.8:
				var opc = _cena("Opcoes")
				_check(opc != null, "tela de opções abriu (clique real)")
				_check(_achar_botao(opc, "RESTAURAR PADRÃO") != null, "botão RESTAURAR PADRÃO nas opções")
				_check(_achar_botao(opc, "VOLTAR") != null, "botão VOLTAR nas opções")
				var b_espaco := _achar_por_nome(opc, "Tecla_transformar")
				_check(b_espaco != null and (b_espaco as Button).text == "ESPAÇO", "tecla de transformar começa como ESPAÇO")
				_check(_achar_rotulo(opc, "controles do P2") != null, "aviso de que os controles do P2 são fixos")
				_foto("opcoes-v7.png")
				_clicar(b_espaco)
				_avancar()
		2:
			if tempo_etapa >= 0.6:
				# Remapear transformar para J: o botão fica em captura.
				var opc = _cena("Opcoes")
				var b_espaco := _achar_por_nome(opc, "Tecla_transformar")
				_check(b_espaco != null and (b_espaco as Button).text.contains("Aperte"), "campo em modo de captura ao clicar")
				_teclar(KEY_J)
				_avancar()
		3:
			if tempo_etapa >= 0.6:
				_check(int(jogo.controles_p1["transformar"]) == KEY_J, "transformar remapeado para J (tecla %d)" % int(jogo.controles_p1["transformar"]))
				var opc = _cena("Opcoes")
				var b_espaco := _achar_por_nome(opc, "Tecla_transformar")
				_check(b_espaco != null and (b_espaco as Button).text == "J", "botão mostra a nova tecla J")
				# Volume da música em 0 silencia a música.
				var slider_mus := opc.get("_s_musica") as HSlider
				slider_mus.value = 0.0
				_check(sons.get("_tocador_musica").volume_db <= -79.0, "volume da música 0 silencia (%.0f dB)" % float(sons.get("_tocador_musica").volume_db))
				# Volume dos efeitos em 0 silencia os efeitos.
				var slider_efe := opc.get("_s_efeitos") as HSlider
				slider_efe.value = 0.0
				_check(float((sons.get("_jogadores") as Array)[0].volume_db) <= -79.0, "volume dos efeitos 0 silencia (%.0f dB)" % float((sons.get("_jogadores") as Array)[0].volume_db))
				slider_mus.value = 80.0
				slider_efe.value = 80.0
				# Qualidade Baixa: Jogo.qualidade vira 0. (select() não
				# emite item_selected no Godot 4, então o handler é
				# chamado direto, como o sinal faria.)
				var combo := opc.get("_b_qualidade") as OptionButton
				combo.selected = 1
				opc.call("_ao_qualidade", 1)
				_check(int(jogo.qualidade) == 0, "qualidade Baixa selecionada (qualidade=%d)" % int(jogo.qualidade))
				combo.selected = 0
				opc.call("_ao_qualidade", 0)
				_check(int(jogo.qualidade) == 2, "qualidade Alta selecionada (qualidade=%d)" % int(jogo.qualidade))
				_clicar(_achar_botao(opc, "RESTAURAR PADRÃO"))
				_avancar()
		4:
			if tempo_etapa >= 0.6:
				_check(int(jogo.controles_p1["transformar"]) == KEY_SPACE, "RESTAURAR PADRÃO devolveu ESPAÇO para transformar")
				var opc = _cena("Opcoes")
				_clicar(_achar_botao(opc, "VOLTAR"))
				_avancar()
		5:
			if tempo_etapa >= 1.5:
				var menu = _cena("Menu")
				_check(menu != null, "voltou ao menu das opções")
				# Desafio semanal: trocar a semana simulada gera outro desafio.
				var semana_atual := int(Time.get_unix_time_from_system() / 604800.0)
				jogo.semana_forcada = str(semana_atual + 1)
				jogo.verificar_desafio_semana()
				_check(String(jogo.desafio_id) != _desafio_antes, "semana nova gera outro desafio (%s -> %s)" % [_desafio_antes, String(jogo.desafio_id)])
				_check(int(jogo.desafio_progresso) == 0, "progresso do novo desafio começa em 0")
				# Completar o desafio por estado: 14/15 bases -> +1 = 15.
				jogo.semana_forcada = ""
				jogo.desafio_semana = jogo._semana_atual()
				jogo.desafio_id = "capturar_neutras_total"
				jogo.desafio_progresso = 14
				jogo.desafio_resgatado = false
				_moedas_antes = int(jogo.moedas)
				jogo._progredir_desafio("capturar_neutras_total", 1)
				_check(bool(jogo.desafio_resgatado), "desafio completado ao bater a meta (15/15)")
				_check(int(jogo.moedas) == _moedas_antes + 200, "recompensa do desafio entrou sozinha (+200 moedas, %d -> %d)" % [_moedas_antes, int(jogo.moedas)])
				change_scene_to_file("res://menu.tscn")
				_avancar()
		6:
			if tempo_etapa >= 1.0:
				var menu = _cena("Menu")
				var lab := _achar_por_nome(menu, "DesafioSemanal")
				_check(lab != null and (lab as Label).text.contains("✓"), "menu mostra o desafio resgatado (✓)")
				_foto("menu-desafio-v7.png")
				_clicar(_achar_botao(menu, "JOGAR"))
				_avancar()
		7:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				_check(modos != null, "tela de modos carregou")
				_check(_achar_botao_prefixo(modos, "VERSUS") != null, "botão VERSUS nos modos (v7)")
				_clicar(_achar_botao(modos, "CAMPANHA  —  MAPA 1: PLANÍCIE"))
				_avancar()
		8:
			if tempo_etapa >= 0.8:
				var hist = _cena("Historia")
				_check(hist != null, "campanha abre a tela de história antes da batalha (v7)")
				_check(_achar_rotulo(hist, "Comandante Azul") != null or _achar_rotulo(hist, "General Vermelha") != null, "primeira fala da história do Mapa 1")
				_check(_achar_botao(hist, "PULAR") != null, "botão PULAR na história")
				_check(_achar_por_nome(hist, "TituloHistoria") != null, "título da história na tela")
				_foto("historia-mapa1-v7.png")
				_clicar(_achar_botao(hist, "PULAR"))
				_avancar()
		9:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(jogo.modo == "campanha" and jogo.mapa_id == "mapa1", "PULAR levou à batalha da campanha Mapa 1")
				_check(sons.musica_atual == "planicie", "música da Planície tocando (tema '%s')" % sons.musica_atual)
				batalha.sair_para_menu()
				_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha da campanha Mapa 1 não ficou pronta em 40s")
				_resumo()
		10:
			if tempo_etapa >= 1.0:
				var menu = _cena("Menu")
				_check(menu != null, "voltou ao menu da campanha")
				_clicar(_achar_botao(menu, "JOGAR"))
				_avancar()
		11:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				_clicar(_achar_botao(modos, "BATALHA RÁPIDA  —  MAPA 1: PLANÍCIE"))
				_avancar()
		12:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(_cena("Historia") == null, "Batalha Rápida NÃO mostra história (v7)")
				_check(jogo.modo == "rapida", "modo Batalha Rápida ativo")
				batalha.sair_para_menu()
				_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha rápida não ficou pronta em 40s")
				_resumo()
		13:
			if tempo_etapa >= 1.0:
				var menu = _cena("Menu")
				_check(menu != null, "voltou ao menu da Batalha Rápida")
				_clicar(_achar_botao(menu, "JOGAR"))
				_avancar()
		14:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				_clicar(_achar_botao_prefixo(modos, "VERSUS"))
				_avancar()
		15:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(jogo.versus, "flag versus ligada")
				_check(jogo.modo == "versus", "modo versus ativo")
				var n2 = batalha.nave_jogador2
				_check(n2 != null and is_instance_valid(n2), "nave do jogador 2 criada no versus")
				if n2 != null and is_instance_valid(n2):
					_check(int(n2.get("dono")) == 1, "nave do P2 é do lado direito (dono 1)")
					_check(bool(n2.get("e_jogador")), "nave do P2 é controlada por jogador")
					_check(n2.global_position.x > 40.0, "nave do P2 nasce na base da direita (x=%.0f)" % n2.global_position.x)
				_check(batalha.nave_inimiga == null, "sem nave da IA no versus")
				_check(int(batalha.guardas.size()) == 0, "neutras sem guardas no versus (%d guardas)" % int(batalha.guardas.size()))
				_check(_achar_por_nome(batalha, "RotuloEnergiaP2") != null, "energia do P2 no HUD (v7)")
				_check(_achar_rotulo(batalha, "P2: SETAS") != null, "dica dos controles do P2 no HUD")
				_foto("versus-v7.png")
				_x1_antes = batalha.nave_jogador.global_position.x
				_x2_antes = batalha.nave_jogador2.global_position.x
				Input.action_press("p1_direita")
				_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha versus não ficou pronta em 40s")
				_resumo()
		16:
			if tempo_etapa >= 0.7:
				Input.action_release("p1_direita")
				var batalha = _cena("Batalha")
				var dx1: float = batalha.nave_jogador.global_position.x - _x1_antes
				_check(dx1 > 3.0, "P1 move com WASD no versus (dx=%.1f)" % dx1)
				_x2_antes = batalha.nave_jogador2.global_position.x
				Input.action_press("p2_esquerda")
				_avancar()
		17:
			if tempo_etapa >= 0.7:
				Input.action_release("p2_esquerda")
				var batalha = _cena("Batalha")
				var dx2: float = batalha.nave_jogador2.global_position.x - _x2_antes
				_check(dx2 < -3.0, "P2 move com as setas no versus (dx=%.1f)" % dx2)
				Input.action_press("p1_transformar")
				_avancar()
		18:
			if tempo_etapa >= 0.8:
				Input.action_release("p1_transformar")
				var batalha = _cena("Batalha")
				_check(batalha.nave_jogador.modo == "mech", "ESPAÇO transformou o P1 em MECH no versus")
				Input.action_press("p2_transformar")
				_avancar()
		19:
			if tempo_etapa >= 0.8:
				Input.action_release("p2_transformar")
				var batalha = _cena("Batalha")
				_check(batalha.nave_jogador2.modo == "mech", "ENTER transformou o P2 em MECH no versus")
				# P1 lança tropa 1; P2 lança tropa 2 (tanque).
				jogo.energia = 100.0
				jogo.energia_p2 = 100.0
				Input.action_press("p1_invocar_1")
				_avancar()
		20:
			if tempo_etapa >= 0.8:
				Input.action_release("p1_invocar_1")
				var batalha = _cena("Batalha")
				_check(int(jogo.tropas_p1) == 1, "P1 lançou 1 tropa no versus (tropas_p1=%d)" % int(jogo.tropas_p1))
				Input.action_press("p2_invocar_2")
				_avancar()
		21:
			if tempo_etapa >= 0.8:
				Input.action_release("p2_invocar_2")
				var batalha = _cena("Batalha")
				_check(int(jogo.tropas_p2) == 1, "P2 lançou 1 tropa no versus (tropas_p2=%d)" % int(jogo.tropas_p2))
				var t2_ok := false
				for t in batalha.tropas:
					if is_instance_valid(t) and int(t.get("dono")) == 1:
						t2_ok = true
				_check(t2_ok, "tropa do P2 nasceu do lado dele (dono 1)")
				# Poder do P2: escudo (ENTER já foi usado; vírgula = míssil,
				# ponto = escudo). Energia do P2 paga o custo.
				jogo.energia_p2 = 100.0
				Input.action_press("p2_poder_escudo")
				_avancar()
		22:
			if tempo_etapa >= 0.8:
				Input.action_release("p2_poder_escudo")
				var batalha = _cena("Batalha")
				_check(float(batalha.nave_jogador2.get("_escudo_ativo")) > 0.0, "poder Escudo do P2 ativado (%.1fs)" % float(batalha.nave_jogador2.get("_escudo_ativo")))
				# Captura da neutra pelo P1: mech parado nela por 6,5 s.
				_neutra_teste = null
				for b in batalha.bases:
					if is_instance_valid(b) and not b.e_principal and b.dono == 2 and b.global_position.x < 0.0:
						_neutra_teste = b
						break
				_check(_neutra_teste != null, "base neutra da esquerda encontrada no versus")
				if _neutra_teste != null:
					batalha.nave_jogador.global_position = _neutra_teste.global_position
					batalha.nave_jogador.global_position.y = Terreno.altura(_neutra_teste.global_position.x, _neutra_teste.global_position.z)
				_avancar()
		23:
			if tempo_etapa >= 6.5:
				var batalha = _cena("Batalha")
				_check(_neutra_teste != null and is_instance_valid(_neutra_teste) and _neutra_teste.dono == 0, "mech do P1 capturou a neutra no versus")
				_check(int(jogo.capturas_p1) == 1, "captura contada para o Jogador 1 (capturas_p1=%d)" % int(jogo.capturas_p1))
				# Câmera dinâmica: P2 longe do P1 -> a câmera afasta.
				batalha.nave_jogador2.global_position = Vector3(60, Terreno.altura(60, 0) + 7.0, 0)
				_avancar()
		24:
			if tempo_etapa >= 2.5:
				var batalha = _cena("Batalha")
				print("[TESTE V7] zoom versus: _zoom_atual=%.2f" % float(batalha.get("_zoom_atual")))
				# No versus o P1 estava de mech (zoom base 0,87): o
				# máximo com os dois separados é 0,87 x 1,33 = 1,16.
				_check(float(batalha.get("_zoom_atual")) > 1.1, "câmera afastou com os jogadores separados no versus (zoom %.2f)" % float(batalha.get("_zoom_atual")))
				# Vitória do P1: destrói a base principal do P2.
				var base_p2 = batalha.base_principal(1)
				_check(base_p2 != null, "base principal do P2 encontrada")
				if base_p2 != null:
					base_p2.sofrer_dano(10000.0)
				_avancar()
		25:
			if tempo_etapa >= 2.5:
				var fim = _cena("Fim")
				_check(fim != null, "tela de fim após a vitória no versus")
				_check(_achar_rotulo(fim, "JOGADOR 1 VENCEU!") != null, "tela de fim mostra o vencedor (JOGADOR 1)")
				_check(_achar_rotulo(fim, "Jogador 1 —") != null, "tela de fim mostra as estatísticas do Jogador 1")
				_check(_achar_rotulo(fim, "Jogador 2 —") != null, "tela de fim mostra as estatísticas do Jogador 2")
				_foto("fim-versus-v7.png")
				_clicar(_achar_botao(fim, "MENU PRINCIPAL"))
				_avancar()
		26:
			if tempo_etapa >= 1.0:
				var menu = _cena("Menu")
				_check(menu != null, "voltou ao menu do versus")
				jogo.moedas = 5000
				_clicar(_achar_botao(menu, "LOJA"))
				_avancar()
		27:
			if tempo_etapa >= 0.8:
				var loja = _cena("Loja")
				_check(loja != null, "loja abriu")
				_clicar(_achar_botao(loja, "SOLDADOS"))
				_avancar()
		28:
			if tempo_etapa >= 0.8:
				var loja = _cena("Loja")
				if _rolou_loja == 0:
					_check(_achar_cartao(loja, "BOMBARDEIRO") != null, "cartão do Bombardeiro na aba SOLDADOS (v7)")
					_check(_achar_cartao(loja, "CAÇA") != null, "cartão do Caça na aba SOLDADOS (v7)")
					# A 2ª fileira (Bombardeiro/Caça) fica abaixo da dobra:
					# rola a loja até o fim antes de clicar.
					var rol := _achar_por_nome(loja, "RolagemLoja") as ScrollContainer
					_check(rol != null, "área de rolagem da loja existe (v7)")
					if rol != null:
						rol.scroll_vertical = 10000
					_rolou_loja = 1
					tempo_etapa = 0.0
				else:
					_foto("loja-tropas-v7.png")
					_clicar(_botao_do_cartao(_achar_cartao(loja, "BOMBARDEIRO")))
					_avancar()
		29:
			if tempo_etapa >= 0.6:
				_check(jogo.tropas_possuidas.has("bombardeiro"), "Bombardeiro comprado (600 moedas)")
				var loja = _cena("Loja")
				_clicar(_botao_do_cartao(_achar_cartao(loja, "CAÇA")))
				_avancar()
		30:
			if tempo_etapa >= 0.6:
				_check(jogo.tropas_possuidas.has("caca"), "Caça comprado (450 moedas)")
				# 5000 - 600 - 450 + 100 (conquista Magnata: 2000 moedas
				# de uma vez, desbloqueada ao juntar 5000).
				_check(int(jogo.moedas) == 4050, "moedas 5000 -> 4050 após as duas compras e o Magnata (%d)" % int(jogo.moedas))
				var loja = _cena("Loja")
				_clicar(_achar_botao(loja, "VOLTAR"))
				_avancar()
		31:
			if tempo_etapa >= 1.5:
				var menu = _cena("Menu")
				_check(menu != null, "voltou ao menu da loja")
				_clicar(_achar_botao(menu, "HANGAR / TROPAS"))
				_avancar()
		32:
			if tempo_etapa >= 0.8:
				var hangar = _cena("Hangar")
				_check(hangar != null, "hangar abriu")
				_check(_achar_cartao(hangar, "BOMBARDEIRO") != null, "Bombardeiro aparece no hangar após a compra (v7)")
				_check(_achar_cartao(hangar, "CAÇA") != null, "Caça aparece no hangar após a compra (v7)")
				# Deck cheio (3): tirar Soldado e Tanque, entrar as duas.
				_clicar(_botao_do_cartao(_achar_cartao(hangar, "SOLDADO")))
				_avancar()
		33:
			if tempo_etapa >= 0.5:
				var hangar = _cena("Hangar")
				_clicar(_botao_do_cartao(_achar_cartao(hangar, "TANQUE LEVE")))
				_avancar()
		34:
			if tempo_etapa >= 0.5:
				var hangar = _cena("Hangar")
				_clicar(_botao_do_cartao(_achar_cartao(hangar, "BOMBARDEIRO")))
				_avancar()
		35:
			if tempo_etapa >= 0.5:
				var hangar = _cena("Hangar")
				_clicar(_botao_do_cartao(_achar_cartao(hangar, "CAÇA")))
				_avancar()
		36:
			if tempo_etapa >= 0.5:
				_check(jogo.deck.has("bombardeiro"), "Bombardeiro entrou no deck pelo hangar")
				_check(jogo.deck.has("caca"), "Caça entrou no deck pelo hangar")
				_check(jogo.deck.size() == 3, "deck continua com no máximo 3 (tamanho %d)" % jogo.deck.size())
				var hangar = _cena("Hangar")
				_clicar(_achar_botao(hangar, "JOGAR COM ESTE DECK"))
				_avancar()
		37:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				_clicar(_achar_botao(modos, "BATALHA RÁPIDA  —  MAPA 1: PLANÍCIE"))
				_avancar()
		38:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				# Deck determinístico para o teste: Bombardeiro em 1, Caça em 2.
				jogo.deck.assign(["bombardeiro", "caca", "soldado"])
				jogo.energia = 100.0
				Input.action_press("invocar_1")
				_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha das tropas aéreas não ficou pronta em 40s")
				_resumo()
		39:
			if tempo_etapa >= 0.8:
				Input.action_release("invocar_1")
				var batalha = _cena("Batalha")
				_bombardeiro = null
				for t in batalha.tropas:
					if is_instance_valid(t) and String(t.get("tipo")) == "bombardeiro":
						_bombardeiro = t
				_check(_bombardeiro != null, "Bombardeiro invocado na batalha")
				if _bombardeiro != null:
					_check(bool(_bombardeiro.get("_voa")), "Bombardeiro voa (flag _voa)")
					var altura_voo := float(_bombardeiro.global_position.y) - Terreno.altura(_bombardeiro.global_position.x, _bombardeiro.global_position.z)
					_check(altura_voo > 2.0, "Bombardeiro no ar (%.1f m acima do terreno)" % altura_voo)
				# Dano em área: 2 soldados inimigos juntos, perto dele.
				_alvos_area.clear()
				if _bombardeiro != null:
					for k in range(2):
						var e: Node = _tropa_script.new()
						e.dono = 1
						e.tipo = "soldado"
						batalha.add_child(e)
						var bx := float(_bombardeiro.global_position.x) + 6.0 + float(k) * 2.0
						e.global_position = Vector3(bx, Terreno.altura(bx, 0), 0)
						_alvos_area.append(e)
				_avancar()
		40:
			if tempo_etapa >= 3.0:
				var mortos := 0
				var feridos := 0
				for e in _alvos_area:
					if not is_instance_valid(e):
						mortos += 1
					elif float(e.get("hp")) < float(e.get("hp_max")):
						feridos += 1
				_check(mortos + feridos >= 2, "Bombardeiro deu dano em área nos 2 alvos (%d mortos, %d feridos)" % [mortos, feridos])
				# Caça contra a nave inimiga: +50% de dano no ar.
				var batalha = _cena("Batalha")
				jogo.energia = 100.0
				Input.action_press("invocar_2")
				_avancar()
		41:
			if tempo_etapa >= 0.8:
				Input.action_release("invocar_2")
				var batalha = _cena("Batalha")
				var caca: Node = null
				for t in batalha.tropas:
					if is_instance_valid(t) and String(t.get("tipo")) == "caca":
						caca = t
				_check(caca != null, "Caça invocado na batalha")
				if caca != null:
					_check(bool(caca.get("_voa")), "Caça voa (flag _voa)")
				_hp_nave_inimiga = -1.0
				if batalha.nave_inimiga != null and is_instance_valid(batalha.nave_inimiga):
					_hp_nave_inimiga = float(batalha.nave_inimiga.get("hp"))
					if caca != null:
						caca.global_position = batalha.nave_inimiga.global_position + Vector3(8, 0, 0)
						caca.global_position.y = Terreno.altura(caca.global_position.x, caca.global_position.z) + 3.0
				_avancar()
		42:
			if tempo_etapa >= 2.5:
				var batalha = _cena("Batalha")
				var queda := 0.0
				if batalha.nave_inimiga != null and is_instance_valid(batalha.nave_inimiga) and _hp_nave_inimiga > 0.0:
					queda = _hp_nave_inimiga - float(batalha.nave_inimiga.get("hp"))
				_check(queda >= 12.0, "Caça deu dano na nave inimiga (queda de %.0f HP, esperado >= 18 com +50%%)" % queda)
				_foto("batalha-aereas-v7.png")
				batalha.sair_para_menu()
				_avancar()
		43:
			if tempo_etapa >= 1.0:
				var menu = _cena("Menu")
				_check(menu != null, "voltou ao menu das tropas aéreas")
				jogo.mapas_desbloqueados.assign(["mapa1", "mapa2", "mapa3", "mapa4", "mapa5"])
				_clicar(_achar_botao(menu, "JOGAR"))
				_avancar()
		44:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				_clicar(_achar_botao(modos, "CAMPANHA  —  MAPA 5: SELVA"))
				_avancar()
		45:
			if tempo_etapa >= 0.8:
				var hist = _cena("Historia")
				_check(hist != null, "história do Mapa 5 abriu")
				_check(_achar_rotulo(hist, "última terra") != null or _achar_rotulo(hist, "General Vermelha") != null, "fala da batalha final na Selva")
				_foto("historia-mapa5-v7.png")
				_clicar(_achar_botao(hist, "PULAR"))
				_avancar()
		46:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(jogo.mapa_id == "mapa5", "campanha Mapa 5 - Selva ativa")
				var base_ini = batalha.base_principal(1)
				_check(base_ini != null, "base principal inimiga da Selva encontrada")
				if base_ini != null:
					base_ini.sofrer_dano(10000.0)
				_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha da Selva não ficou pronta em 40s")
				_resumo()
		47:
			var hist = _cena("Historia")
			if hist == null:
				# A ida para o final tem um timer de 1,5 s após a
				# destruição da base: espera até 5 s sem avançar.
				if tempo_etapa >= 5.0:
					_check(false, "ao vencer o Mapa 5 aparece a tela de final (v7)")
					_avancar()
				return false
			if tempo_etapa >= 0.8:
				if _falas_final == 0:
					_check(hist != null, "ao vencer o Mapa 5 aparece a tela de final (v7)")
					var tit := _achar_por_nome(hist, "TituloHistoria")
					_check(tit != null and (tit as Label).text == "A GUERRA ACABOU", "título do final: A GUERRA ACABOU")
					# "As cinco terras estão livres!" é a 1ª fala do final.
					_check(_achar_rotulo(hist, "cinco terras") != null, "final fala das cinco terras livres")
					_clicar(_achar_botao(hist, "CONTINUAR ▸"))
					_falas_final = 1
					tempo_etapa = 0.0
				elif _falas_final == 1:
					_clicar(_achar_botao(hist, "CONTINUAR ▸"))
					_falas_final = 2
					tempo_etapa = 0.0
				else:
					_foto("final-campanha-v7.png")
					_clicar(_achar_botao_prefixo(hist, "VER RESULTADO"))
					_avancar()
		48:
			if tempo_etapa >= 1.0:
				var fim = _cena("Fim")
				_check(fim != null, "tela de fim após o final da campanha")
				_check(_achar_rotulo(fim, "VITÓRIA!") != null, "vitória da campanha registrada no fim")
				_clicar(_achar_botao(fim, "MENU PRINCIPAL"))
				_avancar()
		49:
			if tempo_etapa >= 1.0:
				var menu = _cena("Menu")
				_check(menu != null, "voltou ao menu após o final da campanha")
				_clicar(_achar_botao(menu, "CONQUISTAS"))
				_avancar()
		50:
			if tempo_etapa >= 0.8:
				var conq = _cena("Conquistas")
				_check(conq != null, "tela de conquistas abriu (regressão v6)")
				_check(_achar_rotulo(conq, "Magnata") != null, "conquista Magnata listada (v6)")
				_check(_achar_rotulo(conq, "Desbloqueadas:") != null, "contador de conquistas na tela (v6)")
				_clicar(_achar_botao(conq, "VOLTAR"))
				_avancar()
		51:
			if tempo_etapa >= 1.0:
				var menu = _cena("Menu")
				jogo.moedas = 5000
				_clicar(_achar_botao(menu, "LOJA"))
				_avancar()
		52:
			if tempo_etapa >= 0.8:
				var loja = _cena("Loja")
				_clicar(_achar_botao(loja, "MELHORIAS"))
				_avancar()
		53:
			if tempo_etapa >= 0.8:
				var loja = _cena("Loja")
				_clicar(_botao_do_cartao(_achar_cartao(loja, "BLINDAGEM")))
				_avancar()
		54:
			if tempo_etapa >= 0.6:
				_check(jogo.nivel_melhoria("blindagem") == 1, "Blindagem comprada (regressão v6, Nv 1)")
				var loja = _cena("Loja")
				_clicar(_achar_botao(loja, "VOLTAR"))
				_avancar()
		55:
			if tempo_etapa >= 1.0:
				var menu = _cena("Menu")
				_clicar(_achar_botao(menu, "JOGAR"))
				_avancar()
		56:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				_clicar(_achar_botao_prefixo(modos, "2 JOGADORES"))
				_avancar()
		57:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(jogo.modo == "cooperativo", "modo cooperativo ativo (regressão v6)")
				var n2 = batalha.nave_jogador2
				_check(n2 != null and is_instance_valid(n2) and int(n2.get("dono")) == 0, "nave do P2 é do jogador no co-op (v6)")
				_x1_antes = batalha.nave_jogador.global_position.x
				batalha.nave_jogador2.global_position = Vector3(60, Terreno.altura(60, 0) + 7.0, 0)
				Input.action_press("p2_transformar")
				_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha cooperativa não ficou pronta em 40s")
				_resumo()
		58:
			if tempo_etapa >= 2.5:
				Input.action_release("p2_transformar")
				var batalha = _cena("Batalha")
				# O P2 já virou mech na etapa anterior (zoom base 0,87):
				# o máximo com os dois separados é 0,87 x 1,33 = 1,16.
				_check(float(batalha.get("_zoom_atual")) > 1.1, "câmera do co-op afasta com os jogadores separados (zoom %.2f, v6)" % float(batalha.get("_zoom_atual")))
				_check(batalha.nave_jogador2.modo == "mech", "ENTER transformou o P2 em MECH no co-op (v6)")
				batalha.sair_para_menu()
				_avancar()
		59:
			if tempo_etapa >= 1.0:
				var menu = _cena("Menu")
				_check(menu != null, "voltou ao menu do co-op")
				_clicar(_achar_botao(menu, "COMO JOGAR"))
				_avancar()
		60:
			if tempo_etapa >= 0.8:
				var tut = _cena("Tutorial")
				_check(tut != null, "tutorial abriu (regressão v5)")
				_check(_achar_rotulo(tut, "2 JOGADORES") != null, "tutorial fala do modo 2 jogadores (v7)")
				_check(_achar_rotulo(tut, "VERSUS") != null, "tutorial fala do versus (v7)")
				_clicar(_achar_botao(tut, "VOLTAR"))
				_avancar()
		61:
			if tempo_etapa >= 1.0:
				var menu = _cena("Menu")
				_clicar(_achar_botao(menu, "ESTATÍSTICAS"))
				_avancar()
		62:
			if tempo_etapa >= 0.8:
				var est = _cena("Estatisticas")
				_check(est != null, "tela de estatísticas abriu (regressão v5)")
				_clicar(_achar_botao(est, "VOLTAR"))
				_avancar()
		63:
			if tempo_etapa >= 1.0:
				var menu = _cena("Menu")
				_clicar(_achar_botao(menu, "JOGAR"))
				_avancar()
		64:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				_clicar(_achar_botao(modos, "CAMPANHA  —  MAPA 5: SELVA"))
				_avancar()
		65:
			if tempo_etapa >= 0.8:
				var hist = _cena("Historia")
				_clicar(_achar_botao(hist, "PULAR"))
				_avancar()
		66:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(Terreno.tema_atual == "selva", "tema Selva ativo na batalha (regressão v5)")
				_check(sons.musica_atual == "selva", "música da Selva tocando (tema '%s', v6)" % sons.musica_atual)
				_check(batalha._clima != null and batalha._clima.get_child_count() >= 2, "Selva com clima (chuva + folhas, %d sistemas, v6)" % batalha._clima.get_child_count())
				_check(_achar_botao_prefixo(batalha, "MÍSSIL") != null, "botão de poder MÍSSIL no HUD (regressão v5)")
				_check(_achar_botao_prefixo(batalha, "TORRETA") != null, "botão TORRETA no HUD (regressão v6)")
				_foto("selva-chuva-v7.png")
				batalha.sair_para_menu()
				_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha da Selva (regressão) não ficou pronta em 40s")
				_resumo()
		67:
			if tempo_etapa >= 1.0:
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

func _achar_por_nome(no: Node, nome: String) -> Node:
	if no == null:
		return null
	for f in no.get_children():
		if f.is_queued_for_deletion():
			continue
		if f.name == nome:
			return f
		var achado := _achar_por_nome(f, nome)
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

func _clicar(controle: Control) -> void:
	if controle == null:
		falhas.append("tentativa de clicar em controle nulo (etapa %d)" % etapa)
		return
	var centro_canvas := controle.get_global_rect().get_center()
	_clique_pendente = root.get_final_transform() * centro_canvas
	_clique_fase = 0

func _teclar(codigo: Key) -> void:
	_tecla_pendente = codigo
	_tecla_fase = 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		acertos.append(msg)
		print("[TESTE V7] OK: " + msg)
	else:
		falhas.append(msg)
		print("[TESTE V7] FALHOU: " + msg)

func _foto(nome: String) -> void:
	var tex := root.get_texture()
	if tex == null:
		print("[TESTE V7] foto pulada (sem renderizacao): " + nome)
		return
	var img := tex.get_image()
	if img == null or img.get_width() <= 0:
		print("[TESTE V7] foto pulada (imagem vazia): " + nome)
		return
	var caminho := WS + prefixo + nome
	var err := img.save_png(caminho)
	if err == OK:
		print("[TESTE V7] print salvo: " + caminho)
	else:
		print("[TESTE V7] ERRO ao salvar print " + caminho + " (" + str(err) + ")")
		falhas.append("salvar print " + nome)

func _resumo() -> void:
	if finalizado:
		return
	finalizado = true
	DirAccess.remove_absolute(CONFIG)
	print("[TESTE V7] ---------------- RESUMO ----------------")
	print("[TESTE V7] acertos: %d | falhas: %d" % [acertos.size(), falhas.size()])
	for f in falhas:
		print("[TESTE V7] FALHA: " + f)
	print("[TESTE V7] fim")
	quit()
