extends SceneTree
## Teste automatizado do SOMBRIO: caminhos reais de clique do menu ao chefe,
## vitória e derrota, com prints. Uso:
##   xvfb-run -a godot --path ~/workspace/sombrio --script res://teste_sombrio.gd
##   (adicione --resolution 1600x900 -- --grande para a janela maior)
## Com --headless, os prints são pulados mas a lógica é testada.

const WS := "/home/hatch/workspace/sombrio-prints/"

var etapa := 0
var tempo_etapa := 0.0
var prefixo := ""
var falhas: Array[String] = []
var acertos: Array[String] = []
var finalizado := false
var parry_testado := false
var luta_ref = null

func _initialize() -> void:
	var grande := false
	var v2 := false
	for arg in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if arg == "grande" or arg == "--grande":
			grande = true
		if arg == "v2" or arg == "--v2":
			v2 = true
	prefixo = ("grande-" if grande else "") + ("v2-" if v2 else "")
	print("[TESTE SOMBRIO] inicio (prefixo='%s')" % prefixo)
	if root.get_node_or_null("Estado") == null:
		var e = load("res://estado.gd").new()
		e.name = "Estado"
		root.add_child(e)
	if root.get_node_or_null("Sons") == null:
		var s = load("res://sons.gd").new()
		s.name = "Sons"
		root.add_child(s)
	var cena: PackedScene = load("res://menu.tscn")
	var menu = cena.instantiate()
	root.add_child(menu)
	current_scene = menu

func _process(delta: float) -> bool:
	if finalizado:
		return false
	tempo_etapa += delta
	match etapa:
		0:
			if tempo_etapa >= 1.0:
				var menu = _cena("Menu")
				_check(menu != null, "menu carregou")
				_check(_achar_botao(menu, "INICIAR JOGO") != null, "botao INICIAR JOGO existe")
				_check(_achar_botao(menu, "COMO JOGAR") != null, "botao COMO JOGAR existe")
				_check(_achar_botao(menu, "SAIR") != null, "botao SAIR existe")
				_check(_achar_rotulo(menu, "SOMBRIO") != null, "titulo SOMBRIO visivel")
				var b_som := _achar_botao(menu, "SOM: LIGADO")
				_check(b_som != null, "botao SOM: LIGADO existe")
				if b_som != null:
					b_som.emit_signal("pressed")
					_check(b_som.text == "SOM: DESLIGADO", "som desliga ao clicar")
					b_som.emit_signal("pressed")
					_check(b_som.text == "SOM: LIGADO", "som liga de novo ao clicar")
				_foto("menu.png")
				_achar_botao(menu, "COMO JOGAR").emit_signal("pressed")
				etapa = 1
				tempo_etapa = 0.0
		1:
			if tempo_etapa >= 0.8:
				var cj = _cena("ComoJogar")
				_check(cj != null, "tela COMO JOGAR carregou")
				_check(_achar_rotulo(cj, "PARRY") != null, "regras explicam o PARRY")
				_check(_achar_rotulo(cj, "luz") != null or _achar_rotulo(cj, "Luz") != null, "regras falam da luz-guia")
				_foto("como-jogar.png")
				_achar_botao(cj, "VOLTAR").emit_signal("pressed")
				etapa = 2
				tempo_etapa = 0.0
		2:
			if tempo_etapa >= 0.8:
				var menu = _cena("Menu")
				_check(menu != null, "VOLTAR retornou ao menu")
				_achar_botao(menu, "INICIAR JOGO").emit_signal("pressed")
				etapa = 3
				tempo_etapa = 0.0
		3:
			if tempo_etapa >= 1.0:
				var ex = _cena("Exploracao")
				_check(ex != null, "exploracao (vilarejo) carregou")
				if ex != null:
					_check(ex.get("area") == "vilarejo", "comeca no vilarejo")
					_check(ex.get("lab_area") != null, "HUD com nome da area existe")
					_check(ex.get("lab_objetivo") != null, "HUD com objetivo existe")
					_check(ex.get("hud_hp") != null and ex.get("hud_mp") != null, "barras de HP/MP existem")
					var obj: Vector2 = ex._objetivo_pos()
					_check(obj.distance_to(ex.get("pos_jogador")) > 100.0, "luz-guia aponta para longe (objetivo distante)")
					_check(ex._inimigos_vivos().size() == 1, "vilarejo tem 1 inimigo")
				_foto("vila.png")
				# Anda até a saída leste (teleporte para o portal).
				ex.set("pos_jogador", Vector2(1113, 345))
				etapa = 4
				tempo_etapa = 0.0
		4:
			if tempo_etapa >= 0.8:
				var ex = _cena("Exploracao")
				_check(ex != null and ex.get("area") == "floresta", "saida levou para a floresta")
				if ex != null:
					_check(ex._inimigos_vivos().size() == 3, "floresta tem 3 inimigos")
					_check(ex.get("lab_area").text == "Floresta do Sussurro", "nome da area atualizou")
				_foto("floresta.png")
				# Encosta no lobo da floresta.
				ex.set("pos_jogador", Vector2(400, 420))
				etapa = 5
				tempo_etapa = 0.0
		5:
			if tempo_etapa >= 0.8:
				var luta = _cena("Luta")
				_check(luta != null, "luta contra o lobo comecou")
				if luta != null:
					luta_ref = luta
					_check(_achar_botao(luta, "ATACAR") != null, "botao ATACAR existe")
					_check(_achar_botao(luta, "DEFENDER") != null, "botao DEFENDER existe")
					_check(_achar_botao(luta, "POÇÃO (3)") != null, "botao POCAO existe")
					_check(_achar_rotulo(luta, "Lobo Sombrio") != null, "nome do inimigo visivel")
				_foto("luta-lobo.png")
				_achar_botao(luta, "ATACAR").emit_signal("pressed")
				etapa = 6
				tempo_etapa = 0.0
				parry_testado = false
		6:
			# Aguarda a janela de parry do turno inimigo e acerta o parry.
			var luta = _cena("Luta")
			if luta != null and luta.get("estado_turno") == "aviso" and not parry_testado:
				parry_testado = true
				var b_parry := _achar_botao(luta, "⚔ PARRY! (ESPAÇO)")
				_check(b_parry != null and b_parry.visible, "botao PARRY aparece no aviso")
				if b_parry != null:
					b_parry.emit_signal("pressed")
				_check(luta.get("parry_acertado") == true, "parry registrado ao clicar no aviso")
			if luta != null and parry_testado and luta.get("estado_turno") == "menu":
				_check(luta.get("lab_log").text.contains("PARRY"), "log mostra o contra-ataque do parry")
				# Força a vitória: deixa o lobo com 1 de HP e ataca.
				luta._debug_ini_hp(1)
				_achar_botao(luta, "ATACAR").emit_signal("pressed")
				etapa = 7
				tempo_etapa = 0.0
			# Se o contra-ataque do parry matou o lobo (crítico), a luta
			# termina em vitória direta: aceito e sigo para a etapa 7.
			if luta == null and parry_testado and _cena("Exploracao") != null:
				_check(true, "parry matou o lobo: vitoria direta aceita")
				etapa = 7
				tempo_etapa = 0.0
			if tempo_etapa > 12.0:
				_check(false, "luta do lobo nao voltou ao menu a tempo")
				etapa = 7
				tempo_etapa = 0.0
		7:
			var ex7 = _cena("Exploracao")
			if ex7 != null:
				_check(true, "apos vencer, voltou a exploracao")
				var E7 = root.get_node_or_null("Estado")
				if E7 != null:
					_check("flor_lobo" in E7.derrotados, "lobo marcado como derrotado")
					_check(E7.moedas > 0, "ganhou moedas na vitoria (loot)")
					_check(E7.lutas_vencidas == 1, "1 luta vencida registrada")
				_check(ex7._inimigos_vivos().size() == 2, "lobo sumiu do mapa apos derrota")
				# Caminho da derrota: luta com o morto-vivo e deixa o heroi com 1 de HP.
				ex7.set("pos_jogador", Vector2(700, 300))
				etapa = 8
				tempo_etapa = 0.0
			elif tempo_etapa > 6.0:
				_check(false, "apos vencer, voltou a exploracao")
				etapa = 8
				tempo_etapa = 0.0
		8:
			if tempo_etapa >= 0.8:
				var luta = _cena("Luta")
				_check(luta != null, "luta contra o morto-vivo comecou")
				if luta != null:
					luta._debug_jogador_hp(1)
					_achar_botao(luta, "ATACAR").emit_signal("pressed")
				etapa = 9
				tempo_etapa = 0.0
		9:
			var der9 = _cena("Derrota")
			if der9 != null:
				_check(true, "derrota levou a tela de DERROTA")
				_check(_achar_botao(der9, "VOLTAR AO INÍCIO") != null, "botao VOLTAR AO INICIO existe")
				_check(_achar_botao(der9, "VOLTAR AO MENU") != null, "botao VOLTAR AO MENU existe")
				_foto("derrota.png")
				_achar_botao(der9, "VOLTAR AO INÍCIO").emit_signal("pressed")
				etapa = 10
				tempo_etapa = 0.0
			elif tempo_etapa > 10.0:
				_check(false, "derrota levou a tela de DERROTA")
				etapa = 10
				tempo_etapa = 0.0
		10:
			if tempo_etapa >= 1.0:
				var ex = _cena("Exploracao")
				_check(ex != null and ex.get("area") == "vilarejo", "VOLTAR AO INICIO recomeca no vilarejo")
				var E = root.get_node_or_null("Estado")
				if E != null:
					_check(E.hp == E.hp_max, "heroi volta com HP cheio")
				# Caminho do chefe: inicia a luta final direto.
				E.iniciar_luta("chefe", "chefe", "masmorra", Vector2(576, 420))
				change_scene_to_file("res://luta.tscn")
				etapa = 11
				tempo_etapa = 0.0
		11:
			if tempo_etapa >= 1.0:
				var luta = _cena("Luta")
				_check(luta != null, "luta contra o chefe comecou")
				if luta != null:
					_check(_achar_rotulo(luta, "Senhor das Brumas") != null, "nome do chefe visivel")
					_foto("luta-chefe.png")
					luta._debug_ini_hp(1)
					_achar_botao(luta, "ATACAR").emit_signal("pressed")
				etapa = 12
				tempo_etapa = 0.0
		12:
			var vit12 = _cena("Vitoria")
			if vit12 != null:
				_check(true, "vencer o chefe levou a tela de VITORIA")
				_check(_achar_rotulo(vit12, "VITÓRIA") != null, "titulo VITORIA visivel")
				_check(_achar_rotulo(vit12, "Nível final") != null, "estatisticas visiveis")
				_foto("vitoria.png")
				var E12 = root.get_node_or_null("Estado")
				if E12 != null:
					_check(E12.chefe_vencido == true, "chefe marcado como vencido")
					_check(E12.nivel >= 2, "subiu de nivel com o XP acumulado")
				_achar_botao(vit12, "VOLTAR AO MENU").emit_signal("pressed")
				etapa = 13
				tempo_etapa = 0.0
			elif tempo_etapa > 8.0:
				_check(false, "vencer o chefe levou a tela de VITORIA")
				etapa = 13
				tempo_etapa = 0.0
		13:
			var menu13 = _cena("Menu")
			if menu13 != null:
				_check(true, "VOLTAR AO MENU retornou ao menu inicial")
				_foto("menu-final.png")
				etapa = 14
				tempo_etapa = 0.0
			elif tempo_etapa > 5.0:
				_check(false, "VOLTAR AO MENU retornou ao menu inicial")
				etapa = 14
				tempo_etapa = 0.0
		14:
			_resumo()
			finalizado = true
			quit()
	return false

func _cena(nome: String):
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

func _check(cond: bool, msg: String) -> void:
	if cond:
		acertos.append(msg)
		print("[TESTE SOMBRIO] OK: " + msg)
	else:
		falhas.append(msg)
		print("[TESTE SOMBRIO] FALHOU: " + msg)

func _foto(nome: String) -> void:
	var tex := root.get_texture()
	if tex == null:
		print("[TESTE SOMBRIO] foto pulada (sem renderizacao headless): " + nome)
		return
	var img := tex.get_image()
	if img == null or img.get_width() <= 0:
		print("[TESTE SOMBRIO] foto pulada (imagem vazia): " + nome)
		return
	var caminho := WS + prefixo + nome
	var err := img.save_png(caminho)
	if err == OK:
		print("[TESTE SOMBRIO] print salvo: " + caminho)
	else:
		print("[TESTE SOMBRIO] ERRO ao salvar print " + caminho + " (" + str(err) + ")")
		falhas.append("salvar print " + nome)

func _resumo() -> void:
	print("[TESTE SOMBRIO] ---------------- RESUMO ----------------")
	print("[TESTE SOMBRIO] acertos: %d | falhas: %d" % [acertos.size(), falhas.size()])
	for f in falhas:
		print("[TESTE SOMBRIO] FALHA: " + f)
	if falhas.is_empty():
		print("[TESTE SOMBRIO] TODOS OS TESTES PASSARAM")
	else:
		print("[TESTE SOMBRIO] HOUVE FALHAS")
