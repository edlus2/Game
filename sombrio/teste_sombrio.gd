extends SceneTree
## Teste automatizado do SOMBRIO: caminhos reais de clique do menu ao chefe,
## vitória e derrota, com prints. Uso:
##   xvfb-run -a godot --path ~/workspace/sombrio --script res://teste_sombrio.gd
##   (adicione --resolution 1600x900 -- --grande para a janela maior)
##   (adicione -- --v3 para o prefixo v3- nos prints do mapa-múndi)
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
	var v3 := false
	for arg in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if arg == "grande" or arg == "--grande":
			grande = true
		if arg == "v2" or arg == "--v2":
			v2 = true
		if arg == "v3" or arg == "--v3":
			v3 = true
	prefixo = ("grande-" if grande else "") + ("v2-" if v2 else "") + ("v3-" if v3 else "")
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
				_check(_achar_botao(menu, "MAPA-MÚNDI") != null, "botao MAPA-MUNDI existe no menu")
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
				_achar_botao(menu, "MAPA-MÚNDI").emit_signal("pressed")
				etapa = 3
				tempo_etapa = 0.0
		3:
			if tempo_etapa >= 1.0:
				var mapa = _cena("MapaMundi")
				_check(mapa != null, "mapa-mundi carregou")
				if mapa != null:
					_check(mapa.get("tem_textura") == true, "mapa-mundi carregou a imagem PNG")
					_check(_achar_botao(mapa, "VILA DO VALE CINZENTO") != null, "ponto VILA existe no mapa")
					_check(_achar_botao(mapa, "FLORESTA DO SUSSURRO") != null, "ponto FLORESTA existe no mapa")
					var b_crip := _achar_botao(mapa, "CRIPTA DAS BRASAS FRIAS (bloqueada)")
					_check(b_crip != null, "ponto CRIPTA existe bloqueado no inicio")
					if b_crip != null:
						_check(b_crip.disabled == true, "cripta bloqueada antes de visitar a floresta")
					_check(_achar_rotulo(mapa, "VOCÊ ESTÁ AQUI") != null, "marcador VOCE ESTA AQUI visivel")
					_check(_achar_rotulo(mapa, "MISSÃO") != null, "missao visivel no mapa-mundi")
					_check(_achar_botao(mapa, "VOLTAR AO MENU") != null, "botao VOLTAR AO MENU existe no mapa")
					_check(_achar_botao(mapa, "VOLTAR AO JOGO") != null, "botao VOLTAR AO JOGO existe no mapa")
					# Botoes no estilo do mapa (pergaminho com borda dourada):
					_check(mapa.get("tem_botoes") == true, "imagens dos botoes carregadas")
					var b_vila := _achar_botao(mapa, "VILA DO VALE CINZENTO")
					_check(b_vila != null and b_vila.get_theme_stylebox("normal") is StyleBoxTexture, "placa da VILA usa imagem de pergaminho")
					var b_jogo := _achar_botao(mapa, "VOLTAR AO JOGO")
					_check(b_jogo != null and b_jogo.get_theme_stylebox("normal") is StyleBoxTexture, "botao VOLTAR AO JOGO usa imagem de pergaminho")
					var b_crip2 := _achar_botao(mapa, "CRIPTA DAS BRASAS FRIAS (bloqueada)")
					_check(b_crip2 != null and b_crip2.get_theme_stylebox("disabled") is StyleBoxTexture, "placa bloqueada usa imagem de pedra escura")
					# Hover: mouse sobre a placa da VILA troca o pino para a
					# versao com brilho (borda dourada mais forte).
					if b_vila != null:
						var pins_mapa = mapa.get("pins")
						var pin_vila = pins_mapa["vilarejo"]
						_check(pin_vila is TextureRect, "pino da VILA e imagem (nao texto)")
						b_vila.emit_signal("mouse_entered")
						_check(pin_vila.texture.resource_path.ends_with("pino_hover.png"), "hover troca o pino para a versao com brilho")
						_foto("botoes-mapa.png")
						b_vila.emit_signal("mouse_exited")
						_check(pin_vila.texture.resource_path.ends_with("pino_normal.png"), "sair do hover volta o pino normal")
				_foto("mapa-mundi.png")
				_achar_botao(mapa, "VILA DO VALE CINZENTO").emit_signal("pressed")
				etapa = 4
				tempo_etapa = 0.0
		4:
			if tempo_etapa >= 1.0:
				var ex = _cena("Exploracao")
				_check(ex != null, "clicar na VILA entrou na exploracao")
				if ex != null:
					_check(ex.get("area") == "vilarejo", "mapa-mundi abriu o vilarejo (mapa separado)")
					_check(_achar_botao(ex, "MAPA") != null, "botao MAPA existe no HUD da exploracao")
				_foto("mapa-vila.png")
				_achar_botao(ex, "MAPA").emit_signal("pressed")
				etapa = 5
				tempo_etapa = 0.0
		5:
			if tempo_etapa >= 1.0:
				var mapa = _cena("MapaMundi")
				_check(mapa != null, "botao MAPA voltou ao mapa-mundi")
				if mapa != null:
					var b_crip := _achar_botao(mapa, "CRIPTA DAS BRASAS FRIAS (bloqueada)")
					_check(b_crip != null and b_crip.disabled == true, "cripta continua bloqueada antes de visitar a floresta")
					_check(_achar_rotulo(mapa, "VOCÊ ESTÁ AQUI") != null, "marcador VOCE ESTA AQUI continua no mapa")
				_foto("mapa-volta.png")
				_achar_botao(mapa, "FLORESTA DO SUSSURRO").emit_signal("pressed")
				etapa = 6
				tempo_etapa = 0.0
		6:
			if tempo_etapa >= 1.0:
				var ex = _cena("Exploracao")
				_check(ex != null, "clicar na FLORESTA entrou na exploracao")
				if ex != null:
					_check(ex.get("area") == "floresta", "mapa-mundi abriu a floresta (mapa separado)")
					_check(ex._inimigos_vivos().size() == 3, "floresta tem 3 inimigos")
					_check(ex.get("lab_area").text == "Floresta do Sussurro", "nome da area atualizou")
					var E6 = root.get_node_or_null("Estado")
					if E6 != null:
						_check("floresta" in E6.areas_visitadas, "floresta marcada como visitada")
						_check(not ("masmorra" in E6.areas_visitadas), "masmorra ainda nao visitada")
						# A cripta desbloqueia depois de visitar a floresta:
						# instancia o mapa sem trocar de cena e confere o botao.
						var mapa_teste = load("res://mapa_mundi.tscn").instantiate()
						root.add_child(mapa_teste)
						var b_c := _achar_botao(mapa_teste, "CRIPTA DAS BRASAS FRIAS")
						_check(b_c != null and b_c.disabled == false, "cripta desbloqueia depois de visitar a floresta")
						mapa_teste.free()
				_foto("floresta.png")
				# Encosta no lobo da floresta.
				ex.set("pos_jogador", Vector2(400, 420))
				etapa = 7
				tempo_etapa = 0.0
		7:
			if tempo_etapa >= 0.8:
				var luta = _cena("Luta")
				_check(luta != null, "luta contra o lobo comecou")
				if luta != null:
					luta_ref = luta
					_check(_achar_botao(luta, "ATACAR") != null, "botao ATACAR existe")
					_check(_achar_botao(luta, "DEFENDER") != null, "botao DEFENDER existe")
					_check(_achar_botao(luta, "POÇÃO (3)") != null, "botao POCAO existe")
					_check(_achar_rotulo(luta, "Lobo Sombrio") != null, "nome do inimigo visivel")
					_check(luta.get("tem_arena") == false, "luta comum nao usa a arena pintada do chefe")
					# Sprite pintado novo do Kael (PNG com fundo
					# transparente); sem ele, cai para a pixel art.
					_check(luta.get("tem_kael_sprite") == true, "Kael usa o sprite pintado novo")
					_check(str(luta.get("kael_sprite_arquivo")).ends_with(".png"), "sprite do Kael carregado do PNG")
					# Sprite pintado novo do inimigo comum (PNG com fundo
					# transparente); sem ele, cai para a pixel art.
					_check(luta.get("tem_inimigo_sprite") == true, "Lobo Sombrio usa o sprite pintado novo")
					_check(str(luta.get("inimigo_sprite_arquivo")).ends_with(".png"), "sprite do Lobo carregado do PNG")
				_foto("kael-novo.png")
				_foto("inimigo-lobo.png")
				_foto("luta-lobo.png")
				_achar_botao(luta, "ATACAR").emit_signal("pressed")
				etapa = 8
				tempo_etapa = 0.0
				parry_testado = false
		8:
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
				etapa = 9
				tempo_etapa = 0.0
			# Se o contra-ataque do parry matou o lobo (crítico), a luta
			# termina em vitória direta: aceito e sigo para a etapa 9.
			if luta == null and parry_testado and _cena("Exploracao") != null:
				_check(true, "parry matou o lobo: vitoria direta aceita")
				etapa = 9
				tempo_etapa = 0.0
			if tempo_etapa > 12.0:
				_check(false, "luta do lobo nao voltou ao menu a tempo")
				etapa = 9
				tempo_etapa = 0.0
		9:
			var ex9 = _cena("Exploracao")
			if ex9 != null:
				_check(true, "apos vencer, voltou a exploracao")
				var E9 = root.get_node_or_null("Estado")
				if E9 != null:
					_check("flor_lobo" in E9.derrotados, "lobo marcado como derrotado")
					_check(E9.moedas > 0, "ganhou moedas na vitoria (loot)")
					_check(E9.lutas_vencidas == 1, "1 luta vencida registrada")
				_check(ex9._inimigos_vivos().size() == 2, "lobo sumiu do mapa apos derrota")
				# Caminho da derrota: luta com o morto-vivo e deixa o heroi com 1 de HP.
				ex9.set("pos_jogador", Vector2(700, 300))
				etapa = 10
				tempo_etapa = 0.0
			elif tempo_etapa > 6.0:
				_check(false, "apos vencer, voltou a exploracao")
				etapa = 10
				tempo_etapa = 0.0
		10:
			if tempo_etapa >= 0.8:
				var luta = _cena("Luta")
				_check(luta != null, "luta contra o morto-vivo comecou")
				if luta != null:
					_check(luta.get("tem_inimigo_sprite") == true, "Morto-vivo usa o sprite pintado novo")
					_check(str(luta.get("inimigo_sprite_arquivo")).ends_with(".png"), "sprite do Morto-vivo carregado do PNG")
					_foto("inimigo-morto.png")
					luta._debug_jogador_hp(1)
					_achar_botao(luta, "ATACAR").emit_signal("pressed")
				etapa = 11
				tempo_etapa = 0.0
		11:
			var der11 = _cena("Derrota")
			if der11 != null:
				_check(true, "derrota levou a tela de DERROTA")
				_check(_achar_botao(der11, "VOLTAR AO INÍCIO") != null, "botao VOLTAR AO INICIO existe")
				_check(_achar_botao(der11, "VOLTAR AO MENU") != null, "botao VOLTAR AO MENU existe")
				_foto("derrota.png")
				_achar_botao(der11, "VOLTAR AO INÍCIO").emit_signal("pressed")
				etapa = 12
				tempo_etapa = 0.0
			elif tempo_etapa > 10.0:
				_check(false, "derrota levou a tela de DERROTA")
				etapa = 12
				tempo_etapa = 0.0
		12:
			if tempo_etapa >= 1.0:
				var ex = _cena("Exploracao")
				_check(ex != null and ex.get("area") == "vilarejo", "VOLTAR AO INICIO recomeca no vilarejo")
				var E = root.get_node_or_null("Estado")
				if E != null:
					_check(E.hp == E.hp_max, "heroi volta com HP cheio")
				# Caminho da aranha: inicia a luta direto (floresta).
				E.iniciar_luta("flor_aranha", "aranha", "floresta", Vector2(900, 420))
				change_scene_to_file("res://luta.tscn")
				etapa = 13
				tempo_etapa = 0.0
		13:
			if tempo_etapa >= 1.0:
				var luta = _cena("Luta")
				_check(luta != null, "luta contra a aranha comecou")
				if luta != null:
					_check(_achar_rotulo(luta, "Aranha da Bruma") != null, "nome da aranha visivel")
					_check(luta.get("tem_inimigo_sprite") == true, "Aranha da Bruma usa o sprite pintado novo")
					_check(str(luta.get("inimigo_sprite_arquivo")).ends_with(".png"), "sprite da Aranha carregado do PNG")
					_check(luta.get("tem_arena") == false, "luta da aranha nao usa a arena do chefe")
					_foto("inimigo-aranha.png")
					luta._debug_ini_hp(1)
					_achar_botao(luta, "ATACAR").emit_signal("pressed")
				etapa = 14
				tempo_etapa = 0.0
		14:
			var ex14 = _cena("Exploracao")
			if ex14 != null:
				_check(true, "apos vencer a aranha, voltou a exploracao")
				var E14 = root.get_node_or_null("Estado")
				if E14 != null:
					_check("flor_aranha" in E14.derrotados, "aranha marcada como derrotada")
				# Caminho do cultista: inicia a luta direto (masmorra).
				E14.iniciar_luta("crip_cultista", "cultista", "masmorra", Vector2(640, 220))
				change_scene_to_file("res://luta.tscn")
				etapa = 15
				tempo_etapa = 0.0
			elif tempo_etapa > 8.0:
				_check(false, "apos vencer a aranha, voltou a exploracao")
				etapa = 15
				tempo_etapa = 0.0
		15:
			if tempo_etapa >= 1.0:
				var luta = _cena("Luta")
				_check(luta != null, "luta contra o cultista comecou")
				if luta != null:
					_check(_achar_rotulo(luta, "Cultista Cinzento") != null, "nome do cultista visivel")
					_check(luta.get("tem_inimigo_sprite") == true, "Cultista Cinzento usa o sprite pintado novo")
					_check(str(luta.get("inimigo_sprite_arquivo")).ends_with(".png"), "sprite do Cultista carregado do PNG")
					_check(luta.get("tem_arena") == false, "luta do cultista nao usa a arena do chefe")
					_foto("inimigo-cultista.png")
					luta._debug_ini_hp(1)
					_achar_botao(luta, "ATACAR").emit_signal("pressed")
				etapa = 16
				tempo_etapa = 0.0
		16:
			var ex16 = _cena("Exploracao")
			if ex16 != null:
				_check(true, "apos vencer o cultista, voltou a exploracao")
				var E16 = root.get_node_or_null("Estado")
				if E16 != null:
					_check("crip_cultista" in E16.derrotados, "cultista marcado como derrotado")
				# Caminho do chefe: inicia a luta final direto.
				E16.iniciar_luta("chefe", "chefe", "masmorra", Vector2(576, 420))
				change_scene_to_file("res://luta.tscn")
				etapa = 17
				tempo_etapa = 0.0
			elif tempo_etapa > 8.0:
				_check(false, "apos vencer o cultista, voltou a exploracao")
				etapa = 17
				tempo_etapa = 0.0
		17:
			if tempo_etapa >= 1.0:
				var luta = _cena("Luta")
				_check(luta != null, "luta contra o chefe comecou")
				if luta != null:
					_check(_achar_rotulo(luta, "Senhor das Brumas") != null, "nome do chefe visivel")
					# Arena pintada só na luta do chefe: carrega primeiro
					# o .jpeg do repo, depois o .png; sem nenhum, fallback.
					_check(luta.get("tem_arena") == true, "luta do chefe usa a arena pintada")
					_check(str(luta.get("arena_arquivo")).ends_with(".jpeg"), "arena carregada do .jpeg do repo (antes do .png)")
					# Sprite pintado novo do chefe (PNG com fundo
					# transparente); sem ele, cai para a pixel art.
					_check(luta.get("tem_chefe_sprite") == true, "chefe usa o sprite pintado novo")
					_check(str(luta.get("chefe_sprite_arquivo")).ends_with(".png"), "sprite do chefe carregado do PNG")
					# Kael pintado lado a lado com o chefe pintado.
					_check(luta.get("tem_kael_sprite") == true, "Kael pintado tambem na luta do chefe")
					_foto("kael-chefe.png")
					_foto("chefe-novo.png")
					_foto("arena-chefe.png")
					_foto("luta-chefe.png")
					luta._debug_ini_hp(1)
					_achar_botao(luta, "ATACAR").emit_signal("pressed")
				etapa = 18
				tempo_etapa = 0.0
		18:
			var vit14 = _cena("Vitoria")
			if vit14 != null:
				_check(true, "vencer o chefe levou a tela de VITORIA")
				_check(_achar_rotulo(vit14, "VITÓRIA") != null, "titulo VITORIA visivel")
				_check(_achar_rotulo(vit14, "Nível final") != null, "estatisticas visiveis")
				_foto("vitoria.png")
				var E14 = root.get_node_or_null("Estado")
				if E14 != null:
					_check(E14.chefe_vencido == true, "chefe marcado como vencido")
					_check(E14.nivel >= 2, "subiu de nivel com o XP acumulado")
				_achar_botao(vit14, "VOLTAR AO MENU").emit_signal("pressed")
				etapa = 19
				tempo_etapa = 0.0
			elif tempo_etapa > 8.0:
				_check(false, "vencer o chefe levou a tela de VITORIA")
				etapa = 19
				tempo_etapa = 0.0
		19:
			var menu15 = _cena("Menu")
			if menu15 != null:
				_check(true, "VOLTAR AO MENU retornou ao menu inicial")
				_foto("menu-final.png")
				etapa = 20
				tempo_etapa = 0.0
			elif tempo_etapa > 5.0:
				_check(false, "VOLTAR AO MENU retornou ao menu inicial")
				etapa = 20
				tempo_etapa = 0.0
		20:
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
