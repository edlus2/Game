extends SceneTree
## Teste automatizado do AirMech 3D: cliques REAIS do menu até a batalha
## (InputEventMouseButton via root.push_input), altura no terreno,
## captura de base neutra, spawn com custo/cooldown, vitória e derrota
## forçadas, IA spawnando e pausa.
## Uso: xvfb-run godot --path <airmech3d> --script res://teste_airmech3d.gd -- --res=1152x648
## Prints em ~/workspace/airmech3d-prints/<prefixo>-*.png

const WS := "/home/hatch/workspace/airmech3d-prints/"

var etapa := 0
var tempo_etapa := 0.0
var tempo_total := 0.0
var falhas: Array[String] = []
var acertos: Array[String] = []
var finalizado := false
var prefixo := "1152-"
var _clique_pendente := Vector2(-1, -1)
var _clique_fase := 0
var _x_nave := 0.0
var _tropas_antes := 0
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
	# Garantia: se os autoloads não carregaram com --script, cria manual.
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
	print("[TESTE AIRMECH3D] inicio, res=%dx%d" % [largura, altura])
	var cena_menu: PackedScene = load("res://menu.tscn")
	var menu = cena_menu.instantiate()
	root.add_child(menu)
	current_scene = menu

func _process(delta: float) -> bool:
	if finalizado:
		return false
	tempo_total += delta
	if tempo_total > 300.0:
		falhas.append("tempo total excedido (300s)")
		_resumo()
		return false
	# Clique real em dois tempos (pressionar num frame, soltar no outro).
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
				var menu = _cena("Menu")
				_check(menu != null, "menu carregou")
				_check(_achar_rotulo(menu, "AIRMECH 3D") != null, "titulo AIRMECH 3D visivel")
				for txt in ["JOGAR", "HANGAR / TROPAS", "CONFIGURAÇÕES", "SAIR"]:
					_check(_achar_botao(menu, txt) != null, "botao %s existe" % txt)
				_foto("menu.png")
				_clicar(_achar_botao(menu, "CONFIGURAÇÕES"))
				_avancar()
		1:
			if tempo_etapa >= 0.8:
				var menu = _cena("Menu")
				var slider := _achar_slider(menu)
				_check(slider != null, "slider de volume existe")
				if slider != null:
					var r := slider.get_global_rect()
					_clicar_pos(Vector2(r.position.x + r.size.x * 0.75, r.get_center().y))
				_avancar()
		2:
			if tempo_etapa >= 0.7:
				_check(absf(jogo.volume - 0.75) < 0.06, "volume mudou para ~0.75 ao clicar no slider (%.2f)" % jogo.volume)
				var menu = _cena("Menu")
				_clicar(_achar_botao(menu, "Baixa"))
				_avancar()
		3:
			if tempo_etapa >= 0.6:
				_check(jogo.qualidade == 0, "qualidade Baixa aplicada")
				var menu = _cena("Menu")
				_clicar(_achar_botao(menu, "Média"))
				_avancar()
		4:
			if tempo_etapa >= 0.6:
				_check(jogo.qualidade == 1, "qualidade Média aplicada")
				var menu = _cena("Menu")
				_clicar(_achar_botao(menu, "FECHAR"))
				_avancar()
		5:
			if tempo_etapa >= 0.6:
				var menu = _cena("Menu")
				var slider := _achar_slider(menu)
				_check(slider == null or not slider.is_visible_in_tree(), "painel de config fechou")
				_clicar(_achar_botao(menu, "HANGAR / TROPAS"))
				_avancar()
		6:
			if tempo_etapa >= 0.8:
				var hangar = _cena("Hangar")
				_check(hangar != null, "hangar carregou")
				for txt in ["SOLDADO", "TANQUE LEVE", "ARTILHARIA"]:
					_check(_achar_rotulo(hangar, txt) != null, "carta %s existe" % txt)
				_check(jogo.deck.size() == 3, "deck inicial com 3 tropas")
				_foto("hangar.png")
				var cartao := _achar_cartao(hangar, "TANQUE LEVE")
				_clicar(_achar_botao(cartao, "NO DECK ✓"))
				_avancar()
		7:
			if tempo_etapa >= 0.6:
				_check(jogo.deck.size() == 2 and not jogo.deck.has("tanque"), "tanque saiu do deck (2 tropas)")
				var hangar = _cena("Hangar")
				var cartao := _achar_cartao(hangar, "TANQUE LEVE")
				_clicar(_achar_botao(cartao, "ADICIONAR"))
				_avancar()
		8:
			if tempo_etapa >= 0.6:
				_check(jogo.deck.size() == 3, "tanque voltou ao deck (3 tropas)")
				var hangar = _cena("Hangar")
				_clicar(_achar_botao(hangar, "JOGAR COM ESTE DECK"))
				_avancar()
		9:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				_check(modos != null, "tela de modos carregou")
				_check(_achar_botao(modos, "CAMPANHA  —  MAPA 1: PLANÍCIE") != null, "botao campanha mapa 1 existe")
				var sob := _achar_botao(modos, "SOBREVIVÊNCIA  (Em breve)")
				_check(sob != null and sob.disabled, "sobrevivência desativada com 'Em breve'")
				var m2 := _achar_botao(modos, "🔒  MAPA 2: DESERTO  —  Vença o mapa Planície")
				_check(m2 != null and m2.disabled, "mapa 2 trancado com cadeado")
				var m3 := _achar_botao(modos, "🔒  MAPA 3: NEVE  —  Vença o mapa Deserto")
				_check(m3 != null and m3.disabled, "mapa 3 trancado com cadeado")
				_foto("modos.png")
				_clicar(_achar_botao(modos, "BATALHA RÁPIDA  —  MAPA 1: PLANÍCIE"))
				_avancar()
		10:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(jogo.modo == "rapida", "modo batalha rápida ativo")
				_check(batalha.bases.size() == 4, "4 bases criadas")
				_check(batalha.naves.size() == 2, "2 naves criadas")
				_check(batalha.guardas.size() == 4, "4 guardas neutros criados")
				_check(batalha.hud != null and batalha.hud._minimapa != null, "minimapa existe")
				_check(_achar_rotulo(batalha, "ENERGIA") != null, "HUD com energia existe")
				_check(_achar_rotulo(batalha, "BASES") != null, "HUD com bases existe")
				_check(_achar_botao_prefixo(batalha, "SOLDADO") != null, "carta SOLDADO no deck existe")
				# Altura analítica x raycast em 6 pontos.
				var espaco: PhysicsDirectSpaceState3D = batalha.get_world_3d().direct_space_state
				var ok_altura := true
				for p in [Vector2(-20, -20), Vector2(20, -20), Vector2(-20, 20), Vector2(20, 20), Vector2(0, 0), Vector2(40, 10)]:
					var a: float = _terreno.altura(p.x, p.y)
					var r: float = _terreno.altura_por_raio(espaco, p.x, p.y)
					if absf(a - r) > 0.6:
						ok_altura = false
						print("[TESTE] altura diverge em %s: analitica %.2f x raio %.2f" % [str(p), a, r])
				_check(ok_altura, "altura analítica bate com raycast em 6 pontos")
				var nave = batalha.nave_jogador
				var diff_y := absf(nave.global_position.y - (_terreno.altura(nave.global_position.x, nave.global_position.z) + 7.0))
				_check(diff_y < 1.0, "nave voa a altura fixa sobre o terreno (diff %.2f)" % diff_y)
				_foto("batalha.png")
				_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha não ficou pronta em 40s")
				_resumo()
		11:
			if tempo_etapa >= 0.5:
				var batalha = _cena("Batalha")
				_x_nave = batalha.nave_jogador.global_position.x
				Input.action_press("mover_direita")
				_avancar()
		12:
			if tempo_etapa >= 1.0:
				Input.action_release("mover_direita")
				var batalha = _cena("Batalha")
				var nave = batalha.nave_jogador
				_check(nave.global_position.x > _x_nave + 3.0, "nave andou para a direita (%.1f -> %.1f)" % [_x_nave, nave.global_position.x])
				var diff_y := absf(nave.global_position.y - (_terreno.altura(nave.global_position.x, nave.global_position.z) + 7.0))
				_check(diff_y < 1.0, "nave manteve altura de voo após andar (diff %.2f)" % diff_y)
				_avancar()
		13:
			if tempo_etapa >= 0.3:
				jogo.energia = 100.0
				var batalha = _cena("Batalha")
				_clicar(_achar_botao_prefixo(batalha, "SOLDADO"))
				_avancar()
		14:
			if tempo_etapa >= 0.8:
				var batalha = _cena("Batalha")
				_check(batalha.tropas.size() == 1, "soldado invocado por clique na carta")
				_check(absf(jogo.energia - 80.0) < 2.0, "energia descontada ($20): %.0f" % jogo.energia)
				_check(float(jogo.cooldowns.get("soldado", 0.0)) > 0.0, "cooldown do soldado ativo")
				_clicar(_achar_botao_prefixo(batalha, "SOLDADO"))
				_avancar()
		15:
			if tempo_etapa >= 0.6:
				var batalha = _cena("Batalha")
				_check(batalha.tropas.size() == 1, "clique em cooldown não invocou de novo")
				Input.action_press("invocar_2")
				_avancar()
		16:
			if tempo_etapa >= 0.5:
				Input.action_release("invocar_2")
				var batalha = _cena("Batalha")
				_check(batalha.tropas.size() == 2, "atalho 2 invocou o tanque")
				_foto("batalha-tropas.png")
				_avancar()
		17:
			var batalha = _cena("Batalha")
			var qtd_ini := 0
			for t in batalha.tropas:
				if is_instance_valid(t) and t.dono == 1:
					qtd_ini += 1
			if qtd_ini >= 1:
				_check(true, "IA inimiga spawnou tropa (%d)" % qtd_ini)
				_avancar()
			elif tempo_etapa >= 20.0:
				falhas.append("IA não spawnou tropa em 20s")
				_avancar()
		18:
			if tempo_etapa >= 0.3:
				var batalha = _cena("Batalha")
				var base_neutra = null
				for b in batalha.bases:
					if b.dono == 2 and b.global_position.x < 0.0:
						base_neutra = b
				_check(base_neutra != null, "base neutra esquerda existe")
				if base_neutra != null:
					for g in batalha.guardas:
						if is_instance_valid(g) and g.base == base_neutra:
							g.sofrer_dano(9999.0)
					# Afasta tropas inimigas para não disputarem a captura.
					for t in batalha.tropas:
						if is_instance_valid(t) and t.dono == 1:
							t.global_position = Vector3(0, _terreno.altura(0, 30), 30)
					# Teleporta uma tropa do jogador para dentro do raio.
					for t in batalha.tropas:
						if is_instance_valid(t) and t.dono == 0:
							t.global_position = base_neutra.global_position + Vector3(0, 0, 6)
							t.global_position.y = _terreno.altura(t.global_position.x, t.global_position.z)
							t.objetivo = base_neutra
							break
				_avancar()
		19:
			if tempo_etapa >= 6.5:
				var batalha = _cena("Batalha")
				var base_neutra = null
				for b in batalha.bases:
					if b.global_position.x < 0.0 and absf(b.global_position.z) < 1.0:
						base_neutra = b
				_check(base_neutra != null and base_neutra.dono == 0, "base neutra capturada pelo jogador")
				_check(jogo.bases_jogador == 2, "contador de bases do jogador = 2")
				_foto("batalha-captura.png")
				var inimiga = batalha.base_principal(1)
				inimiga.sofrer_dano(9999.0)
				_avancar()
		20:
			if tempo_etapa >= 1.8:
				var fim = _cena("Fim")
				_check(fim != null, "tela de fim carregou após destruir base inimiga")
				_check(_achar_rotulo(fim, "VITÓRIA!") != null, "tela mostra VITÓRIA!")
				_foto("vitoria.png")
				_clicar(_achar_botao(fim, "JOGAR NOVAMENTE"))
				_avancar()
		21:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(true, "batalha reiniciou com JOGAR NOVAMENTE")
				Input.action_press("pausar")
				_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha não reiniciou em 40s")
				_resumo()
		22:
			if tempo_etapa >= 0.5:
				Input.action_release("pausar")
				_check(paused, "jogo pausou com Esc")
				var batalha = _cena("Batalha")
				var cont := _achar_botao(batalha, "CONTINUAR")
				_check(cont != null and cont.is_visible_in_tree(), "painel de pausa visível")
				_clicar(cont)
				_avancar()
		23:
			if tempo_etapa >= 0.5:
				_check(not paused, "jogo retomou com CONTINUAR")
				var batalha = _cena("Batalha")
				var principal = batalha.base_principal(0)
				principal.sofrer_dano(9999.0)
				_avancar()
		24:
			if tempo_etapa >= 1.8:
				var fim = _cena("Fim")
				_check(fim != null, "tela de fim carregou após perder a base")
				_check(_achar_rotulo(fim, "DERROTA") != null, "tela mostra DERROTA")
				_foto("derrota.png")
				_clicar(_achar_botao(fim, "MENU PRINCIPAL"))
				_avancar()
		25:
			if tempo_etapa >= 0.8:
				var menu = _cena("Menu")
				_check(menu != null, "voltou ao menu principal")
				_clicar(_achar_botao(menu, "JOGAR"))
				_avancar()
		26:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				_check(modos != null, "tela de modos carregou de novo")
				_clicar(_achar_botao(modos, "CAMPANHA  —  MAPA 1: PLANÍCIE"))
				_avancar()
		27:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(jogo.modo == "campanha", "modo campanha ativo")
				_foto("batalha-campanha.png")
				_resumo()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha da campanha não ficou pronta em 40s")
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

func _achar_slider(no: Node) -> HSlider:
	if no == null:
		return null
	for f in no.get_children():
		if f is HSlider:
			return f
		var achado := _achar_slider(f)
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

func _clicar_pos(pos: Vector2) -> void:
	_clique_pendente = root.get_canvas_transform() * pos
	_clique_fase = 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		acertos.append(msg)
		print("[TESTE AIRMECH3D] OK: " + msg)
	else:
		falhas.append(msg)
		print("[TESTE AIRMECH3D] FALHOU: " + msg)

func _foto(nome: String) -> void:
	var tex := root.get_texture()
	if tex == null:
		print("[TESTE AIRMECH3D] foto pulada (sem renderizacao): " + nome)
		return
	var img := tex.get_image()
	if img == null or img.get_width() <= 0:
		print("[TESTE AIRMECH3D] foto pulada (imagem vazia): " + nome)
		return
	var caminho := WS + prefixo + nome
	var err := img.save_png(caminho)
	if err == OK:
		print("[TESTE AIRMECH3D] print salvo: " + caminho)
	else:
		print("[TESTE AIRMECH3D] ERRO ao salvar print " + caminho + " (" + str(err) + ")")
		falhas.append("salvar print " + nome)

func _resumo() -> void:
	if finalizado:
		return
	finalizado = true
	print("[TESTE AIRMECH3D] ---------------- RESUMO ----------------")
	print("[TESTE AIRMECH3D] acertos: %d | falhas: %d" % [acertos.size(), falhas.size()])
	for f in falhas:
		print("[TESTE AIRMECH3D] FALHA: " + f)
	print("[TESTE AIRMECH3D] fim")
	quit()
