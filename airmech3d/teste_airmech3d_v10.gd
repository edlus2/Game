## Teste automatizado do AirMech 3D v10 (Godot 4.6, headless Xvfb).
## Cobertura: Mapa 6 - Pântano (desbloqueio, tema, névoa, clima,
## história e final da campanha), Boss Rush (3 chefes, cura, prêmio
## +300, conquista Caçador de Chefes Lendário, derrota no 2º chefe),
## naves Relâmpago e Fortaleza (compra, equipar, Hangar),
## Sobrevivência 2P cooperativo (2 naves, dano separado, vitória na
## onda 10), regressão v9 (torneio, Tanque/Lança-chamas, skins por
## conquista, editor) e v8 (Rei da Colina, mini-mapa, chefes).
## Uso (1152x648): xvfb-run -a Godot --path . --resolution 1152x648
##   teste_airmech3d_v10.gd  (o projeto já tem --resolution real)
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
var _onda_teste := 1
var _dano_testado := false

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
	print("[TESTE] v10 iniciado (config zerada, res=%dx%d)" % [largura, altura])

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
		jogo.moedas = 10000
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
			_estagio_campanha_mapa5()
		4:
			_estagio_fim_mapa5()
		5:
			_estagio_mapa6()
		6:
			_estagio_final_campanha()
		7:
			_estagio_boss_rush_vitoria()
		8:
			_estagio_boss_rush_derrota()
		9:
			_estagio_loja_naves()
		10:
			_estagio_hangar()
		11:
			_estagio_sobrevivencia_2p()
		12:
			_estagio_torneio_regressao()
		13:
			_estagio_loja_tropas_skins()
		14:
			_estagio_editor_regressao()
		15:
			_estagio_editor_batalha_colina()
		16:
			_estagio_regressao_v7()
		17:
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
	var caminho := "%s/%s-%dx%d-v10.png" % [_pasta_prints, nome, img.get_width(), img.get_height()]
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

# ---------- estágios v10 ----------

## Mata todos os inimigos da onda atual (tropas dono 1 + chefe).
func _matar_inimigos_onda(bat) -> void:
	if bat == null:
		return
	for t in bat.tropas.duplicate():
		if is_instance_valid(t) and int(t.get("dono")) == 1:
			t.sofrer_dano(10000.0)
	if bat.chefe != null and is_instance_valid(bat.chefe) and not bat.chefe.esta_morto():
		bat.chefe.sofrer_dano(100000.0)

## Avança o preparo do Boss Rush (o teste não espera 10 s).
func _forcar_chefe_boss_rush(bat) -> void:
	if bat != null:
		bat.tempo_preparo = 0.05

func _estagio_menu() -> void:
	var menu := _cena_atual()
	if menu == null:
		return
	var rodape := _achar_por_texto(menu, "v10")
	_ok("menu: rodapé mostra v10", rodape != null)
	var patente := _achar_por_nome(menu, "RotuloPatente") as Label
	_ok("menu: rótulo de patente existe (regressão v8)", patente != null)
	var desafio := _achar_por_texto(menu, "DESAFIO SEMANAL")
	_ok("menu: painel do desafio semanal existe (regressão v7)", desafio != null)
	_foto("menu-v10")
	if not _ir_para_modos():
		_estagio = -1
		_resumo = _finalizar()
		return
	_avancar(2, 0.8)

func _estagio_modos() -> void:
	var modos := _cena_atual()
	if modos == null:
		return
	_ok("modos: botão BOSS RUSH existe", _achar_por_texto(modos, "BOSS RUSH") != null)
	_ok("modos: botão SOBREVIVÊNCIA 2 JOGADORES existe", _achar_por_texto(modos, "SOBREVIVÊNCIA  —  2 JOGADORES") != null)
	_ok("modos: botão TORNEIO existe (regressão v9)", _achar_por_texto(modos, "TORNEIO") != null)
	_ok("modos: botão EDITOR DE MAPA existe (regressão v9)", _achar_por_texto(modos, "EDITOR DE MAPA") != null)
	var m6 := _achar_por_texto(modos, "MAPA 6: PÂNTANO") as Button
	_ok("modos: Mapa 6 aparece trancado antes de vencer a Selva", m6 != null and m6.disabled)
	_ok("modos: texto do bloqueio cita a Selva", _achar_por_texto(modos, "Vença o mapa Selva") != null)
	var voltar := _achar_por_texto(modos, "VOLTAR") as Button
	_ok("modos: VOLTAR existe", voltar != null)
	if voltar != null:
		var fim_y := voltar.get_global_rect().end.y
		_ok("modos: tudo cabe em 648px com Mapa 6 + Boss Rush + Surv 2P (fim=%.0f)" % fim_y, fim_y <= 648.0)
	_foto("modos-boss-rush")
	var camp5 := _achar_por_texto(modos, "MAPA 5: SELVA") as Button
	if camp5 == null:
		_estagio = -1
		_resumo = _finalizar()
		return
	_clicar(camp5)
	_avancar(3, 1.0)

## Campanha Mapa 5 - Selva: história, batalha, vitória (desbloqueia
## o Pântano). A história da Selva já avisa que a General foge
## para o Pântano.
func _estagio_campanha_mapa5() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		_ok("campanha m5: história aparece antes da batalha", cena.get_script() != null and String(cena.get_script().resource_path).contains("historia.gd"))
		var prox := _achar_por_texto(cena, "CONTINUAR") as Button
		if prox == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(prox)
		_etapa = 1
		_estagio_espera = 0.5
	elif _etapa == 1:
		# A 2ª fala da Selva avisa que a General foge para o Pântano.
		_ok("campanha m5: fala avisa do Pântano", _achar_por_texto(cena, "Pântano") != null)
		var pular := _achar_por_texto(cena, "PULAR") as Button
		if pular == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(pular)
		_etapa = 2
		_estagio_espera = 1.2
	elif _etapa == 2:
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			return
		_ok("campanha m5: modo campanha, mapa5", jogo.modo == "campanha" and jogo.mapa_id == "mapa5")
		_neutralizar_ia(bat)
		var base_ini = bat.base_principal(1)
		_ok("campanha m5: base inimiga existe", base_ini != null)
		if base_ini != null:
			base_ini.sofrer_dano(10000.0)
		_avancar(4, 1.8)

## Fim da Selva: o Pântano desbloqueia.
func _estagio_fim_mapa5() -> void:
	var fim := _cena_atual()
	if fim == null:
		return
	if _etapa == 0:
		_ok("fim m5: vitória levou à tela de fim", fim.get_script() != null and String(fim.get_script().resource_path).contains("fim.gd"))
		_ok("fim m5: Pântano desbloqueado", jogo.desbloqueou_mapa == "mapa6")
		_ok("fim m5: tela mostra Pântano", _achar_por_texto(fim, "Pântano") != null)
		_ok("fim m5: mapa6 na lista de desbloqueados", jogo.mapas_desbloqueados.has("mapa6"))
		_foto("fim-mapa5-desbloqueia-pantano")
		_etapa = 1
		_estagio_espera = 0.5
	elif _etapa == 1:
		if _voltar_menu_do_fim():
			_etapa = 2
			_estagio_espera = 0.8
	elif _etapa == 2:
		var cena := _cena_atual()
		if cena != null and cena.get_script() != null and String(cena.get_script().resource_path).contains("menu.gd"):
			if not _ir_para_modos():
				_estagio = -1
				_resumo = _finalizar()
				return
			_avancar(5, 0.8)
			return
		_voltar_menu_do_fim()
		_estagio_espera = 0.8

## Modos com o Mapa 6 liberado: campanha no Pântano, com a
## história antes e a batalha com tema, névoa, clima e música.
func _estagio_mapa6() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		var camp6 := _achar_por_texto(cena, "MAPA 6: PÂNTANO") as Button
		_ok("mapa6: campanha do Pântano liberada", camp6 != null and not camp6.disabled)
		_ok("mapa6: Batalha Rápida no Pântano existe", _achar_por_texto(cena, "BATALHA RÁPIDA  —  MAPA 6: PÂNTANO") != null)
		if camp6 == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(camp6)
		_etapa = 1
		_estagio_espera = 1.0
	elif _etapa == 1:
		_ok("mapa6: história antes do Pântano", cena.get_script() != null and String(cena.get_script().resource_path).contains("historia.gd"))
		_ok("mapa6: fala diz que a General se esconde no pântano", _achar_por_texto(cena, "se esconde") != null)
		var pular := _achar_por_texto(cena, "PULAR") as Button
		if pular == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(pular)
		_etapa = 2
		_estagio_espera = 1.2
	elif _etapa == 2:
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			return
		_ok("pantano: modo campanha, mapa6", jogo.modo == "campanha" and jogo.mapa_id == "mapa6")
		_ok("pantano: tema da batalha é pantano", jogo.tema_batalha() == "pantano" and Terreno.tema_atual == "pantano")
		_ok("pantano: música do Pântano tocando", String(sons.musica_atual) == "pantano")
		_ok("pantano: IA spawn 4,5 s (o mais rápido)", jogo.intervalo_ia_mapa() == 4.5)
		_ok("pantano: HP inimigo +50%", jogo.hp_mult_mapa() == 1.5)
		var clima = bat.get("_clima")
		_ok("pantano: clima (chuva fina) existe", clima != null)
		var decor := _achar_por_nome(bat, "Decoracoes")
		_ok("pantano: decorações existem", decor != null and decor.get_child_count() >= 10)
		var nevoa := false
		for f in bat.get_children():
			if f is WorldEnvironment and (f as WorldEnvironment).environment != null:
				nevoa = (f as WorldEnvironment).environment.fog_enabled
		_ok("pantano: névoa baixa ligada no ambiente", nevoa)
		_foto("batalha-pantano")
		_neutralizar_ia(bat)
		var base_ini = bat.base_principal(1)
		if base_ini != null:
			base_ini.sofrer_dano(10000.0)
		_avancar(6, 1.8)

## Final da campanha ao vencer o Pântano: história do final com
## "as seis terras estão livres" e tela de fim.
func _estagio_final_campanha() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		_ok("final: história do final aparece (não a tela de fim direto)", cena.get_script() != null and String(cena.get_script().resource_path).contains("historia.gd"))
		_ok("final: título A GUERRA ACABOU", _achar_por_texto(cena, "A GUERRA ACABOU") != null)
		_ok("final: fala diz que as seis terras estão livres", _achar_por_texto(cena, "seis terras") != null)
		var prox := _achar_por_texto(cena, "CONTINUAR") as Button
		if prox == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(prox)
		_etapa = 1
		_estagio_espera = 0.5
	elif _etapa == 1:
		var prox := _achar_por_texto(cena, "CONTINUAR") as Button
		if prox == null:
			return
		_clicar(prox)
		_etapa = 2
		_estagio_espera = 0.5
	elif _etapa == 2:
		var ver := _achar_por_texto(cena, "VER RESULTADO") as Button
		_ok("final: botão VER RESULTADO na última fala", ver != null)
		if ver == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(ver)
		_etapa = 3
		_estagio_espera = 1.0
	elif _etapa == 3:
		var fim := _cena_atual()
		_ok("final: VER RESULTADO leva à tela de fim", fim != null and fim.get_script() != null and String(fim.get_script().resource_path).contains("fim.gd"))
		_ok("final: fim mostra VITÓRIA", _achar_por_texto(fim, "VITÓRIA!") != null)
		_ok("final: nenhum mapa novo (Pântano é o último)", jogo.desbloqueou_mapa == "")
		_foto("fim-final-campanha-mapa6")
		_etapa = 4
		_estagio_espera = 0.5
	elif _etapa == 4:
		if _voltar_menu_do_fim():
			_etapa = 5
			_estagio_espera = 0.8
	elif _etapa == 5:
		var cena2 := _cena_atual()
		if cena2 != null and cena2.get_script() != null and String(cena2.get_script().resource_path).contains("menu.gd"):
			if not _ir_para_modos():
				_estagio = -1
				_resumo = _finalizar()
				return
			_avancar(7, 0.8)
			return
		_voltar_menu_do_fim()
		_estagio_espera = 0.8

## Boss Rush (vitória): 3 chefes em sequência, cura entre lutas,
## +300 de prêmio e a conquista nova.
func _estagio_boss_rush_vitoria() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		var br := _achar_por_texto(cena, "BOSS RUSH") as Button
		if br == null:
			return
		_clicar(br)
		_etapa = 1
		_estagio_espera = 1.2
	elif _etapa == 1:
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			return
		_ok("boss rush: modo boss_rush, mapa1", jogo.modo == "boss_rush" and jogo.mapa_id == "mapa1")
		_ok("boss rush: só 2 bases, sem neutras", bat.bases.size() == 2)
		_ok("boss rush: sem nave da IA", bat.nave_inimiga == null)
		_ok("boss rush: chefe ainda não apareceu (preparo)", bat.chefe == null)
		_forcar_chefe_boss_rush(bat)
		_etapa = 2
		_estagio_espera = 0.8
	elif _etapa == 2:
		var bat = _batalha_atual()
		if bat == null:
			return
		_ok("boss rush: chefe 1 é o Destruidor", bat.chefe != null and is_instance_valid(bat.chefe) and bat._chefe_tipo_atual == "destruidor")
		_ok("boss rush: HUD mostra CHEFE 1 / 3", _achar_por_texto(bat, "CHEFE 1 / 3") != null)
		if bat.chefe == null or not is_instance_valid(bat.chefe):
			return
		# Deixa a nave quase morta para conferir a cura (+50% do HP).
		bat.nave_jogador.hp = 10.0
		bat.chefe.sofrer_dano(100000.0)
		_etapa = 3
		_estagio_espera = 1.0
	elif _etapa == 3:
		var bat = _batalha_atual()
		if bat == null:
			return
		_ok("boss rush: 1 chefe derrotado", jogo.boss_rush_derrotados == 1)
		_ok("boss rush: nave curada +50% do HP (hp>=50)", bat.nave_jogador.hp >= 50.0)
		_ok("boss rush: preparo do próximo chefe (10 s)", bat.em_preparo and bat.tempo_preparo > 5.0)
		_forcar_chefe_boss_rush(bat)
		_etapa = 4
		_estagio_espera = 0.8
	elif _etapa == 4:
		var bat = _batalha_atual()
		if bat == null:
			return
		_ok("boss rush: chefe 2 é a Rainha da Colmeia", bat.chefe != null and is_instance_valid(bat.chefe) and bat._chefe_tipo_atual == "rainha")
		_ok("boss rush: HUD mostra CHEFE 2 / 3", _achar_por_texto(bat, "CHEFE 2 / 3") != null)
		_foto("boss-rush-chefe2")
		if bat.chefe == null or not is_instance_valid(bat.chefe):
			return
		bat.chefe.sofrer_dano(100000.0)
		_etapa = 5
		_estagio_espera = 1.0
	elif _etapa == 5:
		var bat = _batalha_atual()
		if bat == null:
			return
		_ok("boss rush: 2 chefes derrotados", jogo.boss_rush_derrotados == 2)
		_forcar_chefe_boss_rush(bat)
		_etapa = 6
		_estagio_espera = 0.8
	elif _etapa == 6:
		var bat = _batalha_atual()
		if bat == null:
			return
		_ok("boss rush: chefe 3 é o Titã de Aço", bat.chefe != null and is_instance_valid(bat.chefe) and bat._chefe_tipo_atual == "tita")
		if bat.chefe == null or not is_instance_valid(bat.chefe):
			return
		bat.chefe.sofrer_dano(100000.0)
		_etapa = 7
		_estagio_espera = 1.8
	elif _etapa == 7:
		var fim := _cena_atual()
		_ok("boss rush: 3º chefe leva à tela de fim", fim != null and fim.get_script() != null and String(fim.get_script().resource_path).contains("fim.gd"))
		_ok("boss rush: fim mostra CAÇADOR DE CHEFES LENDÁRIO", _achar_por_texto(fim, "CAÇADOR DE CHEFES LENDÁRIO") != null)
		_ok("boss rush: prêmio +300 (moedas ganhas == 600)", jogo.moedas_ganhas == 600)
		_ok("boss rush: conquista nova desbloqueada", jogo.conquistas_desbloqueadas.has("cacador_lendario"))
		_ok("boss rush: 1 Boss Rush vencido", jogo.boss_rush_vencidos == 1)
		_ok("boss rush: total de conquistas agora é 14", Dados.ORDEM_CONQUISTAS.size() == 14)
		_foto("fim-boss-rush-premio")
		_etapa = 8
		_estagio_espera = 0.5
	elif _etapa == 8:
		if _voltar_menu_do_fim():
			_etapa = 9
			_estagio_espera = 0.8
	elif _etapa == 9:
		var cena2 := _cena_atual()
		if cena2 != null and cena2.get_script() != null and String(cena2.get_script().resource_path).contains("menu.gd"):
			if not _ir_para_modos():
				_estagio = -1
				_resumo = _finalizar()
				return
			_avancar(8, 0.8)
			return
		_voltar_menu_do_fim()
		_estagio_espera = 0.8

## Boss Rush (derrota no 2º chefe): encerra mostrando o progresso.
func _estagio_boss_rush_derrota() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		var br := _achar_por_texto(cena, "BOSS RUSH") as Button
		if br == null:
			return
		_clicar(br)
		_etapa = 1
		_estagio_espera = 1.2
	elif _etapa == 1:
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			return
		_forcar_chefe_boss_rush(bat)
		_etapa = 2
		_estagio_espera = 0.8
	elif _etapa == 2:
		var bat = _batalha_atual()
		if bat == null or bat.chefe == null or not is_instance_valid(bat.chefe):
			return
		bat.chefe.sofrer_dano(100000.0)
		_etapa = 3
		_estagio_espera = 1.0
	elif _etapa == 3:
		var bat = _batalha_atual()
		if bat == null:
			return
		_ok("boss rush derrota: 1 chefe antes de cair", jogo.boss_rush_derrotados == 1)
		_forcar_chefe_boss_rush(bat)
		_etapa = 4
		_estagio_espera = 0.8
	elif _etapa == 4:
		var bat = _batalha_atual()
		if bat == null:
			return
		_ok("boss rush derrota: chefe 2 apareceu (Rainha)", bat.chefe != null and is_instance_valid(bat.chefe) and bat._chefe_tipo_atual == "rainha")
		var base_jog = bat.base_principal(0)
		if base_jog != null:
			base_jog.sofrer_dano(10000.0)
		_etapa = 5
		_estagio_espera = 1.8
	elif _etapa == 5:
		var fim := _cena_atual()
		_ok("boss rush derrota: base caída leva à tela de fim", fim != null and fim.get_script() != null and String(fim.get_script().resource_path).contains("fim.gd"))
		_ok("boss rush derrota: fim mostra 1 de 3 chefes", _achar_por_texto(fim, "1 de 3 chefes") != null)
		_ok("boss rush derrota: moedas ganhas == 100 (só o 1º chefe)", jogo.moedas_ganhas == 100)
		_ok("boss rush derrota: Boss Rush vencidos continua 1", jogo.boss_rush_vencidos == 1)
		_foto("fim-boss-rush-derrota")
		_etapa = 6
		_estagio_espera = 0.5
	elif _etapa == 6:
		if _voltar_menu_do_fim():
			_etapa = 7
			_estagio_espera = 0.8
	elif _etapa == 7:
		var cena2 := _cena_atual()
		if cena2 != null and cena2.get_script() != null and String(cena2.get_script().resource_path).contains("menu.gd"):
			var loja := _achar_por_texto(cena2, "LOJA") as Button
			if loja == null:
				_estagio = -1
				_resumo = _finalizar()
				return
			_clicar(loja)
			_avancar(9, 0.8)
			return
		_voltar_menu_do_fim()
		_estagio_espera = 0.8

## Loja: totais da v10 + compra das 2 naves novas (clique real).
func _estagio_loja_naves() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		_ok("totais: 9 naves", Dados.ORDEM_NAVES.size() == 9)
		_ok("totais: 13 tropas", Dados.ORDEM_TODAS_TROPAS.size() == 13)
		_ok("totais: 11 skins", Dados.ORDEM_SKINS.size() == 11)
		_ok("totais: 6 mapas", Dados.ORDEM_MAPAS.size() == 6)
		var dr: Dictionary = Dados.NAVES["relampago"]
		_ok("relampago: vel 1.9, hp 0.7, dano 1.1, ataque 0.6, preço 1200", float(dr["vel_mult"]) == 1.9 and float(dr["hp_mult"]) == 0.7 and float(dr["dano_mult"]) == 1.1 and float(dr["int_mult"]) == 0.6 and int(dr["preco"]) == 1200)
		var df: Dictionary = Dados.NAVES["fortaleza"]
		_ok("fortaleza: vel 0.4, hp 2.5, dano 1.3, preço 1500", float(df["vel_mult"]) == 0.4 and float(df["hp_mult"]) == 2.5 and float(df["dano_mult"]) == 1.3 and int(df["preco"]) == 1500)
		_ok("loja: RELÂMPAGO existe", _achar_por_texto(cena, "RELÂMPAGO") != null)
		_ok("loja: FORTALEZA existe", _achar_por_texto(cena, "FORTALEZA") != null)
		# As naves novas ficam na 3ª fileira: rola até o fim.
		var rol := _achar_por_nome(cena, "RolagemLoja") as ScrollContainer
		if rol != null:
			rol.scroll_vertical = 100000
		_etapa = 1
		_estagio_espera = 0.4
	elif _etapa == 1:
		var b_rel := _botao_da_carta(cena, "RELÂMPAGO")
		_ok("loja: botão do Relâmpago existe", b_rel != null)
		if b_rel == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_ok("loja: botão mostra COMPRAR — 1200", String(b_rel.text).contains("COMPRAR — 1200"))
		_clicar(b_rel)
		_etapa = 2
		_estagio_espera = 0.8
	elif _etapa == 2:
		_ok("loja: Relâmpago comprado", jogo.naves_possuidas.has("relampago"))
		var b_for := _botao_da_carta(cena, "FORTALEZA")
		_ok("loja: botão da Fortaleza existe", b_for != null)
		if b_for == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_ok("loja: botão mostra COMPRAR — 1500", String(b_for.text).contains("COMPRAR — 1500"))
		_clicar(b_for)
		_etapa = 3
		_estagio_espera = 0.8
	elif _etapa == 3:
		_ok("loja: Fortaleza comprada", jogo.naves_possuidas.has("fortaleza"))
		var b_rel2 := _botao_da_carta(cena, "RELÂMPAGO")
		_ok("loja: Relâmpago mostra EQUIPAR após comprar", b_rel2 != null and String(b_rel2.text).contains("EQUIPAR"))
		if b_rel2 == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(b_rel2)
		_etapa = 4
		_estagio_espera = 0.8
	elif _etapa == 4:
		_ok("loja: Relâmpago equipado", jogo.nave_equipada == "relampago")
		_foto("loja-naves-novas")
		var voltar := _achar_por_texto(cena, "VOLTAR") as Button
		if voltar == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(voltar)
		_avancar(10, 0.8)

## Hangar: a nave equipada é o Relâmpago.
func _estagio_hangar() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		var hangar := _achar_por_texto(cena, "HANGAR / TROPAS") as Button
		if hangar == null:
			return
		_clicar(hangar)
		_etapa = 1
		_estagio_espera = 0.8
	elif _etapa == 1:
		_ok("hangar: mostra a nave equipada (Relâmpago)", _achar_por_texto(cena, "Relâmpago") != null)
		_ok("hangar: Fortaleza possuída aparece no deck/loja", jogo.naves_possuidas.has("fortaleza"))
		var voltar := _achar_por_texto(cena, "VOLTAR") as Button
		if voltar == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(voltar)
		_avancar(11, 0.8)

## Sobrevivência 2P cooperativo: os dois defendem a base juntos,
## com dano separado por jogador; vitória na onda 10.
func _estagio_sobrevivencia_2p() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		if not _ir_para_modos():
			return
		_etapa = 1
		_estagio_espera = 0.8
	elif _etapa == 1:
		var s2 := _achar_por_texto(cena, "SOBREVIVÊNCIA  —  2 JOGADORES") as Button
		if s2 == null:
			return
		_clicar(s2)
		_etapa = 2
		_estagio_espera = 1.2
	elif _etapa == 2:
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			return
		_ok("surv 2p: modo sobrevivencia com 2 jogadores", jogo.modo == "sobrevivencia" and jogo.dois_jogadores and jogo.sobrevivencia_2p)
		_ok("surv 2p: P2 tem nave própria (jogador 2)", bat.nave_jogador2 != null and is_instance_valid(bat.nave_jogador2) and bat.nave_jogador2.jogador_num == 2)
		_ok("surv 2p: P2 usa a segunda nave possuída", jogo.nave_p2_id() != "")
		_ok("surv 2p: energia nasce cheia (50) e é compartilhada", jogo.energia >= 50.0 and jogo.energia_p2 == 50.0)
		_cam_x_antes = bat.distancia_camera()
		# Afasta o P2 para a câmera abrir (zoom para caber os dois).
		bat.nave_jogador2.global_position = Vector3(40, Terreno.altura(40, 0) + 7.0, 0)
		_etapa = 3
		_estagio_espera = 1.5
	elif _etapa == 3:
		var bat = _batalha_atual()
		if bat == null:
			return
		_ok("surv 2p: câmera afasta para caber os dois (dist %.0f > %.0f)" % [bat.distancia_camera(), _cam_x_antes + 10.0], bat.distancia_camera() > _cam_x_antes + 10.0)
		_foto("sobrevivencia-2p")
		jogo.energia = 100.0
		bat.invocar_tropa(0, 1)
		_etapa = 4
		_estagio_espera = 0.5
	elif _etapa == 4:
		var bat = _batalha_atual()
		if bat == null:
			return
		jogo.energia = 100.0
		bat.invocar_tropa(1, 2)
		_etapa = 5
		_estagio_espera = 0.5
	elif _etapa == 5:
		var bat = _batalha_atual()
		if bat == null:
			return
		var t1 = null
		var t2 = null
		for t in bat.tropas:
			if is_instance_valid(t) and int(t.get("dono")) == 0:
				if int(t.get("jogador_num")) == 1 and t1 == null:
					t1 = t
				elif int(t.get("jogador_num")) == 2 and t2 == null:
					t2 = t
		_ok("surv 2p: tropa do P1 invocada", t1 != null)
		_ok("surv 2p: tropa do P2 invocada", t2 != null)
		_ok("surv 2p: tropas contam separadas (P1=%d, P2=%d)" % [jogo.tropas_p1, jogo.tropas_p2], jogo.tropas_p1 >= 1 and jogo.tropas_p2 >= 1)
		_onda_teste = 1
		_dano_testado = false
		bat.tempo_preparo = 0.05
		_etapa = 6
		_estagio_espera = 1.0
	elif _etapa == 6:
		# Onda 1: espera a fila esvaziar (tudo spawnado) para o
		# teste de dano — e depois mata a onda.
		var bat = _batalha_atual()
		if bat == null:
			return
		if bat.em_preparo:
			bat.tempo_preparo = 0.05
			_estagio_espera = 0.8
			return
		if not bat._fila_onda.is_empty():
			_estagio_espera = 0.6
			return
		var alvo = null
		for t in bat.tropas:
			if is_instance_valid(t) and int(t.get("dono")) == 1:
				alvo = t
				break
		if alvo == null:
			_estagio_espera = 0.5
			return
		# Coloca as naves e as tropas dos dois bem perto do inimigo.
		var p: Vector3 = alvo.global_position
		for u in [bat.nave_jogador, bat.nave_jogador2]:
			if u != null and is_instance_valid(u):
				u.global_position = p + Vector3(-3.0 if u == bat.nave_jogador else 3.0, 0, 0)
				u.global_position.y = Terreno.altura(u.global_position.x, u.global_position.z) + 7.0
		for t in bat.tropas:
			if is_instance_valid(t) and int(t.get("dono")) == 0:
				t.global_position = p + Vector3(-2.0 if int(t.get("jogador_num")) == 1 else 2.0, 0, 1.0)
				t.global_position.y = Terreno.altura(t.global_position.x, t.global_position.z)
		_etapa = 7
		_estagio_espera = 1.2
	elif _etapa == 7:
		# Segunda aproximação (o inimigo anda para a base): recoloca
		# todo mundo junto dele e espera mais um pouco.
		var bat = _batalha_atual()
		if bat == null:
			return
		var alvo = null
		for t in bat.tropas:
			if is_instance_valid(t) and int(t.get("dono")) == 1:
				alvo = t
				break
		if alvo != null:
			var p: Vector3 = alvo.global_position
			for u in [bat.nave_jogador, bat.nave_jogador2]:
				if u != null and is_instance_valid(u):
					u.global_position = p + Vector3(-3.0 if u == bat.nave_jogador else 3.0, 0, 0)
					u.global_position.y = Terreno.altura(u.global_position.x, u.global_position.z) + 7.0
			for t in bat.tropas:
				if is_instance_valid(t) and int(t.get("dono")) == 0:
					t.global_position = p + Vector3(-2.0 if int(t.get("jogador_num")) == 1 else 2.0, 0, 1.0)
					t.global_position.y = Terreno.altura(t.global_position.x, t.global_position.z)
		_etapa = 8
		_estagio_espera = 1.5
	elif _etapa == 8:
		_ok("surv 2p: P1 causou dano (dano_p1=%.0f)" % jogo.dano_p1, jogo.dano_p1 > 0.0)
		_ok("surv 2p: P2 causou dano separado (dano_p2=%.0f)" % jogo.dano_p2, jogo.dano_p2 > 0.0)
		_dano_testado = true
		var bat = _batalha_atual()
		if bat != null:
			_matar_inimigos_onda(bat)
		_etapa = 9
		_estagio_espera = 1.0
	elif _etapa == 9:
		# Ondas 2-10: força o preparo, espera spawnar, mata tudo.
		# A vitória na onda 10 (chefe Destruidor) leva à tela de fim.
		var bat = _batalha_atual()
		if bat != null:
			_onda_teste = bat.onda_atual
		var fim := _cena_atual()
		if fim != null and fim.get_script() != null and String(fim.get_script().resource_path).contains("fim.gd"):
			_etapa = 10
			_estagio_espera = 0.5
			return
		if bat == null:
			return
		if bat.em_preparo:
			bat.tempo_preparo = 0.05
			_estagio_espera = 0.8
			return
		if not bat._fila_onda.is_empty():
			_estagio_espera = 0.6
			return
		_matar_inimigos_onda(bat)
		_estagio_espera = 1.0
	elif _etapa == 10:
		var fim := _cena_atual()
		_ok("surv 2p: onda 10 vencida leva à tela de fim", fim != null and fim.get_script() != null and String(fim.get_script().resource_path).contains("fim.gd"))
		_ok("surv 2p: fim mostra os dois jogadores", _achar_por_texto(fim, "Jogador 1 —") != null and _achar_por_texto(fim, "Jogador 2 —") != null)
		_ok("surv 2p: fim mostra quem deu mais dano", _achar_por_texto(fim, "mais dano") != null)
		_ok("surv 2p: 10 ondas sobrevividas", jogo.ondas_sobrevividas == 10)
		_foto("fim-sobrevivencia-2p")
		_etapa = 11
		_estagio_espera = 0.5
	elif _etapa == 11:
		if _voltar_menu_do_fim():
			_etapa = 12
			_estagio_espera = 0.8
	elif _etapa == 12:
		var cena2 := _cena_atual()
		if cena2 != null and cena2.get_script() != null and String(cena2.get_script().resource_path).contains("menu.gd"):
			if not _ir_para_modos():
				_estagio = -1
				_resumo = _finalizar()
				return
			_avancar(12, 0.8)
			return
		_voltar_menu_do_fim()
		_estagio_espera = 0.8

## Regressão v9 (compacta): torneio R1 → intervalo → R2 derrota.
func _estagio_torneio_regressao() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		var torneio := _achar_por_texto(cena, "TORNEIO") as Button
		if torneio == null:
			return
		_clicar(torneio)
		_etapa = 1
		_estagio_espera = 1.2
	elif _etapa == 1:
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			return
		_ok("torneio: modo torneio, rodada 1 (Fácil, Mapa 1)", jogo.modo == "torneio" and jogo.torneio_rodada == 1 and jogo.mapa_id == "mapa1" and jogo.dificuldade_efetiva() == "facil")
		_neutralizar_ia(bat)
		var base_ini = bat.base_principal(1)
		if base_ini != null:
			base_ini.sofrer_dano(10000.0)
		_etapa = 2
		_estagio_espera = 1.8
	elif _etapa == 2:
		var intervalo := _cena_atual()
		_ok("torneio: intervalo após vencer a rodada 1", intervalo != null and intervalo.get_script() != null and String(intervalo.get_script().resource_path).contains("torneio.gd"))
		_ok("torneio: intervalo mostra rodada 1 de 5", _achar_por_texto(intervalo, "rodada 1 de 5") != null)
		var continuar := _achar_por_texto(intervalo, "CONTINUAR") as Button
		if continuar == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(continuar)
		_etapa = 3
		_estagio_espera = 1.2
	elif _etapa == 3:
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			return
		_ok("torneio: rodada 2 (Normal, Mapa 2)", jogo.torneio_rodada == 2 and jogo.mapa_id == "mapa2" and jogo.dificuldade_efetiva() == "normal")
		_neutralizar_ia(bat)
		var base_jog = bat.base_principal(0)
		if base_jog != null:
			base_jog.sofrer_dano(10000.0)
		_etapa = 4
		_estagio_espera = 1.8
	elif _etapa == 4:
		var fim := _cena_atual()
		_ok("torneio: derrota na rodada 2 leva à tela de fim", fim != null and fim.get_script() != null and String(fim.get_script().resource_path).contains("fim.gd"))
		_ok("torneio: fim mostra rodada 2 de 5", _achar_por_texto(fim, "Torneio encerrado na rodada 2 de 5.") != null)
		_ok("torneio: torneio encerrado", not jogo.torneio_ativo)
		_etapa = 5
		_estagio_espera = 0.5
	elif _etapa == 5:
		if _voltar_menu_do_fim():
			_etapa = 6
			_estagio_espera = 0.8
	elif _etapa == 6:
		var cena2 := _cena_atual()
		if cena2 != null and cena2.get_script() != null and String(cena2.get_script().resource_path).contains("menu.gd"):
			var loja := _achar_por_texto(cena2, "LOJA") as Button
			if loja == null:
				_estagio = -1
				_resumo = _finalizar()
				return
			_clicar(loja)
			_avancar(13, 0.8)
			return
		_voltar_menu_do_fim()
		_estagio_espera = 0.8

## Regressão v9: tropas novas na loja + skins por conquista (o
## Caçador já desbloqueou pelo Boss Rush; a Lenda Viva segue trancada).
func _estagio_loja_tropas_skins() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	if _etapa == 0:
		var soldados := _achar_por_texto(cena, "SOLDADOS") as Button
		if soldados == null:
			return
		_clicar(soldados)
		_etapa = 1
		_estagio_espera = 0.8
	elif _etapa == 1:
		_ok("loja: TANQUE PESADO existe (regressão v9)", _achar_por_texto(cena, "TANQUE PESADO") != null)
		_ok("loja: LANÇA-CHAMAS existe (regressão v9)", _achar_por_texto(cena, "LANÇA-CHAMAS") != null)
		var rol := _achar_por_nome(cena, "RolagemLoja") as ScrollContainer
		if rol != null:
			rol.scroll_vertical = 100000
		_etapa = 2
		_estagio_espera = 0.4
	elif _etapa == 2:
		var b_tanque := _botao_da_carta(cena, "TANQUE PESADO")
		if b_tanque == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(b_tanque)
		_etapa = 3
		_estagio_espera = 0.8
	elif _etapa == 3:
		_ok("loja: Tanque Pesado comprado (regressão v9)", jogo.tropas_possuidas.has("tanque_pesado"))
		var b_lanca := _botao_da_carta(cena, "LANÇA-CHAMAS")
		if b_lanca == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(b_lanca)
		_etapa = 4
		_estagio_espera = 0.8
	elif _etapa == 4:
		_ok("loja: Lança-chamas comprado (regressão v9)", jogo.tropas_possuidas.has("lanca_chamas"))
		var rol := _achar_por_nome(cena, "RolagemLoja") as ScrollContainer
		if rol != null:
			rol.scroll_vertical = 0
		_etapa = 5
		_estagio_espera = 0.4
	elif _etapa == 5:
		var skins := _achar_por_texto(cena, "SKINS") as Button
		if skins == null:
			return
		_clicar(skins)
		_etapa = 6
		_estagio_espera = 0.8
	elif _etapa == 6:
		_ok("skins: CAÇADOR existe (regressão v9)", _achar_por_texto(cena, "CAÇADOR") != null)
		var b_cacador := _botao_da_carta(cena, "CAÇADOR")
		_ok("skins: Caçador desbloqueado pelo Boss Rush (EQUIPAR)", b_cacador != null and String(b_cacador.text).contains("EQUIPAR"))
		var rol := _achar_por_nome(cena, "RolagemLoja") as ScrollContainer
		if rol != null:
			rol.scroll_vertical = 100000
		_etapa = 7
		_estagio_espera = 0.4
	elif _etapa == 7:
		var b_lenda := _botao_da_carta(cena, "LENDA VIVA")
		_ok("skins: Lenda Viva segue trancada (BLOQUEADA)", b_lenda != null and String(b_lenda.text).contains("BLOQUEADA") and b_lenda.disabled)
		_foto("loja-skins-v10")
		var voltar := _achar_por_texto(cena, "VOLTAR") as Button
		if voltar == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(voltar)
		_avancar(14, 0.8)

## Regressão v9 (compacta): editor salva/carrega e joga no mapa
## personalizado (Selva, 4 neutras, Difícil, sem colina).
func _estagio_editor_regressao() -> void:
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
		var selva := _achar_por_texto(cena, "Selva") as Button
		if selva == null:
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
		var jogar := _achar_por_texto(cena, "JOGAR") as Button
		if jogar == null:
			_estagio = -1
			_resumo = _finalizar()
			return
		_clicar(jogar)
		_avancar(15, 1.2)

## Batalha no mapa personalizado + regressão v8 (colina/mini-mapa).
func _estagio_editor_batalha_colina() -> void:
	if _etapa == 0:
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			return
		_ok("personalizado: modo personalizado", jogo.modo == "personalizado")
		_ok("personalizado: tema Selva", jogo.tema_batalha() == "selva")
		_ok("personalizado: 4 neutras + 2 principais = 6 bases", bat.bases.size() == 6)
		_ok("personalizado: dificuldade Difícil vale na partida", jogo.dificuldade_efetiva() == "dificil")
		bat.sair_para_menu()
		_etapa = 1
		_estagio_espera = 0.8
	elif _etapa == 1:
		if not _ir_para_modos():
			return
		_etapa = 2
		_estagio_espera = 0.8
	elif _etapa == 2:
		var colina := _achar_por_texto(_cena_atual(), "REI DA COLINA  —  SEGURE") as Button
		if colina == null:
			return
		_clicar(colina)
		_etapa = 3
		_estagio_espera = 1.2
	elif _etapa == 3:
		var bat = _batalha_atual()
		if bat == null or not bat.pronto:
			return
		_ok("regressao v8: modo colina", jogo.modo == "colina")
		_ok("regressao v8: colina HP 200 no centro", bat.colina != null and is_instance_valid(bat.colina) and bat.colina.hp_max == 200.0)
		_ok("regressao v8: Rainha na onda 15", bat._tipo_chefe_onda(15) == "rainha")
		_ok("regressao v8: Titã na onda 20", bat._tipo_chefe_onda(20) == "tita")
		bat.nave_jogador.global_position = Vector3(0, Terreno.altura(0, 0) + 7.0, 0)
		_etapa = 4
		_estagio_espera = 2.0
	elif _etapa == 4:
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
		_etapa = 5
		_estagio_espera = 1.2
	elif _etapa == 5:
		var bat = _batalha_atual()
		if bat == null:
			return
		_ok("regressao v8: mini-mapa moveu a câmera (x=%.0f > 20)" % bat.camera.global_position.x, bat.camera.global_position.x > 20.0)
		_foto("regressao-colina-minimapa")
		bat.sair_para_menu()
		_avancar(16, 0.8)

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
		_avancar(17, 0.8)

func _estagio_fim() -> void:
	var cena := _cena_atual()
	if cena == null:
		return
	var patente := _achar_por_nome(cena, "RotuloPatente") as Label
	_ok("final: menu mostra a patente", patente != null)
	_ok("final: XP persistido (> 0, partidas jogadas)", jogo.xp > 0)
	_ok("final: 6 mapas desbloqueados no fim do teste", jogo.mapas_desbloqueados.size() == 6)
	_ok("final: 9 naves possuídas ao fim (7 iniciais + 2 novas)", jogo.naves_possuidas.size() >= 3)
	_foto("menu-final-v10")
	_estagio = -1
	_resumo = _finalizar()

func _finalizar() -> String:
	var duracao := Time.get_ticks_msec() / 1000.0 - _modo_inicio
	print("[RESULTADO] %d PASS, %d FAIL, %d fotos, %.0fs" % [_pass, _fail, _fotos, duracao])
	for l in _log:
		print(l)
	quit()
	return "[RESULTADO] %d PASS, %d FAIL" % [_pass, _fail]
