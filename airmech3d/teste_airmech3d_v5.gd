extends SceneTree
## Teste automatizado da v5 do AirMech 3D (1º corte): feedback de
## acerto — número de dano flutuante (Label3D que sobe e some) e
## faísca de impacto a cada sofrer_dano — e zoom do mech suavizado
## de ~25% (0,75) para ~13% (0,87), com as duas bases inteiras na
## tela em 1152x648. Caminho real de cliques: Menu -> Modos ->
## Batalha. Uso: xvfb-run godot --path <airmech3d> \
## --script res://teste_airmech3d_v5.gd -- --res=1152x648
## Prints em ~/workspace/airmech3d-prints/<prefixo>-*-v5.png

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
var _dist_nave := 0.0
var _label_teste: Label3D = null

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
	DirAccess.remove_absolute(CONFIG)
	jogo.redefinir_progresso()
	jogo._carregar_config()
	print("[TESTE V5] inicio, res=%dx%d" % [largura, altura])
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
				# (a) constante do zoom suavizado. Medido em 1152x648 no
				# estado estacionário: com 0,85 o centro da base inimiga
				# projetava ~8 px FORA da tela; 0,87 é o menor valor que
				# mantém os dois centros dentro (teste abaixo confere).
				var scr_batalha = load("res://batalha.gd")
				_check(absf(float(scr_batalha.ZOOM_MECH) - 0.87) < 0.001, "ZOOM_MECH == 0,87 (atual %.2f)" % float(scr_batalha.ZOOM_MECH))
				# (b) numero_dano cria um Label3D com o valor arredondado.
				Efeitos.numero_dano(menu, Vector3(0, 3, 0), 25.4, Color.WHITE)
				_label_teste = _achar_label_dano(menu, "25")
				_check(_label_teste != null, "numero_dano criou Label3D '25' (25,4 arredondado)")
				_avancar()
		1:
			if tempo_etapa >= 1.2:
				# Sem trocar de cena: o label tem de se liberar sozinho.
				_check(_label_teste == null or not is_instance_valid(_label_teste), "Label3D do numero_dano se liberou sozinho (~0,8 s, sem trocar de cena)")
				var menu = _cena("Menu")
				_clicar(_achar_botao(menu, "JOGAR"))
				_avancar()
		2:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				_check(modos != null, "tela de modos carregou (clique real)")
				_clicar(_achar_botao(modos, "CAMPANHA  —  MAPA 1: PLANÍCIE"))
				_avancar()
		3:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(jogo.modo == "campanha" and jogo.mapa_id == "mapa1", "campanha Mapa 1 ativa")
				# Nave do jogador no meio do mapa (pior caso p/ o zoom).
				var nave = batalha.nave_jogador
				nave.global_position = Vector3(0, Terreno.altura(0, 0) + 7.0, 0)
				_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha Mapa 1 não ficou pronta em 40s")
				_resumo()
		4:
			if tempo_etapa >= 1.5:
				var batalha = _cena("Batalha")
				# Linha de base do zoom: distância da câmera já assentada
				# no modo nave (a câmera leva ~1 s para chegar ao alvo).
				_dist_nave = batalha.distancia_camera()
				print("[TESTE V5] camera nave assentada: pos=%s dist=%.1f" % [str(batalha.camera.global_position), _dist_nave])
				# Tropa inimiga ao lado da nave do jogador, dentro do
				# enquadramento da câmera.
				batalha._spawn_ia()
				var tropa_ini = null
				for t in batalha.tropas:
					if is_instance_valid(t) and t.dono == 1:
						tropa_ini = t
						break
				_check(tropa_ini != null, "tropa inimiga spawnada para o teste de dano")
				if tropa_ini != null:
					tropa_ini.global_position = Vector3(3, Terreno.altura(3, 0), 0)
					# (c) sofrer_dano real gera número de dano na cena.
					tropa_ini.sofrer_dano(7.0)
					tropa_ini.sofrer_dano(12.0)
					var qtd_labels := _contar_labels_dano(batalha)
					_check(qtd_labels >= 1, "sofrer_dano gerou número(s) de dano na batalha (%d Label3D)" % qtd_labels)
				_avancar()
		5:
			if tempo_etapa >= 0.3:
				# (d) print da batalha com os números ainda visíveis.
				_foto("batalha-dano-v5.png")
				Input.action_press("transformar")
				_avancar()
		6:
			if tempo_etapa >= 0.3:
				Input.action_release("transformar")
				_avancar()
		7:
			if tempo_etapa >= 2.5:
				var batalha = _cena("Batalha")
				var nave = batalha.nave_jogador
				print("[TESTE V5] camera mech assentada: pos=%s zoom=%.3f" % [str(batalha.camera.global_position), float(batalha.get("_zoom_atual"))])
				_check(nave.modo == "mech", "ESPAÇO transformou em MECH")
				var dist_mech: float = batalha.distancia_camera()
				var razao: float = dist_mech / _dist_nave if _dist_nave > 0.0 else -1.0
				_check(razao > 0.80 and razao < 0.96, "zoom do mech ~13%% mais perto (razão %.2f, esperado ~0,91)" % razao)
				# (a) centros E bordas internas das duas bases na tela.
				var cam: Camera3D = batalha.camera
				var b_j = batalha.base_principal(0)
				var b_i = batalha.base_principal(1)
				var tj := cam.unproject_position(b_j.global_position)
				var ti := cam.unproject_position(b_i.global_position)
				_check(tj.x >= 0.0 and tj.x <= root.size.x, "centro da base do jogador na tela no zoom (x=%.0f de %d)" % [tj.x, root.size.x])
				_check(ti.x >= 0.0 and ti.x <= root.size.x, "centro da base inimiga na tela no zoom (x=%.0f de %d)" % [ti.x, root.size.x])
				var ej := cam.unproject_position(b_j.global_position + Vector3(8, 0, 0)).x
				var ei := cam.unproject_position(b_i.global_position + Vector3(-8, 0, 0)).x
				_check(ej >= 0.0 and ej <= root.size.x, "borda interna da base do jogador na tela (x=%.0f)" % ej)
				_check(ei >= 0.0 and ei <= root.size.x, "borda interna da base inimiga na tela (x=%.0f)" % ei)
				_foto("batalha-mech-v5.png")
				batalha.sair_para_menu()
				_avancar()
		8:
			if tempo_etapa >= 1.0:
				var menu = _cena("Menu")
				_check(menu != null, "voltou ao menu após sair da batalha")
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

func _achar_label_dano(no: Node, texto: String) -> Label3D:
	if no == null:
		return null
	for f in no.get_children():
		if f is Label3D and (f as Label3D).text == texto:
			return f
		var achado := _achar_label_dano(f, texto)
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
	_clique_pendente = root.get_canvas_transform() * centro_canvas
	_clique_fase = 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		acertos.append(msg)
		print("[TESTE V5] OK: " + msg)
	else:
		falhas.append(msg)
		print("[TESTE V5] FALHOU: " + msg)

func _foto(nome: String) -> void:
	var tex := root.get_texture()
	if tex == null:
		print("[TESTE V5] foto pulada (sem renderizacao): " + nome)
		return
	var img := tex.get_image()
	if img == null or img.get_width() <= 0:
		print("[TESTE V5] foto pulada (imagem vazia): " + nome)
		return
	var caminho := WS + prefixo + nome
	var err := img.save_png(caminho)
	if err == OK:
		print("[TESTE V5] print salvo: " + caminho)
	else:
		print("[TESTE V5] ERRO ao salvar print " + caminho + " (" + str(err) + ")")
		falhas.append("salvar print " + nome)

func _resumo() -> void:
	if finalizado:
		return
	finalizado = true
	DirAccess.remove_absolute(CONFIG)
	print("[TESTE V5] ---------------- RESUMO ----------------")
	print("[TESTE V5] acertos: %d | falhas: %d" % [acertos.size(), falhas.size()])
	for f in falhas:
		print("[TESTE V5] FALHA: " + f)
	print("[TESTE V5] fim")
	quit()
