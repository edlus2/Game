## Teste automatizado do AirMech 3D v9 (Godot 4.6, headless Xvfb).
## Cobertura: torneio/liga (5 rodadas, intervalo, prêmio +500,
## conquista Campeão do Torneio, desistir), tropas Tanque Pesado
## e Lança-chamas (compra, deck, chão, dano em área), skins por
## conquista (trancada/desbloqueada/equipar grátis), editor de
## mapa (tema, neutras, dificuldade, colina, salvar/carregar,
## batalha personalizada), regressão v8/v7.
## Uso (1152x648): xvfb-run -a Godot --path . --resolution 1152x648
##   teste_airmech3d_v9.gd  (o projeto já tem --resolution real)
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
var _moedas_antes := 0
var _partidas_antes := 0
var _cam_x_antes := 0.0
var _clique_pendente := Vector2(-1, -1)
var _clique_fase := 0
var _resumo := ""
var jogo: Node = null # Autoload do motor (nunca criado aqui: criar um
var sons: Node = null # segundo Jogo faria o teste mexer numa instância
var _tempo_autoload := 0.0 # e o jogo noutra — moedas/mapas não batiam).
var _inimigos_area: Array = []
var _lanca_chamas: Node = null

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
	print("[TESTE] v9 iniciado (config zerada, res=%dx%d)" % [largura, altura])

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
		jogo.moedas = 2000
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
			_estagio_torneio_batalha(1, "mapa1", "facil", 4)
		4:
			_estagio_intervalo(1, "Deserto", "Normal", 5, false)
		5:
			_estagio_torneio_derrota()
		6:
			_estagio_fim_torneio_a()
		7:
			_estagio_torneio_batalha(1, "mapa1", "facil", 8)
		8:
			_estagio_intervalo(1, "Deserto", "Normal", 9, true)
		9:
			_estagio_intervalo(2, "Neve", "Normal", 10, true)
		10:
			_estagio_intervalo(3, "Vulcão", "Difícil", 11, true)
		11:
			_estagio_intervalo(4, "Selva", "Difícil", 12, true)
		12:
			_estagio_fim_torneio_b()
		13:
			_estagio_loja_tropas()
		14:
			_estagio_skins_trancadas()
		15:
			_estagio_skins_desbloqueadas()
		16:
			_estagio_editor()
		17:
			_estagio_editor_colina()
		18:
			_estagio_tropas_chao()
		19:
			_estagio_lanca_chamas_area()
		20:
			_estagio_desistir()
		21:
			_estagio_regressao_v8()
		22:
			_estagio_regressao_v7()
		23:
			_estagio_fim()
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

## O botão da carta de um item da loja (a carta é o
## PanelContainer ancestral do rótulo com o nome do item).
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
	# O nome usa o tamanho real da imagem renderizada (o visible
	# rect do root fica no tamanho-base do projeto, 1152x648, mesmo
	# quando a janela é 1600x900).
	var caminho := "%s/%s-%dx%d-v9.png" % [_pasta_prints, nome, img.get_width(), img.get_height()]
	var err := img.save_png(caminho)
	if err == OK:
		print("[FOTO] " + caminho)

func _avancar(novo: int, espera := 0.5) -> void:
	_estagio = novo
	_etapa = 0
	_estagio_espera = espera

## Abre o menu e clica em JOGAR (padrão de navegação dos estágios).
func _ir_para_modos() -> bool:
	var cena := _cena_atual()
	if cena == null:
		return false
	var jogar := _achar_por_texto(cena, "JOGAR") as Button
	if jogar == null:
		return false
	_clicar(jogar)
	return true

## Tira a IA da batalha (nave inimiga para longe, sem decisão de
## captura, sem spawn de tropas) para o teste ficar determinístico.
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

## Clica em MENU PRINCIPAL na tela de fim (com retry se o clique
## se perder enquanto a tela ainda estava sendo montada).
func _voltar_menu_do_fim() -> bool:
	var cena := _cena_atual()
	if cena == null:
		return false
	if cena.get_script() != null and String(cena.get_script().resource_path).contains("menu.gd"):
		return true
	var menu := _achar_por_texto(cena, "MENU PRINCIPAL") as Button
	if menu == null:
		return false
	_clicar(menu)
	return true

# ---------- estágios ----------

func _estagio_menu() -> void:
	var menu := _cena_atual()
	if menu == null:
		return
	var rodape := _achar_por_texto(menu, "v9")
	_ok("menu: rodapé mostra v9", rodape != null)
	var patente := _achar_por_nome(menu, "RotuloPatente") as Label
	_ok("menu: rótulo de patente existe (regressão v8)", patente != null)
	var desafio := _achar_por_texto(menu, "DESAFIO SEMANAL")
	_ok("menu: painel do desafio semanal existe (regressão v7)", desafio != null)
	_foto("menu-v9")
	if not _ir_para_modos():
		_estagio = -1
		_resumo = _finalizar()
		return
	_avancar(2, 0.8)

func _estagio_modos() -> void:
	var modos := _cena_atual()
	if modos == null:
		return
	_ok("modos: botão TORNEIO existe", _achar_por_texto(modos, "TORNEIO") != null)
	_ok("modos: botão EDITOR DE MAPA existe", _achar_por_texto(modos, "EDITOR DE MAPA") != null)
	_ok("modos: botão TREINO existe (regressão v8)", _achar_por_texto(modos, "TREINO") != null)
	_ok("modos: botão VERSUS existe (regressão v7)", _achar_por_texto(modos, "VERSUS") != null)
	var voltar := _achar_por_texto(modos, "VOLTAR") as Button
	_ok("modos: VOLTAR existe", voltar != null)
	if voltar != null:
		var fim_y := voltar.get_global_rect().end.y
		_ok("modos: VOLTAR cabe em 648px com Torneio+Editor (fim=%.0f)" % fim_y, fim_y <= 648.0)
	_foto("modos-torneio-editor")
	var torneio := _achar_por_texto(modos, "TORNEIO") as Button
	if torneio == null:
		_estagio = -1
		_resumo = _finalizar()
		return
	_clicar(torneio)
	_avancar(3, 1.2)

## Batalha de uma rodada do torneio: confere rodada/mapa/
## dificuldade, neutraliza a IA e força a vitória. Se a cena
## ainda for a de modos (o estágio anterior só clicou JOGAR),
## clica em TORNEIO para abrir a batalha.
func _estagio_torneio_batalha(rodada: int, mapa: String, dif: String, avancar_para: int) -> void:
	var cena := _cena_atual()
	if cena != null and cena.get_script() != null and String(cena.get_script().resource_path).contains("modos.gd"):
		var torneio := _achar_por_texto(cena, "TORNEIO") as Button
		if torneio != null:
			_clicar(torneio)
			_estagio_espera = 1.2
		return
	var bat = _batalha_atual()
	if bat == null or not bat.pronto:
		return
	_ok("torneio: modo torneio", jogo.modo == "torneio")
	_ok("torneio: torneio ativo", jogo.torneio_ativo)
	_ok("torneio: rodada %d" % rodada, jogo.torneio_rodada == rodada)
	_ok("torneio: mapa %s" % mapa, jogo.mapa_id == mapa)
	_ok("torneio: dificuldade %s da rodada" % dif, jogo.dificuldade_efetiva() == dif)
	_ok("torneio: nave e melhorias do jogador valem (Falcão)", jogo.nave_equipada == "falcao")
	_neutralizar_ia(bat)
	var base_ini = bat.base_principal(1)
	_ok("torneio: base inimiga existe", base_ini != null)
	if base_ini != null:
		base_ini.sofrer_dano(10000.0)
	_avancar(avancar_para, 1.8)

## Tela de intervalo do torneio: placar + próximo adversário.
## Depois de conferir, clica CONTINUAR e a próxima rodada começa.
## Se forcar_vitoria for true, vence a próxima rodada na hora
## (torneio B); se false, só avança quando a batalha estiver
## pronta (torneio A: a rodada 2 será perdida no estágio 5).
func _estagio_intervalo(rodada_vencida: int, prox_mapa: String, prox_dif: String, avancar_para: int, forcar_vitoria: bool) -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		_ok("intervalo: tela do torneio aparece", cena.get_script() != null and String(cena.get_script().resource_path).contains("torneio.gd"))
		_ok("intervalo: mostra rodada %d de 5" % rodada_vencida, _achar_por_texto(cena, "rodada %d de 5" % rodada_vencida) != null)
		_ok("intervalo: mostra vitórias %d de 5" % rodada_vencida, _achar_por_texto(cena, "Vitórias: %d de 5" % rodada_vencida) != null)
		_ok("intervalo: próximo adversário %s (%s)" % [prox_mapa, prox_dif], _achar_por_texto(cena, "Próxima rodada: %d — %s (%s)" % [rodada_vencida + 1, prox_mapa, prox_dif]) != null)
		_ok("intervalo: botão CONTINUAR existe", _achar_por_texto(cena, "CONTINUAR") != null)
		_ok("intervalo: botão DESISTIR existe", _achar_por_texto(cena, "DESISTIR DO TORNEIO") != null)
		_foto("torneio-intervalo-r%d" % rodada_vencida)
		var continuar := _achar_por_texto(cena, "CONTINUAR") as Button
		if continuar == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(continuar)
		_etapa = 1
		_estagio_espera = 1.2
	elif _etapa == 1:
		# A próxima rodada começou.
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			return
		var rodada := rodada_vencida + 1
		_ok("torneio: rodada %d começou" % rodada, jogo.torneio_rodada == rodada)
		if not forcar_vitoria:
			_avancar(avancar_para, 0.5)
			return
		_neutralizar_ia(bat)
		var base_ini = bat.base_principal(1)
		if base_ini != null:
			base_ini.sofrer_dano(10000.0)
		_etapa = 2
		_estagio_espera = 1.8
	elif _etapa == 2:
		# Rodada 5 vencida vai ao fim (prêmio); as outras, ao intervalo.
		if rodada_vencida + 1 >= 5:
			_avancar(avancar_para, 0.6)
		else:
			var cena2 := _cena_atual()
			if cena2 != null and cena2.get_script() != null and String(cena2.get_script().resource_path).contains("torneio.gd"):
				_avancar(avancar_para, 0.5)
			else:
				# A cena ainda está trocando; espera mais um pouco.
				_estagio_espera = 0.5

## Torneio A, rodada 2: força a derrota e confere o fim do torneio.
func _estagio_torneio_derrota() -> void:
	var bat = _batalha_atual()
	if bat == null or not bat.pronto:
		return
	_ok("torneio A: rodada 2 (Normal, Mapa 2)", jogo.torneio_rodada == 2 and jogo.mapa_id == "mapa2" and jogo.dificuldade_efetiva() == "normal")
	_neutralizar_ia(bat)
	var base_jog = bat.base_principal(0)
	_ok("torneio A: base do jogador existe", base_jog != null)
	if base_jog != null:
		base_jog.sofrer_dano(10000.0)
	_avancar(6, 1.8)

func _estagio_fim_torneio_a() -> void:
	var fim := _cena_atual()
	if fim == null:
		return
	if _etapa == 0:
		_ok("torneio A: derrota levou à tela de fim", fim.get_script() != null and String(fim.get_script().resource_path).contains("fim.gd"))
		_ok("torneio A: fim mostra rodada 2 de 5", _achar_por_texto(fim, "Torneio encerrado na rodada 2 de 5.") != null)
		_ok("torneio A: torneio encerrado (não ativo)", not jogo.torneio_ativo)
		_ok("torneio A: nenhum torneio vencido", jogo.torneios_vencidos == 0)
		_ok("torneio A: sem prêmio de +500 (moedas ganhas < 500)", jogo.moedas_ganhas < 500)
		_foto("fim-torneio-derrota")
		_moedas_antes = jogo.moedas
		_etapa = 1
		_estagio_espera = 0.5
	elif _etapa == 1:
		if _voltar_menu_do_fim():
			_etapa = 2
			_estagio_espera = 0.8
	elif _etapa == 2:
		var cena := _cena_atual()
		if cena != null and cena.get_script() != null and String(cena.get_script().resource_path).contains("menu.gd"):
			# Torneio B: vencer as 5 rodadas.
			if not _ir_para_modos():
				_estagio = -1
				_resumo = _finalizar()
				return
			_avancar(7, 0.8)
			return
		# O clique pode ter se perdido; tenta de novo.
		_voltar_menu_do_fim()
		_estagio_espera = 0.8

## Fim do torneio B: campeão, +500 de prêmio e a conquista.
func _estagio_fim_torneio_b() -> void:
	var fim := _cena_atual()
	if fim == null:
		return
	if _etapa == 0:
		_ok("torneio B: 5ª rodada vencida levou à tela de fim", fim.get_script() != null and String(fim.get_script().resource_path).contains("fim.gd"))
		_ok("torneio B: fim mostra Dificuldade: Difícil (a da 5ª rodada, não a salva)", _achar_por_texto(fim, "Dificuldade: Difícil") != null)
		_ok("torneio B: fim mostra CAMPEÃO DO TORNEIO", _achar_por_texto(fim, "CAMPEÃO DO TORNEIO") != null)
		_ok("torneio B: prêmio +500 (moedas ganhas == 600)", jogo.moedas_ganhas == 600)
		_ok("torneio B: conquista Campeão do Torneio", jogo.conquistas_desbloqueadas.has("campeao_torneio"))
		_ok("torneio B: 1 torneio vencido", jogo.torneios_vencidos == 1)
		_ok("torneio B: torneio encerrado (não ativo)", not jogo.torneio_ativo)
		_ok("torneio B: skin Campeão desbloqueada", jogo.skins_possuidas.has("campeao"))
		_ok("torneio B: total de conquistas agora é 13", Dados.ORDEM_CONQUISTAS.size() == 13)
		_foto("fim-torneio-premio")
		_etapa = 1
		_estagio_espera = 0.5
	elif _etapa == 1:
		if _voltar_menu_do_fim():
			_etapa = 2
			_estagio_espera = 0.8
	elif _etapa == 2:
		var cena := _cena_atual()
		if cena != null and cena.get_script() != null and String(cena.get_script().resource_path).contains("menu.gd"):
			var loja := _achar_por_texto(cena, "LOJA") as Button
			if loja == null:
				_estagio = -1
				_resumo = _finalizar()
				return
			_clicar(loja)
			_avancar(13, 0.8)
			return
		# O clique pode ter se perdido; tenta de novo.
		_voltar_menu_do_fim()
		_estagio_espera = 0.8

## Loja: totais da v9 + compra das 2 tropas novas (clique real).
func _estagio_loja_tropas() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		_ok("totais: 13 tropas", Dados.ORDEM_TODAS_TROPAS.size() == 13)
		_ok("totais: 11 skins", Dados.ORDEM_SKINS.size() == 11)
		_ok("totais: 7 naves", Dados.ORDEM_NAVES.size() == 7)
		_ok("totais: 5 mapas", Dados.ORDEM_MAPAS.size() == 5)
		var soldados := _achar_por_texto(cena, "SOLDADOS") as Button
		if soldados == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(soldados)
		_etapa = 1
		_estagio_espera = 0.8
	elif _etapa == 1:
		_ok("loja: TANQUE PESADO existe", _achar_por_texto(cena, "TANQUE PESADO") != null)
		_ok("loja: LANÇA-CHAMAS existe", _achar_por_texto(cena, "LANÇA-CHAMAS") != null)
		var dt: Dictionary = Dados.TROPAS["tanque_pesado"]
		_ok("tanque: HP 180, dano 20, alcance 4, vel 2.5, cd 6", int(dt["hp"]) == 180 and int(dt["dano"]) == 20 and float(dt["alcance"]) == 4.0 and float(dt["velocidade"]) == 2.5 and float(dt["cooldown"]) == 6.0)
		_ok("tanque: preço 500", int(dt["preco_moedas"]) == 500)
		var dl: Dictionary = Dados.TROPAS["lanca_chamas"]
		_ok("lanca: HP 45, dano 8, área 3, alcance 5, vel 5, cd 1", int(dl["hp"]) == 45 and int(dl["dano"]) == 8 and float(dl["area"]) == 3.0 and float(dl["alcance"]) == 5.0 and float(dl["velocidade"]) == 5.0 and float(dl["cooldown"]) == 1.0)
		_ok("lanca: preço 400", int(dl["preco_moedas"]) == 400)
		_ok("lanca: ataque a cada 0,5 s", float(dl.get("intervalo_ataque", 0.0)) == 0.5)
		# As cartas novas ficam na 3ª fileira e as cartas de tropa
		# são mais altas que o mínimo de 310 px (7 linhas de status):
		# rola até o fim para o botão da carta ficar visível.
		var rol := _achar_por_nome(cena, "RolagemLoja") as ScrollContainer
		if rol != null:
			rol.scroll_vertical = 100000
		_etapa = 2
		_estagio_espera = 0.4
	elif _etapa == 2:
		var b_tanque := _botao_da_carta(cena, "TANQUE PESADO")
		_ok("loja: botão do Tanque Pesado existe", b_tanque != null)
		if b_tanque == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_ok("loja: botão mostra COMPRAR — 500", String(b_tanque.text).contains("COMPRAR — 500"))
		_clicar(b_tanque)
		_etapa = 3
		_estagio_espera = 0.8
	elif _etapa == 3:
		_ok("loja: Tanque Pesado comprado", jogo.tropas_possuidas.has("tanque_pesado"))
		var b_lanca := _botao_da_carta(cena, "LANÇA-CHAMAS")
		_ok("loja: botão do Lança-chamas existe", b_lanca != null)
		if b_lanca == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_ok("loja: botão mostra COMPRAR — 400", String(b_lanca.text).contains("COMPRAR — 400"))
		_clicar(b_lanca)
		_etapa = 4
		_estagio_espera = 0.8
	elif _etapa == 4:
		_ok("loja: Lança-chamas comprado", jogo.tropas_possuidas.has("lanca_chamas"))
		_foto("loja-tropas-novas")
		# A barra de abas fica DENTRO da área de rolagem: volta o
		# scroll ao topo para a aba SKINS ficar visível e clicável.
		var rol := _achar_por_nome(cena, "RolagemLoja") as ScrollContainer
		if rol != null:
			rol.scroll_vertical = 0
		_etapa = 5
		_estagio_espera = 0.4
	elif _etapa == 5:
		var skins := _achar_por_texto(cena, "SKINS") as Button
		if skins == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(skins)
		_avancar(14, 0.8)

## Skins por conquista: trancadas com o requisito (sem a conquista).
func _estagio_skins_trancadas() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	_ok("skins: CAÇADOR existe na loja", _achar_por_texto(cena, "CAÇADOR") != null)
	_ok("skins: LENDA VIVA existe na loja", _achar_por_texto(cena, "LENDA VIVA") != null)
	_ok("skins: CAMPEÃO existe na loja", _achar_por_texto(cena, "CAMPEÃO") != null)
	var b_cacador := _botao_da_carta(cena, "CAÇADOR")
	_ok("skins: botão do Caçador existe", b_cacador != null)
	if b_cacador != null:
		_ok("skins: Caçador trancado (🔒 BLOQUEADA, desabilitado)", String(b_cacador.text).contains("BLOQUEADA") and b_cacador.disabled)
	_ok("skins: requisito do Caçador escrito", _achar_por_texto(cena, "Derrote o Destruidor") != null)
	_ok("skins: requisito da Lenda Viva escrito", _achar_por_texto(cena, "Chegue à patente Lenda") != null)
	# O Campeão já foi desbloqueado pelo torneio B: a carta dele
	# mostra EQUIPAR (sem custo), não o requisito trancado.
	var b_campeao := _botao_da_carta(cena, "CAMPEÃO")
	_ok("skins: Campeão desbloqueado mostra EQUIPAR", b_campeao != null and String(b_campeao.text).contains("EQUIPAR"))
	_ok("skins: comprar skin trancada é recusado", not jogo.comprar("skin", "cacador"))
	_ok("skins: Campeão já desbloqueado pelo torneio B", jogo.skins_possuidas.has("campeao"))
	_foto("loja-skins-trancadas")
	# Derrota o Destruidor: a conquista libera a skin Caçador.
	jogo.registrar_chefe_derrotado("destruidor")
	_ok("skins: conquista Caçador de Chefes", jogo.conquistas_desbloqueadas.has("cacador_chefes"))
	_ok("skins: skin Caçador desbloqueada", jogo.skins_possuidas.has("cacador"))
	# Patente Lenda (XP 13000): a skin Lenda Viva libera ao abrir a loja.
	jogo.xp = 13000
	_moedas_antes = jogo.moedas
	var voltar := _achar_por_texto(cena, "VOLTAR") as Button
	if voltar == null:
		_estagio = -1
		_resumo = _finalizar()
		return
	_clicar(voltar)
	_avancar(15, 0.8)

## Skins por conquista: equipar sem custo (Caçador e Lenda Viva).
func _estagio_skins_desbloqueadas() -> void:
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
		var skins := _achar_por_texto(cena, "SKINS") as Button
		if skins == null:
			return
		_clicar(skins)
		_etapa = 2
		_estagio_espera = 0.8
	elif _etapa == 2:
		_ok("skins: Lenda Viva liberada ao abrir a loja (XP 13000)", jogo.skins_possuidas.has("lenda"))
		var rol := _achar_por_nome(cena, "RolagemLoja") as ScrollContainer
		if rol != null:
			rol.scroll_vertical = 100000
		_etapa = 3
		_estagio_espera = 0.4
	elif _etapa == 3:
		var b_cacador := _botao_da_carta(cena, "CAÇADOR")
		_ok("skins: botão do Caçador existe", b_cacador != null)
		if b_cacador == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_ok("skins: Caçador mostra EQUIPAR (sem custo)", String(b_cacador.text).contains("EQUIPAR"))
		_clicar(b_cacador)
		_etapa = 4
		_estagio_espera = 0.8
	elif _etapa == 4:
		_ok("skins: Caçador equipado", jogo.skin_equipada == "cacador")
		_ok("skins: equipar não custou moedas", jogo.moedas == _moedas_antes)
		var b_lenda := _botao_da_carta(cena, "LENDA VIVA")
		_ok("skins: Lenda Viva mostra EQUIPAR (sem custo)", b_lenda != null and String(b_lenda.text).contains("EQUIPAR"))
		_foto("loja-skins-conquista")
		var voltar := _achar_por_texto(cena, "VOLTAR") as Button
		if voltar == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(voltar)
		_avancar(16, 0.8)

## Editor de mapa: monta Selva/4 neutras/Difícil/sem colina,
## salva, muda o tema, carrega e joga.
func _estagio_editor() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		if not _ir_para_modos():
			return
		_etapa = 1
		_estagio_espera = 0.8
	elif _etapa == 1:
		var editor := _achar_por_texto(cena, "EDITOR DE MAPA") as Button
		if editor == null:
			return
		_clicar(editor)
		_etapa = 2
		_estagio_espera = 0.8
	elif _etapa == 2:
		_ok("editor: tela do editor abre", cena.get_script() != null and String(cena.get_script().resource_path).contains("editor.gd"))
		_ok("editor: opção Selva existe", _achar_por_texto(cena, "Selva") != null)
		_ok("editor: opção 4 bases neutras existe", _achar_por_texto(cena, "4 bases neutras") != null)
		_ok("editor: opção Difícil existe", _achar_por_texto(cena, "Difícil") != null)
		_ok("editor: opção de colina existe", _achar_por_texto(cena, "Sim — colina central") != null)
		var selva := _achar_por_texto(cena, "Selva") as Button
		if selva == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(selva)
		_etapa = 3
		_estagio_espera = 0.3
	elif _etapa == 3:
		var neutras := _achar_por_texto(cena, "4 bases neutras") as Button
		if neutras == null:
			return
		_clicar(neutras)
		_etapa = 4
		_estagio_espera = 0.3
	elif _etapa == 4:
		var dif := _achar_por_texto(cena, "Difícil") as Button
		if dif == null:
			return
		_clicar(dif)
		_etapa = 5
		_estagio_espera = 0.3
	elif _etapa == 5:
		var nao := _achar_por_texto(cena, "Não") as Button
		if nao == null:
			return
		_clicar(nao)
		_etapa = 6
		_estagio_espera = 0.3
	elif _etapa == 6:
		var salvar := _achar_por_texto(cena, "SALVAR") as Button
		if salvar == null:
			return
		_clicar(salvar)
		_etapa = 7
		_estagio_espera = 0.5
	elif _etapa == 7:
		var mp: Dictionary = jogo.mapa_personalizado
		_ok("editor: mapa salvo (Selva, 4, Difícil, sem colina)", String(mp.get("tema", "")) == "selva" and int(mp.get("neutras", -1)) == 4 and String(mp.get("dificuldade", "")) == "dificil" and not bool(mp.get("colina", true)))
		# Muda o tema e carrega: o salvo volta (Selva marcada).
		var planicie := _achar_por_texto(cena, "Planície") as Button
		if planicie == null:
			return
		_clicar(planicie)
		_etapa = 8
		_estagio_espera = 0.3
	elif _etapa == 8:
		var carregar := _achar_por_texto(cena, "CARREGAR") as Button
		if carregar == null:
			return
		_clicar(carregar)
		_etapa = 9
		_estagio_espera = 0.5
	elif _etapa == 9:
		var selva := _achar_por_texto(cena, "Selva") as Button
		_ok("editor: CARREGAR restaurou Selva marcada", selva != null and selva.button_pressed)
		_foto("editor-mapa")
		var jogar := _achar_por_texto(cena, "JOGAR") as Button
		if jogar == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(jogar)
		_avancar(17, 1.2)

## Batalha no mapa personalizado (Selva, 4 neutras, Difícil).
func _estagio_editor_colina() -> void:
	if _etapa == 0:
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			return
		_ok("personalizado: modo personalizado", jogo.modo == "personalizado")
		_ok("personalizado: tema Selva", jogo.tema_batalha() == "selva")
		_ok("personalizado: 4 neutras + 2 principais = 6 bases", bat.bases.size() == 6)
		_ok("personalizado: sem colina", bat.colina == null)
		_ok("personalizado: dificuldade Difícil vale na partida", jogo.dificuldade_efetiva() == "dificil")
		_ok("personalizado: dificuldade salva não mudou", jogo.dificuldade == "normal")
		_foto("batalha-mapa-personalizado")
		# Agora o mapa com colina: Planície, 2 neutras, Normal, Sim.
		bat.sair_para_menu()
		_etapa = 1
		_estagio_espera = 0.8
	elif _etapa == 1:
		if not _ir_para_modos():
			return
		_etapa = 2
		_estagio_espera = 0.8
	elif _etapa == 2:
		var editor := _achar_por_texto(_cena_atual(), "EDITOR DE MAPA") as Button
		if editor == null:
			return
		_clicar(editor)
		_etapa = 3
		_estagio_espera = 0.8
	elif _etapa == 3:
		var planicie := _achar_por_texto(_cena_atual(), "Planície") as Button
		if planicie == null:
			return
		_clicar(planicie)
		_etapa = 4
		_estagio_espera = 0.3
	elif _etapa == 4:
		var neutras := _achar_por_texto(_cena_atual(), "2 bases neutras") as Button
		if neutras == null:
			return
		_clicar(neutras)
		_etapa = 5
		_estagio_espera = 0.3
	elif _etapa == 5:
		var sim := _achar_por_texto(_cena_atual(), "Sim — colina central") as Button
		if sim == null:
			return
		_clicar(sim)
		_etapa = 6
		_estagio_espera = 0.3
	elif _etapa == 6:
		var jogar := _achar_por_texto(_cena_atual(), "JOGAR") as Button
		if jogar == null:
			return
		_clicar(jogar)
		_etapa = 7
		_estagio_espera = 1.2
	elif _etapa == 7:
		var bat2 = _batalha_atual()
		if bat2 == null or not bat2.pronto:
			return
		_ok("colina custom: modo personalizado com colina", jogo.colina_batalha())
		_ok("colina custom: colina central existe", bat2.colina != null and is_instance_valid(bat2.colina))
		_ok("colina custom: 2 neutras + 2 principais + colina = 5 bases", bat2.bases.size() == 5)
		_ok("colina custom: fim por colina usa o subtítulo certo", jogo.fim_por_colina == false)
		_foto("batalha-colina-personalizada")
		bat2.sair_para_menu()
		_avancar(18, 0.8)

## Treino: as 2 tropas novas andam no chão (não voam).
func _estagio_tropas_chao() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		if not _ir_para_modos():
			return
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
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			return
		_ok("treino: modo treino (regressão v8)", jogo.modo == "treino")
		_ok("treino: sem nave inimiga (regressão v8)", bat.nave_inimiga == null)
		var deck_novo: Array[String] = ["tanque_pesado", "lanca_chamas", "soldado"]
		jogo.deck = deck_novo
		jogo.energia = 100.0
		bat.invocar_tropa(0)
		_etapa = 3
		_estagio_espera = 0.5
	elif _etapa == 3:
		var bat = _batalha_atual()
		if bat == null:
			return
		bat.invocar_tropa(1)
		_etapa = 4
		_estagio_espera = 1.0
	elif _etapa == 4:
		var bat = _batalha_atual()
		if bat == null:
			return
		var tanque = null
		var lanca = null
		for t in bat.tropas:
			if is_instance_valid(t) and t.dono == 0:
				if String(t.tipo) == "tanque_pesado":
					tanque = t
				elif String(t.tipo) == "lanca_chamas":
					lanca = t
		_ok("tropas: Tanque Pesado invocado do deck", tanque != null)
		_ok("tropas: Lança-chamas invocado do deck", lanca != null)
		if tanque != null:
			_ok("tropas: Tanque Pesado tem HP máx 180", tanque.hp_max == 180.0)
			_ok("tropas: Tanque Pesado anda no chão (não voa)", not bool(tanque.get("_voa")))
			_ok("tropas: Tanque Pesado na altura do terreno", absf(tanque.global_position.y - Terreno.altura(tanque.global_position.x, tanque.global_position.z)) < 1.0)
		if lanca != null:
			_ok("tropas: Lança-chamas tem HP máx 45", lanca.hp_max == 45.0)
			_ok("tropas: Lança-chamas anda no chão (não voa)", not bool(lanca.get("_voa")))
			_lanca_chamas = lanca
		_foto("batalha-tropas-novas")
		_avancar(19, 0.5)

## Lança-chamas: dano em área contra um grupo de 3 soldados.
func _estagio_lanca_chamas_area() -> void:
	var bat = _batalha_atual()
	if bat == null:
		return
	if _etapa == 0:
		if _lanca_chamas == null or not is_instance_valid(_lanca_chamas):
			_ok("lanca area: Lança-chamas vivo para o teste", false)
			# Volta ao menu antes de avançar (o estágio 20 espera
			# o menu para clicar em JOGAR).
			bat.sair_para_menu()
			_avancar(20, 0.8)
			return
		var lc: Vector3 = _lanca_chamas.global_position
		_inimigos_area.clear()
		# Instancia via load() (não via classe global Tropa): o
		# script de teste referencia a classe global em tempo de
		# compilação, e tropa.gd usa o autoload Jogo — antes dos
		# autoloads existirem, a compilação falha e envenena a
		# classe (Tropa.new() quebra na batalha). O load() aqui
		# compila em tempo de execução, com os autoloads prontos.
		var tropa_script: GDScript = load("res://tropa.gd")
		for i in range(3):
			var e = tropa_script.new()
			e.dono = 1
			e.tipo = "soldado"
			bat.add_child(e)
			var pos := lc + Vector3(4.0, 0, (i - 1) * 0.7)
			pos.y = Terreno.altura(pos.x, pos.z)
			e.global_position = pos
			bat.tropas.append(e)
			_inimigos_area.append(e)
		_ok("lanca area: 3 soldados inimigos na frente (4 m)", _inimigos_area.size() == 3)
		_etapa = 1
		# 2,0 s: o bastante para o Lança-chamas atirar 3-4 vezes em
		# área (0,5 s por tiro); com 3,5 s os 3 soldados já morrem
		# e some o alvo da checagem (o diagnóstico mostrou os 3 a
		# 32 HP depois de UM só tiro em área — o dano em área
		# funciona, mas soldado morto não conta no hp < 40).
		_estagio_espera = 2.0
	elif _etapa == 1:
		var atingidos := 0
		for e in _inimigos_area:
			# Morto também conta: só morre quem foi atingido.
			if not is_instance_valid(e):
				atingidos += 1
			elif e.hp < 40.0:
				atingidos += 1
		_ok("lanca area: pelo menos 2 dos 3 soldados perderam HP (atingidos=%d)" % atingidos, atingidos >= 2)
		var bat2 = _batalha_atual()
		if bat2 != null:
			bat2.sair_para_menu()
		_avancar(20, 0.8)

## Desistir no intervalo encerra o torneio sem prêmio.
func _estagio_desistir() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		if not _ir_para_modos():
			return
		_etapa = 1
		_estagio_espera = 0.8
	elif _etapa == 1:
		var torneio := _achar_por_texto(cena, "TORNEIO") as Button
		if torneio == null:
			return
		_clicar(torneio)
		_etapa = 2
		_estagio_espera = 1.2
	elif _etapa == 2:
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			return
		_neutralizar_ia(bat)
		var base_ini = bat.base_principal(1)
		if base_ini != null:
			base_ini.sofrer_dano(10000.0)
		_etapa = 3
		_estagio_espera = 1.8
	elif _etapa == 3:
		var intervalo := _cena_atual()
		_ok("desistir: intervalo aparece após vencer a rodada 1", intervalo != null and intervalo.get_script() != null and String(intervalo.get_script().resource_path).contains("torneio.gd"))
		var desistir := _achar_por_texto(intervalo, "DESISTIR DO TORNEIO") as Button
		if desistir == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(desistir)
		_etapa = 4
		_estagio_espera = 0.8
	elif _etapa == 4:
		var menu := _cena_atual()
		_ok("desistir: voltou ao menu", menu != null and menu.get_script() != null and String(menu.get_script().resource_path).contains("menu.gd"))
		_ok("desistir: torneio encerrado (não ativo)", not jogo.torneio_ativo)
		_ok("desistir: torneios vencidos continua 1 (sem prêmio)", jogo.torneios_vencidos == 1)
		_avancar(21, 0.5)

## Regressão v8: Rei da Colina + mini-mapa clicável + chefes.
func _estagio_regressao_v8() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		if not _ir_para_modos():
			return
		_etapa = 1
		_estagio_espera = 0.8
	elif _etapa == 1:
		var colina := _achar_por_texto(cena, "REI DA COLINA  —  SEGURE") as Button
		if colina == null:
			return
		_clicar(colina)
		_etapa = 2
		_estagio_espera = 1.2
	elif _etapa == 2:
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			return
		_ok("regressao v8: modo colina", jogo.modo == "colina")
		_ok("regressao v8: colina HP 200 no centro", bat.colina != null and is_instance_valid(bat.colina) and bat.colina.hp_max == 200.0)
		_ok("regressao v8: 5 bases (2 + 2 neutras + colina)", bat.bases.size() == 5)
		_ok("regressao v8: Rainha na onda 15", bat._tipo_chefe_onda(15) == "rainha")
		_ok("regressao v8: Titã na onda 20", bat._tipo_chefe_onda(20) == "tita")
		bat.nave_jogador.global_position = Vector3(0, Terreno.altura(0, 0) + 7.0, 0)
		_etapa = 3
		_estagio_espera = 2.0
	elif _etapa == 3:
		var bat = _batalha_atual()
		if bat == null:
			return
		_cam_x_antes = bat.camera.global_position.x
		_ok("regressao v8: câmera assentada no centro (|x|<5)", absf(_cam_x_antes) < 5.0)
		var hud = bat.hud
		var mini: Control = hud.get("_minimapa") as Control
		_ok("regressao v8: mini-mapa existe", mini != null)
		if mini == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		var r := mini.get_global_rect()
		_clicar_ponto(r.position + Vector2(r.size.x * 0.875, r.size.y * 0.5))
		_etapa = 4
		_estagio_espera = 1.2
	elif _etapa == 4:
		var bat = _batalha_atual()
		if bat == null:
			return
		_ok("regressao v8: mini-mapa moveu a câmera (x=%.0f > 20)" % bat.camera.global_position.x, bat.camera.global_position.x > 20.0)
		_foto("regressao-colina-minimapa")
		bat.sair_para_menu()
		_avancar(22, 0.8)

## Regressão v7: versus, história, loja (Bombardeiro/Caça) e opções.
func _estagio_regressao_v7() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		if not _ir_para_modos():
			return
		_etapa = 1
		_estagio_espera = 0.8
	elif _etapa == 1:
		var versus := _achar_por_texto(cena, "VERSUS  —  2 JOGADORES") as Button
		if versus == null:
			return
		_clicar(versus)
		_etapa = 2
		_estagio_espera = 1.2
	elif _etapa == 2:
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			return
		_ok("regressao v7: versus tem P1 e P2", bat.nave_jogador != null and bat.nave_jogador2 != null)
		bat.sair_para_menu()
		_etapa = 3
		_estagio_espera = 0.8
	elif _etapa == 3:
		if not _ir_para_modos():
			return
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
		_ok("regressao v7: história da campanha aparece", hist != null)
		if hist == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(hist)
		_etapa = 6
		_estagio_espera = 1.2
	elif _etapa == 6:
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			return
		_ok("regressao v7: campanha mapa1 carregou", jogo.modo == "campanha")
		bat.sair_para_menu()
		_etapa = 7
		_estagio_espera = 0.8
	elif _etapa == 7:
		var loja := _achar_por_texto(cena, "LOJA") as Button
		if loja == null:
			return
		_clicar(loja)
		_etapa = 8
		_estagio_espera = 0.8
	elif _etapa == 8:
		var soldados := _achar_por_texto(cena, "SOLDADOS") as Button
		if soldados == null:
			return
		_clicar(soldados)
		_etapa = 9
		_estagio_espera = 0.8
	elif _etapa == 9:
		_ok("regressao v7: loja tem Bombardeiro", _achar_por_texto(cena, "BOMBARDEIRO") != null)
		_ok("regressao v7: loja tem Caça", _achar_por_texto(cena, "CAÇA") != null)
		var melhorias := _achar_por_texto(cena, "MELHORIAS") as Button
		if melhorias == null:
			return
		_clicar(melhorias)
		_etapa = 10
		_estagio_espera = 0.8
	elif _etapa == 10:
		_ok("regressao v7: loja tem aba MELHORIAS", _achar_por_texto(cena, "BLINDAGEM") != null)
		var voltar := _achar_por_texto(cena, "VOLTAR") as Button
		if voltar == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(voltar)
		_etapa = 11
		_estagio_espera = 0.8
	elif _etapa == 11:
		var opcoes := _achar_por_texto(cena, "OPÇÕES") as Button
		if opcoes == null:
			return
		_clicar(opcoes)
		_etapa = 12
		_estagio_espera = 0.8
	elif _etapa == 12:
		_ok("regressao v7: opções abrem com remap", _achar_por_texto(cena, "Volume da música") != null)
		var voltar := _achar_por_texto(cena, "VOLTAR") as Button
		if voltar == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(voltar)
		_avancar(23, 0.8)

func _estagio_fim() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	# Checagem final: progresso persistido (XP 13000 da Lenda +
	# 150 do Destruidor; patente Lenda no menu).
	var patente := _achar_por_nome(cena, "RotuloPatente") as Label
	_ok("final: menu mostra patente Lenda", patente != null and patente.text.contains("Lenda"))
	_ok("final: XP persistido (>= 13000)", jogo.xp >= 13000)
	_foto("menu-patente-lenda")
	_estagio = -1
	_resumo = _finalizar()

func _finalizar() -> String:
	var duracao := Time.get_ticks_msec() / 1000.0 - _modo_inicio
	print("[RESULTADO] %d PASS, %d FAIL, %d fotos, %.0fs" % [_pass, _fail, _fotos, duracao])
	for l in _log:
		print(l)
	quit()
	return "[RESULTADO] %d PASS, %d FAIL" % [_pass, _fail]
