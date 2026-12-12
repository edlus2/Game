## Teste automatizado do AirMech 3D v12 (Godot 4.6, headless Xvfb).
## Cobertura: Mapa 7 - Estação Orbital (trancado → destrancado ao
## vencer o Pântano, tema/clima/música, história e final da
## campanha), naves novas Libélula e Mamute (loja + hangar), modo
## Defesa da Base (ondas, chefe na onda 5, moedas, recorde, fim),
## Missões da História (lista, capítulos trancados, Cap. 1 com
## objetivo no HUD, +150 e desbloqueio do Cap. 2, falha do Cap. 5
## com motivo), regressão v11 (Antiaérea/Médico, skin Neon, Boss
## Rush 5 chefes, torneio versus) e v10 (Pântano, Relâmpago/
## Fortaleza, Sobrevivência 2P).
## Uso: xvfb-run -a Godot --path . --resolution 1152x648 -s
##   res://teste_airmech3d_v12.gd -- --res=1152x648
## Saída: [RESULTADO] e prints em workspace/airmech3d-prints/.
extends SceneTree

var _fotos := 0
var _log: Array[String] = []
var _pass := 0
var _fail := 0
var _pasta_prints := "/home/hatch/workspace/airmech3d-prints"
var _estagio := -1
var _etapa := 0
var _estagio_espera := 0.0
var _clique_pendente := Vector2(-1, -1)
var _clique_fase := 0
var _resumo := ""
var jogo: Node = null
var sons: Node = null
var _tempo_autoload := 0.0
var _moedas_antes := 0
var _tentativas := 0
var _tempo_total := 0.0
var _inicio_msec := 0

func _initialize() -> void:
	_inicio_msec = Time.get_ticks_msec()
	var args := OS.get_cmdline_user_args()
	var largura := 1152
	var altura := 648
	for a in args:
		if String(a).begins_with("--res="):
			var partes := String(a).trim_prefix("--res=").split("x")
			largura = int(partes[0])
			altura = int(partes[1])
	root.size = Vector2i(largura, altura)
	DirAccess.remove_absolute("user://airmech3d_config.cfg")
	_estagio = 0
	print("[TESTE] v12 iniciado (config zerada, res=%dx%d)" % [largura, altura])

func _process(delta: float) -> bool:
	if _estagio == -1:
		return false
	# Vigia: nenhum estágio pode travar o teste para sempre.
	_tempo_total = (Time.get_ticks_msec() - _inicio_msec) / 1000.0
	if _tempo_total > 210.0:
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
	if _estagio_espera > 0.0:
		_estagio_espera -= delta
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
		# Começa com os mapas 1-6 abertos: o Mapa 7 está trancado e
		# destranca ao vencer o Pântano (estágio 5).
		var mapas16: Array[String] = ["mapa1", "mapa2", "mapa3", "mapa4", "mapa5", "mapa6"]
		jogo.mapas_desbloqueados = mapas16
		jogo.moedas = 30000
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
			_estagio_loja()
		4:
			_estagio_hangar()
		5:
			_estagio_campanha_mapa6()
		6:
			_estagio_campanha_mapa7()
		7:
			_estagio_defesa()
		8:
			_estagio_missoes()
		9:
			_estagio_missao_falha()
		10:
			_estagio_regressao()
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
	var tela := root.get_final_transform()
	_clique_pendente = tela * c.get_global_rect().get_center()
	_clique_fase = 0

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
	return current_scene

func _batalha_atual() -> Node:
	var cena := _cena_atual()
	if cena == null or cena.get_script() == null:
		return null
	if String(cena.get_script().resource_path).contains("batalha.gd"):
		return cena
	return null

func _botao_da_carta(cena: Node, nome: String) -> Button:
	var rot := _achar_por_texto(cena, nome)
	if rot == null:
		return null
	var no := rot.get_parent()
	while no != null and not (no is PanelContainer):
		no = no.get_parent()
	if no == null:
		return null
	for f in no.get_children():
		if f is VBoxContainer:
			for g in f.get_children():
				if g is Button:
					return g as Button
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
	var caminho := "%s/%s-%dx%d-v12.png" % [_pasta_prints, nome, img.get_width(), img.get_height()]
	var err := img.save_png(caminho)
	if err == OK:
		print("[FOTO] " + caminho)

func _avancar(novo: int, espera := 0.5) -> void:
	_estagio = novo
	_etapa = 0
	_tentativas = 0
	_estagio_espera = espera

func _falhar_e_parar() -> void:
	_estagio = -1
	_resumo = _finalizar()

## Clica num botão pelo texto; devolve false se não achou.
func _clicar_texto(texto: String) -> bool:
	var cena := _cena_atual()
	if cena == null:
		return false
	var b := _achar_por_texto(cena, texto) as Button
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
	for t in bat.tropas.duplicate():
		if is_instance_valid(t) and t.dono == 1:
			t.queue_free()

func _matar_inimigos_onda(bat) -> void:
	if bat == null:
		return
	for t in bat.tropas.duplicate():
		if is_instance_valid(t) and int(t.get("dono")) == 1:
			t.sofrer_dano(10000.0)
	if bat.chefe != null and is_instance_valid(bat.chefe) and not bat.chefe.esta_morto():
		bat.chefe.sofrer_dano(100000.0)

func _rolar_loja(cena: Node, para_baixo: bool) -> void:
	var rol := _achar_por_nome(cena, "RolagemLoja") as ScrollContainer
	if rol != null:
		rol.scroll_vertical = 100000 if para_baixo else 0

# ---------- estágios v12 ----------

func _estagio_menu() -> void:
	var menu := _cena_atual()
	if menu == null:
		return
	_ok("menu: rodapé mostra v12", _achar_por_texto(menu, "v12") != null)
	_ok("totais: 11 naves, 15 tropas, 14 skins, 7 mapas, 5 chefes, 18 conquistas",
		Dados.ORDEM_NAVES.size() == 11 and Dados.ORDEM_TODAS_TROPAS.size() == 15
		and Dados.ORDEM_SKINS.size() == 14 and Dados.ORDEM_MAPAS.size() == 7
		and Dados.ORDEM_CHEFES.size() == 5 and Dados.ORDEM_CONQUISTAS.size() == 18)
	_ok("mapa7: Estação Orbital, spawn 4s, HP +75%, tema orbital",
		String(Dados.MAPAS["mapa7"]["nome"]) == "Estação Orbital"
		and float(Dados.MAPAS["mapa7"]["intervalo_ia"]) == 4.0
		and float(Dados.MAPAS["mapa7"]["hp_mult_inimigo"]) == 1.75
		and String(Dados.MAPAS["mapa7"]["tema"]) == "orbital"
		and String(Dados.MAPAS["mapa6"]["proximo"]) == "mapa7")
	_ok("mapa7: trancado no início do teste", not jogo.mapa_desbloqueado("mapa7"))
	_foto("menu-v12")
	if not _clicar_texto("JOGAR"):
		_falhar_e_parar()
		return
	_avancar(2, 0.8)

func _estagio_modos() -> void:
	var modos := _cena_atual()
	if modos == null:
		return
	var mapa7 := _achar_por_texto(modos, "MAPA 7: ESTAÇÃO ORBITAL") as Button
	_ok("modos: MAPA 7 trancado mostra o requisito", mapa7 != null and mapa7.disabled
		and String(mapa7.text).contains("Vença o mapa Pântano"))
	_ok("modos: botão DEFESA DA BASE existe", _achar_por_texto(modos, "DEFESA DA BASE") != null)
	_ok("modos: botão MISSÕES DA HISTÓRIA existe", _achar_por_texto(modos, "MISSÕES DA HISTÓRIA") != null)
	_ok("modos: TORNEIO VERSUS 2P existe (regressão v11)", _achar_por_texto(modos, "TORNEIO VERSUS 2P") != null)
	_ok("modos: SOBREVIVÊNCIA 2 JOGADORES existe (regressão v10)", _achar_por_texto(modos, "SOBREVIVÊNCIA  —  2 JOGADORES") != null)
	var voltar := _achar_por_texto(modos, "VOLTAR") as Button
	_ok("modos: VOLTAR existe", voltar != null)
	if voltar != null:
		var fim_y := voltar.get_global_rect().end.y
		_ok("modos: tudo cabe em 648px com Mapa 7 + Defesa + Missões (fim=%.0f)" % fim_y, fim_y <= 648.0)
	_foto("modos-novos")
	if voltar == null:
		_falhar_e_parar()
		return
	_clicar(voltar)
	_avancar(3, 0.8)

## Loja: compra Libélula e Mamute (naves novas), equipa o Mamute;
## regressão v11/v10: Antiaérea, Médico e skin Neon.
func _estagio_loja() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		if not _clicar_texto("LOJA"):
			return
		_etapa = 1
		_estagio_espera = 0.8
	elif _etapa == 1:
		_ok("loja: LIBÉLULA e MAMUTE existem", _achar_por_texto(cena, "LIBÉLULA") != null
			and _achar_por_texto(cena, "MAMUTE") != null)
		_ok("loja: RELÂMPAGO e FORTALEZA existem (regressão v10)",
			_achar_por_texto(cena, "RELÂMPAGO") != null and _achar_por_texto(cena, "FORTALEZA") != null)
		var dl: Dictionary = Dados.NAVES["libelula"]
		_ok("libelula: 900 moedas, vel +70%, HP -40%, dano -20%, ataque rapidíssimo",
			int(dl["preco"]) == 900 and float(dl["vel_mult"]) == 1.7 and float(dl["hp_mult"]) == 0.6
			and float(dl["dano_mult"]) == 0.8 and float(dl["int_mult"]) < 0.5)
		var dm: Dictionary = Dados.NAVES["mamute"]
		_ok("mamute: 1800 moedas, dano +80%, HP +60%, vel -50%, ataque lento",
			int(dm["preco"]) == 1800 and float(dm["dano_mult"]) == 1.8 and float(dm["hp_mult"]) == 1.6
			and float(dm["vel_mult"]) == 0.5 and float(dm["int_mult"]) > 1.3)
		_rolar_loja(cena, true)
		_etapa = 2
		_estagio_espera = 0.4
	elif _etapa == 2:
		var b := _botao_da_carta(cena, "LIBÉLULA")
		_ok("loja: botão Libélula COMPRAR — 900", b != null and String(b.text).contains("COMPRAR — 900"))
		if b == null:
			_falhar_e_parar()
			return
		_clicar(b)
		_etapa = 3
		_estagio_espera = 0.8
	elif _etapa == 3:
		_ok("loja: Libélula comprada", jogo.naves_possuidas.has("libelula"))
		var b := _botao_da_carta(cena, "MAMUTE")
		_ok("loja: botão Mamute COMPRAR — 1800", b != null and String(b.text).contains("COMPRAR — 1800"))
		if b == null:
			_falhar_e_parar()
			return
		_clicar(b)
		_etapa = 4
		_estagio_espera = 0.8
	elif _etapa == 4:
		_ok("loja: Mamute comprado", jogo.naves_possuidas.has("mamute"))
		_foto("loja-naves-novas")
		var b := _botao_da_carta(cena, "MAMUTE")
		_ok("loja: Mamute mostra EQUIPAR", b != null and String(b.text).contains("EQUIPAR"))
		if b == null:
			_falhar_e_parar()
			return
		_clicar(b)
		_etapa = 5
		_estagio_espera = 0.8
	elif _etapa == 5:
		_ok("loja: Mamute equipado", jogo.nave_equipada == "mamute")
		_rolar_loja(cena, false)
		_etapa = 6
		_estagio_espera = 0.4
	elif _etapa == 6:
		if not _clicar_texto("SOLDADOS"):
			return
		_etapa = 7
		_estagio_espera = 0.8
	elif _etapa == 7:
		_rolar_loja(cena, true)
		_etapa = 8
		_estagio_espera = 0.4
	elif _etapa == 8:
		var b := _botao_da_carta(cena, "ANTIAÉREA")
		if b == null:
			_falhar_e_parar()
			return
		_clicar(b)
		_etapa = 9
		_estagio_espera = 0.8
	elif _etapa == 9:
		_ok("loja: Antiaérea comprada (regressão v11)", jogo.tropas_possuidas.has("antiaerea"))
		var b := _botao_da_carta(cena, "MÉDICO DE COMBATE")
		if b == null:
			_falhar_e_parar()
			return
		_clicar(b)
		_etapa = 10
		_estagio_espera = 0.8
	elif _etapa == 10:
		_ok("loja: Médico comprado (regressão v11)", jogo.tropas_possuidas.has("medico"))
		_rolar_loja(cena, false)
		_etapa = 11
		_estagio_espera = 0.4
	elif _etapa == 11:
		if not _clicar_texto("SKINS"):
			return
		_etapa = 12
		_estagio_espera = 0.8
	elif _etapa == 12:
		_rolar_loja(cena, true)
		_etapa = 13
		_estagio_espera = 0.4
	elif _etapa == 13:
		var b := _botao_da_carta(cena, "NEON")
		if b == null:
			_falhar_e_parar()
			return
		_clicar(b)
		_etapa = 14
		_estagio_espera = 0.8
	elif _etapa == 14:
		_ok("loja: Neon comprada (regressão v11)", jogo.skins_possuidas.has("neon"))
		var voltar := _achar_por_texto(cena, "VOLTAR") as Button
		if voltar == null:
			_falhar_e_parar()
			return
		_clicar(voltar)
		_avancar(4, 0.8)

## Hangar: a nave equipada (Mamute) aparece no topo.
func _estagio_hangar() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		if not _clicar_texto("HANGAR / TROPAS"):
			return
		_etapa = 1
		_estagio_espera = 0.8
	elif _etapa == 1:
		_ok("hangar: nave equipada é o Mamute", _achar_por_texto(cena, "Nave: Mamute") != null)
		_ok("hangar: ANTIAÉREA e MÉDICO aparecem (regressão v11)",
			_achar_por_texto(cena, "ANTIAÉREA") != null and _achar_por_texto(cena, "MÉDICO DE COMBATE") != null)
		_foto("hangar-nave-nova")
		var voltar := _achar_por_texto(cena, "VOLTAR") as Button
		if voltar == null:
			_falhar_e_parar()
			return
		_clicar(voltar)
		_avancar(5, 0.8)

## Campanha Mapa 6 (Pântano): vencer destranca o Mapa 7 (e NÃO é
## mais o final da campanha).
func _estagio_campanha_mapa6() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		if not _clicar_texto("JOGAR"):
			return
		_etapa = 1
		_estagio_espera = 0.8
	elif _etapa == 1:
		if not _clicar_texto("CAMPANHA  —  MAPA 6: PÂNTANO"):
			_ok("modos: botão CAMPANHA MAPA 6 existe", false)
			_falhar_e_parar()
			return
		_etapa = 2
		_estagio_espera = 0.8
	elif _etapa == 2:
		# História do Pântano: pula para a batalha.
		if not _clicar_texto("PULAR"):
			return
		_etapa = 3
		_estagio_espera = 1.2
	elif _etapa == 3:
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			return
		_ok("pantano: tema pantano na batalha (regressão v10)", Terreno.tema_atual == "pantano")
		_ok("pantano: música do Pântano tocando (regressão v10)", sons != null and String(sons.musica_atual) == "pantano")
		_neutralizar_ia(bat)
		var base_ini = bat.base_principal(1)
		_ok("pantano: base inimiga existe", base_ini != null)
		if base_ini == null:
			_falhar_e_parar()
			return
		base_ini.sofrer_dano(100000.0)
		_etapa = 4
		_estagio_espera = 1.8
	elif _etapa == 4:
		# Sem tela de final: vai direto à tela de fim, com o aviso
		# do Mapa 7 desbloqueado.
		_ok("mapa6: vitória destrancou o Mapa 7", jogo.mapa_desbloqueado("mapa7"))
		_ok("mapa6: fim mostra o Mapa 7 desbloqueado",
			_achar_por_texto(cena, "Novo mapa desbloqueado: Estação Orbital") != null)
		_foto("fim-mapa6-desbloqueia-orbital")
		if not _clicar_texto("MENU PRINCIPAL"):
			return
		_avancar(6, 0.8)

## Campanha Mapa 7 (Estação Orbital): história, tema/clima/música,
## vitória → final da campanha → tela de fim.
func _estagio_campanha_mapa7() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		if not _clicar_texto("JOGAR"):
			return
		_etapa = 1
		_estagio_espera = 0.8
	elif _etapa == 1:
		var b := _achar_por_texto(cena, "CAMPANHA  —  MAPA 7: ESTAÇÃO ORBITAL") as Button
		_ok("modos: CAMPANHA MAPA 7 destrancado", b != null and not b.disabled)
		if b == null:
			_falhar_e_parar()
			return
		_clicar(b)
		_etapa = 2
		_estagio_espera = 0.8
	elif _etapa == 2:
		_ok("historia: fala da General fugindo para a estação orbital",
			_achar_por_texto(cena, "Estação Orbital é a minha última fortaleza") != null)
		_foto("historia-orbital")
		if not _clicar_texto("PULAR"):
			return
		_etapa = 3
		_estagio_espera = 1.2
	elif _etapa == 3:
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			return
		_ok("orbital: tema orbital na batalha", Terreno.tema_atual == "orbital")
		_ok("orbital: música Órbita tocando", sons != null and String(sons.musica_atual) == "orbital")
		_ok("orbital: céu com planeta/estrelas na cena", _achar_por_nome(bat, "CeuOrbital") != null)
		_ok("orbital: clima de meteoros ativo", bat._clima != null and bat._clima.get_child_count() > 0)
		_neutralizar_ia(bat)
		# Câmera no meio do mapa para o print mostrar a estação.
		bat.nave_jogador.global_position = Vector3(-10, Terreno.altura(-10, 0) + 7.0, 0)
		_etapa = 4
		_estagio_espera = 1.2
	elif _etapa == 4:
		var bat = _batalha_atual()
		if bat == null:
			return
		_foto("batalha-estacao-orbital")
		var base_ini = bat.base_principal(1)
		if base_ini == null:
			_falhar_e_parar()
			return
		base_ini.sofrer_dano(100000.0)
		_etapa = 5
		_estagio_espera = 1.8
	elif _etapa == 5:
		# Final da campanha (história) antes da tela de fim.
		_ok("final: tela A GUERRA ACABOU ao vencer o Mapa 7",
			_achar_por_texto(cena, "A GUERRA ACABOU") != null)
		_ok("final: fala das sete terras e o céu",
			_achar_por_texto(cena, "sete terras — e o céu — estão livres") != null)
		_foto("fim-final-campanha-mapa7")
		if not _clicar_texto("PULAR"):
			return
		_etapa = 6
		_estagio_espera = 0.8
	elif _etapa == 6:
		_ok("final: tela de fim mostra VITÓRIA", _achar_por_texto(cena, "VITÓRIA!") != null)
		if not _clicar_texto("MENU PRINCIPAL"):
			return
		_avancar(7, 0.8)

## Defesa da Base: ondas pagam moedas, chefe na onda 5, base cai
## → fim com ondas/moedas/recorde.
func _estagio_defesa() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		if not _clicar_texto("JOGAR"):
			return
		_etapa = 1
		_estagio_espera = 0.8
	elif _etapa == 1:
		if not _clicar_texto("DEFESA DA BASE"):
			_ok("modos: botão DEFESA DA BASE clicável", false)
			_falhar_e_parar()
			return
		_etapa = 2
		_estagio_espera = 1.2
	elif _etapa == 2:
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			return
		_ok("defesa: modo defesa ativo", String(jogo.modo) == "defesa")
		_ok("defesa: sem base inimiga principal", bat.base_principal(1) == null)
		_ok("defesa: 2 bases neutras capturáveis", bat.bases.size() == 3)
		_ok("defesa: sem nave inimiga", bat.nave_inimiga == null)
		_ok("defesa: preparo antes da onda 1", bat.em_preparo)
		bat.tempo_preparo = 0.05
		_etapa = 3
		_estagio_espera = 0.6
	elif _etapa == 3:
		var bat = _batalha_atual()
		if bat == null:
			return
		_ok("defesa: onda 1 começou", bat.onda_atual == 1)
		_etapa = 4
		_estagio_espera = 0.3
	elif _etapa == 4:
		# Mata a onda 1 inteira (fila + tropas) até ela fechar.
		var bat = _batalha_atual()
		if bat == null:
			return
		_matar_inimigos_onda(bat)
		_tentativas += 1
		if jogo.ondas_sobrevividas >= 1:
			_ok("defesa: onda 1 vencida conta como sobrevivida", true)
			# Pula para a onda 5 (chefe): preparo curto.
			bat.onda_atual = 4
			bat.em_preparo = true
			bat.tempo_preparo = 0.05
			_tentativas = 0
			_etapa = 5
			_estagio_espera = 0.8
		elif _tentativas > 60:
			_ok("defesa: onda 1 vencida conta como sobrevivida", false)
			_falhar_e_parar()
			return
		else:
			_estagio_espera = 0.3
	elif _etapa == 5:
		var bat = _batalha_atual()
		if bat == null:
			return
		_ok("defesa: onda 5 é do chefe", bat.onda_atual == 5)
		_ok("defesa: chefe Destruidor na onda 5",
			bat.chefe != null and is_instance_valid(bat.chefe) and String(bat.chefe.chefe_tipo) == "destruidor")
		# Traz o chefe para perto da câmera para o print.
		if bat.chefe != null and is_instance_valid(bat.chefe):
			bat.chefe.global_position = Vector3(-20, Terreno.altura(-20, 0) + 7.0, 0)
		bat.nave_jogador.global_position = Vector3(-40, Terreno.altura(-40, 0) + 7.0, 0)
		_etapa = 6
		_estagio_espera = 1.0
	elif _etapa == 6:
		var bat = _batalha_atual()
		if bat == null:
			return
		_foto("defesa-onda5-chefe")
		_moedas_antes = int(jogo.moedas)
		_etapa = 7
		_estagio_espera = 0.3
	elif _etapa == 7:
		var bat = _batalha_atual()
		if bat == null:
			return
		_matar_inimigos_onda(bat)
		_tentativas += 1
		if jogo.ondas_sobrevividas >= 5:
			_ok("defesa: onda 5 (chefe) vencida", true)
			_ok("defesa: chefe da onda 5 contou para a conquista", int(jogo.chefes_derrotados) >= 1)
			# A base cai: fim da Defesa.
			var base_jog = bat.base_principal(0)
			if base_jog == null:
				_falhar_e_parar()
				return
			base_jog.sofrer_dano(100000.0)
			_tentativas = 0
			_etapa = 8
			_estagio_espera = 1.8
		elif _tentativas > 60:
			_ok("defesa: onda 5 (chefe) vencida", false)
			_falhar_e_parar()
			return
		else:
			_estagio_espera = 0.3
	elif _etapa == 8:
		_ok("defesa: fim mostra BASE CAIU", _achar_por_texto(cena, "BASE CAIU!") != null)
		_ok("defesa: fim mostra ondas e recorde",
			_achar_por_texto(cena, "sobreviveu a 5 ondas") != null
			and _achar_por_texto(cena, "Recorde: 5") != null)
		_ok("defesa: moedas ganhas = 5 ondas x 20", int(jogo.moedas_ganhas) == 100)
		_ok("defesa: recorde salvo = 5", int(jogo.defesa_recorde) == 5)
		_foto("fim-defesa")
		if not _clicar_texto("MENU PRINCIPAL"):
			return
		_avancar(8, 0.8)

## Missões da História: lista, Cap. 1 (objetivo no HUD, +150,
## desbloqueia o Cap. 2).
func _estagio_missoes() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		if not _clicar_texto("JOGAR"):
			return
		_etapa = 1
		_estagio_espera = 0.8
	elif _etapa == 1:
		if not _clicar_texto("MISSÕES DA HISTÓRIA"):
			_ok("modos: botão MISSÕES DA HISTÓRIA clicável", false)
			_falhar_e_parar()
			return
		_etapa = 2
		_estagio_espera = 0.8
	elif _etapa == 2:
		_ok("missoes: lista mostra os 5 capítulos",
			_achar_por_texto(cena, "CAPÍTULO 1 — Primeiro Contato") != null
			and _achar_por_texto(cena, "CAPÍTULO 5 — O Último Bastião") != null)
		var cap2 := _achar_por_texto(cena, "CAPÍTULO 2 — Cerco no Deserto") as Button
		_ok("missoes: Cap. 2 trancado no início", cap2 != null and cap2.disabled)
		var cap1 := _achar_por_texto(cena, "CAPÍTULO 1 — Primeiro Contato") as Button
		_ok("missoes: Cap. 1 destrancado com objetivo e prêmio",
			cap1 != null and not cap1.disabled
			and String(cap1.text).contains("Capture 2 bases neutras")
			and String(cap1.text).contains("+150 moedas"))
		_foto("lista-missoes")
		if cap1 == null:
			_falhar_e_parar()
			return
		_moedas_antes = int(jogo.moedas)
		_clicar(cap1)
		_etapa = 3
		_estagio_espera = 0.8
	elif _etapa == 3:
		_ok("missoes: diálogo antes do Cap. 1",
			_achar_por_texto(cena, "CAPÍTULO 1 — PRIMEIRO CONTATO") != null)
		if not _clicar_texto("PULAR"):
			return
		_etapa = 4
		_estagio_espera = 1.2
	elif _etapa == 4:
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			return
		_ok("missoes: modo missao no Cap. 1", String(jogo.modo) == "missao" and int(jogo.missao_capitulo) == 1)
		_neutralizar_ia(bat)
		_etapa = 5
		_estagio_espera = 0.6
	elif _etapa == 5:
		var bat = _batalha_atual()
		if bat == null:
			return
		_ok("missoes: HUD mostra o objetivo com progresso",
			_achar_por_texto(bat.hud, "OBJETIVO: Capture 2 bases neutras") != null)
		_foto("missao-objetivo")
		# Cumpre o objetivo: captura as 2 neutras (troca de dono
		# pelo mesmo caminho da captura real).
		for b in bat.bases:
			if not b.e_principal and b.dono == 2:
				b._trocar_dono(0)
		_etapa = 6
		_estagio_espera = 1.8
	elif _etapa == 6:
		# Diálogo de depois do capítulo.
		_ok("missoes: diálogo depois do Cap. 1",
			_achar_por_texto(cena, "As duas bases são nossas") != null)
		if not _clicar_texto("PULAR"):
			return
		_etapa = 7
		_estagio_espera = 0.8
	elif _etapa == 7:
		_ok("missoes: fim mostra CAPÍTULO 1 CUMPRIDO",
			_achar_por_texto(cena, "CAPÍTULO 1 CUMPRIDO!") != null)
		_ok("missoes: primeira vitória pagou +150", int(jogo.moedas_ganhas) == 150
			and int(jogo.moedas) >= _moedas_antes + 150)
		_ok("missoes: Cap. 2 desbloqueado", int(jogo.missao_desbloqueado) >= 2)
		_ok("missoes: fim avisa o novo capítulo",
			_achar_por_texto(cena, "Novo capítulo desbloqueado: Capítulo 2") != null)
		_foto("fim-missao-cap1")
		if not _clicar_texto("LISTA DE MISSÕES"):
			return
		_etapa = 8
		_estagio_espera = 0.8
	elif _etapa == 8:
		var cap2 := _achar_por_texto(cena, "CAPÍTULO 2 — Cerco no Deserto") as Button
		_ok("missoes: Cap. 2 destrancado na lista", cap2 != null and not cap2.disabled)
		_ok("missoes: Cap. 1 marcado como concluído (✓)",
			_achar_por_texto(cena, "✓ CAPÍTULO 1") != null)
		if not _clicar_texto("VOLTAR"):
			return
		_etapa = 9
		_estagio_espera = 0.8
	elif _etapa == 9:
		if not _clicar_texto("VOLTAR"):
			return
		_avancar(9, 0.8)

## Falha do Cap. 5: destruir a base inimiga antes de capturar
## todas as neutras mostra o motivo na tela de fim.
func _estagio_missao_falha() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		# Atalho do teste: libera o Cap. 5 para testar a falha.
		jogo.missao_desbloqueado = 5
		if not _clicar_texto("JOGAR"):
			return
		_etapa = 1
		_estagio_espera = 0.8
	elif _etapa == 1:
		if not _clicar_texto("MISSÕES DA HISTÓRIA"):
			return
		_etapa = 2
		_estagio_espera = 0.8
	elif _etapa == 2:
		var cap5 := _achar_por_texto(cena, "CAPÍTULO 5 — O Último Bastião") as Button
		_ok("missoes: Cap. 5 destrancado (atalho do teste)", cap5 != null and not cap5.disabled)
		if cap5 == null:
			_falhar_e_parar()
			return
		_clicar(cap5)
		_etapa = 3
		_estagio_espera = 0.8
	elif _etapa == 3:
		if not _clicar_texto("PULAR"):
			return
		_etapa = 4
		_estagio_espera = 1.2
	elif _etapa == 4:
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			return
		_ok("missoes: Cap. 5 é no Pântano", Terreno.tema_atual == "pantano")
		_neutralizar_ia(bat)
		# Erro proposital: destrói a base inimiga sem capturar.
		var base_ini = bat.base_principal(1)
		if base_ini == null:
			_falhar_e_parar()
			return
		base_ini.sofrer_dano(100000.0)
		_etapa = 5
		_estagio_espera = 1.8
	elif _etapa == 5:
		_ok("missoes: fim mostra CAPÍTULO 5 FALHOU",
			_achar_por_texto(cena, "CAPÍTULO 5 FALHOU") != null)
		_ok("missoes: motivo da falha aparece",
			_achar_por_texto(cena, "antes de capturar todas as bases neutras") != null)
		_ok("missoes: botão TENTAR DE NOVO existe",
			_achar_por_texto(cena, "TENTAR DE NOVO") != null)
		_foto("fim-missao-falha")
		if not _clicar_texto("MENU PRINCIPAL"):
			return
		_avancar(10, 0.8)

## Regressão v11/v10: Boss Rush com os 5 chefes forçados (+1000).
func _estagio_regressao() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		if not _clicar_texto("JOGAR"):
			return
		_etapa = 1
		_estagio_espera = 0.8
	elif _etapa == 1:
		if not _clicar_texto("BOSS RUSH"):
			_ok("regressão: botão BOSS RUSH clicável", false)
			_falhar_e_parar()
			return
		_etapa = 2
		_estagio_espera = 1.2
	elif _etapa == 2:
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			return
		_moedas_antes = int(jogo.moedas)
		_etapa = 3
		_estagio_espera = 0.3
	elif _etapa == 3:
		# Força cada chefe: encurta o preparo e mata o chefe vivo.
		var bat = _batalha_atual()
		if bat == null:
			# Saiu da batalha: deve ser a tela de fim.
			_etapa = 4
			_estagio_espera = 0.5
			return
		if bat.em_preparo:
			bat.tempo_preparo = 0.05
		elif bat.chefe != null and is_instance_valid(bat.chefe) and not bat.chefe.esta_morto():
			bat.chefe.sofrer_dano(100000.0)
		_tentativas += 1
		if _tentativas > 120:
			_ok("regressão: Boss Rush terminou", false)
			_falhar_e_parar()
			return
		_estagio_espera = 0.4
	elif _etapa == 4:
		_ok("regressão: Boss Rush vencido (5 chefes)", int(jogo.boss_rush_derrotados) == 5)
		_ok("regressão: Boss Rush pagou +1000 moedas", int(jogo.moedas_ganhas) == 1000)
		_foto("fim-boss-rush-regressao")
		if not _clicar_texto("MENU PRINCIPAL"):
			return
		_avancar(11, 0.8)

func _estagio_fim() -> void:
	var menu := _cena_atual()
	if menu == null:
		return
	_ok("fim: voltou ao menu", _achar_por_texto(menu, "AIRMECH 3D") != null)
	_foto("menu-final-v12")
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
