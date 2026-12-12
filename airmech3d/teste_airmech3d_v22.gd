## Teste automatizado do AirMech 3D v22 (Godot 4.6, headless Xvfb).
## Cobertura: correções pedidas pelo Edlu jogando — nave voando de
## frente (não de costas) nos dois sentidos, mech andando, P2, e
## renascimento com contagem visível de 5 segundos em batalha,
## sobrevivência, defesa, bandeira e versus (P1 e P2) + IA —
## e os cinco eixos de melhoria: sensação de impacto, história
## mais rica, editor mais fácil, missões/desafios e treino mais
## completo + regressão (loja, Boss Rush, pausa, fim).
## Uso: xvfb-run -a Godot --path . --resolution 1152x648 -s
##   res://teste_airmech3d_v22.gd -- --res=1152x648
## Saída: [RESULTADO] e prints *-v22.png em workspace/airmech3d-prints/.
extends SceneTree

var _fotos := 0
var _log: Array[String] = []
var _pass := 0
var _fail := 0
var _pasta_prints := "/home/hatch/workspace/airmech3d-prints"
var _estagio := -1
var _etapa := 0
var _espera := 0.0
var _clique_pendente := Vector2(-1, -1)
var _clique_alvo: Control = null
var _clique_fase := 0
var _resumo := ""
var jogo: Node = null
var sons: Node = null
var _tempo_autoload := 0.0
var _inicio_msec := 0
var _so_editor := false
var _largura := 1152
var _altura := 648

func _initialize() -> void:
	_inicio_msec = Time.get_ticks_msec()
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--res="):
			var partes := String(a).trim_prefix("--res=").split("x")
			_largura = int(partes[0])
			_altura = int(partes[1])
		if String(a) == "--so-editor":
			_so_editor = true
	root.size = Vector2i(_largura, _altura)
	Engine.time_scale = 1.8
	DirAccess.remove_absolute("user://airmech3d_config.cfg")
	DirAccess.remove_absolute("user://airmech3d_config.cfg.bak")
	DirAccess.remove_absolute("user://airmech3d_save.txt")
	var dir_backups := DirAccess.open("user://backups")
	if dir_backups != null:
		for nome_backup in dir_backups.get_files():
			DirAccess.remove_absolute("user://backups/" + nome_backup)
	_estagio = 0
	print("[TESTE] v22 iniciado (config zerada, res=%dx%d)" % [_largura, _altura])

func _process(delta: float) -> bool:
	if _estagio == -1:
		return false
	var tempo_total := (Time.get_ticks_msec() - _inicio_msec) / 1000.0
	if tempo_total > 600.0:
		_ok("vigia: teste terminou dentro do tempo (estágio %d etapa %d)" % [_estagio, _etapa], false)
		_foto("travado")
		_estagio = -1
		_resumo = _finalizar()
		return false
	if _clique_pendente.x >= 0.0:
		if _clique_alvo != null and is_instance_valid(_clique_alvo):
			_clique_pendente = root.get_final_transform() * _clique_alvo.get_global_rect().get_center()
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
	if _espera > 0.0:
		_espera -= delta
		return false
	if _estagio == 0:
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
		var mapas: Array[String] = ["mapa1", "mapa2", "mapa3", "mapa4", "mapa5", "mapa6", "mapa7", "mapa8", "mapa9"]
		jogo.mapas_desbloqueados = mapas
		jogo.moedas = 30000
		jogo.xp = 350
		jogo.mapa_id = "mapa1"
		jogo.qualidade = 1
		jogo.aplicar_qualidade()
		var tropas: Array[String] = ["soldado", "tanque", "artilharia", "atirador", "medico"]
		jogo.tropas_possuidas = tropas
		var deck: Array[String] = ["soldado", "tanque", "artilharia"]
		jogo.deck = deck
		var skins: Array[String] = ["padrao"]
		jogo.skins_possuidas = skins
		jogo.skin_equipada = "padrao"
		var naves: Array[String] = ["falcao", "condor"]
		jogo.naves_possuidas = naves
		jogo.nave_equipada = "falcao"
		var conquistas: Array[String] = ["primeira_vitoria", "explorador", "magnata", "conquistador", "sobrevivente", "cacador_chefes", "campeao_torneio", "cacador_lendario"]
		jogo.conquistas_desbloqueadas = conquistas
		jogo.salvar_config()
		_ok("viewport real %dx%d" % [_largura, _altura], root.size == Vector2i(_largura, _altura))
		_ok("dados: 13 naves / 19 tropas / 9 mapas / 17 skins / 22 conquistas / 7 chefes", Dados.ORDEM_NAVES.size() == 13 and Dados.ORDEM_TODAS_TROPAS.size() == 19 and Dados.ORDEM_MAPAS.size() == 9 and Dados.ORDEM_SKINS.size() == 17 and Dados.ORDEM_CONQUISTAS.size() == 22 and Dados.ORDEM_CHEFES.size() == 7)
		# Missões/desafios (eixo 4): recompensas revisadas.
		_ok("missões: diárias 60/90/90", int(Dados.MISSOES["vencer_batalha"]["recompensa"]) == 60 and int(Dados.MISSOES["capturar_neutras"]["recompensa"]) == 90 and int(Dados.MISSOES["onda5"]["recompensa"]) == 90)
		_ok("desafios: semanais 250-350", int(Dados.DESAFIOS_SEMANAIS["vencer_dificil"]["recompensa"]) == 350 and int(Dados.DESAFIOS_SEMANAIS["capturar_neutras_total"]["recompensa"]) == 250)
		_ok("capítulos: recompensa cresce (130→220 / 45→90)", Dados.recompensa_missao(1, true) == 130 and Dados.recompensa_missao(10, true) == 220 and Dados.recompensa_missao(1, false) == 45 and Dados.recompensa_missao(10, false) == 90)
		# História (eixo 2): diálogos expandidos, estrutura igual.
		var falas_ok := true
		for id in Dados.ORDEM_MAPAS:
			if Array(Dados.HISTORIA.get(id, [])).size() < 3:
				falas_ok = false
		_ok("história: 9 mapas com 3+ falas e final com 4", falas_ok and Dados.HISTORIA_FINAL.size() == 4 and Dados.MISSOES_HISTORIA.size() == 10)
		var menu = load("res://menu.tscn").instantiate()
		root.add_child(menu)
		current_scene = menu
		_estagio = 9 if _so_editor else 1
		_espera = 0.8
		return false
	match _estagio:
		1:
			_estagio_menu()
		2:
			_estagio_orientacao_impacto()
		3:
			_estagio_renascimento_batalha()
		4:
			_estagio_renascimento_modo("SOBREVIVÊNCIA  —  10 ONDAS", "sobrevivencia", 5)
		5:
			_estagio_renascimento_modo("DEFESA DA BASE  —  ONDAS", "defesa", 6)
		6:
			_estagio_renascimento_modo("CAPTURA A BANDEIRA", "bandeira", 7)
		7:
			_estagio_versus()
		8:
			_estagio_historia()
		9:
			_estagio_editor()
		10:
			_estagio_treino()
		11:
			_estagio_regressao()
		12:
			_estagio_fim()
		_:
			return false
	return false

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
	_clique_alvo = c
	_clique_pendente = root.get_final_transform() * c.get_global_rect().get_center()
	_clique_fase = 0

func _clicar_ponto(p: Vector2) -> void:
	_clique_alvo = null
	_clique_pendente = root.get_final_transform() * p
	_clique_fase = 0

func _achar_nome(raiz: Node, nome: String) -> Node:
	if raiz == null:
		return null
	if raiz.name == nome:
		return raiz
	for f in raiz.get_children():
		var r := _achar_nome(f, nome)
		if r != null:
			return r
	return null

func _botao_texto(raiz: Node, texto: String) -> Button:
	if raiz == null:
		return null
	if raiz is Button and String((raiz as Button).text).contains(texto):
		return raiz as Button
	for f in raiz.get_children():
		var r := _botao_texto(f, texto)
		if r != null:
			return r
	return null

func _rotulo_texto(raiz: Node, texto: String) -> Label:
	if raiz == null:
		return null
	if raiz is Label and String((raiz as Label).text).contains(texto):
		return raiz as Label
	for f in raiz.get_children():
		var r := _rotulo_texto(f, texto)
		if r != null:
			return r
	return null

func _botoes(raiz: Node, lista: Array) -> void:
	if raiz == null:
		return
	if raiz is Button:
		lista.append(raiz)
	for f in raiz.get_children():
		_botoes(f, lista)

func _cena() -> Node:
	return current_scene

func _script() -> String:
	var cena := _cena()
	if cena == null or cena.get_script() == null:
		return ""
	return String(cena.get_script().resource_path)

func _bat() -> Node:
	return _cena() if _script().contains("batalha.gd") else null

func _foto(nome: String) -> void:
	if jogo != null:
		jogo._fila_avisos.clear()
		jogo._aviso_tempo = 0.0
		if jogo._aviso_no != null and is_instance_valid(jogo._aviso_no):
			jogo._aviso_no.visible = false
	_fotos += 1
	await RenderingServer.frame_post_draw
	var tex := root.get_texture()
	if tex == null:
		print("[TESTE] foto pulada (sem renderização): " + nome)
		return
	var img := tex.get_image()
	if img == null or img.get_width() <= 0:
		print("[TESTE] foto pulada (imagem vazia): " + nome)
		return
	DirAccess.make_dir_recursive_absolute(_pasta_prints)
	var caminho := "%s/%s-%dx%d-v22.png" % [_pasta_prints, nome, img.get_width(), img.get_height()]
	if img.save_png(caminho) == OK:
		print("[FOTO] " + caminho)

func _avancar(novo: int, espera := 0.6) -> void:
	_estagio = novo
	_etapa = 0
	_espera = espera

func _clicar_texto(texto: String) -> bool:
	var b := _botao_texto(_cena(), texto)
	if b == null:
		return false
	_clicar(b)
	return true

func _todos_dentro(lista: Array) -> bool:
	for b in lista:
		var r := (b as Control).get_global_rect()
		if r.position.x < -2.0 or r.position.y < -2.0 or r.position.x + r.size.x > float(_largura) + 2.0 or r.position.y + r.size.y > float(_altura) + 2.0:
			print("[TESTE] fora da tela: %s rect=%s" % [String((b as Button).text), str(r)])
			return false
	return true

## Direção do bico do modelo (nave ou mech): o modelo tem o bico
## em -Z local; x > 0 = bico para a direita, x < 0 = esquerda.
func _bico_x(nave: Node, mech := false) -> float:
	if nave == null or not is_instance_valid(nave):
		return 0.0
	var visual: Node3D = nave._visual_mech if mech else nave._visual
	if visual == null:
		return 0.0
	return (visual.global_transform.basis * Vector3(0, 0, -1)).x

func _vivo(n: Node) -> bool:
	return n != null and is_instance_valid(n)

func _blindar(n: Node) -> void:
	# Vida alta durante as etapas de orientação: a IA não pode
	# matar o jogador no meio da medição do bico.
	if _vivo(n):
		n.hp_max = 99999.0
		n.hp = 99999.0

func _soltar_teclas() -> void:
	for acao in ["mover_direita", "mover_esquerda", "mover_cima", "mover_baixo", "p2_direita", "p2_esquerda"]:
		Input.action_release(acao)

func _sair_batalha_para_menu() -> void:
	# Pressupõe pausa aberta ou abre; usado via etapas próprias.
	_clicar_texto("PAUSA")

## --- Menu: rodapé v22 + barras de missões/desafio ---
func _estagio_menu() -> void:
	match _etapa:
		0:
			_ok("menu: rodapé v22", _rotulo_texto(_cena(), "v22") != null)
			_ok("menu: barras das missões diárias", _achar_nome(_cena(), "BarraMissao_vencer_batalha") != null and _achar_nome(_cena(), "BarraMissao_onda5") != null)
			_ok("menu: barra + descrição do desafio semanal", _achar_nome(_cena(), "BarraDesafioSemanalV22") != null and _achar_nome(_cena(), "DescricaoDesafioV22") != null)
			_ok("menu: aviso de renovação das missões", _rotulo_texto(_cena(), "RENOVAM AMANHÃ") != null)
			var lista: Array = []
			_botoes(_cena(), lista)
			_ok("menu: botões dentro da tela", _todos_dentro(lista))
			_foto("menu")
			_clicar_texto("JOGAR")
			_etapa = 1
			_espera = 0.7
		1:
			_ok("modos: painel de novidades v22", _rotulo_texto(_cena(), "V22 — CORREÇÕES") != null)
			var lista: Array = []
			_botoes(_cena(), lista)
			_ok("modos: botões dentro da tela", _todos_dentro(lista))
			_clicar_texto("BATALHA RÁPIDA  —  MAPA 1")
			_etapa = 2
			_espera = 1.4
		2:
			_ok("batalha: entrou na rápida mapa 1", _bat() != null)
			_clicar_ponto(Vector2(_largura * 0.5, _altura * 0.42))
			_avancar(2, 1.0)

## --- Correção 1 (orientação) + eixo 1 (impacto) ---
func _estagio_orientacao_impacto() -> void:
	var bat = _bat()
	match _etapa:
		0:
			if bat != null:
				_blindar(bat.nave_jogador)
			# Nasce olhando para o inimigo (+X) e voa para a direita.
			_ok("orientação: P1 nasce com o bico para a direita", bat != null and _bico_x(bat.nave_jogador) > 0.7)
			_ok("orientação: IA nasce com o bico para a esquerda", bat != null and bat.nave_inimiga != null and _bico_x(bat.nave_inimiga) < -0.7)
			Input.action_press("mover_direita")
			_etapa = 1
			_espera = 1.2
		1:
			_ok("orientação: voando p/ direita, bico p/ direita (x=%.2f)" % _bico_x(bat.nave_jogador), bat != null and _bico_x(bat.nave_jogador) > 0.7 and bat.nave_jogador.global_position.x > -52.0)
			if bat != null:
				bat._zoom_atual = 0.45
			_foto("nave-voando-direita")
			Input.action_release("mover_direita")
			Input.action_press("mover_esquerda")
			_etapa = 2
			_espera = 1.4
		2:
			_ok("orientação: voando p/ esquerda, bico p/ esquerda (x=%.2f)" % _bico_x(bat.nave_jogador), bat != null and _bico_x(bat.nave_jogador) < -0.7)
			if bat != null:
				bat._zoom_atual = 0.45
			_foto("nave-voando-esquerda")
			_soltar_teclas()
			# Mech andando nos dois sentidos.
			if bat != null and bat.nave_jogador != null:
				bat.nave_jogador.global_position = Vector3(-20, 8, 0)
				bat.nave_jogador.velocity = Vector3.ZERO
				bat.nave_jogador.alternar_modo()
			_etapa = 3
			_espera = 1.0
		3:
			Input.action_press("mover_direita")
			_etapa = 4
			_espera = 1.2
		4:
			_ok("orientação: mech andando p/ direita, bico p/ direita (x=%.2f)" % _bico_x(bat.nave_jogador, true), bat != null and _vivo(bat.nave_jogador) and bat.nave_jogador.e_mech() and _bico_x(bat.nave_jogador, true) > 0.7)
			if bat != null:
				bat._zoom_atual = 0.45
			_foto("mech-andando-direita")
			Input.action_release("mover_direita")
			Input.action_press("mover_esquerda")
			_etapa = 5
			_espera = 1.4
		5:
			_ok("orientação: mech andando p/ esquerda, bico p/ esquerda (x=%.2f)" % _bico_x(bat.nave_jogador, true), bat != null and _bico_x(bat.nave_jogador, true) < -0.7)
			_soltar_teclas()
			if bat != null and bat.nave_jogador != null:
				bat.nave_jogador.alternar_modo()
			_etapa = 6
			_espera = 1.0
		6:
			# Impacto: dano no jogador pisca a tela e dá baque.
			if bat != null and _vivo(bat.nave_jogador):
				bat.nave_jogador.hp_max = 300.0
				bat.nave_jogador.hp = 300.0
				bat.nave_jogador.sofrer_dano(12.0)
			_etapa = 7
			_espera = 0.25
		7:
			var vinheta := _achar_nome(_cena(), "VinhetaDanoV22") as Control
			_ok("impacto: vinheta de dano visível", vinheta != null and vinheta.visible and vinheta.modulate.a > 0.05)
			_ok("impacto: baque grave tocou", sons.historico_tocados.has("baque"))
			_foto("impacto-dano")
			# Tropa pesada morrendo = explosão grande.
			if bat != null:
				var t = load("res://tropa.gd").new()
				t.dono = 1
				t.tipo = "tanque_pesado"
				bat.add_child(t)
				t.global_position = Vector3(-10, 2, 0)
				bat.tropas.append(t)
				t.sofrer_dano(99999.0)
			_etapa = 8
			_espera = 0.4
		8:
			_ok("impacto: tropa pesada usa explosão grande", sons.historico_tocados.has("explosao_grande"))
			_avancar(3, 0.3)

## --- Correção 2: renascimento na batalha normal (+ IA) ---
func _estagio_renascimento_batalha() -> void:
	var bat = _bat()
	match _etapa:
		0:
			if bat != null and bat.nave_jogador != null:
				bat.nave_jogador.global_position = Vector3(0, 10, 0)
				bat.nave_jogador.velocity = Vector3.ZERO
				bat.nave_jogador.sofrer_dano(99999.0)
			_etapa = 1
			_espera = 0.5
		1:
			var rot := _achar_nome(_cena(), "RotuloRenascimentoV22") as Label
			_ok("renascimento: contagem visível (\"%s\")" % (rot.text if rot != null else "?"), rot != null and rot.visible and rot.text.contains("RENASCENDO EM"))
			_ok("renascimento: contagem começa em 5/4", rot != null and (rot.text.contains("EM 5") or rot.text.contains("EM 4")))
			_ok("renascimento: bipe da contagem tocou", sons.historico_tocados.has("contagem"))
			_foto("contagem-renascimento")
			_etapa = 2
			_espera = 5.6
		2:
			_ok("renascimento: P1 voltou na base (x=%.1f)" % (bat.nave_jogador.global_position.x if bat != null and bat.nave_jogador != null and is_instance_valid(bat.nave_jogador) else 999.0), bat != null and bat.nave_jogador != null and is_instance_valid(bat.nave_jogador) and bat.nave_jogador.global_position.x < -48.0)
			_ok("renascimento: P1 com vida cheia e bico p/ direita", bat != null and bat.nave_jogador != null and is_instance_valid(bat.nave_jogador) and bat.nave_jogador.hp >= bat.nave_jogador.hp_max - 0.1 and _bico_x(bat.nave_jogador) > 0.7)
			_ok("renascimento: som de renascer tocou", sons.historico_tocados.has("renascer"))
			_foto("renascido-na-base")
			# Comandante inimigo também volta após 5s.
			if bat != null and bat.nave_inimiga != null and is_instance_valid(bat.nave_inimiga):
				bat.nave_inimiga._escudo_ativo = 0.0
				bat.nave_inimiga.sofrer_dano(99999.0)
			_etapa = 3
			_espera = 5.8
		3:
			_ok("renascimento: IA voltou na base dela (x=%.1f)" % (bat.nave_inimiga.global_position.x if bat != null and _vivo(bat.nave_inimiga) else 999.0), bat != null and _vivo(bat.nave_inimiga) and bat.nave_inimiga.global_position.x > 25.0 and _bico_x(bat.nave_inimiga) < -0.7)
			_clicar_texto("PAUSA")
			_etapa = 4
			_espera = 0.7
		4:
			jogo.tempo_partida = 30.0
			_clicar_texto("SAIR PARA O MENU")
			_etapa = 5
			_espera = 0.6
		5:
			_clicar_texto("TEM CERTEZA")
			_etapa = 6
			_espera = 0.9
		6:
			_ok("renascimento: voltou ao menu", _script().contains("menu.gd"))
			_avancar(4)

## --- Correção 2 nos outros modos (sobrevivência/defesa/bandeira) ---
func _estagio_renascimento_modo(botao: String, modo_esperado: String, proximo: int) -> void:
	var bat = _bat()
	match _etapa:
		0:
			_clicar_texto("JOGAR")
			_etapa = 1
			_espera = 0.7
		1:
			_clicar_texto(botao)
			_etapa = 2
			_espera = 1.4
		2:
			_ok("%s: entrou no modo" % modo_esperado, bat != null and jogo.modo == modo_esperado)
			_clicar_ponto(Vector2(_largura * 0.5, _altura * 0.42))
			_etapa = 3
			_espera = 1.0
		3:
			if bat != null and bat.nave_jogador != null:
				bat.nave_jogador.global_position = Vector3(0, 10, 0)
				bat.nave_jogador.velocity = Vector3.ZERO
				bat.nave_jogador.sofrer_dano(99999.0)
			_etapa = 4
			_espera = 0.5
		4:
			var rot := _achar_nome(_cena(), "RotuloRenascimentoV22") as Label
			_ok("%s: contagem de 5s visível" % modo_esperado, rot != null and rot.visible and rot.text.contains("RENASCENDO EM"))
			_etapa = 5
			_espera = 5.6
		5:
			_ok("%s: P1 renasceu na base com vida cheia" % modo_esperado, bat != null and bat.nave_jogador != null and is_instance_valid(bat.nave_jogador) and bat.nave_jogador.global_position.x < -48.0 and bat.nave_jogador.hp >= bat.nave_jogador.hp_max - 0.1)
			_clicar_texto("PAUSA")
			_etapa = 6
			_espera = 0.7
		6:
			jogo.tempo_partida = 30.0
			_clicar_texto("SAIR PARA O MENU")
			_etapa = 7
			_espera = 0.6
		7:
			_clicar_texto("TEM CERTEZA")
			_etapa = 8
			_espera = 0.9
		8:
			_avancar(proximo)

## --- Versus: P2 orientação + os dois renascem ---
func _estagio_versus() -> void:
	var bat = _bat()
	match _etapa:
		0:
			_clicar_texto("JOGAR")
			_etapa = 1
			_espera = 0.7
		1:
			_clicar_texto("VERSUS  —  2 JOGADORES")
			_etapa = 2
			_espera = 1.4
		2:
			_ok("versus: entrou no modo", bat != null and jogo.versus)
			_clicar_ponto(Vector2(_largura * 0.5, _altura * 0.42))
			_etapa = 3
			_espera = 1.0
		3:
			if bat != null:
				_blindar(bat.nave_jogador)
				_blindar(bat.nave_jogador2)
			_ok("versus: P2 nasce com bico p/ esquerda", bat != null and bat.nave_jogador2 != null and _bico_x(bat.nave_jogador2) < -0.7)
			Input.action_press("p2_esquerda")
			_etapa = 4
			_espera = 1.2
		4:
			_ok("versus: P2 voando p/ esquerda, bico p/ esquerda", bat != null and bat.nave_jogador2 != null and _bico_x(bat.nave_jogador2) < -0.7)
			_foto("versus-p2-voando")
			_soltar_teclas()
			if bat != null:
				if bat.nave_jogador != null:
					bat.nave_jogador.global_position = Vector3(-10, 10, 0)
					bat.nave_jogador.sofrer_dano(999999.0)
				if bat.nave_jogador2 != null:
					bat.nave_jogador2.global_position = Vector3(10, 10, 0)
					bat.nave_jogador2.sofrer_dano(999999.0)
			_etapa = 5
			_espera = 0.5
		5:
			var rot := _achar_nome(_cena(), "RotuloRenascimentoV22") as Label
			_ok("versus: contagem P1 e P2 visível (\"%s\")" % (rot.text if rot != null else "?"), rot != null and rot.visible and rot.text.contains("P1 CAIU") and rot.text.contains("P2 CAIU"))
			_foto("versus-contagem")
			_etapa = 6
			_espera = 5.6
		6:
			_ok("versus: P1 renasceu à esquerda, P2 à direita", bat != null and bat.nave_jogador != null and is_instance_valid(bat.nave_jogador) and bat.nave_jogador.global_position.x < -48.0 and bat.nave_jogador2 != null and is_instance_valid(bat.nave_jogador2) and bat.nave_jogador2.global_position.x > 48.0)
			_ok("versus: P2 renasceu com bico p/ esquerda e vida cheia", bat != null and bat.nave_jogador2 != null and is_instance_valid(bat.nave_jogador2) and _bico_x(bat.nave_jogador2) < -0.7 and bat.nave_jogador2.hp >= bat.nave_jogador2.hp_max - 0.1)
			_clicar_texto("PAUSA")
			_etapa = 7
			_espera = 0.7
		7:
			jogo.tempo_partida = 30.0
			_clicar_texto("SAIR PARA O MENU")
			_etapa = 8
			_espera = 0.6
		8:
			_clicar_texto("TEM CERTEZA")
			_etapa = 9
			_espera = 0.9
		9:
			_avancar(8)

## --- Eixo 2: história da campanha e de missão ---
func _estagio_historia() -> void:
	match _etapa:
		0:
			_clicar_texto("JOGAR")
			_etapa = 1
			_espera = 0.7
		1:
			_clicar_texto("CAMPANHA 1")
			_etapa = 2
			_espera = 1.0
		2:
			_ok("história: campanha abriu com placa e progresso", _script().contains("historia.gd") and _achar_nome(_cena(), "QuemFalaHistoriaV22") != null and _rotulo_texto(_cena(), "Fala 1 de") != null)
			_etapa = 3
			_espera = 1.6
		3:
			var fala := _achar_nome(_cena(), "FalaHistoria") as Label
			_ok("história: máquina de escrever revelou a fala", fala != null and fala.text.length() > 20)
			_foto("historia")
			_clicar(_achar_nome(_cena(), "BotaoProximo") as Button)
			_etapa = 4
			_espera = 0.5
		4:
			# Se ainda digitava, o 1º clique completou; clica de novo.
			if _rotulo_texto(_cena(), "Fala 1 de") != null:
				_clicar(_achar_nome(_cena(), "BotaoProximo") as Button)
				_espera = 0.5
			_etapa = 5
		5:
			_ok("história: avançou para a fala 2", _rotulo_texto(_cena(), "Fala 2 de") != null)
			var lista: Array = []
			_botoes(_cena(), lista)
			_ok("história: botões dentro da tela", _todos_dentro(lista))
			_clicar(_achar_nome(_cena(), "BotaoPular") as Button)
			_etapa = 6
			_espera = 1.4
		6:
			_ok("história: PULAR entra na batalha da campanha", _bat() != null)
			_clicar_ponto(Vector2(_largura * 0.5, _altura * 0.42))
			_etapa = 7
			_espera = 0.8
		7:
			_clicar_texto("PAUSA")
			_etapa = 8
			_espera = 0.7
		8:
			jogo.tempo_partida = 30.0
			_clicar_texto("SAIR PARA O MENU")
			_etapa = 9
			_espera = 0.6
		9:
			_clicar_texto("TEM CERTEZA")
			_etapa = 10
			_espera = 0.9
		10:
			_clicar_texto("JOGAR")
			_etapa = 11
			_espera = 0.7
		11:
			_clicar_texto("MISSÕES DA HISTÓRIA")
			_etapa = 12
			_espera = 0.9
		12:
			_ok("missões: tela de capítulos com prêmio novo (+130)", _script().contains("missoes.gd") and _botao_texto(_cena(), "+130 moedas") != null)
			var lista: Array = []
			_botoes(_cena(), lista)
			_ok("missões: botões dentro da tela", _todos_dentro(lista))
			_clicar_texto("CAPÍTULO 1")
			_etapa = 13
			_espera = 1.0
		13:
			_ok("missões: diálogo do capítulo abriu", _script().contains("historia.gd"))
			_clicar(_achar_nome(_cena(), "BotaoPular") as Button)
			_etapa = 14
			_espera = 1.4
		14:
			_ok("missões: PULAR entra na batalha da missão", _bat() != null and jogo.modo == "missao")
			_clicar_ponto(Vector2(_largura * 0.5, _altura * 0.42))
			_etapa = 15
			_espera = 0.8
		15:
			_clicar_texto("PAUSA")
			_etapa = 16
			_espera = 0.7
		16:
			jogo.tempo_partida = 30.0
			_clicar_texto("SAIR PARA O MENU")
			_etapa = 17
			_espera = 0.6
		17:
			_clicar_texto("TEM CERTEZA")
			_etapa = 18
			_espera = 0.9
		18:
			_avancar(9)

## --- Eixo 3: editor mais fácil ---
func _estagio_editor() -> void:
	match _etapa:
		0:
			_clicar_texto("JOGAR")
			_etapa = 1
			_espera = 0.7
		1:
			_clicar_texto("EDITOR DE MAPA")
			_etapa = 2
			_espera = 0.9
		2:
			_ok("editor: abriu com desfazer/espalhar", _script().contains("editor.gd") and _achar_nome(_cena(), "BotaoDesfazerEditorV22") != null and _achar_nome(_cena(), "BotaoEspalharEditorV22") != null)
			var lista: Array = []
			_botoes(_cena(), lista)
			_ok("editor: botões dentro da tela", _todos_dentro(lista))
			var mapa := _achar_nome(_cena(), "MapaEditorV16") as Control
			if mapa != null:
				var r := mapa.get_global_rect()
				_clicar_ponto(r.position + r.size * Vector2(0.35, 0.4))
			_etapa = 3
			_espera = 0.5
		3:
			var cena = _cena()
			var qtd1: int = Array(cena._cfg.get("decoracoes", [])).size() if cena != null else -1
			_ok("editor: clique colocou decoração (%d)" % qtd1, qtd1 >= 1)
			# Arrastar pinta mais (press + motion + release reais).
			var mapa := _achar_nome(_cena(), "MapaEditorV16") as Control
			if mapa != null:
				var r := mapa.get_global_rect()
				var p1 := root.get_final_transform() * (r.position + r.size * Vector2(0.45, 0.5))
				var p2 := root.get_final_transform() * (r.position + r.size * Vector2(0.65, 0.55))
				var press := InputEventMouseButton.new()
				press.button_index = MOUSE_BUTTON_LEFT
				press.pressed = true
				press.position = p1
				root.push_input(press)
				var motion := InputEventMouseMotion.new()
				motion.position = p2
				motion.button_mask = MOUSE_BUTTON_MASK_LEFT
				root.push_input(motion)
				var release := InputEventMouseButton.new()
				release.button_index = MOUSE_BUTTON_LEFT
				release.pressed = false
				release.position = p2
				root.push_input(release)
			_etapa = 4
			_espera = 0.5
		4:
			var cena = _cena()
			var qtd2: int = Array(cena._cfg.get("decoracoes", [])).size() if cena != null else -1
			_ok("editor: arrastar pintou mais (%d)" % qtd2, qtd2 >= 3)
			# Atalho de teclado: tecla 3 troca a ferramenta.
			var tecla := InputEventKey.new()
			tecla.keycode = KEY_3
			tecla.physical_keycode = KEY_3
			tecla.pressed = true
			root.push_input(tecla)
			_etapa = 5
			_espera = 0.4
		5:
			var cena = _cena()
			_ok("editor: tecla 3 trocou a ferramenta (%s)" % (String(cena._ferramenta) if cena != null else "?"), cena != null and String(cena._ferramenta) == String(Dados.ORDEM_DECORACOES_EDITOR[2]))
			_clicar(_achar_nome(_cena(), "BotaoEspalharEditorV22") as Button)
			_etapa = 6
			_espera = 0.5
		6:
			var cena = _cena()
			var qtd3: int = Array(cena._cfg.get("decoracoes", [])).size() if cena != null else -1
			_ok("editor: ESPALHAR semeou decorações (%d)" % qtd3, qtd3 >= 10)
			_foto("editor")
			_clicar(_achar_nome(_cena(), "BotaoDesfazerEditorV22") as Button)
			_etapa = 7
			_espera = 0.5
		7:
			var cena = _cena()
			var qtd4: int = Array(cena._cfg.get("decoracoes", [])).size() if cena != null else -1
			_ok("editor: DESFAZER removeu o espalhar (%d)" % qtd4, qtd4 < 10)
			# Botão direito apaga perto do clique.
			var mapa := _achar_nome(_cena(), "MapaEditorV16") as Control
			if mapa != null:
				var r := mapa.get_global_rect()
				var dir := InputEventMouseButton.new()
				dir.button_index = MOUSE_BUTTON_RIGHT
				dir.pressed = true
				dir.position = root.get_final_transform() * (r.position + r.size * Vector2(0.35, 0.4))
				root.push_input(dir)
				var dir_solta := InputEventMouseButton.new()
				dir_solta.button_index = MOUSE_BUTTON_RIGHT
				dir_solta.pressed = false
				dir_solta.position = dir.position
				root.push_input(dir_solta)
			_etapa = 8
			_espera = 0.5
		8:
			var cena = _cena()
			var qtd5: int = Array(cena._cfg.get("decoracoes", [])).size() if cena != null else -1
			_ok("editor: botão direito apagou (%d)" % qtd5, qtd5 >= 0 and qtd5 < 3)
			_clicar(_achar_nome(_cena(), "BotaoVoltarEditorV16") as Button)
			_etapa = 9
			_espera = 0.8
		9:
			_ok("editor: VOLTAR volta aos modos", _script().contains("modos.gd"))
			_avancar(10)

## --- Eixo 5: treino mais completo ---
func _estagio_treino() -> void:
	var bat = _bat()
	match _etapa:
		0:
			# Já estamos nos modos (VOLTAR do editor).
			_clicar_texto("TREINO  —  SANDBOX")
			_etapa = 1
			_espera = 0.7
		1:
			_etapa = 2
			_espera = 1.4
		2:
			_ok("treino: entrou com painel completo", bat != null and jogo.modo == "treino" and _achar_nome(_cena(), "BotaoInvocarChefeTreinoV22") != null and _achar_nome(_cena(), "BotaoTrocarNaveTreinoV22") != null)
			_clicar_ponto(Vector2(_largura * 0.5, _altura * 0.42))
			_etapa = 3
			_espera = 1.0
		3:
			var lista: Array = []
			_botoes(_cena(), lista)
			_ok("treino: botões do painel dentro da tela", _todos_dentro(lista))
			_clicar(_achar_nome(_cena(), "BotaoInvocarTeste") as Button)
			_etapa = 4
			_espera = 0.5
		4:
			_ok("treino: invocou inimigo", bat != null and bat.inimigos_teste.size() >= 1)
			_clicar(_achar_nome(_cena(), "BotaoInvocarAliadoTreinoV22") as Button)
			_etapa = 5
			_espera = 0.5
		5:
			_ok("treino: invocou aliado", bat != null and bat.aliados_teste.size() >= 1)
			var combo := _achar_nome(_cena(), "ComboChefeTreinoV22") as OptionButton
			if combo != null:
				combo.selected = 1 # Rainha da Colmeia.
			_clicar(_achar_nome(_cena(), "BotaoInvocarChefeTreinoV22") as Button)
			_etapa = 6
			_espera = 0.7
		6:
			_ok("treino: invocou a Rainha da Colmeia", bat != null and bat.chefes_teste.size() >= 1 and bat.chefe != null and is_instance_valid(bat.chefe) and bat.chefe.chefe_tipo == "rainha")
			_clicar(_achar_nome(_cena(), "BotaoTrocarNaveTreinoV22") as Button)
			_etapa = 7
			_espera = 0.6
		7:
			_ok("treino: trocou de nave (%s)" % (String(bat.nave_treino_id) if bat != null else "?"), bat != null and String(bat.nave_treino_id) != "" and String(bat.nave_treino_id) != jogo.nave_equipada and bat.nave_jogador != null and is_instance_valid(bat.nave_jogador))
			_ok("treino: nave equipada do progresso intacta", jogo.nave_equipada == "falcao")
			if bat != null and bat.nave_jogador != null:
				bat.nave_jogador.hp = 10.0
			_clicar(_achar_nome(_cena(), "BotaoCurarTreinoV22") as Button)
			_etapa = 8
			_espera = 0.5
		8:
			_ok("treino: CURAR NAVE encheu a vida", bat != null and bat.nave_jogador != null and bat.nave_jogador.hp >= bat.nave_jogador.hp_max - 0.1)
			_clicar(_achar_nome(_cena(), "CheckInvulneravelTreinoV22") as Button)
			_etapa = 9
			_espera = 0.5
		9:
			var hp_antes := 0.0
			if bat != null and bat.nave_jogador != null:
				hp_antes = bat.nave_jogador.hp
				bat.nave_jogador.sofrer_dano(50.0)
			_ok("treino: invulnerável não perde vida", bat != null and bat.nave_jogador != null and is_equal_approx(bat.nave_jogador.hp, hp_antes))
			_foto("treino")
			_clicar(_achar_nome(_cena(), "BotaoLimparTreinoV22") as Button)
			_etapa = 10
			_espera = 0.6
		10:
			_ok("treino: LIMPAR INVOCADOS esvaziou as listas", bat != null and bat.inimigos_teste.is_empty() and bat.aliados_teste.is_empty() and bat.chefes_teste.is_empty())
			_clicar(_achar_nome(_cena(), "BotaoSairTreino") as Button)
			_etapa = 11
			_espera = 0.9
		11:
			_ok("treino: SAIR volta ao menu", _script().contains("menu.gd"))
			_avancar(11)

## --- Regressão: loja, Boss Rush, pausa ---
func _estagio_regressao() -> void:
	match _etapa:
		0:
			_clicar_texto("LOJA")
			_etapa = 1
			_espera = 1.0
		1:
			_ok("loja: abriu", _script().contains("loja.gd"))
			_clicar_texto("VOLTAR")
			_etapa = 2
			_espera = 0.8
		2:
			_clicar_texto("JOGAR")
			_etapa = 3
			_espera = 0.7
		3:
			_clicar_texto("BOSS RUSH")
			_etapa = 4
			_espera = 1.4
		4:
			_ok("boss rush: entrou no modo", _bat() != null and jogo.modo == "boss_rush")
			_clicar_ponto(Vector2(_largura * 0.5, _altura * 0.42))
			_etapa = 5
			_espera = 11.0
		5:
			var bat = _bat()
			_ok("boss rush: chefe presente", bat != null and bat.chefe != null and is_instance_valid(bat.chefe))
			_clicar_texto("PAUSA")
			_etapa = 6
			_espera = 0.7
		6:
			jogo.tempo_partida = 30.0
			_clicar_texto("SAIR PARA O MENU")
			_etapa = 7
			_espera = 0.6
		7:
			_clicar_texto("TEM CERTEZA")
			_etapa = 8
			_espera = 0.9
		8:
			_ok("regressão: voltou ao menu", _script().contains("menu.gd"))
			_avancar(12)

## --- Fim de partida ---
func _estagio_fim() -> void:
	match _etapa:
		0:
			jogo.modo = "rapida"
			jogo.mapa_id = "mapa1"
			jogo.ultimo_resultado = "vitoria"
			jogo.detalhe_recompensa = ["Vitória: +100 moedas"] as Array[String]
			jogo.detalhe_xp = "+100 pela vitória"
			jogo.moedas_ganhas = 100
			jogo.tempo_partida = 90.0
			jogo.tropas_invocadas = 8
			jogo.xp_ganho_partida = 100
			change_scene_to_file("res://fim.tscn")
			_etapa = 1
			_espera = 0.9
		1:
			_ok("fim: cena de fim abre", _script().contains("fim.gd"))
			_foto("fim")
			_estagio = -1
			_resumo = _finalizar()

func _finalizar() -> String:
	var linhas: Array[String] = []
	linhas.append("[RESULTADO] AirMech 3D v22 %dx%d: %d PASS, %d FAIL, %d fotos" % [_largura, _altura, _pass, _fail, _fotos])
	for l in _log:
		if l.begins_with("[FAIL]"):
			linhas.append(l)
	var texto := "\n".join(linhas)
	print(texto)
	quit(0 if _fail == 0 else 1)
	return texto
