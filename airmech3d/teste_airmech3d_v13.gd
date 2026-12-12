## Teste automatizado do AirMech 3D v13 (Godot 4.6, headless Xvfb).
## Cobertura: passada puramente visual — céu/iluminação/névoa/sombras
## por mapa e por qualidade, decorações dobradas, nave/mech/tropas/
## guardas/torretas/chefes detalhados, explosão em camadas, rastro,
## clarão, fumaça de HP baixo, tremida, menu animado com ícones,
## moldura dourada, modos cabendo em 648 px com clique real, bases
## novas e captura mudando cor, regressão (vitória, Boss Rush 1
## chefe, Sobrevivência onda 1, torneio versus intervalo).
## Uso: xvfb-run -a Godot --path . --resolution 1152x648 -s
##   res://teste_airmech3d_v13.gd -- --res=1152x648
## Saída: [RESULTADO] e prints *-v13.png em workspace/airmech3d-prints/.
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
var _rotacao_antes := 0.0
var _base_neutra: Node = null
var _cor_bandeira_antes := Color.BLACK

const MAPAS_TESTE := ["mapa2", "mapa3", "mapa4", "mapa5", "mapa6", "mapa7"]
const TEMAS_TESTE := ["deserto", "neve", "vulcao", "selva", "pantano", "orbital"]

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
	print("[TESTE] v13 iniciado (config zerada, res=%dx%d)" % [_largura, _altura])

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
		jogo.qualidade = 2
		jogo.aplicar_qualidade()
		var menu = load("res://menu.tscn").instantiate()
		root.add_child(menu)
		current_scene = menu
		_estagio = 1
		_espera = 0.45
		return false
	match _estagio:
		1:
			_estagio_menu()
		2:
			_estagio_modos()
		3:
			_estagio_telas()
		4:
			_estagio_planicie()
		5:
			_estagio_mapas()
		6:
			_estagio_qualidade_baixa()
		7:
			_estagio_treino()
		8:
			_estagio_boss_rush()
		9:
			_estagio_sobrevivencia()
		10:
			_estagio_torneio_versus()
		11:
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

func _foto(nome: String) -> void:
	# Limpa o aviso dourado de conquista para o print ficar limpo.
	if jogo != null:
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
	var caminho := "%s/%s-%dx%d-v13.png" % [_pasta_prints, nome, img.get_width(), img.get_height()]
	if img.save_png(caminho) == OK:
		print("[FOTO] " + caminho)

func _avancar(novo: int, espera := 0.5) -> void:
	_estagio = novo
	_etapa = 0
	_tentativas = 0
	_espera = espera

func _falhar_e_parar() -> void:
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

func _cor_no(no: Node) -> Color:
	if no is MeshInstance3D:
		var mat = (no as MeshInstance3D).material_override
		if mat is StandardMaterial3D:
			return (mat as StandardMaterial3D).albedo_color
	return Color.BLACK

func _checar_ambiente(bat, tema: String, qualidade: int, rotulo: String) -> void:
	var amb := _achar_nome(bat, "AmbienteV13") as WorldEnvironment
	_ok(rotulo + ": WorldEnvironment presente", amb != null)
	if amb == null or amb.environment == null:
		return
	var env := amb.environment
	_ok(rotulo + ": tema do ambiente é " + tema, String(amb.get_meta("tema", "")) == tema)
	_ok(rotulo + ": céu procedural em degradê", env.background_mode == Environment.BG_SKY and env.sky != null and env.sky.sky_material is ProceduralSkyMaterial)
	_ok(rotulo + ": névoa de distância ligada", env.fog_enabled and env.fog_depth_end > env.fog_depth_begin)
	_ok(rotulo + ": qualidade registrada", int(amb.get_meta("qualidade", -1)) == qualidade)
	var luz := _achar_nome(bat, "LuzSolV13") as DirectionalLight3D
	_ok(rotulo + ": luz do sol presente", luz != null)
	if luz != null:
		_ok(rotulo + ": sombras " + ("ligadas" if qualidade > 0 else "desligadas na Baixa"), luz.shadow_enabled == (qualidade > 0))
		_ok(rotulo + ": tema da luz é " + tema, String(luz.get_meta("tema", "")) == tema)
	var decor := _achar_nome(bat, "Decoracoes")
	_ok(rotulo + ": decorações presentes", decor != null)
	if decor != null:
		var esperado := 18 if qualidade == 0 else (38 if qualidade == 1 else 52)
		_ok(rotulo + ": %d decorações pedidas" % esperado, int(decor.get_meta("quantidade_pedida", -1)) == esperado)
		_ok(rotulo + ": decorações colocadas >= 90%%", int(decor.get_meta("quantidade_colocada", 0)) >= int(esperado * 0.9))
		_ok(rotulo + ": postes de estrada presentes", int(decor.get_meta("postes_estrada", 0)) > 0 and _contar_nome(decor, "PosteEstrada") > 0)

## --- Menu / modos / telas ---

func _estagio_menu() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	_ok("menu: viewport real %dx%d" % [_largura, _altura], root.size == Vector2i(_largura, _altura))
	_ok("menu: título AIRMECH 3D", _achar_texto(cena, "AIRMECH 3D") != null)
	_ok("menu: rodapé v13", _achar_texto(cena, "v13") != null)
	var fundo := _achar_nome(cena, "FundoAnimadoMenu")
	_ok("menu: fundo animado presente", fundo != null)
	if fundo != null:
		_ok("menu: nuvens animadas (>=10)", int(fundo.get_meta("nuvens", 0)) >= 10)
		_ok("menu: estrelas/pontos de luz (>=40)", int(fundo.get_meta("estrelas", 0)) >= 40)
	_ok("menu: ambiente v13", _achar_nome(cena, "AmbienteV13") != null)
	_ok("menu: luz do sol v13 com sombra na Alta", _achar_nome(cena, "LuzSolV13") != null and (_achar_nome(cena, "LuzSolV13") as DirectionalLight3D).shadow_enabled)
	_ok("menu: bases decorativas novas (torre/bandeira)", _contar_nome(cena, "TorreCentral") >= 3 and _contar_nome(cena, "Bandeira") >= 3)
	var botoes: Array = []
	_botoes(cena, botoes)
	var com_icone := 0
	for b in botoes:
		if (b as Button).icon != null:
			com_icone += 1
	_ok("menu: botões principais com ícone (%d)" % com_icone, com_icone >= 8)
	var painel := _achar_nome(cena, "PainelMissoesDiarias") as PanelContainer
	_ok("menu: painel de missões com moldura", painel != null and painel.get_theme_stylebox("panel") != null)
	_foto("menu-novo")
	if not _clicar_texto("JOGAR"):
		_ok("menu: clique real em JOGAR", false)
		_falhar_e_parar()
		return
	_avancar(2, 0.55)

func _estagio_modos() -> void:
	var cena := _cena_atual()
	if _etapa == 0 and (cena == null or not _script_cena().contains("modos.gd")):
		_tentativas += 1
		if _tentativas > 30:
			_ok("modos: tela abriu pelo clique em JOGAR", false)
			_falhar_e_parar()
		_espera = 0.2
		return
	if _etapa == 0:
		_ok("modos: fundo em degradê v13", _achar_nome(cena, "FundoGradienteV13") != null)
		var botoes: Array = []
		_botoes(cena, botoes)
		_ok("modos: muitos botões presentes (%d)" % botoes.size(), botoes.size() >= 28)
		var voltar := _achar_texto(cena, "VOLTAR") as Button
		_ok("modos: VOLTAR existe", voltar != null)
		if voltar != null:
			var rect := voltar.get_global_rect()
			_ok("modos: VOLTAR cabe na altura %d (fim y=%.0f)" % [_altura, rect.position.y + rect.size.y], rect.position.y + rect.size.y <= float(_altura) + 1.0)
			_ok("modos: VOLTAR com ícone pequeno", voltar.icon != null)
			_ok("modos: botão continua compacto (h=%.0f)" % rect.size.y, rect.size.y <= 20.0)
		_foto("modos")
		if not _clicar_texto("VOLTAR"):
			_ok("modos: clique real no VOLTAR", false)
			_falhar_e_parar()
			return
		_etapa = 1
		_espera = 0.55
	elif _etapa == 1:
		_ok("modos: VOLTAR voltou ao menu", _achar_texto(_cena_atual(), "AIRMECH 3D") != null)
		if not _clicar_texto("LOJA"):
			_ok("menu: clique real em LOJA", false)
			_falhar_e_parar()
			return
		_avancar(3, 0.55)

func _estagio_telas() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0: # Loja
		if not _script_cena().contains("loja.gd"):
			_espera = 0.2
			return
		_ok("loja: fundo em degradê v13", _achar_nome(cena, "FundoGradienteV13") != null)
		var botoes: Array = []
		_botoes(cena, botoes)
		var com_icone := 0
		for b in botoes:
			if (b as Button).icon != null:
				com_icone += 1
		_ok("loja: abas/VOLTAR com ícone (%d)" % com_icone, com_icone >= 5)
		_foto("loja-moldura")
		if not _clicar_texto("VOLTAR"):
			_ok("loja: clique real no VOLTAR", false)
			_falhar_e_parar()
			return
		_etapa = 1
		_espera = 0.55
	elif _etapa == 1: # Menu -> Conquistas
		if not _clicar_texto("CONQUISTAS"):
			_espera = 0.2
			return
		_etapa = 2
		_espera = 0.55
	elif _etapa == 2:
		_ok("conquistas: abriu com fundo v13", _script_cena().contains("conquistas.gd") and _achar_nome(cena, "FundoGradienteV13") != null)
		_foto("conquistas")
		if not _clicar_texto("VOLTAR"):
			_ok("conquistas: clique real no VOLTAR", false)
			_falhar_e_parar()
			return
		_etapa = 3
		_espera = 0.55
	elif _etapa == 3: # Menu -> Opções
		if not _clicar_texto("OPÇÕES"):
			_espera = 0.2
			return
		_etapa = 4
		_espera = 0.55
	elif _etapa == 4:
		_ok("opções: abriu com fundo v13", _script_cena().contains("opcoes.gd") and _achar_nome(cena, "FundoGradienteV13") != null)
		_foto("opcoes")
		if not _clicar_texto("VOLTAR"):
			_ok("opções: clique real no VOLTAR", false)
			_falhar_e_parar()
			return
		_etapa = 5
		_espera = 0.55
	elif _etapa == 5: # Menu -> Hangar
		if not _clicar_texto("HANGAR"):
			_espera = 0.2
			return
		_etapa = 6
		_espera = 0.55
	elif _etapa == 6:
		_ok("hangar: abriu com fundo v13", _script_cena().contains("hangar.gd") and _achar_nome(cena, "FundoGradienteV13") != null)
		_foto("hangar")
		if not _clicar_texto("VOLTAR"):
			_ok("hangar: clique real no VOLTAR", false)
			_falhar_e_parar()
			return
		_etapa = 7
		_espera = 0.55
	elif _etapa == 7:
		_ok("telas: voltou ao menu", _achar_texto(_cena_atual(), "AIRMECH 3D") != null)
		jogo.iniciar_partida("rapida", "mapa1")
		change_scene_to_file("res://batalha.tscn")
		_avancar(4, 0.7)

## --- Planície detalhada + captura + vitória ---

func _estagio_planicie() -> void:
	var bat = _batalha_atual()
	if _etapa < 7 and (bat == null or not bat.pronto):
		_tentativas += 1
		if _tentativas > 60:
			_ok("planície: batalha abriu", false)
			_falhar_e_parar()
		_espera = 0.2
		return
	if _etapa == 0:
		_neutralizar_ia(bat)
		_checar_ambiente(bat, "planicie", 2, "planície")
		# Nave detalhada.
		var nave = bat.nave_jogador
		_ok("nave: cockpit de vidro", _achar_nome(nave, "CockpitVidro") != null)
		_ok("nave: pontas de asa", _contar_nome(nave, "PontaAsa") >= 2)
		_ok("nave: canhões laterais", _contar_nome(nave, "CanhaoLateral") >= 2)
		_ok("nave: luzes de navegação vermelha/verde", _achar_nome(nave, "LuzNavegacaoEsquerda") != null and _achar_nome(nave, "LuzNavegacaoDireita") != null)
		_ok("nave: chamas do motor", _contar_nome(nave, "ChamaMotor") >= 2)
		var rastro := _achar_nome(nave, "RastroMotor") as GPUParticles3D
		_ok("nave: rastro do motor emitindo em voo", rastro != null and rastro.emitting)
		_ok("mech: ombreiras/mochila/visor", _contar_nome(nave, "OmbreiraMech") >= 2 and _achar_nome(nave, "MochilaPropulsora") != null and _achar_nome(nave, "VisorMech") != null)
		# Bases novas.
		_ok("bases: torre central em todas", _contar_nome(bat, "TorreCentral") >= 4)
		_ok("bases: bandeira em todas", _contar_nome(bat, "Bandeira") >= 4)
		_ok("bases: anel de luz em todas", _contar_nome(bat, "AnelLuz") >= 4)
		_ok("bases: holofotes presentes", _contar_nome(bat, "Holofote") >= 8)
		_ok("bases: luz do topo presente", _contar_nome(bat, "LuzTopo") >= 4)
		var neutra = null
		var inimiga = null
		var jogador = null
		for b in bat.bases:
			if b.e_principal and b.dono == 0:
				jogador = b
			elif b.e_principal and b.dono == 1:
				inimiga = b
			elif not b.e_principal and neutra == null:
				neutra = b
		_base_neutra = neutra
		_ok("bases: neutra/jogador/inimiga existem", neutra != null and jogador != null and inimiga != null)
		if neutra != null:
			_cor_bandeira_antes = _cor_no(_achar_nome(neutra, "SegmentoBandeira"))
			_ok("bases: bandeira neutra cinza/branca", _cor_bandeira_antes.r > 0.35 and absf(_cor_bandeira_antes.r - _cor_bandeira_antes.b) < 0.18)
			_ok("bases: luz neutra branca", _cor_no(_achar_nome(neutra, "LuzTopo")).r > 0.85)
		if inimiga != null:
			_ok("bases: bandeira inimiga vermelha", _cor_no(_achar_nome(inimiga, "SegmentoBandeira")).r > _cor_no(_achar_nome(inimiga, "SegmentoBandeira")).b + 0.25)
		if jogador != null:
			_ok("bases: bandeira do jogador azul", _cor_no(_achar_nome(jogador, "SegmentoBandeira")).b > _cor_no(_achar_nome(jogador, "SegmentoBandeira")).r + 0.2)
		# Tropas detalhadas de cada categoria, perto da câmera.
		var tipos := ["soldado", "tanque", "drone", "bombardeiro", "caca"]
		for i in range(tipos.size()):
			var t = load("res://tropa.gd").new()
			t.dono = 0
			t.tipo = tipos[i]
			bat.add_child(t)
			t.global_position = Vector3(-48.0 + float(i) * 6.0, Terreno.altura(-48.0 + float(i) * 6.0, 6.0), 6.0)
			bat.tropas.append(t)
		_ok("tropas: capacete do soldado", _contar_nome(bat, "Capacete") >= 1)
		_ok("tropas: esteiras do tanque", _contar_nome(bat, "Esteira") >= 2)
		_ok("tropas: rotores do drone", _contar_nome(bat, "RotorDrone") >= 4)
		_ok("tropas: hélices do bombardeiro", _contar_nome(bat, "HeliceBombardeiro") >= 2)
		_ok("tropas: turbina do caça", _contar_nome(bat, "TurbinaCaca") >= 1)
		_ok("guardas: escudo/capacete", _contar_nome(bat, "EscudoGuarda") >= 1 and _contar_nome(bat, "CapaceteGuarda") >= 1)
		var rotor := _achar_nome(bat, "RotorDrone0") as Node3D
		_rotacao_antes = rotor.rotation.y if rotor != null else 0.0
		# HP baixo -> fumaça (nave do jogador).
		nave.hp = nave.hp_max * 0.2
		bat.focar_camera_mundo(-30.0)
		_etapa = 1
		_espera = 0.7
	elif _etapa == 1:
		var rotor := _achar_nome(bat, "RotorDrone0") as Node3D
		_ok("tropas: rotor girando de verdade", rotor != null and absf(rotor.rotation.y - _rotacao_antes) > 0.5)
		var fumaca := _achar_nome(bat.nave_jogador, "FumacaHpBaixo") as GPUParticles3D
		_ok("efeitos: fumaça com HP baixo emitindo", fumaca != null and fumaca.emitting)
		bat.nave_jogador.hp = bat.nave_jogador.hp_max
		_foto("batalha-planicie")
		# Explosão em camadas ao destruir tropa inimiga.
		var vitima = load("res://tropa.gd").new()
		vitima.dono = 1
		vitima.tipo = "tanque"
		bat.add_child(vitima)
		vitima.global_position = Vector3(-35.0, Terreno.altura(-35.0, 0.0), 0.0)
		bat.tropas.append(vitima)
		vitima.hp = 1.0
		vitima.sofrer_dano(10.0)
		_etapa = 2
		_espera = 0.25
	elif _etapa == 2:
		var explosao := _achar_nome(bat, "ExplosaoVisual")
		_ok("efeitos: explosão presente ao destruir tropa", explosao != null)
		if explosao != null:
			_ok("efeitos: explosão tem fogo", _achar_nome(explosao, "FogoExplosao") != null)
			_ok("efeitos: explosão tem fumaça", _achar_nome(explosao, "FumacaExplosao") != null)
			_ok("efeitos: explosão tem faíscas", _achar_nome(explosao, "FaiscasExplosao") != null)
			_ok("efeitos: explosão tem clarão de luz na Alta", _achar_nome(explosao, "ClaraoExplosao") != null)
		_foto("explosao-tropa")
		# Print das bases: câmera manual afastada (só para a foto).
		bat.set_process(false)
		bat.camera.global_position = Vector3(0, 58, 112)
		bat.camera.look_at(Vector3(0, 2, 0), Vector3.UP)
		_etapa = 3
		_espera = 0.35
	elif _etapa == 3:
		_foto("bases")
		bat.set_process(true)
		# Captura real: mata os guardas da neutra e fica de mech nela.
		for g in bat.guardas.duplicate():
			if is_instance_valid(g) and g.base == _base_neutra:
				g.sofrer_dano(100000.0)
		_etapa = 4
		_espera = 0.4
	elif _etapa == 4:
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
		_etapa = 5
		_espera = 0.55
	elif _etapa == 5:
		_ok("captura: nave virou mech", bat.nave_jogador.modo == "mech")
		_ok("captura: feixe de captura visível", _base_neutra.capturando_por == 0 and (_achar_nome(_base_neutra, "FeixeCaptura") as MeshInstance3D).visible)
		_foto("captura-base")
		# Acelera só o relógio da captura para o teste não esperar 5 s;
		# presença, troca de dono e cores passam pelo caminho real.
		_base_neutra.progresso_captura = 4.85
		_etapa = 6
		_espera = 0.6
	elif _etapa == 6:
		_ok("captura: base virou do jogador", int(_base_neutra.dono) == 0)
		var cor_depois := _cor_no(_achar_nome(_base_neutra, "SegmentoBandeira"))
		_ok("captura: bandeira mudou para azul", cor_depois.b > cor_depois.r + 0.2 and cor_depois != _cor_bandeira_antes)
		_ok("captura: luz mudou para azul", _cor_no(_achar_nome(_base_neutra, "LuzTopo")).b > _cor_no(_achar_nome(_base_neutra, "LuzTopo")).r + 0.2)
		_foto("base-capturada")
		# Vitória real destruindo a base inimiga.
		var inimiga = bat.base_principal(1)
		inimiga.sofrer_dano(100000.0)
		_etapa = 7
		_espera = 1.6
	elif _etapa == 7:
		_ok("regressão: vitória ao destruir base inimiga", String(jogo.ultimo_resultado) == "vitoria")
		_ok("regressão: tela de fim abriu", _script_cena().contains("fim.gd"))
		_foto("fim-vitoria")
		if not _clicar_texto("MENU PRINCIPAL"):
			_ok("regressão: clique em MENU PRINCIPAL", false)
			_falhar_e_parar()
			return
		_etapa = 8
		_espera = 0.55
	elif _etapa == 8:
		_ok("regressão: voltou ao menu", _achar_texto(_cena_atual(), "AIRMECH 3D") != null)
		_mapa_idx = 0
		jogo.iniciar_partida("rapida", MAPAS_TESTE[0])
		change_scene_to_file("res://batalha.tscn")
		_avancar(5, 0.7)

## --- Todos os outros mapas ---

func _estagio_mapas() -> void:
	var bat = _batalha_atual()
	if bat == null or not bat.pronto:
		_tentativas += 1
		if _tentativas > 60:
			_ok("mapas: batalha abriu (%s)" % MAPAS_TESTE[_mapa_idx], false)
			_falhar_e_parar()
		_espera = 0.2
		return
	_neutralizar_ia(bat)
	var tema: String = TEMAS_TESTE[_mapa_idx]
	_checar_ambiente(bat, tema, 2, tema)
	if tema == "pantano":
		var amb := _achar_nome(bat, "AmbienteV13") as WorldEnvironment
		_ok("pantano: névoa não clareia demais", amb != null and amb.environment.fog_light_energy <= 0.45)
	if tema == "deserto":
		var luz := _achar_nome(bat, "LuzSolV13") as DirectionalLight3D
		_ok("deserto: sol de entardecer quente e baixo", luz != null and luz.light_color.r > luz.light_color.b + 0.25 and luz.rotation_degrees.x > -42.0)
		bat.focar_camera_mundo(-30.0)
		_foto("batalha-deserto")
	if tema == "orbital":
		_ok("orbital: céu com planeta/estrelas", _contar_nome(bat, "PlanetaOrbital") >= 1 or _contar_nome(bat, "EstrelaOrbital") >= 1 or _achar_nome(bat, "CeuOrbital") != null)
		bat.focar_camera_mundo(-30.0)
		_foto("batalha-orbital")
	_mapa_idx += 1
	if _mapa_idx < MAPAS_TESTE.size():
		jogo.iniciar_partida("rapida", MAPAS_TESTE[_mapa_idx])
		change_scene_to_file("res://batalha.tscn")
		_tentativas = 0
		_espera = 0.7
	else:
		jogo.qualidade = 0
		jogo.aplicar_qualidade()
		jogo.iniciar_partida("rapida", "mapa1")
		change_scene_to_file("res://batalha.tscn")
		_avancar(6, 0.7)

func _estagio_qualidade_baixa() -> void:
	var bat = _batalha_atual()
	if bat == null or not bat.pronto:
		_espera = 0.2
		return
	if _etapa == 0:
		_neutralizar_ia(bat)
		_checar_ambiente(bat, "planicie", 0, "qualidade baixa")
		_ok("qualidade baixa: clima desligado", _achar_nome(bat, "Clima") == null)
		var vitima = load("res://tropa.gd").new()
		vitima.dono = 1
		vitima.tipo = "soldado"
		bat.add_child(vitima)
		vitima.global_position = Vector3(-40.0, Terreno.altura(-40.0, 0.0), 0.0)
		bat.tropas.append(vitima)
		vitima.hp = 1.0
		vitima.sofrer_dano(10.0)
		_etapa = 1
		_espera = 0.25
	elif _etapa == 1:
		var explosao := _achar_nome(bat, "ExplosaoVisual")
		_ok("qualidade baixa: explosão sem clarão de luz", explosao != null and _achar_nome(explosao, "ClaraoExplosao") == null)
		if explosao != null:
			var fogo := _achar_nome(explosao, "FogoExplosao") as GPUParticles3D
			_ok("qualidade baixa: menos partículas de fogo (%d)" % (fogo.amount if fogo != null else -1), fogo != null and fogo.amount <= 22)
		jogo.qualidade = 2
		jogo.aplicar_qualidade()
		jogo.iniciar_partida("treino", "mapa1")
		change_scene_to_file("res://batalha.tscn")
		_avancar(7, 0.7)

## --- Treino: nave/mech de perto ---

func _estagio_treino() -> void:
	var bat = _batalha_atual()
	if bat == null or not bat.pronto:
		_espera = 0.2
		return
	if _etapa == 0:
		var nave = bat.nave_jogador
		nave.global_position = Vector3(-36.0, Terreno.altura(-36.0, 0.0) + 7.0, 0.0)
		nave.rotation.y = 0.0
		if nave._visual != null:
			nave._visual.rotation.y = PI * 0.5
		bat.set_process(false)
		bat.camera.global_position = Vector3(-36.0, Terreno.altura(-36.0, 0.0) + 10.5, 17.0)
		bat.camera.look_at(nave.global_position, Vector3.UP)
		_etapa = 1
		_espera = 0.4
	elif _etapa == 1:
		_foto("nave-detalhada")
		bat.set_process(true)
		bat.nave_jogador.alternar_modo()
		_etapa = 2
		_espera = 0.55
	elif _etapa == 2:
		_ok("treino: mech detalhado visível", bat.nave_jogador.modo == "mech" and bat.nave_jogador._visual_mech.visible)
		bat.set_process(false)
		var nave = bat.nave_jogador
		if nave._visual_mech != null:
			nave._visual_mech.rotation.y = PI * 0.5
		bat.camera.global_position = nave.global_position + Vector3(0, 5.5, 15.0)
		bat.camera.look_at(nave.global_position + Vector3(0, 2.0, 0), Vector3.UP)
		_etapa = 3
		_espera = 0.35
	elif _etapa == 3:
		_foto("mech-detalhado")
		bat.set_process(true)
		jogo.iniciar_boss_rush()
		change_scene_to_file("res://batalha.tscn")
		_avancar(8, 0.7)

## --- Boss Rush: explosão de chefe + tremida ---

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
		_ok("boss rush: chefe com placas/antenas extras", _contar_nome(bat.chefe, "PlacaChefe") >= 2 and _contar_nome(bat.chefe, "AntenaChefe") >= 3)
		bat.chefe.global_position = Vector3(-35.0, Terreno.altura(-35.0, 0.0) + 8.0, 0.0)
		bat.focar_camera_mundo(-30.0)
		_etapa = 1
		_espera = 0.5
	elif _etapa == 1:
		_foto("chefe-detalhado")
		bat.chefe.hp = 1.0
		bat.chefe.sofrer_dano(10.0)
		_etapa = 2
		_espera = 0.10
	elif _etapa == 2:
		var explosao := _achar_nome(bat, "ExplosaoVisual")
		_ok("boss rush: explosão grande do chefe", explosao != null and float(explosao.get_meta("escala", 0.0)) >= 1.8)
		_ok("boss rush: tremida de tela ao cair o chefe", float(bat._tremida_tempo) > 0.0 or absf(bat.camera.h_offset) > 0.0 or absf(bat.camera.v_offset) > 0.0)
		_foto("explosao-chefe")
		_etapa = 3
		_espera = 0.55
	elif _etapa == 3:
		_ok("boss rush: 1 chefe contado", int(jogo.boss_rush_derrotados) == 1)
		_ok("boss rush: tremida voltou ao normal", absf(bat.camera.h_offset) < 0.001 and absf(bat.camera.v_offset) < 0.001)
		jogo.iniciar_partida("sobrevivencia", "mapa1")
		change_scene_to_file("res://batalha.tscn")
		_avancar(9, 0.7)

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
		_avancar(10, 0.7)

## --- Torneio versus: intervalo ---

func _estagio_torneio_versus() -> void:
	if _etapa == 0:
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			_espera = 0.2
			return
		_ok("torneio versus: partida abriu com P2", bat.nave_jogador2 != null)
		var inimiga = bat.base_principal(1)
		inimiga.sofrer_dano(100000.0)
		_etapa = 1
		_espera = 1.8
	elif _etapa == 1:
		_ok("torneio versus: intervalo abriu", _script_cena().contains("torneio_versus.gd"))
		_ok("torneio versus: placar P1 1 x 0", int(jogo.torneio_versus_placar_p1) == 1 and int(jogo.torneio_versus_placar_p2) == 0)
		_ok("torneio versus: fundo v13 no intervalo", _achar_nome(_cena_atual(), "FundoGradienteV13") != null)
		_foto("torneio-versus-intervalo")
		if not _clicar_texto("DESISTIR"):
			_ok("torneio versus: clique real em DESISTIR", false)
			_falhar_e_parar()
			return
		_avancar(11, 0.9)

func _estagio_fim() -> void:
	_ok("fim: voltou ao menu", _achar_texto(_cena_atual(), "AIRMECH 3D") != null)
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
