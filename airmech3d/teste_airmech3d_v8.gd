## Teste automatizado do AirMech 3D v8 (Godot 4.6, headless Xvfb).
## Cobertura: Rei da Colina, patente/XP, treino/sandbox, chefes
## Rainha e Titã, mini-mapa clicável, regressão v7/v6.
## Uso (1152x648): xvfb-run -a Godot --path . --resolution 1152x648
##   teste_airmech3d_v8.gd  (o projeto já tem --resolution real)
## Saída: [RESULTADO] e prints em workspace/airmech3d-prints/.
extends SceneTree

var _fotos := 0
var _log: Array[String] = []
var _pass := 0
var _fail := 0
var _pasta_prints := "/home/hatch/workspace/airmech3d-prints"
var _modo_inicio := 0.0
var _estagio := -1
var _etapa := 0
var _estagio_espera := 0.0
var _t0 := 0.0
var _colina_t0 := -1.0
var _moedas_antes := 0
var _partidas_antes := 0
var _tropas_antes := 0
var _energia_antes := 0.0
var _cam_x_antes := 0.0
var _clique_pendente := Vector2(-1, -1)
var _clique_fase := 0
var _resumo := ""
var jogo: Node = null # Autoload do motor (nunca criado aqui: criar um
var sons: Node = null # segundo Jogo faria o teste mexer numa instância
var _tempo_autoload := 0.0 # e o jogo noutra — moedas/mapas não batiam).

func _initialize() -> void:
	_modo_inicio = Time.get_ticks_msec() / 1000.0
	var args := OS.get_cmdline_user_args()
	var largura := 1152
	var altura := 648
	for a in args:
		if String(a).begins_with("--res="):
			var partes := String(a).trim_prefix("--res=").split("x")
			largura = int(partes[0])
			altura = int(partes[1])
	root.size = Vector2i(largura, altura)
	# Apaga o config ANTES do autoload carregar (ele pode entrar
	# depois do _initialize): o teste sempre começa zerado.
	DirAccess.remove_absolute("user://airmech3d_config.cfg")
	_estagio = 0
	print("[TESTE] v8 iniciado (config zerada, res=%dx%d)" % [largura, altura])

func _process(delta: float) -> bool:
	if _estagio == -1:
		return false
	# Clique em 2 frames (padrão do runner v7): pressiona num
	# frame e solta no seguinte, para o botão processar.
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
	if _estagio_espera > 0.0:
		_estagio_espera -= delta
		return false
	if _estagio == 0:
		# Aguarda o autoload Jogo do motor (ele pode entrar depois
		# do _initialize). Só depois de tê-lo é que o teste zera
		# o progresso e abre o menu — sempre na mesma instância
		# que o jogo usa.
		var j = root.get_node_or_null("Jogo")
		if j == null:
			_tempo_autoload += delta
			if _tempo_autoload > 5.0:
				var jm = load("res://game_manager.gd").new()
				jm.name = "Jogo"
				root.add_child(jm)
				j = jm
			else:
				return false
		jogo = j
		if root.get_node_or_null("Sons") == null:
			var s = load("res://sons.gd").new()
			s.name = "Sons"
			root.add_child(s)
		sons = root.get_node_or_null("Sons")
		jogo.redefinir_progresso()
		jogo._carregar_config()
		var mapas_todos: Array[String] = ["mapa1", "mapa2", "mapa3", "mapa4", "mapa5"]
		jogo.mapas_desbloqueados = mapas_todos
		jogo.moedas = 1000
		print("[TESTE] autoload pronto: moedas=%d mapas=%s" % [int(jogo.moedas), str(jogo.mapas_desbloqueados)])
		var cena_menu: PackedScene = load("res://menu.tscn")
		var menu = cena_menu.instantiate()
		root.add_child(menu)
		current_scene = menu
		_estagio = 1
		_estagio_espera = 0.5
		return false
	match _estagio:
		1:
			_estagio_menu()
		2:
			_estagio_modos()
		3:
			_estagio_colina_batalha()
		4:
			_estagio_colina_captura_jogador()
		5:
			_estagio_colina_captura_inimiga()
		6:
			_estagio_colina_vitoria()
		7:
			_estagio_fim_colina()
		8:
			_estagio_patente_vitoria()
		9:
			_estagio_fim_patente()
		10:
			_estagio_treino()
		11:
			_estagio_sobrevivencia_rainha()
		12:
			_estagio_sobrevivencia_tita()
		13:
			_estagio_minimapa()
		14:
			_estagio_regressao()
		15:
			_estagio_loja()
		16:
			_estagio_fim_regressao()
		_:
			return false
	return false

# ---------- utilidades ----------

func _ok(nome: String, cond: bool) -> void:
	if cond:
		_pass += 1
		print("[PASS] " + nome)
	else:
		_fail += 1
		print("[FAIL] " + nome)
	_log.append(("[PASS] " if cond else "[FAIL] ") + nome)

func _clicar(c: Control) -> void:
	if c == null:
		_ok("tentativa de clicar em controle nulo", false)
		return
	var tela := root.get_final_transform()
	_clique_pendente = tela * c.get_global_rect().get_center()
	_clique_fase = 0

func _clicar_ponto(pos_canvas: Vector2) -> void:
	var tela := root.get_final_transform()
	_clique_pendente = tela * pos_canvas
	_clique_fase = 0

func _pressionar(acao: String) -> void:
	Input.action_press(acao)
	await create_timer(0.15).timeout
	Input.action_release(acao)

func _achar_por_nome(raiz: Node, nome: String) -> Node:
	if raiz == null:
		return null
	if raiz.name == nome:
		return raiz
	for f in raiz.get_children():
		var r := _achar_por_nome(f, nome)
		if r != null:
			return r
	return null

func _achar_por_texto(raiz: Node, texto: String) -> Node:
	if raiz == null:
		return null
	if raiz is Button and String((raiz as Button).text).contains(texto):
		return raiz
	if raiz is Label and String((raiz as Label).text).contains(texto):
		return raiz
	for f in raiz.get_children():
		var r := _achar_por_texto(f, texto)
		if r != null:
			return r
	return null

func _cena_atual() -> Node:
	# A cena de verdade (current_scene), não o último filho do
	# root: o toast de conquista (CanvasLayer sem script) entra
	# no root depois da cena e viraria o "último filho".
	return current_scene

## A cena atual, só se for a batalha (evita acessar `.pronto`
## numa cena de fim/menu quando a vitória troca a cena no meio
## de um estágio — sem isso o teste trava em loop de erros).
func _batalha_atual() -> Node:
	var cena := _cena_atual()
	if cena == null or cena.get_script() == null:
		return null
	if String(cena.get_script().resource_path).contains("batalha.gd"):
		return cena
	return null

func _foto(nome: String) -> void:
	_fotos += 1
	var tex := root.get_texture()
	if tex == null:
		print("[TESTE] foto pulada (sem renderizacao): " + nome)
		return
	var img := tex.get_image()
	if img == null or img.get_width() <= 0:
		print("[TESTE] foto pulada (imagem vazia): " + nome)
		return
	DirAccess.make_dir_recursive_absolute(_pasta_prints)
	# O nome usa o tamanho real da imagem renderizada (o visible
	# rect do root fica no tamanho-base do projeto, 1152x648, mesmo
	# quando a janela é 1600x900).
	var caminho := "%s/%s-%dx%d-v8.png" % [_pasta_prints, nome, img.get_width(), img.get_height()]
	var err := img.save_png(caminho)
	if err == OK:
		print("[FOTO] " + caminho)

func _avancar(novo: int, espera := 0.5) -> void:
	_estagio = novo
	_etapa = 0
	_estagio_espera = espera

# ---------- estágios ----------

func _estagio_menu() -> void:
	var menu := _cena_atual()
	if menu == null:
		return
	var patente := _achar_por_nome(menu, "RotuloPatente") as Label
	_ok("menu: rótulo de patente existe", patente != null)
	if patente != null:
		_ok("menu: patente inicial Recruta (0/300 XP)", patente.text.contains("Recruta") and patente.text.contains("0/300"))
	_ok("menu: XP inicial 0", jogo.xp == 0)
	_foto("menu-patente")
	var jogar := _achar_por_texto(menu, "JOGAR") as Button
	_ok("menu: botão JOGAR existe e está visível", jogar != null and jogar.visible)
	if jogar == null:
		_estagio = -1
		_resumo = _finalizar()
		return
	_clicar(jogar)
	_avancar(2, 0.8)

func _estagio_modos() -> void:
	var modos := _cena_atual()
	if modos == null:
		return
	_ok("modos: botão REI DA COLINA (1P) existe", _achar_por_texto(modos, "REI DA COLINA  —  SEGURE") != null)
	_ok("modos: botão REI DA COLINA VERSUS existe", _achar_por_texto(modos, "REI DA COLINA  —  VERSUS") != null)
	_ok("modos: botão TREINO existe", _achar_por_texto(modos, "TREINO") != null)
	_ok("modos: botão VERSUS v7 existe", _achar_por_texto(modos, "VERSUS") != null)
	var voltar := _achar_por_texto(modos, "VOLTAR") as Button
	_ok("modos: VOLTAR existe", voltar != null)
	if voltar != null:
		var fim_y := voltar.get_global_rect().end.y
		_ok("modos: VOLTAR cabe em 648px com 5 mapas (fim=%.0f)" % fim_y, fim_y <= 648.0)
	_foto("modos-colina-treino")
	var colina := _achar_por_texto(modos, "REI DA COLINA  —  SEGURE") as Button
	if colina == null:
		_estagio = -1
		_resumo = _finalizar()
		return
	_clicar(colina)
	_avancar(3, 1.2)

func _estagio_colina_batalha() -> void:
	var bat = _batalha_atual()
	if bat == null or not bat.pronto:
		return
	_ok("colina: modo colina", jogo.modo == "colina")
	_ok("colina: base colina existe no centro (0,0)", bat.colina != null and is_instance_valid(bat.colina))
	if bat.colina != null and is_instance_valid(bat.colina):
		_ok("colina: HP 200 e sem dono", bat.colina.hp_max == 200.0 and bat.colina.dono == 2)
		_ok("colina: fortificada (e_colina)", bat.colina.e_colina)
	_ok("colina: 2 neutras laterais existem", bat.bases.size() == 5)
	var rot := _achar_por_nome(bat, "RotuloColina") as Label
	_ok("colina: barra de tempo existe e está visível", rot != null and rot.visible)
	if rot != null:
		_ok("colina: barra mostra Azul 0s × Vermelho 0s", rot.text.contains("AZUL 0s") and rot.text.contains("VERMELHO 0s"))
	_foto("colina-batalha")
	# Para o teste ficar determinístico: tira a IA da colina
	# (nave inimiga para longe, patrulha longe, sem decisão de
	# captura, sem spawn de tropas).
	if bat.nave_inimiga != null and is_instance_valid(bat.nave_inimiga):
		bat.nave_inimiga.global_position = Vector3(70, Terreno.altura(70, 0) + 7.0, 0)
		bat.nave_inimiga._tempo_decisao = 999.0
		bat.nave_inimiga._alvo_captura = null
		var wps: Array[Vector3] = [Vector3(70, 0, 0)]
		bat.nave_inimiga._waypoints = wps
		bat.nave_inimiga._wp_idx = 0
	bat._intervalo_ia = 9999.0
	for t in bat.tropas.duplicate():
		if is_instance_valid(t) and t.dono == 1:
			t.queue_free()
	_avancar(4, 0.5)

func _estagio_colina_captura_jogador() -> void:
	var bat = _batalha_atual()
	if bat == null or not bat.pronto:
		return
	match _etapa:
		0:
			# Teleporta a nave do jogador para a colina e transforma.
			bat.nave_jogador.global_position = Vector3(0, Terreno.altura(0, 0) + 7.0, 0)
			_pressionar("transformar")
			_etapa = 1
			_estagio_espera = 1.0
		1:
			_ok("colina: jogador em mech na colina", bat.nave_jogador.modo == "mech")
			_etapa = 2
			_estagio_espera = 6.0
		2:
			_ok("colina: jogador capturou a colina", bat.colina.dono == 0)
			_ok("colina: tempo do jogador conta (>0.5s)", float(bat.tempo_colina[0]) > 0.5)
			_colina_t0 = float(bat.tempo_colina[0])
			# Move o jogador para casa e deixa a IA recapturar.
			bat.nave_jogador.global_position = Vector3(-56, Terreno.altura(-56, 0) + 7.0, 0)
			bat.nave_inimiga.global_position = Vector3(0, Terreno.altura(0, 0) + 7.0, 0)
			bat.nave_inimiga._tempo_decisao = 999.0
			bat.nave_inimiga._alvo_captura = bat.colina
			bat.nave_inimiga.alternar_modo()
			_avancar(5, 1.0)

func _estagio_colina_captura_inimiga() -> void:
	var bat = _batalha_atual()
	if bat == null:
		# A vitória já trocou a cena para o fim durante a espera.
		if _etapa == 3:
			_avancar(6, 0.5)
		return
	if not bat.pronto:
		return
	match _etapa:
		0:
			_ok("colina: inimigo em mech na colina", bat.nave_inimiga.modo == "mech")
			_etapa = 1
			_estagio_espera = 6.0
		1:
			_ok("colina: inimigo recapturou a colina", bat.colina.dono == 1)
			_ok("colina: tempo do inimigo conta (>0s)", float(bat.tempo_colina[1]) > 0.0)
			# O tempo do jogador só congela DEPOIS da recaptura
			# (enquanto a colina ainda era dele, o tempo dele
			# contava): registra o valor agora e confere 2 s depois.
			_colina_t0 = float(bat.tempo_colina[0])
			_etapa = 2
			_estagio_espera = 2.0
		2:
			var congelado := absf(float(bat.tempo_colina[0]) - _colina_t0) < 1.0
			_ok("colina: tempo do jogador congelou (não zerou)", congelado and float(bat.tempo_colina[0]) > 0.5)
			# Devolve a colina ao jogador e força a vitória.
			bat.colina._trocar_dono(0)
			bat.tempo_colina[0] = 59.5
			_etapa = 3
			_estagio_espera = 1.5
		3:
			_avancar(6, 1.0)

func _estagio_colina_vitoria() -> void:
	match _etapa:
		0:
			# A vitória já foi disparada (60 s); a cena de fim chega
			# 1 s depois. Aguarda a troca de cena.
			_estagio_espera = 1.2
			_etapa = 1
		1:
			var fim := _cena_atual()
			_ok("colina: vitória levou à tela de fim", fim != null and fim.get_script() != null and String(fim.get_script().resource_path).contains("fim.gd"))
			_avancar(7, 0.6)

func _estagio_fim_colina() -> void:
	var fim := _cena_atual()
	if fim == null:
		return
	if _etapa == 0:
		var rot := _achar_por_texto(fim, "VITÓRIA")
		_ok("colina: fim mostra VITÓRIA", rot != null)
		_ok("colina: fim mostra XP ganho +100", _achar_por_texto(fim, "XP ganho: +100") != null)
		_ok("colina: fim mostra patente Recruta (100/300 XP)", _achar_por_texto(fim, "Recruta (100/300 XP)") != null)
		_ok("colina: fim mostra segurar a colina 60 s", _achar_por_texto(fim, "segurou a colina por 60 s") != null)
		_ok("colina: XP persistido (100)", jogo.xp == 100)
		_foto("fim-xp-colina")
		var menu := _achar_por_texto(fim, "MENU PRINCIPAL") as Button
		if menu == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_moedas_antes = jogo.moedas
		_clicar(menu)
		_etapa = 1
		_estagio_espera = 1.2
	elif _etapa == 1:
		# Confere se a navegação aconteceu; se a cena ainda for o
		# fim, clica de novo (o clique pode se perder se o botão
		# ainda estava sendo montado).
		var cena := _cena_atual()
		if cena != null and cena.get_script() != null and String(cena.get_script().resource_path).contains("menu.gd"):
			_avancar(8, 0.5)
			return
		var menu2 := _achar_por_texto(cena, "MENU PRINCIPAL") as Button
		if menu2 == null:
			print("[TESTE] diagnostico: cena atual = %s" % (String(cena.get_script().resource_path) if cena != null and cena.get_script() != null else "sem script"))
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(menu2)
		_etapa = 2
		_estagio_espera = 1.5
	elif _etapa == 2:
		var cena2 := _cena_atual()
		if cena2 != null and cena2.get_script() != null and String(cena2.get_script().resource_path).contains("menu.gd"):
			_avancar(8, 0.5)
			return
		print("[TESTE] diagnostico: MENU PRINCIPAL não navegou; cena = %s" % (String(cena2.get_script().resource_path) if cena2 != null and cena2.get_script() != null else "sem script"))
		_estagio = -1
		_resumo = _finalizar()

func _estagio_patente_vitoria() -> void:
	var menu := _cena_atual()
	if menu == null:
		return
	# Patente no menu depois da vitória na colina.
	var patente := _achar_por_nome(menu, "RotuloPatente") as Label
	_ok("patente: menu mostra Recruta (100/300 XP)", patente != null and patente.text.contains("100/300"))
	# Força XP perto do limite e vence uma batalha rápida para
	# subir de patente (290 + 100 = 390 → Soldado, +100 moedas).
	jogo.xp = 290
	var jogar := _achar_por_texto(menu, "JOGAR") as Button
	if jogar == null:
		_estagio = -1
		_resumo = _finalizar()
		return
	_clicar(jogar)
	_avancar(9, 0.8)

func _estagio_fim_patente() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		# Tela de modos (após JOGAR): abre a Batalha Rápida.
		var rapida := _achar_por_texto(cena, "BATALHA RÁPIDA") as Button
		if rapida == null:
			return
		_clicar(rapida)
		_etapa = 1
		_estagio_espera = 1.2
	elif _etapa == 1:
		var bat = cena
		if bat == null or not bat.pronto:
			return
		# Mata a base inimiga direto para vencer de imediato.
		var base_ini = bat.base_principal(1)
		_ok("patente: batalha rápida carregou", base_ini != null)
		if base_ini != null:
			base_ini.sofrer_dano(10000.0)
		_etapa = 2
		_estagio_espera = 1.5
	elif _etapa == 2:
		var fim := _cena_atual()
		if fim == null or fim.get_script() == null or not String(fim.get_script().resource_path).contains("fim.gd"):
			return
		_ok("patente: fim mostra XP ganho +100", _achar_por_texto(fim, "XP ganho: +100") != null)
		_ok("patente: fim mostra Nova patente Soldado", _achar_por_texto(fim, "Nova patente: Soldado! +100 moedas") != null)
		_ok("patente: XP total 390 (290+100)", jogo.xp == 390)
		_ok("patente: +100 moedas de subida de patente (vitória 100 + patente 100)", jogo.moedas >= _moedas_antes + 200)
		_foto("fim-patente-soldado")
		var menu := _achar_por_texto(fim, "MENU PRINCIPAL") as Button
		if menu == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(menu)
		_partidas_antes = jogo.estatisticas["partidas"]
		_avancar(10, 0.8)

func _estagio_treino() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		var jogar := _achar_por_texto(cena, "JOGAR") as Button
		if jogar == null:
			return
		_clicar(jogar)
		_etapa = 1
		_estagio_espera = 0.8
	elif _etapa == 1:
		var treino := _achar_por_texto(cena, "TREINO") as Button
		if treino == null:
			return
		_clicar(treino)
		_etapa = 2
		_estagio_espera = 1.2
	elif _etapa == 2:
		var bat = cena
		if bat == null or not bat.pronto:
			return
		_ok("treino: modo treino", jogo.modo == "treino")
		_ok("treino: sem nave inimiga", bat.nave_inimiga == null)
		_ok("treino: base do jogador invulnerável", bat.base_principal(0).invulneravel)
		var painel := _achar_por_nome(bat, "PainelTreino")
		_ok("treino: painel do treino existe", painel != null)
		_foto("treino-painel")
		# Energia infinita: gasta até 10 e ela volta ao máximo.
		jogo.energia = 10.0
		_etapa = 3
		_estagio_espera = 1.0
	elif _etapa == 3:
		_ok("treino: energia voltou ao máximo (infinita)", jogo.energia >= jogo.energia_max() - 1.0)
		var bat = cena
		# Sem cooldown: duas tropas seguidas com 0,3 s de intervalo.
		bat.invocar_tropa(0)
		_estagio_espera = 0.3
		_etapa = 4
	elif _etapa == 4:
		var bat = cena
		bat.invocar_tropa(0)
		var n := 0
		for t in bat.tropas:
			if is_instance_valid(t) and t.dono == 0:
				n += 1
		_ok("treino: 2 tropas sem cooldown (energia não foi gasta)", n >= 2)
		# Invoca inimigos de teste: soldado e o Destruidor.
		bat.invocar_inimigo_teste("soldado")
		_etapa = 5
		_estagio_espera = 0.5
	elif _etapa == 5:
		var bat = cena
		var inimigos := 0
		for u in bat.inimigos_teste:
			if is_instance_valid(u):
				inimigos += 1
		_ok("treino: inimigo de teste (soldado) invocado", inimigos >= 1)
		var combo := _achar_por_nome(bat, "ComboTreino") as OptionButton
		if combo != null:
			combo.selected = combo.item_count - 1 # Destruidor (chefe)
		var invocar := _achar_por_nome(bat, "BotaoInvocarTeste") as Button
		if invocar == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(invocar)
		_etapa = 6
		_estagio_espera = 0.8
	elif _etapa == 6:
		var bat = cena
		var chefe_teste := false
		for u in bat.inimigos_teste:
			if is_instance_valid(u) and u.get("e_chefe") == true:
				chefe_teste = true
		_ok("treino: Destruidor de teste invocado", chefe_teste)
		_foto("treino-chefe")
		var reset := _achar_por_nome(bat, "BotaoResetTreino") as Button
		if reset == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(reset)
		_etapa = 7
		_estagio_espera = 0.8
	elif _etapa == 7:
		var bat = cena
		var restam := 0
		for u in bat.inimigos_teste:
			if is_instance_valid(u):
				restam += 1
		_ok("treino: reset tirou os inimigos de teste", restam == 0)
		var sai := _achar_por_nome(bat, "BotaoSairTreino") as Button
		if sai == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(sai)
		_etapa = 8
		_estagio_espera = 0.8
	elif _etapa == 8:
		var menu := _cena_atual()
		_ok("treino: sair voltou ao menu", menu != null and menu.get_script() != null and String(menu.get_script().resource_path).contains("menu.gd"))
		_ok("treino: não contou estatísticas (partidas igual)", jogo.estatisticas["partidas"] == _partidas_antes)
		_ok("treino: sem moedas/XP de treino (XP ainda 390)", jogo.xp == 390)
		_avancar(11, 0.8)

func _estagio_sobrevivencia_rainha() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		var jogar := _achar_por_texto(cena, "JOGAR") as Button
		if jogar == null:
			return
		_clicar(jogar)
		_etapa = 1
		_estagio_espera = 0.8
	elif _etapa == 1:
		var sob := _achar_por_texto(cena, "SOBREVIVÊNCIA") as Button
		if sob == null:
			return
		_clicar(sob)
		_etapa = 2
		_estagio_espera = 1.2
	elif _etapa == 2:
		var bat = cena
		if bat == null or not bat.pronto:
			return
		# Modo infinito (para a onda 15 não encerrar a partida) e
		# pula o preparo de 10 s, forçando a onda 15 (Rainha).
		jogo.sobrevivencia_infinita = true
		bat.tempo_preparo = 0.1
		bat._iniciar_onda(15)
		_etapa = 3
		_estagio_espera = 1.5
	elif _etapa == 3:
		var bat = cena
		var c = bat.chefe
		_ok("rainha: chefe da onda 15 existe", c != null and is_instance_valid(c))
		if c != null and is_instance_valid(c):
			_ok("rainha: nome Rainha da Colmeia", c.chefe_nome == "Rainha da Colmeia")
			_ok("rainha: HP 600", c.hp_max == 600.0)
			_ok("rainha: rápida (vel 14)", c.velocidade == 14.0)
			_ok("rainha: invoca 3 drones a cada 15 s", c.invocar_qtd == 3 and c.invocar_intervalo == 15.0)
			var rot := _achar_por_nome(bat, "RotuloChefe") as Label
			_ok("rainha: barra mostra o nome dela", rot != null and rot.text.contains("RAINHA"))
		# Foto com o chefe visível: aproxima a nave e traz o chefe
		# para perto (ele nasce em x=68, fora da câmera).
		bat.nave_jogador.global_position = Vector3(50, Terreno.altura(50, 0) + 7.0, 0)
		if c != null and is_instance_valid(c):
			c.global_position = Vector3(58, Terreno.altura(58, 0) + 7.0, 0)
		_etapa = 4
		_estagio_espera = 1.5
	elif _etapa == 4:
		_foto("rainha-onda-15")
		var bat = cena
		var c = bat.chefe
		# Mata a Rainha para fechar a onda.
		if c != null and is_instance_valid(c):
			c.sofrer_dano(100000.0)
		_etapa = 5
		_estagio_espera = 1.0
	elif _etapa == 5:
		var bat = cena
		for t in bat.tropas.duplicate():
			if is_instance_valid(t) and t.dono == 1:
				t.sofrer_dano(100000.0)
		bat._fila_onda.clear()
		_etapa = 6
		_estagio_espera = 2.5
	elif _etapa == 6:
		_ok("rainha: conquista Caçador da Rainha desbloqueada", jogo.conquistas_desbloqueadas.has("cacador_rainha"))
		_ok("rainha: +50 moedas da conquista", jogo.moedas >= _moedas_antes + 250)
		_avancar(12, 0.5)

func _estagio_sobrevivencia_tita() -> void:
	var bat = _batalha_atual()
	if bat == null or not bat.pronto:
		return
	if _etapa == 0:
		# Força a onda 20 (Titã) direto.
		bat._iniciar_onda(20)
		_etapa = 1
		_estagio_espera = 1.5
	elif _etapa == 1:
		var c = bat.chefe
		_ok("tita: chefe da onda 20 existe", c != null and is_instance_valid(c))
		if c != null and is_instance_valid(c):
			_ok("tita: nome Titã de Aço", c.chefe_nome == "Titã de Aço")
			_ok("tita: HP 1200", c.hp_max == 1200.0)
			_ok("tita: lento (vel 6) e dano 40", c.velocidade == 6.0 and c.dano == 40.0)
			_ok("tita: resistente a míssil", c.resistente_missil)
			var rot := _achar_por_nome(bat, "RotuloChefe") as Label
			_ok("tita: barra mostra o nome dele", rot != null and rot.text.contains("TITÃ"))
		# Foto com o chefe visível: aproxima a nave e traz o chefe
		# para perto (ele nasce em x=68 e fica parado atirando).
		bat.nave_jogador.global_position = Vector3(45, Terreno.altura(45, 0) + 7.0, 0)
		if c != null and is_instance_valid(c):
			c.global_position = Vector3(58, Terreno.altura(58, 0) + 7.0, 0)
		_etapa = 2
		_estagio_espera = 1.5
	elif _etapa == 2:
		_foto("tita-onda-20")
		var c = bat.chefe
		# Míssil de 60 de dano no Titã: metade (30).
		if c != null and is_instance_valid(c):
			var hp0 = c.hp
			var p := Projetil.new()
			p.e_missil = true
			p.dano = 60.0
			p.alvo = c
			p.fonte = bat.base_principal(0)
			p.velocidade = 42.0
			bat.add_child(p)
			p.global_position = c.global_position + Vector3(-15, 0, 0)
			_t0 = hp0
		_etapa = 3
		_estagio_espera = 2.0
	elif _etapa == 3:
		var c = bat.chefe
		if c != null and is_instance_valid(c):
			var dano = _t0 - c.hp
			_ok("tita: míssil deu metade do dano (60→30, foi %.0f)" % dano, absf(dano - 30.0) < 5.0)
		# Ciclo: Destruidor 25, Rainha 30, Titã 35.
		_ok("chefes: ciclo 25=Destruidor", bat._tipo_chefe_onda(25) == "destruidor")
		_ok("chefes: ciclo 30=Rainha", bat._tipo_chefe_onda(30) == "rainha")
		_ok("chefes: ciclo 35=Titã", bat._tipo_chefe_onda(35) == "tita")
		# Mata o Titã e a escolta para fechar a onda.
		if c != null and is_instance_valid(c):
			c.sofrer_dano(100000.0)
		for t in bat.tropas.duplicate():
			if is_instance_valid(t) and t.dono == 1:
				t.sofrer_dano(100000.0)
		bat._fila_onda.clear()
		_etapa = 4
		_estagio_espera = 2.5
	elif _etapa == 4:
		_ok("tita: conquista Destruidor de Titãs desbloqueada", jogo.conquistas_desbloqueadas.has("destruidor_titas"))
		_ok("chefes: total de conquistas agora é 13 (v9: +Campeão do Torneio)", Dados.ORDEM_CONQUISTAS.size() == 13)
		bat.sair_para_menu()
		_avancar(13, 0.8)

func _estagio_minimapa() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		var jogar := _achar_por_texto(cena, "JOGAR") as Button
		if jogar == null:
			return
		_clicar(jogar)
		_etapa = 1
		_estagio_espera = 0.8
	elif _etapa == 1:
		var rapida := _achar_por_texto(cena, "BATALHA RÁPIDA") as Button
		if rapida == null:
			return
		_clicar(rapida)
		_etapa = 2
		_estagio_espera = 1.2
	elif _etapa == 2:
		var bat = cena
		if bat == null or not bat.pronto:
			return
		# Centraliza a nave e espera a câmera se assentar.
		bat.nave_jogador.global_position = Vector3(0, Terreno.altura(0, 0) + 7.0, 0)
		_tropas_antes = bat.tropas.size()
		_energia_antes = jogo.energia
		_etapa = 3
		_estagio_espera = 2.0
	elif _etapa == 3:
		var bat = cena
		_cam_x_antes = bat.camera.global_position.x
		_ok("minimapa: câmera assentada no centro (|x|<5)", absf(_cam_x_antes) < 5.0)
		var hud = bat.hud
		var mini: Control = hud.get("_minimapa") as Control
		_ok("minimapa: controle do mini-mapa existe", mini != null)
		if mini == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		# Clica no mini-mapa no ponto que corresponde a x=+60 no mundo.
		var r := mini.get_global_rect()
		var ponto := r.position + Vector2(r.size.x * 0.875, r.size.y * 0.5)
		_clicar_ponto(ponto)
		_etapa = 4
		_estagio_espera = 1.2
	elif _etapa == 4:
		var bat = cena
		var cam_x = bat.camera.global_position.x
		_ok("minimapa: câmera moveu para o ponto clicado (x=%.0f > 20)" % cam_x, cam_x > 20.0)
		_ok("minimapa: foco da câmera ativo", bat._camera_foco_ativo)
		_ok("minimapa: clique não lançou tropa", bat.tropas.size() <= _tropas_antes + 1)
		_ok("minimapa: clique não gastou energia", absf(jogo.energia - _energia_antes) < 20.0)
		_foto("minimapa-clique")
		bat.sair_para_menu()
		_avancar(14, 0.8)

func _estagio_regressao() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		var jogar := _achar_por_texto(cena, "JOGAR") as Button
		if jogar == null:
			return
		_clicar(jogar)
		_etapa = 1
		_estagio_espera = 0.8
	elif _etapa == 1:
		# Versus (v7): abre e tem os dois jogadores.
		var versus := _achar_por_texto(cena, "VERSUS  —  2 JOGADORES") as Button
		if versus == null:
			return
		_clicar(versus)
		_etapa = 2
		_estagio_espera = 1.2
	elif _etapa == 2:
		var bat = cena
		if bat == null or not bat.pronto:
			return
		_ok("regressao: versus tem P1 e P2", bat.nave_jogador != null and bat.nave_jogador2 != null)
		_ok("regressao: versus mapa1", jogo.mapa_id == "mapa1")
		bat.sair_para_menu()
		_etapa = 3
		_estagio_espera = 0.8
	elif _etapa == 3:
		# Campanha Mapa 1 (v7): história aparece e pode pular.
		var jogar := _achar_por_texto(cena, "JOGAR") as Button
		if jogar == null:
			return
		_clicar(jogar)
		_etapa = 4
		_estagio_espera = 0.8
	elif _etapa == 4:
		var campanha := _achar_por_texto(cena, "CAMPANHA  —  MAPA 1") as Button
		if campanha == null:
			return
		_clicar(campanha)
		_etapa = 5
		_estagio_espera = 1.0
	elif _etapa == 5:
		var hist := _achar_por_texto(cena, "PULAR") as Button
		_ok("regressao: história da campanha aparece", hist != null)
		if hist == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(hist)
		_etapa = 6
		_estagio_espera = 1.2
	elif _etapa == 6:
		var bat = cena
		if bat == null or not bat.pronto:
			return
		_ok("regressao: campanha mapa1 carregou", jogo.modo == "campanha")
		# Opções (v7): abre do menu. Sai da batalha e testa a loja.
		bat.sair_para_menu()
		_avancar(15, 0.8)

func _estagio_loja() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		var loja := _achar_por_texto(cena, "LOJA") as Button
		if loja == null:
			return
		_clicar(loja)
		_etapa = 1
		_estagio_espera = 0.8
	elif _etapa == 1:
		var soldados := _achar_por_texto(cena, "SOLDADOS") as Button
		if soldados == null:
			return
		_clicar(soldados)
		_etapa = 2
		_estagio_espera = 0.8
	elif _etapa == 2:
		_ok("regressao: loja abre com Bombardeiro (v7)", _achar_por_texto(cena, "BOMBARDEIRO") != null)
		_ok("regressao: loja tem Caça (v7)", _achar_por_texto(cena, "CAÇA") != null)
		var melhorias := _achar_por_texto(cena, "MELHORIAS") as Button
		if melhorias == null:
			return
		_clicar(melhorias)
		_etapa = 3
		_estagio_espera = 0.8
	elif _etapa == 3:
		_ok("regressao: loja tem aba MELHORIAS (v6)", _achar_por_texto(cena, "BLINDAGEM") != null)
		var voltar := _achar_por_texto(cena, "VOLTAR") as Button
		if voltar == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(voltar)
		_etapa = 4
		_estagio_espera = 0.8
	elif _etapa == 4:
		var opcoes := _achar_por_texto(cena, "OPÇÕES") as Button
		if opcoes == null:
			return
		_clicar(opcoes)
		_etapa = 5
		_estagio_espera = 0.8
	elif _etapa == 5:
		_ok("regressao: opções abrem com remap (v7)", _achar_por_texto(cena, "Volume da música") != null)
		var voltar := _achar_por_texto(cena, "VOLTAR") as Button
		if voltar == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(voltar)
		_avancar(16, 0.8)

func _estagio_fim_regressao() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	# Checagem final: progresso persistido (XP 690 = 390 da patente
	# + 150 da Rainha + 150 do Titã; patente Soldado).
	var patente := _achar_por_nome(cena, "RotuloPatente") as Label
	_ok("regressao: menu final mostra Soldado (690/700 XP)", patente != null and patente.text.contains("Soldado") and patente.text.contains("690/700"))
	_foto("menu-patente-soldado")
	_estagio = -1
	_resumo = _finalizar()

func _finalizar() -> String:
	var duracao := Time.get_ticks_msec() / 1000.0 - _modo_inicio
	print("[RESULTADO] %d PASS, %d FAIL, %d fotos, %.0fs" % [_pass, _fail, _fotos, duracao])
	for l in _log:
		print(l)
	quit()
	return "[RESULTADO] %d PASS, %d FAIL" % [_pass, _fail]
