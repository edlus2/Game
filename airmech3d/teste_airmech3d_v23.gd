## Teste automatizado do AirMech 3D v23 (Godot 4.6, headless Xvfb).
## Cobertura: redução para SOMENTE 3 modos (Livre, Labirinto,
## Onda) com cliques reais desde o menu — seleção dos 3 cartões,
## nenhum caminho para modos removidos, Livre em mapa qualquer +
## dificuldade + transformar/tropa/poder/pausa/fim com recompensa,
## Labirinto com fases trancadas/vencidas/atual, história, vitória
## liberando a próxima fase e progresso salvo entre aberturas,
## Onda com ondas avançando, chefe na onda 5, recorde salvo e
## renascimento com contagem de 5s, migração do save antigo,
## conquistas legadas e loja/hangar/progresso/opções abrindo.
## Uso: xvfb-run -a Godot --path . --resolution 1152x648 -s
##   res://teste_airmech3d_v23.gd -- --res=1152x648
## Saída: [RESULTADO] e prints *-v23.png em workspace/airmech3d-prints/.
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
var _moedas_antes := 0

func _initialize() -> void:
	_inicio_msec = Time.get_ticks_msec()
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--res="):
			var partes := String(a).trim_prefix("--res=").split("x")
			_largura = int(partes[0])
			_altura = int(partes[1])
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
	print("[TESTE] v23 iniciado (config zerada, res=%dx%d)" % [_largura, _altura])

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
		_preparar()
		return false
	match _estagio:
		1:
			_estagio_menu_modos()
		2:
			_estagio_livre()
		3:
			_estagio_labirinto()
		4:
			_estagio_onda()
		5:
			_estagio_telas()
		_:
			return false
	return false

## Save antigo simulado (campanha com 3 mapas, recorde de defesa,
## conquista de torneio) + migração para Labirinto/Onda.
func _preparar() -> void:
	var j = root.get_node_or_null("Jogo")
	if j == null:
		_tempo_autoload += 0.016
		if _tempo_autoload > 5.0:
			var jm = load("res://game_manager.gd").new()
			jm.name = "Jogo"
			root.add_child(jm)
			j = jm
		else:
			return
	jogo = j
	if root.get_node_or_null("Sons") == null:
		var s = load("res://sons.gd").new()
		s.name = "Sons"
		root.add_child(s)
	sons = root.get_node_or_null("Sons")
	jogo.redefinir_progresso()
	jogo._carregar_config()
	var mapas: Array[String] = ["mapa1", "mapa2", "mapa3"]
	jogo.mapas_desbloqueados = mapas
	jogo.fases_labirinto_vencidas.clear()
	jogo.onda_recorde = 0
	jogo.defesa_recorde = 7
	jogo.estatisticas["melhor_onda"] = 6
	jogo.moedas = 5000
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
	var conquistas: Array[String] = ["primeira_vitoria", "campeao_torneio"]
	jogo.conquistas_desbloqueadas = conquistas
	jogo.salvar_config()
	# Simula o arquivo de um save ANTES da v23: sem as chaves novas.
	var cfg := ConfigFile.new()
	cfg.load("user://airmech3d_config.cfg")
	cfg.erase_section_key("progresso", "fases_labirinto_vencidas")
	cfg.erase_section_key("progresso", "onda_recorde")
	cfg.erase_section_key("progresso", "onda_maior_alcancada")
	cfg.save("user://airmech3d_config.cfg")
	jogo.fases_labirinto_vencidas.clear()
	jogo.onda_recorde = 0
	jogo.onda_maior_alcancada = 0
	jogo.defesa_recorde = 0
	jogo._carregar_config()
	_ok("viewport real %dx%d" % [_largura, _altura], root.size == Vector2i(_largura, _altura))
	_ok("dados: 13 naves / 19 tropas / 9 mapas / 17 skins / 7 chefes", Dados.ORDEM_NAVES.size() == 13 and Dados.ORDEM_TODAS_TROPAS.size() == 19 and Dados.ORDEM_MAPAS.size() == 9 and Dados.ORDEM_SKINS.size() == 17 and Dados.ORDEM_CHEFES.size() == 7)
	_ok("migração: fases anteriores à maior liberada contam vencidas", jogo.fases_labirinto_vencidas.has("mapa1") and jogo.fases_labirinto_vencidas.has("mapa2") and not jogo.fases_labirinto_vencidas.has("mapa3"))
	_ok("migração: fase atual é a 3 e a 4 segue trancada", jogo.fase_labirinto_atual() == "mapa3" and jogo.fase_labirinto_desbloqueada("mapa3") and not jogo.fase_labirinto_desbloqueada("mapa4"))
	_ok("migração: recorde do Onda nasce do recorde antigo (7)", jogo.onda_recorde == 7)
	_ok("migração: moedas não somem e conquista antiga intacta", jogo.moedas >= 5000 and jogo.conquistas_desbloqueadas.has("campeao_torneio"))
	_ok("conquistas: legada desbloqueada visível, legada trancada some", jogo.conquista_visivel("campeao_torneio") and not jogo.conquista_visivel("cacador_lendario") and not jogo.conquista_visivel("historiador"))
	_ok("conquistas: total visível sem metas inalcançáveis (18)", jogo.conquistas_visiveis().size() == 18)
	var quase_ok := true
	for item in jogo.conquistas_quase_prontas(10):
		if Dados.CONQUISTAS_LEGADAS_V23.has(String(item["id"])):
			quase_ok = false
	_ok("conquistas: nenhuma legada nas quase prontas", quase_ok)
	_ok("skin Campeão agora pede onda 10 no Onda", String(Dados.SKINS_CONQUISTA["campeao"]["id"]) == "sobrevivente" and String(Dados.SKINS_CONQUISTA["campeao"]["requisito"]).contains("Onda"))
	_ok("missões/desafios falam dos 3 modos", String(Dados.MISSOES["vencer_batalha"]["descricao"]).contains("Livre") and String(Dados.MISSOES["onda5"]["nome"]).contains("Onda") and String(Dados.DESAFIOS_SEMANAIS["derrotar_destruidor"]["descricao"]).contains("Onda"))
	jogo.salvar_config()
	var menu = load("res://menu.tscn").instantiate()
	root.add_child(menu)
	current_scene = menu
	_avancar(1, 0.9)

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

func _botoes_visiveis(raiz: Node, lista: Array) -> void:
	if raiz == null:
		return
	if raiz is Button and (raiz as Button).is_visible_in_tree():
		lista.append(raiz)
	for f in raiz.get_children():
		_botoes_visiveis(f, lista)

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
	var caminho := "%s/%s-%dx%d-v23.png" % [_pasta_prints, nome, img.get_width(), img.get_height()]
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

func _clicar_nome(nome: String) -> bool:
	var n := _achar_nome(_cena(), nome)
	if n == null or not (n is Control):
		return false
	_clicar(n as Control)
	return true

func _todos_dentro(lista: Array) -> bool:
	for b in lista:
		var r := (b as Control).get_global_rect()
		if r.position.x < -2.0 or r.position.y < -2.0 or r.position.x + r.size.x > float(_largura) + 2.0 or r.position.y + r.size.y > float(_altura) + 2.0:
			print("[TESTE] fora da tela: %s rect=%s" % [String((b as Button).text), str(r)])
			return false
	return true

func _vivo(n: Node) -> bool:
	return n != null and is_instance_valid(n)

func _blindar(n: Node) -> void:
	if _vivo(n):
		n.hp_max = 99999.0
		n.hp = 99999.0

## Menu -> modos: só os 3 cartões, Labirinto e Onda conferidos,
## e entra no Livre (mapa 9 + Difícil) clicando de verdade.
func _estagio_menu_modos() -> void:
	match _etapa:
		0:
			_ok("menu: rodapé v23 com os 3 modos", _rotulo_texto(_cena(), "v23") != null and _rotulo_texto(_cena(), "LABIRINTO") != null)
			_ok("menu: subtítulo dos 3 modos", _rotulo_texto(_cena(), "Três modos: Livre, Labirinto e Onda") != null)
			var lista: Array = []
			_botoes_visiveis(_cena(), lista)
			_ok("menu: botões dentro da tela", _todos_dentro(lista))
			_foto("menu")
			_clicar_texto("JOGAR")
			_etapa = 1
			_espera = 0.8
		1:
			_ok("modos: tela de modos abriu", _script().contains("modos.gd"))
			_ok("modos: 3 cartões grandes (Livre/Labirinto/Onda)", _achar_nome(_cena(), "ModoLivre") != null and _achar_nome(_cena(), "ModoLabirinto") != null and _achar_nome(_cena(), "ModoOnda") != null)
			var proibidos := ["VERSUS", "TORNEIO", "BANDEIRA", "COLINA", "BOSS", "DEFESA", "SOBREVIV", "MISSÕES", "TREINO", "EDITOR", "COOP", "RÁPIDA", "CAMPANHA", "2 JOGADORES"]
			var lista: Array = []
			_botoes_visiveis(_cena(), lista)
			var limpo := true
			for b in lista:
				var t := String((b as Button).text).to_upper()
				for p in proibidos:
					if t.contains(p):
						print("[TESTE] botão proibido visível: " + t)
						limpo = false
			_ok("modos: nenhum botão de modo removido visível", limpo)
			_ok("modos: botões dentro da tela", _todos_dentro(lista))
			_foto("modos-tres-modos")
			_clicar_nome("ModoLabirinto")
			_etapa = 2
			_espera = 0.6
		2:
			var painel := _achar_nome(_cena(), "PainelLabirinto") as Control
			_ok("labirinto: painel do caminho visível", painel != null and painel.is_visible_in_tree())
			var f1 := _achar_nome(_cena(), "FaseLabirinto_mapa1") as Button
			var f3 := _achar_nome(_cena(), "FaseLabirinto_mapa3") as Button
			var f4 := _achar_nome(_cena(), "FaseLabirinto_mapa4") as Button
			var f9 := _achar_nome(_cena(), "FaseLabirinto_mapa9") as Button
			_ok("labirinto: fase vencida com ✓ e clicável", f1 != null and f1.text.contains("✓") and not f1.disabled)
			_ok("labirinto: fase atual destacada (▶ fase 3)", f3 != null and f3.text.contains("▶") and not f3.disabled)
			_ok("labirinto: fases seguintes trancadas com cadeado", f4 != null and f4.disabled and f4.text.contains("🔒") and f9 != null and f9.disabled)
			var lista: Array = []
			_botoes_visiveis(_cena(), lista)
			_ok("labirinto: botões dentro da tela", _todos_dentro(lista))
			_foto("labirinto-caminho")
			_clicar_nome("FaseLabirinto_mapa2")
			_etapa = 3
			_espera = 0.5
		3:
			var detalhe := _achar_nome(_cena(), "DetalheModo") as Label
			_ok("labirinto: repetir fase avisa que paga menos", detalhe != null and detalhe.text.contains("já vencida"))
			_clicar_nome("FaseLabirinto_mapa3")
			_etapa = 4
			_espera = 0.5
		4:
			var detalhe := _achar_nome(_cena(), "DetalheModo") as Label
			_ok("labirinto: fase 3 selecionada para liberar a próxima", detalhe != null and detalhe.text.contains("Fase 3 de 9"))
			_clicar_nome("ModoOnda")
			_etapa = 5
			_espera = 0.6
		5:
			var painel := _achar_nome(_cena(), "PainelOnda") as Control
			var detalhe := _achar_nome(_cena(), "DetalheModo") as Label
			_ok("onda: painel com os 9 mapas e recorde 7", painel != null and painel.is_visible_in_tree() and detalhe != null and detalhe.text.contains("Recorde: 7"))
			_clicar_nome("MapaOnda_mapa9")
			_etapa = 6
			_espera = 0.5
		6:
			var detalhe := _achar_nome(_cena(), "DetalheModo") as Label
			_ok("onda: mapa 9 escolhido", detalhe != null and detalhe.text.contains("Ilha Tropical"))
			_clicar_nome("ModoLivre")
			_etapa = 7
			_espera = 0.6
		7:
			_clicar_nome("MapaLivre_mapa9")
			_etapa = 8
			_espera = 0.5
		8:
			_clicar_nome("DifDificil")
			_etapa = 9
			_espera = 0.5
		9:
			var detalhe := _achar_nome(_cena(), "DetalheModo") as Label
			_ok("livre: mapa 9 liberado mesmo sem vencer no Labirinto", detalhe != null and detalhe.text.contains("Ilha Tropical") and jogo.dificuldade == "dificil")
			_moedas_antes = jogo.moedas
			_clicar_nome("BotaoJogarModo")
			_avancar(2, 1.6)

## Livre: batalha funcionando e fim com recompensa coerente.
func _estagio_livre() -> void:
	var bat = _bat()
	match _etapa:
		0:
			_ok("livre: entrou na batalha (mapa 9, Difícil)", bat != null and jogo.modo == "livre" and jogo.mapa_id == "mapa9" and jogo.dificuldade_efetiva() == "dificil")
			_ok("livre: comandante inimigo presente", bat != null and _vivo(bat.nave_inimiga))
			if bat != null:
				_blindar(bat.nave_jogador)
			jogo.energia = 100.0
			_clicar_ponto(Vector2(_largura * 0.5, _altura * 0.42))
			_etapa = 1
			_espera = 1.0
		1:
			_foto("batalha-livre")
			_clicar_texto("TRANSFORMAR")
			_etapa = 2
			_espera = 0.9
		2:
			_ok("livre: transformou em mech", bat != null and _vivo(bat.nave_jogador) and bat.nave_jogador.e_mech())
			_clicar_texto("TRANSFORMAR")
			_etapa = 3
			_espera = 0.9
		3:
			_ok("livre: voltou a nave", bat != null and _vivo(bat.nave_jogador) and not bat.nave_jogador.e_mech())
			jogo.energia = 100.0
			_clicar_texto("SOLDADO")
			_etapa = 4
			_espera = 0.8
		4:
			_ok("livre: tropa invocada pela carta", jogo.tropas_invocadas >= 1)
			jogo.energia = 100.0
			_clicar_texto("ESCUDO")
			_etapa = 5
			_espera = 0.8
		5:
			_ok("livre: poder Escudo usado (cooldown)", bat != null and _vivo(bat.nave_jogador) and bat.nave_jogador.cd_poder("escudo") > 0.0)
			_clicar_texto("PAUSA")
			_etapa = 6
			_espera = 0.7
		6:
			_ok("livre: pausa abriu", _botao_texto(_cena(), "CONTINUAR") != null)
			_clicar_texto("CONTINUAR")
			_etapa = 7
			_espera = 0.7
		7:
			# Vitória forçada: destrói a base inimiga principal.
			if bat != null:
				for base in bat.bases:
					if _vivo(base) and base.e_principal and base.dono == 1:
						base.sofrer_dano(99999.0)
			_etapa = 8
			_espera = 2.2
		8:
			_ok("livre: fim de vitória abriu", _script().contains("fim.gd") and jogo.ultimo_resultado == "vitoria")
			_ok("livre: recompensa com bônus de mapa/dificuldade", jogo.moedas_ganhas >= 100 + 80 + 40 and jogo.moedas > _moedas_antes)
			_ok("livre: vitória contou (vitorias_livre) sem liberar fase", int(jogo.estatisticas.get("vitorias_livre", 0)) == 1 and not jogo.fase_labirinto_desbloqueada("mapa4"))
			_foto("fim-livre")
			_clicar_nome("BotaoMenuFim")
			_avancar(3, 0.9)

## Labirinto: história, vencer a fase 3 libera a 4, próxima fase,
## e o progresso continua salvo ao reabrir os modos.
func _estagio_labirinto() -> void:
	var bat = _bat()
	match _etapa:
		0:
			_ok("labirinto: voltou ao menu", _script().contains("menu.gd"))
			_clicar_texto("JOGAR")
			_etapa = 1
			_espera = 0.8
		1:
			_clicar_nome("ModoLabirinto")
			_etapa = 2
			_espera = 0.6
		2:
			_clicar_nome("FaseLabirinto_mapa3")
			_etapa = 3
			_espera = 0.5
		3:
			_clicar_nome("DifNormal")
			_etapa = 4
			_espera = 0.5
		4:
			_moedas_antes = jogo.moedas
			_clicar_nome("BotaoJogarModo")
			_etapa = 5
			_espera = 1.0
		5:
			_ok("labirinto: história abriu antes da fase", _script().contains("historia.gd"))
			_foto("historia-labirinto")
			_clicar_nome("BotaoPular")
			_etapa = 6
			_espera = 1.6
		6:
			_ok("labirinto: batalha da fase 3 (Neve)", bat != null and jogo.modo == "labirinto" and jogo.mapa_id == "mapa3")
			if bat != null:
				_blindar(bat.nave_jogador)
				for base in bat.bases:
					if _vivo(base) and base.e_principal and base.dono == 1:
						base.sofrer_dano(99999.0)
			_etapa = 7
			_espera = 2.2
		7:
			_ok("labirinto: fim da fase vencida", _script().contains("fim.gd") and jogo.ultimo_resultado == "vitoria")
			_ok("labirinto: fase 3 vencida e fase 4 liberada", jogo.fase_labirinto_vencida("mapa3") and jogo.fase_labirinto_desbloqueada("mapa4") and jogo.desbloqueou_mapa == "mapa4")
			_ok("labirinto: primeira vitória pagou cheio", jogo.fase_labirinto_primeira_vitoria and jogo.moedas_ganhas >= 100)
			_ok("labirinto: botão PRÓXIMA FASE presente", _achar_nome(_cena(), "BotaoProximaFase") != null)
			_foto("fim-labirinto")
			_clicar_nome("BotaoProximaFase")
			_etapa = 8
			_espera = 1.0
		8:
			_ok("labirinto: próxima fase abre a história da fase 4", _script().contains("historia.gd") and jogo.mapa_id == "mapa4")
			_clicar_nome("BotaoPular")
			_etapa = 9
			_espera = 1.6
		9:
			_ok("labirinto: batalha da fase 4 (Vulcão)", bat != null and jogo.modo == "labirinto" and jogo.mapa_id == "mapa4")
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
			# Progresso salvo entre aberturas: relê o config do disco.
			jogo.fases_labirinto_vencidas.clear()
			var so_mapa1: Array[String] = ["mapa1"]
			jogo.mapas_desbloqueados = so_mapa1
			jogo._carregar_config()
			_ok("labirinto: progresso salvo no disco (fases 1-3 vencidas)", jogo.fases_labirinto_vencidas_qtd() == 3 and jogo.fase_labirinto_desbloqueada("mapa4") and jogo.fase_labirinto_atual() == "mapa4")
			_clicar_texto("JOGAR")
			_etapa = 13
			_espera = 0.8
		13:
			_clicar_nome("ModoLabirinto")
			_etapa = 14
			_espera = 0.6
		14:
			var f3 := _achar_nome(_cena(), "FaseLabirinto_mapa3") as Button
			var f4 := _achar_nome(_cena(), "FaseLabirinto_mapa4") as Button
			_ok("labirinto: reabriu com fase 3 ✓ e fase 4 atual", f3 != null and f3.text.contains("✓") and f4 != null and f4.text.contains("▶") and not f4.disabled)
			_foto("labirinto-progresso")
			_avancar(4, 0.4)

## Onda: ondas avançando, chefe na 5, renascimento 5s, recorde.
func _estagio_onda() -> void:
	var bat = _bat()
	match _etapa:
		0:
			_clicar_nome("ModoOnda")
			_etapa = 1
			_espera = 0.6
		1:
			_clicar_nome("MapaOnda_mapa1")
			_etapa = 2
			_espera = 0.5
		2:
			_moedas_antes = jogo.moedas
			_clicar_nome("BotaoJogarModo")
			_etapa = 3
			_espera = 1.6
		3:
			_ok("onda: entrou no modo Onda sem comandante inimigo", bat != null and jogo.modo == "onda" and not _vivo(bat.nave_inimiga))
			_ok("onda: preparo antes da onda 1", bat != null and bat.em_preparo)
			if bat != null:
				_blindar(bat.nave_jogador)
				bat.tempo_preparo = 0.05
			_etapa = 4
			_espera = 1.2
		4:
			_ok("onda: onda 1 começou", bat != null and bat.onda_atual == 1 and not bat.em_preparo)
			# Avança forçado até a onda 5 (chefe), limpando as ondas.
			if bat != null:
				bat._iniciar_onda(5)
			_etapa = 5
			_espera = 1.2
		5:
			_ok("onda: chefe na onda 5 (Destruidor)", bat != null and bat.onda_atual == 5 and _vivo(bat.chefe) and String(bat.chefe.chefe_nome) == "Destruidor")
			_ok("onda: maior onda alcançada registrada", jogo.onda_maior_alcancada >= 5)
			_foto("onda-chefe")
			# Mata o chefe e o resto da onda: conta +50 e onda vencida.
			if bat != null:
				bat._fila_onda.clear()
				for t in bat.tropas:
					if _vivo(t) and t.dono == 1:
						t.sofrer_dano(99999.0)
				if _vivo(bat.chefe):
					bat.chefe._escudo_ativo = 0.0
					bat.chefe.sofrer_dano(99999.0)
			_etapa = 60
			_espera = 1.6
		60:
			# O chefe pode ter invocado tropas antes de morrer: limpa
			# o resto e espera a onda fechar.
			if bat != null:
				bat._fila_onda.clear()
				for t in bat.tropas:
					if _vivo(t) and t.dono == 1:
						t.sofrer_dano(99999.0)
			_etapa = 6
			_espera = 1.6
		6:
			_ok("onda: onda 5 vencida e chefe contado", jogo.ondas_sobrevividas >= 5 and jogo.chefes_derrotados_partida >= 1)
			# Morte do jogador: contagem de 5s e renascimento.
			if bat != null and _vivo(bat.nave_jogador):
				bat.nave_jogador.hp_max = 300.0
				bat.nave_jogador.hp = 300.0
				bat.nave_jogador._escudo_ativo = 0.0
				bat.nave_jogador.sofrer_dano(99999.0)
			_etapa = 7
			_espera = 0.6
		7:
			var rot := _achar_nome(_cena(), "RotuloRenascimentoV22") as Label
			_ok("onda: contagem de renascimento visível", rot != null and rot.visible and rot.text.contains("RENASCENDO EM"))
			_foto("onda-renascimento")
			_etapa = 8
			_espera = 5.8
		8:
			_ok("onda: renasceu na base com vida cheia", bat != null and _vivo(bat.nave_jogador) and bat.nave_jogador.global_position.x < -48.0 and bat.nave_jogador.hp >= bat.nave_jogador.hp_max - 0.1)
			# Fim forçado: base principal cai -> recorde e moedas.
			if bat != null:
				for base in bat.bases:
					if _vivo(base) and base.e_principal and base.dono == 0:
						base.sofrer_dano(99999.0)
			_etapa = 9
			_espera = 2.2
		9:
			_ok("onda: fim com base caída", _script().contains("fim.gd"))
			_ok("onda: moedas por onda + chefe (5×20 + 1×50)", jogo.moedas_ganhas >= 150 and jogo.moedas > _moedas_antes)
			_ok("onda: recorde salvo (não abaixo do antigo 7)", jogo.onda_recorde >= 7)
			_ok("onda: não contou derrota nem quebrou sequência", int(jogo.estatisticas.get("derrotas", 0)) == 0)
			_foto("fim-onda")
			_clicar_nome("BotaoMenuFim")
			_avancar(5, 0.9)

## Telas que continuam: progresso, conquistas, loja, hangar, opções.
func _estagio_telas() -> void:
	match _etapa:
		0:
			_ok("telas: voltou ao menu", _script().contains("menu.gd"))
			_clicar_texto("PROGRESSO E RECORDES")
			_etapa = 1
			_espera = 0.9
		1:
			_ok("progresso: recordes dos 3 modos", _achar_nome(_cena(), "RecordeLivre") != null and _achar_nome(_cena(), "RecordeLabirinto") != null and _achar_nome(_cena(), "RecordeOnda") != null)
			_ok("progresso: sem recordes de modos removidos", _rotulo_texto(_cena(), "Boss Rush") == null and _rotulo_texto(_cena(), "Torneios vencidos") == null and _rotulo_texto(_cena(), "Defesa da Base") == null)
			_foto("progresso")
			_clicar_texto("CONQUISTAS")
			_etapa = 2
			_espera = 0.9
		2:
			_ok("conquistas: legada ganha aparece, legada trancada some", _achar_nome(_cena(), "Conquista_campeao_torneio") != null and _achar_nome(_cena(), "Conquista_cacador_lendario") == null and _achar_nome(_cena(), "Conquista_historiador") == null)
			var total := _achar_nome(_cena(), "TotalConquistas") as Label
			_ok("conquistas: total visível coerente", total != null and total.text.contains("/ 18"))
			_foto("conquistas")
			_clicar_texto("VOLTAR")
			_etapa = 3
			_espera = 0.9
		3:
			_clicar_texto("LOJA")
			_etapa = 4
			_espera = 1.0
		4:
			_ok("loja: abriu", _script().contains("loja.gd"))
			_foto("loja")
			_clicar_texto("VOLTAR")
			_etapa = 5
			_espera = 0.9
		5:
			_clicar_texto("HANGAR")
			_etapa = 6
			_espera = 1.0
		6:
			_ok("hangar: abriu", _script().contains("hangar.gd"))
			_clicar_texto("VOLTAR")
			_etapa = 7
			_espera = 0.9
		7:
			_clicar_texto("OPÇÕES")
			_etapa = 8
			_espera = 1.0
		8:
			_ok("opções: abriu", _script().contains("opcoes.gd"))
			_clicar_texto("VOLTAR")
			_etapa = 9
			_espera = 0.9
		9:
			_clicar_texto("COMO JOGAR")
			_etapa = 10
			_espera = 1.0
		10:
			_ok("como jogar: explica os 3 modos sem modos removidos", _rotulo_texto(_cena(), "OS 3 MODOS") != null and _rotulo_texto(_cena(), "BOSS RUSH") == null and _rotulo_texto(_cena(), "TORNEIO:") == null)
			_foto("como-jogar")
			_estagio = -1
			_resumo = _finalizar()

func _finalizar() -> String:
	var linhas: Array[String] = []
	linhas.append("[RESULTADO] AirMech 3D v23 %dx%d: %d PASS, %d FAIL, %d fotos" % [_largura, _altura, _pass, _fail, _fotos])
	for l in _log:
		if l.begins_with("[FAIL]"):
			linhas.append(l)
	var texto := "\n".join(linhas)
	print(texto)
	quit(0 if _fail == 0 else 1)
	return texto
