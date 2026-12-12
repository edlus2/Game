## Teste automatizado do AirMech 3D v20 (Godot 4.6, headless Xvfb).
## Cobertura: melhoria do que já existe, sem conteúdo novo —
## gráficos (nuvens, onda de choque da explosão, anel de
## transformação), sons/música estéreo e ambiente por mapa,
## controles com aceleração suave + câmera com antecipação,
## tutorial passo a passo + opções (qualidade Média, dicas
## ligável), caça a bugs (sem erros de lambda/look_at no log) e
## regressão ampla (loja, hangar, Boss Rush, Bandeira,
## Sobrevivência, Defesa, campanha, versus, torneio, editor,
## batalha cheia com FPS e tela de fim).
## Uso: xvfb-run -a Godot --path . --resolution 1152x648 -s
##   res://teste_airmech3d_v20.gd -- --res=1152x648
## Saída: [RESULTADO] e prints *-v20.png em workspace/airmech3d-prints/.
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
var _largura := 1152
var _altura := 648
var _parar_estagio := -1
var _parar_etapa := -1
var _moedas_antes := 0
var _medindo_fps := false
var _quadros_fps := 0
var _inicio_fps := 0
var _x_ia_antes := 0.0
var _frames_fisica := 0
var _contando_frames := false
var _nave_amostra: Node = null
var _vel_amostras: Array[float] = []

func _physics_process(_delta: float) -> bool:
	if _contando_frames:
		_frames_fisica += 1
		if _nave_amostra != null and is_instance_valid(_nave_amostra):
			_vel_amostras.append(_nave_amostra.velocity.x)
	return false
var _tropas_antes := 0

func _initialize() -> void:
	_inicio_msec = Time.get_ticks_msec()
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--res="):
			var partes := String(a).trim_prefix("--res=").split("x")
			_largura = int(partes[0])
			_altura = int(partes[1])
		if String(a).begins_with("--parar="):
			var partes2 := String(a).trim_prefix("--parar=").split(":")
			_parar_estagio = int(partes2[0])
			_parar_etapa = int(partes2[1])
	root.size = Vector2i(_largura, _altura)
	Engine.time_scale = 1.8
	DirAccess.remove_absolute("user://airmech3d_config.cfg")
	_estagio = 0
	print("[TESTE] v20 iniciado (config zerada, res=%dx%d)" % [_largura, _altura])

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
		jogo.qualidade = 0
		jogo.aplicar_qualidade()
		var tropas: Array[String] = ["soldado", "tanque", "artilharia", "atirador", "medico"]
		jogo.tropas_possuidas = tropas
		var deck: Array[String] = ["soldado", "tanque", "artilharia"]
		jogo.deck = deck
		var skins: Array[String] = ["padrao"]
		jogo.skins_possuidas = skins
		jogo.skin_equipada = "padrao"
		var naves: Array[String] = ["falcao"]
		jogo.naves_possuidas = naves
		jogo.nave_equipada = "falcao"
		var conquistas: Array[String] = ["primeira_vitoria", "veterano", "explorador"]
		jogo.conquistas_desbloqueadas = conquistas
		jogo.estatisticas = {"partidas": 12, "vitorias": 8, "derrotas": 4, "melhor_onda": 15, "moedas_totais": 5400, "bases_capturadas": 31, "melhor_sequencia": 5}
		_ok("viewport real %dx%d" % [_largura, _altura], root.size == Vector2i(_largura, _altura))
		_ok("dados: 13 naves / 19 tropas / 9 mapas / 17 skins / 22 conquistas", Dados.ORDEM_NAVES.size() == 13 and Dados.ORDEM_TODAS_TROPAS.size() == 19 and Dados.ORDEM_MAPAS.size() == 9 and Dados.ORDEM_SKINS.size() == 17 and Dados.ORDEM_CONQUISTAS.size() == 22)
		var menu = load("res://menu.tscn").instantiate()
		root.add_child(menu)
		current_scene = menu
		_estagio = 1
		_espera = 0.8
		return false
	if _estagio == _parar_estagio and _etapa == _parar_etapa:
		_estagio = -1
		_resumo = _finalizar()
		return false
	match _estagio:
		1:
			_estagio_menu_modos_editor()
		2:
			_estagio_loja_hangar()
		3:
			_estagio_telas()
		4:
			_estagio_batalha_ia()
		5:
			_estagio_regressao()
		6:
			_estagio_cheia_fps()
		7:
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

func _mover_mouse(c: Control) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = root.get_final_transform() * c.get_global_rect().get_center()
	root.push_input(ev)

func _tecla(codigo: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = codigo
	ev.pressed = true
	root.push_input(ev)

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

func _contar_nome(raiz: Node, nome: String) -> int:
	if raiz == null:
		return 0
	var total := 1 if String(raiz.name).contains(nome) else 0
	for f in raiz.get_children():
		total += _contar_nome(f, nome)
	return total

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
	var caminho := "%s/%s-%dx%d-v20.png" % [_pasta_prints, nome, img.get_width(), img.get_height()]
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

func _rolar_loja_para(nome_cartao: String) -> void:
	var rolagem := _achar_nome(_cena(), "RolagemLoja") as ScrollContainer
	var cartao := _achar_nome(_cena(), nome_cartao) as Control
	if rolagem == null or cartao == null:
		return
	var delta := cartao.get_global_rect().get_center().y - rolagem.get_global_rect().get_center().y
	rolagem.scroll_vertical = maxi(0, rolagem.scroll_vertical + int(delta))

func _variante(b: Button) -> String:
	return String(b.get_meta("variante_ui", "")) if b != null else ""

## --- Menu / modos / editor ---
func _nave_ia():
	var bat = _bat()
	if bat == null:
		return null
	for n in bat.naves:
		if is_instance_valid(n) and n.dono == 1 and not n.e_chefe:
			return n
	return null

func _criar_tropa_teste(dono: int, tipo: String, pos: Vector3, vida_extra := false) -> void:
	var bat = _bat()
	if bat == null:
		return
	var t = load("res://tropa.gd").new()
	t.dono = dono
	t.tipo = tipo
	bat.add_child(t)
	if vida_extra:
		t.hp = 9999.0
		t.hp_max = 9999.0
	t.global_position = pos
	bat.tropas.append(t)

## --- Equilíbrio + menu / modos ---
func _estagio_menu_modos_editor() -> void:
	match _etapa:
		0:
			# Equilíbrio v20: valores-chave e nada de conteúdo novo.
			_ok("equilíbrio: 13 naves/19 tropas/9 mapas/17 skins/7 chefes", Dados.NAVES.size() == 13 and Dados.TROPAS.size() == 19 and Dados.MAPAS.size() == 9 and Dados.SKINS.size() == 17 and Dados.CHEFES.size() == 7)
			_ok("equilíbrio: Mamute 1600 HP+80% dano+130%", int(Dados.NAVES["mamute"]["preco"]) == 1600 and is_equal_approx(float(Dados.NAVES["mamute"]["hp_mult"]), 1.8) and is_equal_approx(float(Dados.NAVES["mamute"]["dano_mult"]), 2.3))
			_ok("equilíbrio: Muralha 330 HP custo 45", int(Dados.TROPAS["muralha_movel"]["hp"]) == 330 and int(Dados.TROPAS["muralha_movel"]["custo"]) == 45)
			_ok("equilíbrio: Médico cura 7 custo 35 / Engenheiro cura 5", int(Dados.TROPAS["medico"]["cura"]) == 7 and int(Dados.TROPAS["medico"]["custo"]) == 35 and int(Dados.TROPAS["engenheiro"]["cura"]) == 5)
			_ok("equilíbrio: míssil 65 / reparo +55", int(Dados.PODERES["missil"]["dano"]) == 65 and int(Dados.PODERES["reparo"]["cura"]) == 55)
			_ok("equilíbrio: Rainha 700 HP / Ômega escudo 175", int(Dados.CHEFES["rainha"]["hp"]) == 700 and int(Dados.CHEFES["omega"]["escudo"]) == 175)
			_ok("equilíbrio: Mapa 9 spawn 3,25 HP x2,05", is_equal_approx(float(Dados.MAPAS["mapa9"]["intervalo_ia"]), 3.25) and is_equal_approx(float(Dados.MAPAS["mapa9"]["hp_mult_inimigo"]), 2.05))
			_ok("equilíbrio: Boss Rush +500 / missão repetir +50 / XP derrota 40", Dados.BOSS_RUSH_PREMIO == 500 and Dados.MISSAO_RECOMPENSA_REPETIR == 50 and Dados.XP_DERROTA == 40)
			_ok("equilíbrio: torreta 55 HP dano 11", Dados.TORRETA_HP == 55 and Dados.TORRETA_DANO == 11)
			_ok("menu: rodapé v20", _rotulo_texto(_cena(), "v20") != null)
			var lista: Array = []
			_botoes(_cena(), lista)
			_ok("menu: 8 botões dentro da tela", lista.size() == 8 and _todos_dentro(lista))
			jogo.registrar_ultimo_modo("boss_rush")
			_clicar_texto("JOGAR")
			_etapa = 1
			_espera = 0.7
		1:
			_ok("modos: cena de modos", _script().contains("modos.gd"))
			_ok("modos: painel V20 melhorias", _rotulo_texto(_cena(), "V20 — MELHORIAS") != null)
			var b_ultimo := _botao_texto(_cena(), "★")
			_ok("modos: último modo destacado com ★", b_ultimo != null and b_ultimo.text.contains("BOSS RUSH"))
			var lista: Array = []
			_botoes(_cena(), lista)
			_ok("modos: todos os botões dentro da tela (%d)" % lista.size(), lista.size() >= 35 and _todos_dentro(lista))
			_foto("modos")
			_clicar_texto("DIFÍCIL")
			_etapa = 2
			_espera = 0.4
		2:
			_ok("modos: dificuldade difícil", jogo.dificuldade == "dificil")
			_clicar_texto("NORMAL")
			_etapa = 3
			_espera = 0.4
		3:
			_ok("modos: dificuldade normal", jogo.dificuldade == "normal")
			_clicar_texto("VOLTAR")
			_etapa = 4
			_espera = 0.7
		4:
			_ok("modos: VOLTAR leva ao menu", _script().contains("menu.gd"))
			_avancar(2)

## --- Loja (última aba + faltam moedas) / hangar ---
func _estagio_loja_hangar() -> void:
	match _etapa:
		0:
			_clicar_texto("LOJA")
			_etapa = 1
			_espera = 0.8
		1:
			_ok("loja: cena da loja", _script().contains("loja.gd"))
			_foto("loja")
			_clicar_texto("MELHORIAS")
			_etapa = 2
			_espera = 0.6
		2:
			_ok("loja: aba melhorias registrada", jogo.ultima_aba_loja == "melhoria")
			_ok("loja: selo de nível nas melhorias", _contar_nome(_cena(), "Selo_Nv") >= 1)
			_clicar_texto("VOLTAR")
			_etapa = 3
			_espera = 0.7
		3:
			_clicar_texto("LOJA")
			_etapa = 4
			_espera = 0.8
		4:
			_ok("loja: reabriu na última aba (melhorias)", _contar_nome(_cena(), "Selo_Nv") >= 1)
			jogo.moedas = 10
			_clicar_texto("NAVES")
			_etapa = 5
			_espera = 0.6
		5:
			_ok("loja: mostra quantas moedas faltam", _botao_texto(_cena(), "Faltam") != null)
			jogo.moedas = 30000
			_clicar_texto("SOLDADOS")
			_etapa = 6
			_espera = 0.6
		6:
			_rolar_loja_para("CartaoLoja_tropa_atirador_elite")
			_etapa = 7
			_espera = 0.5
		7:
			var cartao := _achar_nome(_cena(), "CartaoLoja_tropa_atirador_elite")
			_ok("loja: sem selo NOVO (v20 sem conteúdo novo)", cartao != null and _achar_nome(cartao, "Selo_NOVO") == null)
			_moedas_antes = jogo.moedas
			_clicar(_botao_texto(cartao, "COMPRAR") if cartao != null else null)
			_etapa = 8
			_espera = 0.6
		8:
			_ok("loja: compra do Elite por 600 (antes %d agora %d)" % [_moedas_antes, jogo.moedas], jogo.moedas < _moedas_antes and jogo.tropas_possuidas.has("atirador_elite"))
			_clicar_texto("VOLTAR")
			_etapa = 9
			_espera = 0.7
		9:
			_clicar_texto("HANGAR")
			_etapa = 10
			_espera = 0.8
		10:
			_ok("hangar: cena do hangar", _script().contains("hangar.gd"))
			_ok("hangar: 3 selos NO DECK", _contar_nome(_cena(), "Selo_NO_DECK") >= 3)
			_clicar_texto("VOLTAR")
			_etapa = 11
			_espera = 0.7
		11:
			_ok("hangar: VOLTAR leva ao menu", _script().contains("menu.gd"))
			_avancar(3)

## --- Tutorial completo + opções (qualidade Média, dicas) ---
func _estagio_telas() -> void:
	match _etapa:
		0:
			_foto("menu")
			_clicar_texto("COMO JOGAR")
			_etapa = 1
			_espera = 0.8
		1:
			_ok("tutorial: cena do tutorial", _script().contains("tutorial.gd"))
			_ok("tutorial: passo a passo da primeira partida", _rotulo_texto(_cena(), "PASSO A PASSO") != null)
			_ok("tutorial: números atuais (65/+55)", _rotulo_texto(_cena(), "65 de dano") != null)
			_ok("tutorial: todos os modos explicados", _rotulo_texto(_cena(), "CAPTURA A BANDEIRA: pegue") != null)
			_ok("tutorial: chefes por onda (10 a 40)", _rotulo_texto(_cena(), "Rainha do Gelo (40") != null)
			_ok("tutorial: dicas de estratégia", _rotulo_texto(_cena(), "DICAS DE ESTRATÉGIA") != null)
			_foto("tutorial")
			_clicar_texto("VOLTAR")
			_etapa = 2
			_espera = 0.7
		2:
			_ok("tutorial: VOLTAR leva ao menu", _script().contains("menu.gd"))
			_clicar_texto("OPÇÕES")
			_etapa = 3
			_espera = 0.8
		3:
			_ok("opções: cena de opções", _script().contains("opcoes.gd"))
			var bq := _achar_nome(_cena(), "QualidadeGrafica") as OptionButton
			_ok("opções: qualidade Alta/Média/Baixa (3 itens)", bq != null and bq.item_count == 3 and bq.get_item_text(1) == "Média")
			_ok("opções: botão de dicas presente (LIGADAS)", _botao_texto(_cena(), "LIGADAS") != null)
			_foto("ajuda-opcoes")
			_clicar_texto("LIGADAS")
			_etapa = 4
			_espera = 0.5
		4:
			_ok("opções: dicas desligadas e salvas", not jogo.dicas_batalha and _botao_texto(_cena(), "DESLIGADAS") != null)
			_clicar_texto("DESLIGADAS")
			_etapa = 5
			_espera = 0.5
		5:
			_ok("opções: dicas religadas", jogo.dicas_batalha)
			_clicar_texto("VOLTAR")
			_etapa = 6
			_espera = 0.7
		6:
			_ok("opções: VOLTAR leva ao menu", _script().contains("menu.gd"))
			_avancar(4)

## --- Batalha: gráficos, sons, controles, câmera, IA, pausa ---
func _estagio_batalha_ia() -> void:
	match _etapa:
		0:
			# Qualidade Média (nuvens/efeitos presentes; Alta só na
			# batalha cheia — o teste roda em llvmpipe) e poucas
			# partidas (dicas ativas nas 3 primeiras).
			jogo.qualidade = 1
			jogo.aplicar_qualidade()
			jogo.estatisticas["partidas"] = 1
			_clicar_texto("JOGAR")
			_etapa = 1
			_espera = 0.7
		1:
			_clicar_texto("BATALHA RÁPIDA  —  MAPA 1")
			_etapa = 2
			_espera = 1.4
		2:
			_ok("batalha: entrou na rápida mapa 1", _bat() != null)
			_ok("batalha: último modo registrado", jogo.ultimo_modo_chave.begins_with("rapida_"))
			_clicar_ponto(Vector2(_largura * 0.5, _altura * 0.42))
			_etapa = 3
			_espera = 1.0
		3:
			var bat = _bat()
			_ok("batalha: HUD presente", bat != null and bat.hud != null)
			_ok("gráficos: nuvens no céu (qualidade Média)", bat != null and _achar_nome(bat, "NuvensCeuV20") != null)
			_ok("sons: ambiente da Planície = pássaros", sons.ambiente_atual == "passaros")
			_ok("sons: música tocando em estéreo", sons.musica_atual != "" and sons._musicas.has(sons.musica_atual) and sons._musicas[sons.musica_atual].stereo)
			_ok("sons: ambiente em estéreo", sons._ambientes.has("passaros") and sons._ambientes["passaros"].stereo)
			sons.tocar("tiro")
			_ok("sons: efeito registra o último tocado", sons.ultimo_tocado == "tiro")
			var dica := _achar_nome(_cena(), "RotuloDica") as Label
			if dica == null:
				dica = bat.hud._rotulo_dica if bat != null and bat.hud != null else null
			_ok("dicas: dica contextual visível na 2ª partida", dica != null and dica.visible and dica.text.length() > 5)
			_foto("batalha-planicie")
			# Controles: segurar direita acelera em rampa suave
			# (não pula direto para a velocidade máxima).
			Input.action_press("mover_direita")
			_frames_fisica = 0
			_vel_amostras.clear()
			_nave_amostra = bat.nave_jogador if bat != null else null
			_contando_frames = true
			_etapa = 4
			_espera = 0.01
		4:
			# Amostra a velocidade a cada tick de física: nenhum
			# salto pode ser instantâneo (0 -> máximo num tick).
			if _frames_fisica < 8:
				return
			_contando_frames = false
			var bat = _bat()
			var nave = bat.nave_jogador if bat != null else null
			var maior_salto := 0.0
			for i in range(1, _vel_amostras.size()):
				maior_salto = maxf(maior_salto, absf(_vel_amostras[i] - _vel_amostras[i - 1]))
			_ok("controles: aceleração em rampa, sem salto instantâneo (maior salto %.1f, %d amostras)" % [maior_salto, _vel_amostras.size()], nave != null and _vel_amostras.size() >= 4 and maior_salto < nave.velocidade * 0.5)
			_etapa = 5
			_espera = 0.9
		5:
			var bat = _bat()
			var nave = bat.nave_jogador if bat != null else null
			_ok("controles: nave chegou perto da velocidade máxima (vel %.1f)" % (nave.velocity.x if nave != null else 0.0), nave != null and nave.velocity.x > 10.0)
			_ok("câmera: centro antecipa o movimento", bat != null and nave != null and bat._camera_centro_suave > nave.global_position.x - 2.0)
			Input.action_release("mover_direita")
			_etapa = 6
			_espera = 1.0
		6:
			var bat = _bat()
			var nave = bat.nave_jogador if bat != null else null
			_ok("controles: parou depois do freio (vel %.1f)" % (nave.velocity.x if nave != null else 99.0), nave != null and absf(nave.velocity.x) < 1.5)
			# Explosão com onda de choque + detritos.
			if bat != null and nave != null:
				Efeitos.explosao(bat, nave.global_position + Vector3(4, 1, 0), Color(1, 0.5, 0.2), 1.4)
			_etapa = 7
			_espera = 0.25
		7:
			_ok("gráficos: explosão com onda de choque", _contar_nome(_cena(), "OndaChoqueExplosao") >= 1)
			_ok("gráficos: explosão com detritos", _contar_nome(_cena(), "DetritosExplosao") >= 1)
			var bat = _bat()
			# Volta para a própria base e cura: no llvmpipe o tempo
			# de simulação corre mais que o das esperas e a nave
			# morria sob fogo antes dos cliques seguintes.
			if bat != null and bat.nave_jogador != null:
				bat.nave_jogador.global_position = Vector3(-56, 10, 0)
				bat.nave_jogador.velocity = Vector3.ZERO
				bat.nave_jogador.hp = bat.nave_jogador.hp_max
			_tropas_antes = jogo.tropas_invocadas
			if bat != null and bat.hud._cartoes.size() > 0:
				_clicar(bat.hud._cartoes[0])
			_etapa = 8
			_espera = 0.8
		8:
			_ok("batalha: carta invocou tropa", jogo.tropas_invocadas > _tropas_antes)
			var bat = _bat()
			if bat != null:
				_clicar(bat.hud._botao_transformar)
			_etapa = 9
			_espera = 0.3
		9:
			_ok("gráficos: anel de energia na transformação", _contar_nome(_cena(), "AnelTransformacao") >= 1)
			_etapa = 10
			_espera = 1.2
		10:
			var bat = _bat()
			_ok("batalha: transformou em mech", bat != null and bat.nave_jogador != null and bat.nave_jogador.modo == "mech")
			jogo.energia = 100.0
			if bat != null:
				_clicar(bat.hud._botoes_poderes["escudo"])
			_etapa = 11
			_espera = 0.8
		11:
			_ok("batalha: poder do jogador gastou energia", jogo.energia < 100.0)
			jogo.energia = 100.0
			var bat = _bat()
			if bat != null:
				_clicar(bat.hud._botao_torreta)
			_etapa = 12
			_espera = 0.8
		12:
			var bat = _bat()
			_ok("batalha: torreta construída", bat != null and bat.torretas.size() >= 1)
			if bat != null:
				var base_ia = bat.base_principal(1)
				_criar_tropa_teste(0, "tanque", base_ia.global_position + Vector3(-6, 2, 0))
				_criar_tropa_teste(0, "soldado", base_ia.global_position + Vector3(-8, 2, 2))
				var ia = _nave_ia()
				if ia != null:
					ia.global_position = Vector3(0, 14, 0)
			_etapa = 13
			_espera = 2.2
		13:
			var ia = _nave_ia()
			_ok("IA: defende a própria base sob ataque", ia != null and ia.estado_ia == "defesa")
			if ia != null:
				ia.hp = ia.hp_max * 0.10
				ia.global_position = Vector3(-20, 14, 0)
				_x_ia_antes = ia.global_position.x
			_etapa = 14
			_espera = 3.6
		14:
			var ia = _nave_ia()
			_ok("IA: recua para reparar com pouca vida (estado %s)" % (ia.estado_ia if ia != null else "?"), ia != null and (ia.estado_ia == "recuo" or ia.cd_poder("reparo") > 0.0))
			_ok("IA: recuo anda em direção à base dela", ia != null and ia.global_position.x > _x_ia_antes + 3.0)
			_ok("IA: usou poder de reparo no recuo", ia != null and ia.cd_poder("reparo") > 0.0)
			jogo.tempo_partida = 30.0
			_clicar_texto("PAUSA")
			_etapa = 15
			_espera = 0.7
		15:
			_ok("pausa: jogo pausado", paused)
			_clicar_texto("SAIR PARA O MENU")
			_etapa = 16
			_espera = 0.6
		16:
			_ok("pausa: 1º clique pede confirmação (não saiu)", paused and _botao_texto(_cena(), "TEM CERTEZA") != null)
			_clicar_texto("TEM CERTEZA")
			_etapa = 17
			_espera = 0.9
		17:
			_ok("pausa: 2º clique sai para o menu", _script().contains("menu.gd") and not paused)
			_avancar(5)

## --- Regressão: Boss Rush, Bandeira, Sobrevivência, Defesa, campanha ---
func _estagio_regressao() -> void:
	match _etapa:
		0:
			_clicar_texto("JOGAR")
			_etapa = 1
			_espera = 0.7
		1:
			_clicar_texto("BOSS RUSH")
			_etapa = 2
			_espera = 1.4
		2:
			_ok("boss rush: entrou no modo", _bat() != null and jogo.modo == "boss_rush")
			_clicar_ponto(Vector2(_largura * 0.5, _altura * 0.42))
			_etapa = 3
			_espera = 1.4
		3:
			var rot := _achar_nome(_cena(), "RotuloChefe") as Label
			_ok("boss rush: 1º chefe no HUD", rot != null and rot.text.contains("DESTRUIDOR"))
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
			_clicar_texto("JOGAR")
			_etapa = 7
			_espera = 0.7
		7:
			_clicar_texto("CAPTURA A BANDEIRA")
			_etapa = 8
			_espera = 1.4
		8:
			_ok("bandeira: entrou no modo", _bat() != null and jogo.modo == "bandeira")
			_clicar_ponto(Vector2(_largura * 0.5, _altura * 0.42))
			_etapa = 9
			_espera = 1.0
		9:
			var rot := _achar_nome(_cena(), "RotuloBandeiraV16") as Label
			_ok("bandeira: placar visível", rot != null and rot.visible)
			_clicar_texto("PAUSA")
			_etapa = 10
			_espera = 0.7
		10:
			jogo.tempo_partida = 30.0
			_clicar_texto("SAIR PARA O MENU")
			_etapa = 11
			_espera = 0.6
		11:
			_clicar_texto("TEM CERTEZA")
			_etapa = 12
			_espera = 0.9
		12:
			_clicar_texto("JOGAR")
			_etapa = 13
			_espera = 0.7
		13:
			_clicar_texto("SOBREVIVÊNCIA")
			_etapa = 14
			_espera = 1.4
		14:
			_ok("sobrevivência: entrou no modo", _bat() != null and jogo.modo == "sobrevivencia")
			_clicar_ponto(Vector2(_largura * 0.5, _altura * 0.42))
			_etapa = 15
			_espera = 2.0
		15:
			var bat = _bat()
			_ok("sobrevivência: preparo/onda 1 ativo", bat != null and (bat.em_preparo or bat.onda_atual >= 1))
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
			_clicar_texto("JOGAR")
			_etapa = 19
			_espera = 0.7
		19:
			_clicar_texto("DEFESA DA BASE")
			_etapa = 20
			_espera = 1.4
		20:
			_ok("defesa: entrou no modo", _bat() != null and jogo.modo == "defesa")
			_clicar_ponto(Vector2(_largura * 0.5, _altura * 0.42))
			_etapa = 21
			_espera = 2.0
		21:
			var bat = _bat()
			_ok("defesa: onda/preparação ativa", bat != null and (bat.onda_atual >= 1 or bat.em_preparo))
			_clicar_texto("PAUSA")
			_etapa = 22
			_espera = 0.7
		22:
			jogo.tempo_partida = 30.0
			_clicar_texto("SAIR PARA O MENU")
			_etapa = 23
			_espera = 0.6
		23:
			_clicar_texto("TEM CERTEZA")
			_etapa = 24
			_espera = 0.9
		24:
			_clicar_texto("JOGAR")
			_etapa = 25
			_espera = 0.7
		25:
			_clicar_texto("CAMPANHA 1")
			_etapa = 26
			_espera = 0.9
		26:
			_ok("campanha: história abriu", _script().contains("historia.gd"))
			_clicar(_achar_nome(_cena(), "BotaoPular") as Button)
			_etapa = 27
			_espera = 1.4
		27:
			_ok("campanha: PULAR entra na batalha", _bat() != null)
			_clicar_ponto(Vector2(_largura * 0.5, _altura * 0.42))
			_etapa = 28
			_espera = 0.8
		28:
			_clicar_texto("PAUSA")
			_etapa = 29
			_espera = 0.7
		29:
			jogo.tempo_partida = 30.0
			_clicar_texto("SAIR PARA O MENU")
			_etapa = 30
			_espera = 0.6
		30:
			_clicar_texto("TEM CERTEZA")
			_etapa = 31
			_espera = 0.9
		31:
			_ok("regressão: de volta ao menu", _script().contains("menu.gd"))
			_clicar_texto("JOGAR")
			_etapa = 32
			_espera = 0.7
		32:
			_clicar_texto("VERSUS  —  2")
			_etapa = 33
			_espera = 1.4
		33:
			_ok("versus: entrou no modo 2P", _bat() != null and jogo.versus)
			_clicar_ponto(Vector2(_largura * 0.5, _altura * 0.42))
			_etapa = 34
			_espera = 0.8
		34:
			var bat = _bat()
			_ok("versus: dois jogadores em campo", bat != null and bat.nave_jogador != null and bat.nave_jogador2 != null)
			jogo.tempo_partida = 30.0
			_clicar_texto("PAUSA")
			_etapa = 35
			_espera = 0.7
		35:
			_clicar_texto("SAIR PARA O MENU")
			_etapa = 36
			_espera = 0.6
		36:
			_clicar_texto("TEM CERTEZA")
			_etapa = 37
			_espera = 0.9
		37:
			_clicar_texto("JOGAR")
			_etapa = 38
			_espera = 0.7
		38:
			_clicar_texto("TORNEIO  —  5")
			_etapa = 39
			_espera = 1.4
		39:
			_ok("torneio: entrou no modo", _bat() != null and jogo.modo == "torneio")
			_clicar_ponto(Vector2(_largura * 0.5, _altura * 0.42))
			_etapa = 40
			_espera = 0.8
		40:
			jogo.tempo_partida = 30.0
			_clicar_texto("PAUSA")
			_etapa = 41
			_espera = 0.7
		41:
			_clicar_texto("SAIR PARA O MENU")
			_etapa = 42
			_espera = 0.6
		42:
			_clicar_texto("TEM CERTEZA")
			_etapa = 43
			_espera = 0.9
		43:
			_clicar_texto("JOGAR")
			_etapa = 44
			_espera = 0.7
		44:
			_clicar_texto("EDITOR DE MAPA")
			_etapa = 45
			_espera = 0.9
		45:
			_ok("editor: cena do editor", _script().contains("editor.gd"))
			var lista_e: Array = []
			_botoes(_cena(), lista_e)
			_ok("editor: botões dentro da tela (%d)" % lista_e.size(), lista_e.size() >= 10 and _todos_dentro(lista_e))
			_clicar_texto("VOLTAR")
			_etapa = 46
			_espera = 0.8
		46:
			_ok("editor: VOLTAR sai do editor", not _script().contains("editor.gd"))
			if _script().contains("modos.gd"):
				_clicar_texto("VOLTAR")
				_etapa = 47
				_espera = 0.8
			else:
				_avancar(6)
		47:
			_ok("regressão: de volta ao menu (fim)", _script().contains("menu.gd"))
			_avancar(6)

## --- Batalha cheia: FPS + print ---
func _estagio_cheia_fps() -> void:
	match _etapa:
		0:
			jogo.dificuldade = "normal"
			jogo.qualidade = 2
			jogo.iniciar_partida("rapida", "mapa6")
			change_scene_to_file("res://batalha.tscn")
			_etapa = 1
			_espera = 1.6
		1:
			var bat = _bat()
			_ok("cheia: batalha do pântano (chuva) aberta", bat != null)
			if bat != null:
				bat.pular_abertura_cinematica()
				var tipos := ["soldado", "tanque", "artilharia", "atirador", "fogueteiro", "drone", "medico", "robo_assalto"]
				for i in range(44):
					var dono := i % 2
					var x := -34.0 + float(i % 22) * 3.1
					_criar_tropa_teste(dono, tipos[i % tipos.size()], Vector3(x, 3.0, float(i % 5 - 2) * 2.4), true)
			_etapa = 2
			_espera = 1.2
		2:
			var bat = _bat()
			_ok("cheia: 40+ tropas em campo (%d)" % (bat.tropas.size() if bat != null else 0), bat != null and bat.tropas.size() >= 40)
			_foto("batalha-cheia")
			_quadros_fps = Engine.get_process_frames()
			_inicio_fps = Time.get_ticks_msec()
			_medindo_fps = true
			_etapa = 3
			_espera = 3.5
		3:
			_medindo_fps = false
			var segundos := float(Time.get_ticks_msec() - _inicio_fps) / 1000.0
			var quadros := Engine.get_process_frames() - _quadros_fps
			var fps := float(quadros) / maxf(0.1, segundos)
			print("[FPS] batalha cheia qualidade Alta %dx%d: %.1f FPS (%d quadros em %.1fs, llvmpipe)" % [_largura, _altura, fps, quadros, segundos])
			_ok("cheia: FPS medido (%.1f)" % fps, fps > 0.0)
			jogo.tempo_partida = 30.0
			_clicar_texto("PAUSA")
			_etapa = 4
			_espera = 0.7
		4:
			_clicar_texto("SAIR PARA O MENU")
			_etapa = 5
			_espera = 0.6
		5:
			_clicar_texto("TEM CERTEZA")
			_etapa = 6
			_espera = 0.9
		6:
			_ok("cheia: saiu para o menu", _script().contains("menu.gd"))
			# Prints de outros mapas (gráficos v20): Ilha e Vulcão.
			jogo.iniciar_partida("rapida", "mapa9")
			change_scene_to_file("res://batalha.tscn")
			_etapa = 7
			_espera = 1.6
		7:
			var bat9 = _bat()
			_ok("ilha: batalha do mapa 9 aberta", bat9 != null)
			_ok("sons: ambiente da Ilha = mar", sons.ambiente_atual == "mar")
			if bat9 != null:
				bat9.pular_abertura_cinematica()
			_etapa = 8
			_espera = 2.4 # fade/abertura assentarem antes da foto
		8:
			_foto("batalha-ilha")
			jogo.iniciar_partida("rapida", "mapa4")
			change_scene_to_file("res://batalha.tscn")
			_etapa = 9
			_espera = 1.6
		9:
			var bat4 = _bat()
			_ok("vulcão: batalha do mapa 4 aberta", bat4 != null)
			_ok("sons: ambiente do Vulcão = lava", sons.ambiente_atual == "lava")
			if bat4 != null:
				bat4.pular_abertura_cinematica()
			_etapa = 10
			_espera = 2.4
		10:
			_foto("batalha-vulcao")
			jogo.tempo_partida = 30.0
			_clicar_texto("PAUSA")
			_etapa = 11
			_espera = 0.7
		11:
			_clicar_texto("SAIR PARA O MENU")
			_etapa = 12
			_espera = 0.6
		12:
			_clicar_texto("TEM CERTEZA")
			_etapa = 13
			_espera = 0.9
		13:
			_ok("mapas: de volta ao menu", _script().contains("menu.gd"))
			_avancar(7)

## --- Tela de fim com detalhamento + jogar de novo (ENTER) ---
func _estagio_fim() -> void:
	match _etapa:
		0:
			jogo.modo = "rapida"
			jogo.mapa_id = "mapa9"
			jogo.dificuldade = "dificil"
			jogo.ultimo_resultado = "vitoria"
			jogo.moedas_ganhas = 255
			jogo.detalhe_recompensa = ["Vitória: +100", "Bases neutras capturadas (2): +30", "Bônus do mapa (Mapa 9): +80", "Bônus do Difícil: +40", "Bônus de abertura: +5"] as Array[String]
			jogo.detalhe_xp = "+100 pela vitória, +30 por bases neutras, +30 bônus do Difícil"
			jogo.tempo_partida = 125.0
			jogo.tropas_invocadas = 12
			jogo.bases_jogador = 3
			jogo.bases_inimigo = 0
			jogo.xp_ganho_partida = 160
			change_scene_to_file("res://fim.tscn")
			_etapa = 1
			_espera = 1.6
		1:
			_ok("fim: cena de fim", _script().contains("fim.gd"))
			_ok("fim: detalhe das moedas visível", _rotulo_texto(_cena(), "Bônus do mapa") != null)
			_ok("fim: detalhe do XP visível", _rotulo_texto(_cena(), "bônus do Difícil") != null)
			var lista: Array = []
			_botoes(_cena(), lista)
			_ok("fim: botões dentro da tela", _todos_dentro(lista))
			_foto("fim-recompensas")
			var ev := InputEventKey.new()
			ev.keycode = KEY_ENTER
			ev.pressed = true
			Input.parse_input_event(ev)
			_etapa = 2
			_espera = 1.6
		2:
			_ok("fim: ENTER joga de novo (mesmo mapa/modo)", _bat() != null and jogo.mapa_id == "mapa9" and jogo.modo == "rapida")
			_clicar_ponto(Vector2(_largura * 0.5, _altura * 0.42))
			_etapa = 3
			_espera = 0.8
		3:
			jogo.tempo_partida = 30.0
			_clicar_texto("PAUSA")
			_etapa = 4
			_espera = 0.7
		4:
			_clicar_texto("SAIR PARA O MENU")
			_etapa = 5
			_espera = 0.6
		5:
			_clicar_texto("TEM CERTEZA")
			_etapa = 6
			_espera = 0.9
		6:
			_ok("fim: de volta ao menu", _script().contains("menu.gd"))
			_estagio = -1
			_resumo = _finalizar()

func _finalizar() -> String:
	var linhas: Array[String] = []
	linhas.append("[RESULTADO] AirMech 3D v20 %dx%d: %d PASS, %d FAIL, %d fotos" % [_largura, _altura, _pass, _fail, _fotos])
	for l in _log:
		if l.begins_with("[FAIL]"):
			linhas.append(l)
	var texto := "\n".join(linhas)
	print(texto)
	quit(0 if _fail == 0 else 1)
	return texto
