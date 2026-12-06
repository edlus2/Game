extends SceneTree
## Teste automatizado do Arena: abre menu e jogo, simula entradas,
## captura de posto, produção de tanques, combate, vitória e derrota.
## Uso: godot --path <arena> --script res://teste_arena.gd
## Com Xvfb, salva prints em ~/workspace/.

const WS := "/home/hatch/workspace/"

var etapa := 0
var tempo_etapa := 0.0
var menu = null
var arena = null
var jogador = null
var inimigo = null
var x_inicial := 0.0
var falhas: Array[String] = []
var acertos: Array[String] = []
var finalizado := false

func _initialize() -> void:
	print("[TESTE ARENA] inicio")
	var cena_menu: PackedScene = load("res://menu.tscn")
	menu = cena_menu.instantiate()
	root.add_child(menu)
	current_scene = menu

func _process(delta: float) -> bool:
	if finalizado:
		return false
	tempo_etapa += delta
	match etapa:
		0:
			if tempo_etapa >= 1.0:
				_foto("arena-menu-1280.png")
				_check(menu != null, "menu carregou")
				_check(_achar_botao(menu, "INICIAR JOGO") != null, "botao INICIAR JOGO existe")
				_check(_achar_botao(menu, "COMO JOGAR") != null, "botao COMO JOGAR existe")
				_check(_achar_botao(menu, "SAIR") != null, "botao SAIR existe")
				menu.iniciar_jogo()
				etapa = 1
				tempo_etapa = 0.0
		1:
			if tempo_etapa >= 1.2:
				arena = current_scene
				if arena == null or arena.name != "Arena":
					arena = root.get_node_or_null("Arena")
				_check(arena != null and arena.name == "Arena", "cena Arena carregou")
				if arena != null:
					jogador = arena.get("jogador")
					inimigo = arena.get("inimigo")
					_check(jogador != null and inimigo != null, "airmechs criados")
					_check(arena.get("fortaleza_jogador") != null and arena.get("fortaleza_inimiga") != null, "fortalezas criadas")
					_check(arena.get("posto_centro") != null and arena.get("posto_norte") != null and arena.get("posto_sul") != null, "3 postos criados")
					if jogador != null:
						_check(jogador.get("modo") == "nave", "jogador comeca em modo nave")
						x_inicial = jogador.position.x
				_foto("arena-jogo-nave.png")
				Input.action_press("mover_direita")
				etapa = 2
				tempo_etapa = 0.0
		2:
			if tempo_etapa >= 1.0:
				Input.action_release("mover_direita")
				_check(jogador != null and jogador.position.x > x_inicial + 50.0, "jogador andou para a direita (%.0f -> %.0f)" % [x_inicial, jogador.position.x])
				Input.action_press("transformar")
				etapa = 3
				tempo_etapa = 0.0
		3:
			if tempo_etapa >= 0.6:
				Input.action_release("transformar")
				_check(jogador != null and jogador.get("modo") == "mech", "transformou para modo mech (ESPAÇO)")
				_foto("arena-jogo-mech.png")
				if jogador != null and arena != null:
					# Jogador vai capturar o posto NORTE; o inimigo é colocado
					# junto ao posto SUL para não disputar o norte no teste.
					jogador.position = arena.get("posto_norte").position
					jogador.set("velocidade", Vector2.ZERO)
					inimigo.position = arena.get("posto_sul").position
				etapa = 4
				tempo_etapa = 0.0
		4:
			if tempo_etapa >= 6.5:
				_check(arena != null and int(arena.get("posto_norte").get("dono")) == 1, "posto norte capturado pelo jogador")
				_foto("arena-captura.png")
				etapa = 5
				tempo_etapa = 0.0
		5:
			if tempo_etapa >= 9.0:
				var tanques_j := 0
				var tanques_i := 0
				if arena != null:
					tanques_j = arena.contar_tanques(1)
					tanques_i = arena.contar_tanques(2)
				_check(tanques_j >= 1, "tanques do jogador produzidos (%d)" % tanques_j)
				_check(tanques_i >= 1, "tanques do inimigo produzidos (%d)" % tanques_i)
				_check(arena != null and int(arena.get("total_tanques_produzidos")) >= 2, "producao total >= 2")
				_foto("arena-tanques.png")
				# Força combate: inimigo perto do jogador, em modo de ataque.
				if inimigo != null and jogador != null:
					inimigo.set("estado_ia", "atacar")
					inimigo.position = jogador.position + Vector2(150, 0)
				etapa = 6
				tempo_etapa = 0.0
		6:
			if tempo_etapa >= 2.5:
				var tiros := 0
				if arena != null:
					tiros = int(arena.get("total_tiros"))
				_check(tiros > 0, "tiros disparados (%d)" % tiros)
				_foto("arena-combate.png")
				if arena != null:
					arena.get("fortaleza_inimiga").receber_dano(9999)
				etapa = 7
				tempo_etapa = 0.0
		7:
			if tempo_etapa >= 1.5:
				_check(arena != null and bool(arena.get("fim_de_jogo")), "fim de jogo apos destruir fortaleza inimiga")
				_check(arena != null and bool(arena.get("vitoria")), "vitoria registrada")
				_foto("arena-vitoria.png")
				if arena != null:
					arena.reiniciar()
				etapa = 8
				tempo_etapa = 0.0
		8:
			if tempo_etapa >= 1.5:
				arena = current_scene
				if arena == null or arena.name != "Arena":
					arena = root.get_node_or_null("Arena")
				_check(arena != null and arena.name == "Arena", "jogo reiniciado (JOGAR DE NOVO)")
				if arena != null:
					arena.get("fortaleza_jogador").receber_dano(9999)
				etapa = 9
				tempo_etapa = 0.0
		9:
			if tempo_etapa >= 1.5:
				_check(arena != null and bool(arena.get("fim_de_jogo")), "fim de jogo apos perder a fortaleza")
				_check(arena != null and not bool(arena.get("vitoria")), "derrota registrada")
				_foto("arena-derrota.png")
				_resumo()
				finalizado = true
				quit(0 if falhas.is_empty() else 1)
	return false

func _achar_botao(no: Node, texto: String) -> Button:
	for f in no.get_children():
		if f is Button and (f as Button).text == texto:
			return f
		var achado := _achar_botao(f, texto)
		if achado != null:
			return achado
	return null

func _check(cond: bool, msg: String) -> void:
	if cond:
		acertos.append(msg)
		print("[TESTE ARENA] OK: " + msg)
	else:
		falhas.append(msg)
		print("[TESTE ARENA] FALHOU: " + msg)

func _foto(nome: String) -> void:
	var img := root.get_texture().get_image()
	if img == null or img.get_width() <= 0:
		print("[TESTE ARENA] foto pulada (sem renderizacao headless): " + nome)
		return
	var caminho := WS + nome
	var err := img.save_png(caminho)
	if err == OK:
		print("[TESTE ARENA] print salvo: " + caminho)
	else:
		print("[TESTE ARENA] ERRO ao salvar print " + caminho + " (" + str(err) + ")")
		falhas.append("salvar print " + nome)

func _resumo() -> void:
	print("[TESTE ARENA] ---------------- RESUMO ----------------")
	print("[TESTE ARENA] acertos: %d | falhas: %d" % [acertos.size(), falhas.size()])
	for f in falhas:
		print("[TESTE ARENA] FALHA: " + f)
	if falhas.is_empty():
		print("[TESTE ARENA] TODOS OS TESTES PASSARAM")
	else:
		print("[TESTE ARENA] HOUVE FALHAS")
