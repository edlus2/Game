## Teste automatizado do AirMech 3D v14 (Godot 4.6, headless Xvfb).
## Cobertura: segunda passada puramente visual — animações das
## unidades e da transformação, água/terreno/estradas, HUD novo,
## avisos sem cobrir o deck, telas de fim (confete/troféu/barras,
## derrota dramática, empate do torneio versus), ciclo dia/noite
## (manhã/entardecer/noite, orbital emergência, qualidade Baixa) e
## regressão (captura/vitória, derrota, Boss Rush 1 chefe,
## Sobrevivência onda 1, modos cabendo com clique real no VOLTAR).
## Uso: xvfb-run -a Godot --path . --resolution 1152x648 -s
##   res://teste_airmech3d_v14.gd -- --res=1152x648
## Saída: [RESULTADO] e prints *-v14.png em workspace/airmech3d-prints/.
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
var _clique_fase := 0
var _resumo := ""
var jogo: Node = null
var _tempo_autoload := 0.0
var _tentativas := 0
var _tempo_total := 0.0
var _inicio_msec := 0
var _largura := 1152
var _altura := 648
var _mapa_idx := 0
var _base_neutra: Node = null
var _tropa_agua: Node = null
var _soldado_teste: Node = null
var _tanque_teste: Node = null
var _drone_teste: Node = null
var _x_nave_antes := 0.0
var _escala_chefe_antes := 0.0
var _rot_tentaculo_antes := 0.0
var _leviata_teste: Node = null

const MAPAS_AGUA := ["mapa5", "mapa6", "mapa3", "mapa7"]
const TEMAS_AGUA := ["selva", "pantano", "neve", "orbital"]

func _initialize() -> void:
	_inicio_msec = Time.get_ticks_msec()
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--res="):
			var partes := String(a).trim_prefix("--res=").split("x")
			_largura = int(partes[0])
			_altura = int(partes[1])
	root.size = Vector2i(_largura, _altura)
	Engine.time_scale = 1.8 # Acelera o relógio do teste (llvmpipe é lento).
	DirAccess.remove_absolute("user://airmech3d_config.cfg")
	_estagio = 0
	print("[TESTE] v14 iniciado (config zerada, res=%dx%d)" % [_largura, _altura])

func _process(delta: float) -> bool:
	if _estagio == -1:
		return false
	_tempo_total = (Time.get_ticks_msec() - _inicio_msec) / 1000.0
	if _tempo_total > 420.0:
		var cena_t := _cena_atual()
		print("[TESTE] vigia: estágio %d etapa %d cena %s" % [_estagio, _etapa,
			String(cena_t.get_script().resource_path) if cena_t != null and cena_t.get_script() != null else "?"])
		_foto("travado")
		_ok("vigia: teste terminou dentro do tempo (estágio %d etapa %d)" % [_estagio, _etapa], false)
		_estagio = -1
		_resumo = _finalizar()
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
		jogo.redefinir_progresso()
		jogo._carregar_config()
		var mapas: Array[String] = ["mapa1", "mapa2", "mapa3", "mapa4", "mapa5", "mapa6", "mapa7"]
		jogo.mapas_desbloqueados = mapas
		jogo.moedas = 30000
		jogo.mapa_id = "mapa1"
		jogo.qualidade = 2
		jogo.aplicar_qualidade()
		# Deck/skin para conferir retrato e miniaturas do HUD novo.
		var tropas: Array[String] = ["soldado", "tanque", "artilharia", "drone", "bombardeiro", "caca", "antiaerea", "medico"]
		jogo.tropas_possuidas = tropas
		var deck: Array[String] = ["soldado", "tanque", "drone"]
		jogo.deck = deck
		var skins: Array[String] = ["padrao", "neon", "galaxia"]
		jogo.skins_possuidas = skins
		jogo.skin_equipada = "neon"
		jogo.nave_equipada = "falcao"
		var menu = load("res://menu.tscn").instantiate()
		root.add_child(menu)
		current_scene = menu
		_estagio = 1
		_espera = 0.45
		return false
	match _estagio:
		1:
			_estagio_menu_modos()
		2:
			_estagio_planicie()
		3:
			_estagio_derrota()
		4:
			_estagio_mapas()
		5:
			_estagio_boss_rush()
		6:
			_estagio_sobrevivencia()
		7:
			_estagio_torneio_versus()
		8:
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
	_clique_pendente = root.get_final_transform() * c.get_global_rect().get_center()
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

func _contar_nome(raiz: Node, nome: String) -> int:
	if raiz == null:
		return 0
	var nome_no := String(raiz.name)
	var total := 1 if nome_no.begins_with(nome) or nome_no.contains("@" + nome + "@") else 0
	for f in raiz.get_children():
		total += _contar_nome(f, nome)
	return total

func _contar_tipo(raiz: Node, tipo: String) -> int:
	if raiz == null:
		return 0
	var total := 1 if raiz.is_class(tipo) else 0
	for f in raiz.get_children():
		total += _contar_tipo(f, tipo)
	return total

func _achar_texto(raiz: Node, texto: String) -> Node:
	if raiz == null:
		return null
	if raiz is Button and String((raiz as Button).text).contains(texto):
		return raiz
	if raiz is Label and String((raiz as Label).text).contains(texto):
		return raiz
	for f in raiz.get_children():
		var r := _achar_texto(f, texto)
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

func _cena_atual() -> Node:
	return current_scene

func _script_cena() -> String:
	var cena := _cena_atual()
	if cena == null or cena.get_script() == null:
		return ""
	return String(cena.get_script().resource_path)

func _batalha_atual() -> Node:
	return _cena_atual() if _script_cena().contains("batalha.gd") else null

func _foto(nome: String, limpar_aviso: bool = true) -> void:
	if limpar_aviso and jogo != null:
		jogo._fila_avisos.clear()
		jogo._aviso_tempo = 0.0
		if jogo._aviso_no != null and is_instance_valid(jogo._aviso_no):
			jogo._aviso_no.visible = false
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
	var caminho := "%s/%s-%dx%d-v14.png" % [_pasta_prints, nome, img.get_width(), img.get_height()]
	if img.save_png(caminho) == OK:
		print("[FOTO] " + caminho)

func _avancar(novo: int, espera := 0.5) -> void:
	_estagio = novo
	_etapa = 0
	_tentativas = 0
	_espera = espera

func _falhar_e_parar() -> void:
	Input.action_release("mover_direita")
	Input.action_release("mover_cima")
	_estagio = -1
	_resumo = _finalizar()

func _clicar_texto(texto: String) -> bool:
	var b := _achar_texto(_cena_atual(), texto) as Button
	if b == null:
		return false
	_clicar(b)
	return true

func _neutralizar_ia(bat) -> void:
	if bat.nave_inimiga != null and is_instance_valid(bat.nave_inimiga):
		bat.nave_inimiga.global_position = Vector3(70, Terreno.altura(70, 0) + 7.0, 0)
		bat.nave_inimiga._tempo_decisao = 999.0
		bat.nave_inimiga._alvo_captura = null
		var wps: Array[Vector3] = [Vector3(70, 0, 0)]
		bat.nave_inimiga._waypoints = wps
		bat.nave_inimiga._wp_idx = 0
	bat._intervalo_ia = 9999.0

func _criar_tropa(bat, tipo: String, dono: int, pos: Vector3) -> Node:
	var t = load("res://tropa.gd").new()
	t.dono = dono
	t.tipo = tipo
	bat.add_child(t)
	t.global_position = pos
	bat.tropas.append(t)
	return t

func _checar_agua(bat, tema: String, lagos: int, congelado: bool) -> void:
	var agua := _achar_nome(bat, "AguaVisualV14")
	_ok(tema + ": raiz da água presente", agua != null)
	if agua == null:
		return
	_ok(tema + ": tema da água é " + tema, String(agua.get_meta("tema", "")) == tema)
	_ok(tema + ": %d lago(s)/poça(s)" % lagos, int(agua.get_meta("lagos", -1)) == lagos)
	_ok(tema + ": congelado = %s" % str(congelado), bool(agua.get_meta("congelado", false)) == congelado)
	_ok(tema + ": margens ao redor da água", _contar_nome(agua, "Margem") >= lagos)
	_ok(tema + ": água sem colisão nova", _contar_tipo(agua, "CollisionShape3D") == 0 and _contar_tipo(agua, "StaticBody3D") == 0)
	var lago := _achar_nome(agua, "LagoCongeladoV14_0" if congelado else "LagoV14_0") as MeshInstance3D
	if lagos > 0:
		_ok(tema + ": malha do lago presente", lago != null)
	if lago != null:
		var mat := lago.material_override as ShaderMaterial
		_ok(tema + ": lago com shader animado (TIME)", mat != null and mat.shader != null and mat.shader.code.contains("TIME"))
	var marcacoes := _achar_nome(bat, "MarcacoesEstradaV14")
	_ok(tema + ": marcações de estrada presentes", marcacoes != null)
	if marcacoes != null:
		_ok(tema + ": faixas laterais nas estradas", int(marcacoes.get_meta("faixas_laterais", 0)) > 0)
		_ok(tema + ": linha central tracejada", int(marcacoes.get_meta("linhas_tracejadas", 0)) > 0)
		_ok(tema + ": marcações sem colisão", _contar_tipo(marcacoes, "CollisionShape3D") == 0)

## --- Menu / modos ---

func _estagio_menu_modos() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		_ok("menu: viewport real %dx%d" % [_largura, _altura], root.size == Vector2i(_largura, _altura))
		_ok("menu: título AIRMECH 3D", _achar_texto(cena, "AIRMECH 3D") != null)
		_ok("menu: rodapé v14", _achar_texto(cena, "v14") != null)
		_ok("menu: lago da Planície no fundo", _achar_nome(cena, "AguaVisualV14") != null and _contar_nome(cena, "LagoV14") >= 2)
		_ok("menu: estradas marcadas no fundo", _achar_nome(cena, "MarcacoesEstradaV14") != null)
		_foto("menu")
		if not _clicar_texto("JOGAR"):
			_ok("menu: clique real em JOGAR", false)
			_falhar_e_parar()
			return
		_etapa = 1
		_espera = 0.55
	elif _etapa == 1:
		if not _script_cena().contains("modos.gd"):
			_tentativas += 1
			if _tentativas > 30:
				_ok("modos: tela abriu pelo clique em JOGAR", false)
				_falhar_e_parar()
			_espera = 0.2
			return
		var botoes: Array = []
		_botoes(cena, botoes)
		_ok("modos: muitos botões presentes (%d)" % botoes.size(), botoes.size() >= 28)
		var voltar := _achar_texto(cena, "VOLTAR") as Button
		_ok("modos: VOLTAR existe", voltar != null)
		if voltar != null:
			var rect := voltar.get_global_rect()
			_ok("modos: VOLTAR cabe na altura %d (fim y=%.0f)" % [_altura, rect.position.y + rect.size.y], rect.position.y + rect.size.y <= float(_altura) + 1.0)
		_foto("modos")
		if not _clicar_texto("VOLTAR"):
			_ok("modos: clique real no VOLTAR", false)
			_falhar_e_parar()
			return
		_etapa = 2
		_espera = 0.55
	elif _etapa == 2:
		_ok("modos: VOLTAR voltou ao menu", _achar_texto(_cena_atual(), "AIRMECH 3D") != null)
		if not _clicar_texto("JOGAR"):
			_ok("menu: clique real em JOGAR (2ª vez)", false)
			_falhar_e_parar()
			return
		_etapa = 3
		_espera = 0.55
	elif _etapa == 3:
		if not _clicar_texto("BATALHA RÁPIDA  —  MAPA 1"):
			_ok("modos: clique real em Batalha Rápida Mapa 1", false)
			_falhar_e_parar()
			return
		_avancar(2, 0.8)

## --- Planície: água/HUD/animações/dia-noite/captura/vitória ---

func _estagio_planicie() -> void:
	var bat = _batalha_atual()
	if _etapa < 12 and (bat == null or not bat.pronto):
		_tentativas += 1
		if _tentativas > 60:
			_ok("planície: batalha abriu", false)
			_falhar_e_parar()
		_espera = 0.2
		return
	if _etapa == 0:
		_neutralizar_ia(bat)
		bat.definir_hora_visual(0.08)
		_checar_agua(bat, "planicie", 2, false)
		var agua := _achar_nome(bat, "AguaVisualV14")
		_ok("planície: rio presente", agua != null and int(agua.get_meta("rios", 0)) == 1 and _contar_nome(agua, "RioV14") >= 1)
		# Textura procedural do chão: material do terreno é shader.
		var terreno_mi := _achar_nome(bat, "Terreno") as MeshInstance3D
		if terreno_mi == null:
			# A malha do terreno fica na região de navegação; acha pela superfície.
			for filho in bat.get_children():
				if filho is NavigationRegion3D and filho.get_child_count() > 0:
					terreno_mi = filho.get_child(0) as MeshInstance3D
		var mat_chao: Material = null
		if terreno_mi != null and terreno_mi.mesh != null and terreno_mi.mesh.get_surface_count() > 0:
			mat_chao = terreno_mi.mesh.surface_get_material(0)
		_ok("planície: chão com textura procedural (shader)", mat_chao is ShaderMaterial)
		# HUD novo.
		var retrato := _achar_nome(bat, "RetratoNaveEquipadaV14") as TextureRect
		_ok("hud: retrato da nave equipada", retrato != null and retrato.texture != null)
		if retrato != null:
			_ok("hud: retrato mostra nave/skin atuais", String(retrato.get_meta("nave", "")) == "falcao" and String(retrato.get_meta("skin", "")) == "neon")
		var barra := _achar_nome(bat, "BarraEnergiaGradienteV14")
		_ok("hud: barra de energia em degradê", barra != null and bool(barra.get_meta("degrade", false)))
		_ok("hud: barra pulsa quando cheia", barra != null and bool(barra.get_meta("pulsa_cheia", false)) and bool(barra.pulsar_cheia))
		jogo.energia = jogo.energia_max()
		var botoes: Array = []
		_botoes(bat, botoes)
		var miniaturas := 0
		for b in botoes:
			if (b as Button).has_meta("miniatura_tropa") and (b as Button).icon != null:
				miniaturas += 1
		_ok("hud: botões do deck com miniatura (%d)" % miniaturas, miniaturas >= 3)
		# Aviso de conquista animado, sem cobrir o deck.
		jogo._fila_avisos.append("🏆 Conquista: Teste da v14  +50 moedas")
		# Tropas para animação + uma atravessando o lago.
		_soldado_teste = _criar_tropa(bat, "soldado", 0, Vector3(-46, Terreno.altura(-46, 10), 10))
		_tanque_teste = _criar_tropa(bat, "tanque", 0, Vector3(-40, Terreno.altura(-40, 10), 10))
		_drone_teste = _criar_tropa(bat, "drone", 0, Vector3(-34, Terreno.altura(-34, 10), 10))
		_tropa_agua = _criar_tropa(bat, "soldado", 0, Vector3(-52, Terreno.altura(-52, 15), 15))
		_tropa_agua.objetivo = bat.base_principal(1)
		for b in bat.bases:
			if not b.e_principal and _base_neutra == null:
				_base_neutra = b
		bat.focar_camera_mundo(-38.0)
		_etapa = 1
		_espera = 0.85
	elif _etapa == 1:
		var aviso := _achar_nome(root, "AvisoConquistaV14") as PanelContainer
		_ok("aviso: painel de conquista presente", aviso != null)
		if aviso != null:
			_ok("aviso: animado e sem cobrir o deck (meta)", bool(aviso.get_meta("animado", false)) and bool(aviso.get_meta("sem_cobrir_deck", false)))
			var deck_btn := _achar_texto(bat, "SOLDADO") as Button
			if deck_btn != null:
				var r_aviso := aviso.get_global_rect()
				var r_deck := deck_btn.get_global_rect()
				_ok("aviso: não intersecta o botão do deck", not r_aviso.intersects(r_deck))
				_ok("aviso: entrou na tela (x=%.0f)" % r_aviso.position.x, r_aviso.position.x >= 0.0)
		_foto("hud-novo", false)
		jogo._fila_avisos.clear()
		jogo._aviso_tempo = 0.0
		if jogo._aviso_no != null and is_instance_valid(jogo._aviso_no):
			jogo._aviso_no.visible = false
		# Animações das tropas marchando/voando.
		var pernas := []
		for filho in _soldado_teste._visual.get_children():
			if String(filho.name).begins_with("PivoPernaTropaV14"):
				pernas.append(filho)
		_ok("animação: soldado com pivôs de perna", pernas.size() >= 2)
		if pernas.size() >= 2:
			_ok("animação: pernas do soldado mexendo", absf(pernas[0].rotation.x) + absf(pernas[1].rotation.x) > 0.05)
		_ok("animação: torre do tanque balançando", _tanque_teste._torre_veiculo != null and absf(_tanque_teste._torre_veiculo.rotation.y) + absf(_tanque_teste._torre_veiculo.rotation.x) > 0.003)
		_ok("animação: drone balançando em voo", absf(_drone_teste._visual.rotation.z) > 0.005 or absf(_drone_teste._visual.position.y) > 0.005)
		_ok("animação: faróis presentes nas unidades", _contar_nome(bat, "ConeFarol") >= 4)
		# Nave inclinando ao mover (entrada real).
		_x_nave_antes = bat.nave_jogador.global_position.x
		Input.action_press("mover_direita")
		Input.action_press("mover_cima")
		_etapa = 2
		_espera = 0.55
	elif _etapa == 2:
		var nave = bat.nave_jogador
		_ok("animação: nave moveu com a entrada", nave.global_position.x > _x_nave_antes + 2.0)
		_ok("animação: nave inclinando (roll/pitch)", absf(nave._visual.rotation.z) + absf(nave._visual.rotation.x) > 0.03)
		bat.focar_camera_mundo(nave.global_position.x)
		_foto("nave-inclinando")
		Input.action_release("mover_direita")
		Input.action_release("mover_cima")
		# Transformação animada: meio do caminho mostra os dois visuais.
		nave.alternar_modo()
		_etapa = 3
		_espera = 0.16
	elif _etapa == 3:
		var nave = bat.nave_jogador
		_ok("transformação: dois visuais durante a animação", nave._visual.visible and nave._visual_mech.visible)
		_ok("transformação: painéis se abrindo", nave._paineis_transformacao != null and nave._paineis_transformacao.visible and nave._pivos_paineis.size() >= 4 and absf(nave._pivos_paineis[0].rotation.x) > 0.05)
		_etapa = 4
		_espera = 0.55
	elif _etapa == 4:
		var nave = bat.nave_jogador
		_ok("transformação: virou mech e painéis fecharam", nave.modo == "mech" and nave._visual_mech.visible and not nave._visual.visible and not nave._paineis_transformacao.visible)
		Input.action_press("mover_direita")
		_etapa = 5
		_espera = 0.55
	elif _etapa == 5:
		var nave = bat.nave_jogador
		Input.action_release("mover_direita")
		var soma_pernas := 0.0
		for perna in nave._pernas_mech:
			soma_pernas += absf(perna.rotation.x)
		_ok("animação: mech andando mexendo as pernas", nave._pernas_mech.size() >= 2 and soma_pernas > 0.05)
		var soma_bracos := 0.0
		for braco in nave._bracos_mech:
			soma_bracos += absf(braco.rotation.x)
		_ok("animação: mech balançando os braços", nave._bracos_mech.size() >= 2 and soma_bracos > 0.02)
		bat.focar_camera_mundo(nave.global_position.x)
		_foto("mech-andando")
		# Volta a nave para os prints de dia/noite com farol.
		nave.alternar_modo()
		_etapa = 6
		_espera = 0.65
	elif _etapa == 6:
		_ok("transformação: voltou a nave", bat.nave_jogador.modo == "nave" and bat.nave_jogador._visual.visible)
		# Tropa atravessando o lago sem travar.
		_ok("água: tropa atravessou o lago sem travar (x=%.0f)" % _tropa_agua.global_position.x, _tropa_agua.global_position.x > -27.0)
		bat.definir_hora_visual(0.08)
		bat.focar_camera_mundo(-38.0)
		_etapa = 7
		_espera = 0.45
	elif _etapa == 7:
		_ok("dia/noite: manhã clara", bat.fator_noite_visual() < 0.10 and bat.luz.light_energy > 0.8)
		_foto("batalha-manha")
		_foto("lago-planicie")
		bat.definir_hora_visual(0.48)
		_etapa = 8
		_espera = 0.45
	elif _etapa == 8:
		_ok("dia/noite: entardecer com sol laranja", bat.fator_noite_visual() > 0.15 and bat.fator_noite_visual() < 0.65 and bat.luz.light_color.r > bat.luz.light_color.b + 0.20)
		_foto("batalha-entardecer")
		bat.definir_hora_visual(0.62)
		_etapa = 9
		_espera = 0.45
	elif _etapa == 9:
		_ok("dia/noite: noite escura", bat.fator_noite_visual() > 0.90)
		var estrelas := _achar_nome(bat, "EstrelasNoiteV14") as Node3D
		_ok("dia/noite: estrelas visíveis à noite", estrelas != null and estrelas.visible and _contar_nome(bat, "EstrelaNoiteV14") >= 50)
		var luz_base := _achar_nome(bat.bases[0], "LuzNoiteBaseV14") as OmniLight3D
		_ok("dia/noite: luz da base acesa à noite", luz_base != null and luz_base.light_energy > 1.0)
		_ok("dia/noite: farol da nave aceso à noite", bat.nave_jogador._farol_nave != null and bat.nave_jogador._farol_nave.light_energy > 1.0)
		var decor := _achar_nome(bat, "Decoracoes")
		var mat_postes: StandardMaterial3D = decor.get_meta("material_luz_postes") if decor != null and decor.has_meta("material_luz_postes") else null
		_ok("dia/noite: postes acesos à noite", mat_postes != null and mat_postes.emission_energy_multiplier > 3.0)
		_foto("batalha-noite")
		# Qualidade Baixa: ciclo simplificado.
		jogo.qualidade = 0
		jogo.aplicar_qualidade()
		bat.definir_hora_visual(0.62)
		_etapa = 10
		_espera = 0.35
	elif _etapa == 10:
		_ok("qualidade baixa: sem ciclo completo (fator=%.2f)" % bat.fator_noite_visual(), bat.fator_noite_visual() <= 0.16)
		var estrelas := _achar_nome(bat, "EstrelasNoiteV14") as Node3D
		_ok("qualidade baixa: estrelas desligadas", estrelas == null or not estrelas.visible)
		_ok("qualidade baixa: sombras desligadas", not bat.luz.shadow_enabled)
		jogo.qualidade = 2
		jogo.aplicar_qualidade()
		bat.definir_hora_visual(0.08)
		# Captura real da base neutra (regressão).
		for g in bat.guardas.duplicate():
			if is_instance_valid(g) and g.base == _base_neutra:
				g.sofrer_dano(100000.0)
		_etapa = 11
		_espera = 0.4
	elif _etapa == 11:
		if _base_neutra == null or not is_instance_valid(_base_neutra):
			_ok("captura: base neutra continua válida", false)
			_falhar_e_parar()
			return
		if int(_base_neutra.guardas_vivos) > 0:
			_tentativas += 1
			if _tentativas > 30:
				_ok("captura: guardas removidos", false)
				_falhar_e_parar()
			_espera = 0.2
			return
		var nave = bat.nave_jogador
		nave.global_position = _base_neutra.global_position + Vector3(3.0, 7.0, 0)
		if nave.modo != "mech":
			nave.alternar_modo()
		bat.focar_camera_mundo(_base_neutra.global_position.x)
		_etapa = 12
		_espera = 0.7
	elif _etapa == 12:
		_ok("captura: mech capturando a base", bat.nave_jogador.modo == "mech" and _base_neutra.capturando_por == 0)
		_base_neutra.progresso_captura = 4.85
		_etapa = 13
		_espera = 0.6
	elif _etapa == 13:
		_ok("captura: base virou do jogador", int(_base_neutra.dono) == 0)
		var inimiga = bat.base_principal(1)
		inimiga.sofrer_dano(100000.0)
		_etapa = 14
		_espera = 1.7
	elif _etapa == 14:
		_ok("regressão: vitória ao destruir base inimiga", String(jogo.ultimo_resultado) == "vitoria")
		_ok("regressão: tela de fim abriu", _script_cena().contains("fim.gd"))
		_etapa = 15
		_espera = 1.6
	elif _etapa == 15:
		var cena := _cena_atual()
		_ok("fim vitória: confete caindo", _achar_nome(cena, "ConfeteVitoriaV14") != null)
		_ok("fim vitória: troféu animado", _achar_nome(cena, "TrofeuVitoriaV14") != null)
		_ok("fim vitória: barras de estatísticas", _contar_nome(cena, "BarraEstatisticaV14") >= 3)
		var rotulo := _achar_texto(cena, "Tempo de partida") as Label
		_ok("fim vitória: estatísticas entraram (alpha)", rotulo != null and rotulo.modulate.a > 0.8)
		_foto("vitoria-confete")
		if not _clicar_texto("MENU PRINCIPAL"):
			_ok("fim vitória: clique real em MENU PRINCIPAL", false)
			_falhar_e_parar()
			return
		_etapa = 16
		_espera = 0.55
	elif _etapa == 16:
		_ok("fim vitória: voltou ao menu", _achar_texto(_cena_atual(), "AIRMECH 3D") != null)
		jogo.iniciar_partida("rapida", "mapa1")
		change_scene_to_file("res://batalha.tscn")
		_avancar(3, 0.8)

## --- Derrota dramática ---

func _estagio_derrota() -> void:
	var bat = _batalha_atual()
	if _etapa == 0:
		if bat == null or not bat.pronto:
			_espera = 0.2
			return
		_neutralizar_ia(bat)
		var minha = bat.base_principal(0)
		minha.sofrer_dano(100000.0)
		_etapa = 1
		_espera = 1.7
	elif _etapa == 1:
		_ok("regressão: derrota ao perder a base", String(jogo.ultimo_resultado) == "derrota")
		_ok("regressão: tela de fim da derrota abriu", _script_cena().contains("fim.gd"))
		_etapa = 2
		_espera = 1.8
	elif _etapa == 2:
		var cena := _cena_atual()
		var overlay := _achar_nome(cena, "EscurecimentoDerrotaV14") as ColorRect
		_ok("fim derrota: fundo escureceu devagar", overlay != null and overlay.color.a > 0.30)
		_ok("fim derrota: sem confete", _achar_nome(cena, "ConfeteVitoriaV14") == null)
		_ok("fim derrota: título dramático presente", _achar_nome(cena, "TituloFimV14") != null and _achar_texto(cena, "DERROTA") != null)
		_foto("derrota")
		if not _clicar_texto("MENU PRINCIPAL"):
			_ok("fim derrota: clique real em MENU PRINCIPAL", false)
			_falhar_e_parar()
			return
		_etapa = 3
		_espera = 0.55
	elif _etapa == 3:
		_ok("fim derrota: voltou ao menu", _achar_texto(_cena_atual(), "AIRMECH 3D") != null)
		_mapa_idx = 0
		jogo.iniciar_partida("rapida", MAPAS_AGUA[0])
		change_scene_to_file("res://batalha.tscn")
		_avancar(4, 0.8)

## --- Selva / Pântano / Neve / Orbital ---

func _estagio_mapas() -> void:
	var bat = _batalha_atual()
	if bat == null or not bat.pronto:
		_tentativas += 1
		if _tentativas > 60:
			_ok("mapas: batalha abriu (%s)" % MAPAS_AGUA[_mapa_idx], false)
			_falhar_e_parar()
		_espera = 0.2
		return
	_neutralizar_ia(bat)
	var tema: String = TEMAS_AGUA[_mapa_idx]
	if tema == "selva":
		_checar_agua(bat, tema, 2, false)
		bat.focar_camera_mundo(-38.0)
		_foto("lago-selva")
	elif tema == "pantano":
		_checar_agua(bat, tema, 3, false)
		bat.focar_camera_mundo(-38.0)
		_foto("pocas-pantano")
	elif tema == "neve":
		_checar_agua(bat, tema, 2, true)
		bat.focar_camera_mundo(-38.0)
		_foto("lago-congelado-neve")
	elif tema == "orbital":
		_checar_agua(bat, tema, 0, false)
		bat.definir_hora_visual(0.08)
		_ok("orbital: luz da estação clara de manhã", bat.fator_noite_visual() < 0.10)
		bat.definir_hora_visual(0.62)
		_ok("orbital: penumbra com emergência", bat.fator_noite_visual() > 0.90 and float(bat.ciclo_dia_noite.emergencia) > 0.90)
		_ok("orbital: luz de emergência avermelhada", bat.luz.light_color.r > bat.luz.light_color.b + 0.25)
		var luz_base := _achar_nome(bat.bases[0], "LuzNoiteBaseV14") as OmniLight3D
		_ok("orbital: luz da base avermelhada na emergência", luz_base != null and luz_base.light_color.r > luz_base.light_color.b + 0.25)
		bat.focar_camera_mundo(-38.0)
		_foto("orbital-emergencia")
	_mapa_idx += 1
	if _mapa_idx < MAPAS_AGUA.size():
		jogo.iniciar_partida("rapida", MAPAS_AGUA[_mapa_idx])
		change_scene_to_file("res://batalha.tscn")
		_tentativas = 0
		_espera = 0.8
	else:
		jogo.iniciar_boss_rush()
		change_scene_to_file("res://batalha.tscn")
		_avancar(5, 0.8)

## --- Boss Rush: barra do chefe, pulso, Leviatã ---

func _estagio_boss_rush() -> void:
	var bat = _batalha_atual()
	if bat == null or not bat.pronto:
		_espera = 0.2
		return
	if _etapa == 0:
		if bat.em_preparo:
			bat.tempo_preparo = 0.05
			_espera = 0.4
			return
		if bat.chefe == null or not is_instance_valid(bat.chefe):
			_tentativas += 1
			if _tentativas > 40:
				_ok("boss rush: chefe apareceu", false)
				_falhar_e_parar()
			_espera = 0.2
			return
		var barra := _achar_nome(bat, "BarraChefeGradienteV14") as Control
		_ok("hud chefe: barra em degradê visível", barra != null and barra.is_visible_in_tree() and bool(barra.get_meta("degrade", false)))
		_ok("hud chefe: ícone de caveira", _achar_nome(bat, "IconeCaveiraChefeV14") != null)
		_escala_chefe_antes = bat.chefe._visual.scale.x
		# Leviatã manual só para conferir os tentáculos mexendo.
		var lev = load("res://nave.gd").new()
		lev.dono = 1
		lev.e_chefe = true
		lev.chefe_tipo = "leviata"
		lev.chefe_nome = "Leviatã do Pântano"
		lev.chefe_cor = Color(0.15, 0.5, 0.25)
		lev.chefe_escala = 2.4
		lev.hp = 900.0
		lev.hp_max = 900.0
		bat.add_child(lev)
		lev.global_position = Vector3(-30, Terreno.altura(-30, 8) + 8.0, 8)
		_leviata_teste = lev
		_rot_tentaculo_antes = lev._tentaculos[0].rotation.z if lev._tentaculos.size() > 0 else 0.0
		bat.focar_camera_mundo(-30.0)
		_etapa = 1
		_espera = 0.65
	elif _etapa == 1:
		_ok("animação: chefe pulsando/respirando", absf(bat.chefe._visual.scale.x - _escala_chefe_antes) > 0.004)
		_ok("animação: Leviatã com tentáculos", _leviata_teste != null and is_instance_valid(_leviata_teste) and _leviata_teste._tentaculos.size() >= 4)
		if _leviata_teste != null and is_instance_valid(_leviata_teste) and _leviata_teste._tentaculos.size() > 0:
			var raiz = _leviata_teste._tentaculos[0]
			_ok("animação: tentáculos mexendo", absf(raiz.rotation.z - _rot_tentaculo_antes) > 0.02 or absf(raiz.rotation.x) > 0.02)
			_leviata_teste.queue_free()
		_foto("boss-rush-chefe")
		bat.chefe.hp = 1.0
		bat.chefe.sofrer_dano(10.0)
		_etapa = 2
		_espera = 0.7
	elif _etapa == 2:
		_ok("boss rush: 1 chefe contado", int(jogo.boss_rush_derrotados) == 1)
		jogo.iniciar_partida("sobrevivencia", "mapa1")
		change_scene_to_file("res://batalha.tscn")
		_avancar(6, 0.8)

## --- Sobrevivência onda 1 ---

func _estagio_sobrevivencia() -> void:
	var bat = _batalha_atual()
	if bat == null or not bat.pronto:
		_espera = 0.2
		return
	if _etapa == 0:
		if bat.em_preparo:
			bat.tempo_preparo = 0.05
			_espera = 0.4
			return
		_ok("sobrevivência: onda 1 começou", int(bat.onda_atual) == 1)
		_etapa = 1
		_espera = 1.2
	elif _etapa == 1:
		var inimigos := 0
		for t in bat.tropas:
			if is_instance_valid(t) and t.dono == 1:
				inimigos += 1
		_ok("sobrevivência: inimigos da onda 1 em campo (%d)" % inimigos, inimigos > 0)
		_foto("sobrevivencia-onda1")
		jogo.iniciar_torneio_versus()
		change_scene_to_file("res://batalha.tscn")
		_avancar(7, 0.8)

## --- Torneio versus: empate com visual próprio ---

func _estagio_torneio_versus() -> void:
	if _etapa == 0:
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			_espera = 0.2
			return
		_ok("torneio versus: partida abriu com P2", bat.nave_jogador2 != null)
		# As duas bases caem juntas: empate, sem ponto, repete.
		bat.base_principal(0).sofrer_dano(100000.0)
		bat.base_principal(1).sofrer_dano(100000.0)
		_etapa = 1
		_espera = 2.0
	elif _etapa == 1:
		_ok("torneio versus: intervalo do empate abriu", _script_cena().contains("torneio_versus.gd"))
		_ok("torneio versus: empate sem ponto", int(jogo.torneio_versus_placar_p1) == 0 and int(jogo.torneio_versus_placar_p2) == 0)
		_ok("torneio versus: visual próprio do empate", _achar_nome(_cena_atual(), "EmpateVersusV14") != null)
		_ok("torneio versus: texto do empate mantido", _achar_texto(_cena_atual(), "Empate!") != null)
		_foto("empate-torneio-versus")
		if not _clicar_texto("DESISTIR"):
			_ok("torneio versus: clique real em DESISTIR", false)
			_falhar_e_parar()
			return
		_avancar(8, 0.9)

func _estagio_fim() -> void:
	_ok("fim: voltou ao menu", _achar_texto(_cena_atual(), "AIRMECH 3D") != null)
	_ok("fim: rodapé v14 no menu final", _achar_texto(_cena_atual(), "v14") != null)
	_foto("menu-final")
	_estagio = -1
	_resumo = _finalizar()

func _finalizar() -> String:
	var resumo := "[RESULTADO] %d PASS, %d FAIL, %d fotos, %.0fs" % [_pass, _fail, _fotos, _tempo_total]
	print(resumo)
	for linha in _log:
		if linha.begins_with("[FAIL]"):
			print(linha)
	quit()
	return resumo
