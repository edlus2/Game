extends SceneTree
## Regressão focada da v6 para a v7: torretas (construir, atirar,
## sumir na troca de dono, IA) e Sobrevivência (chefe Destruidor
## na onda 10). O runner v6 completo para na campanha Mapa 1 porque
## a v7 mostra a história antes da batalha (mudança intencional);
## este runner usa a Batalha Rápida (sem história) e o Sobrevivência.
## Uso: xvfb-run godot --path <airmech3d> --resolution 1152x648 \
## --script res://teste_regressao_v6_torretas.gd -- --res=1152x648

const WS := "/home/hatch/workspace/airmech3d-prints/"
const CONFIG := "user://airmech3d_config.cfg"

var etapa := 0
var tempo_etapa := 0.0
var tempo_total := 0.0
var falhas: Array[String] = []
var acertos: Array[String] = []
var finalizado := false
var prefixo := "1152-"
var _clique_pendente := Vector2(-1, -1)
var _clique_fase := 0
var jogo: Node = null
var sons: Node = null
var _aguardando_erro := false
var _erro_ouvido := false
var _tropa_alvo: Node = null
var _torreta_teste: Node = null
var _neutra_teste: Node = null

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var largura := 1152
	var altura := 648
	for a in args:
		if String(a).begins_with("--res="):
			var partes := String(a).trim_prefix("--res=").split("x")
			largura = int(partes[0])
			altura = int(partes[1])
	prefixo = "%dx%d-" % [largura, altura]
	root.size = Vector2i(largura, altura)
	DirAccess.make_dir_recursive_absolute(WS)
	if root.get_node_or_null("Jogo") == null:
		var j = load("res://game_manager.gd").new()
		j.name = "Jogo"
		root.add_child(j)
	jogo = root.get_node_or_null("Jogo")
	if root.get_node_or_null("Sons") == null:
		var s = load("res://sons.gd").new()
		s.name = "Sons"
		root.add_child(s)
	sons = root.get_node_or_null("Sons")
	DirAccess.remove_absolute(CONFIG)
	jogo.redefinir_progresso()
	jogo._carregar_config()
	print("[REG V6] inicio, res=%dx%d" % [largura, altura])
	var cena_menu: PackedScene = load("res://menu.tscn")
	var menu = cena_menu.instantiate()
	root.add_child(menu)
	current_scene = menu

func _process(delta: float) -> bool:
	if finalizado:
		return false
	tempo_total += delta
	if tempo_total > 600.0:
		falhas.append("tempo total excedido (600s)")
		_resumo()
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
	if _aguardando_erro and sons != null and sons.ultimo_tocado == "erro":
		_erro_ouvido = true
		_aguardando_erro = false
	tempo_etapa += delta
	match etapa:
		0:
			if tempo_etapa >= 1.5:
				var menu = _cena("Menu")
				_clicar(_achar_botao(menu, "JOGAR"))
				_avancar()
		1:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				_clicar(_achar_botao(modos, "BATALHA RÁPIDA  —  MAPA 1: PLANÍCIE"))
				_avancar()
		2:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(_achar_botao_prefixo(batalha, "TORRETA") != null, "botão TORRETA no HUD (v6)")
				jogo.energia = 100.0
				_clicar(_achar_botao_prefixo(batalha, "TORRETA"))
				_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha rápida não ficou pronta em 40s")
				_resumo()
		3:
			if tempo_etapa >= 0.8:
				var batalha = _cena("Batalha")
				_check(batalha.torretas.size() == 1, "1 torreta construída na base (custo 40 de energia)")
				_check(jogo.energia > 55.0 and jogo.energia < 65.0, "torreta custou 40 de energia (energia %.0f)" % jogo.energia)
				_clicar(_achar_botao_prefixo(batalha, "TORRETA"))
				_avancar()
		4:
			if tempo_etapa >= 0.8:
				var batalha = _cena("Batalha")
				_check(batalha.torretas.size() == 2, "2 torretas na base (máximo por base)")
				jogo.energia = 100.0
				_clicar(_achar_botao_prefixo(batalha, "TORRETA"))
				_erro_ouvido = false
				_aguardando_erro = true
				_avancar()
		5:
			if tempo_etapa >= 0.8:
				var batalha = _cena("Batalha")
				_check(_erro_ouvido, "3ª torreta na mesma base toca o som de erro (base cheia)")
				_check(batalha.torretas.size() == 2, "3ª torreta recusada (seguem 2)")
				batalha._spawn_ia()
				_tropa_alvo = null
				for t in batalha.tropas:
					if is_instance_valid(t) and t.dono == 1:
						_tropa_alvo = t
						break
				_check(_tropa_alvo != null, "tropa inimiga spawnada para o teste da torreta")
				if _tropa_alvo != null:
					_torreta_teste = batalha.torretas[0]
					_tropa_alvo.global_position = Vector3(float(_torreta_teste.global_position.x) + 10.0, Terreno.altura(float(_torreta_teste.global_position.x) + 10.0, 0), 0)
				_avancar()
		6:
			if tempo_etapa >= 2.5:
				var batalha = _cena("Batalha")
				var tiros_torreta := 0
				if _torreta_teste != null and is_instance_valid(_torreta_teste):
					tiros_torreta = int(_torreta_teste.get("tiros"))
				_check(tiros_torreta >= 1, "torreta disparou na tropa inimiga (%d tiros)" % tiros_torreta)
				var dano_feito := _tropa_alvo == null or not is_instance_valid(_tropa_alvo) or float(_tropa_alvo.get("hp")) < float(_tropa_alvo.get("hp_max"))
				_check(dano_feito, "torreta atirou na tropa (HP caiu ou morreu)")
				_foto("batalha-torreta-v7.png")
				_neutra_teste = null
				for b in batalha.bases:
					if is_instance_valid(b) and not b.e_principal and b.dono == 2 and b.global_position.x < 0.0:
						_neutra_teste = b
						break
				_check(_neutra_teste != null, "base neutra da esquerda encontrada")
				if _neutra_teste != null:
					_neutra_teste._trocar_dono(0)
					batalha.nave_jogador.global_position = Vector3(-20, Terreno.altura(-20, 0) + 7.0, 0)
					jogo.energia = 100.0
				_avancar()
		7:
			if tempo_etapa >= 0.8:
				var batalha = _cena("Batalha")
				_clicar(_achar_botao_prefixo(batalha, "TORRETA"))
				_avancar()
		8:
			if tempo_etapa >= 0.8:
				var batalha = _cena("Batalha")
				_check(batalha.torretas.size() == 3, "torreta construída na base neutra (total 3)")
				var na_neutra := false
				for t in batalha.torretas:
					if is_instance_valid(t) and t.base == _neutra_teste:
						na_neutra = true
				_check(na_neutra, "a 3ª torreta está na base neutra")
				_neutra_teste._trocar_dono(1)
				_avancar()
		9:
			if tempo_etapa >= 0.8:
				var batalha = _cena("Batalha")
				_check(batalha.torretas.size() == 2, "torreta sumiu quando a base trocou de dono (voltaram 2)")
				batalha._construir_torreta_em(batalha.base_principal(1), 1)
				_check(batalha.torretas.size() == 3, "torreta da IA construída na base inimiga")
				var ultima = batalha.torretas[batalha.torretas.size() - 1]
				_check(int(ultima.get("dono")) == 1, "torreta da IA é do inimigo (dono 1)")
				batalha.sair_para_menu()
				_avancar()
		10:
			if tempo_etapa >= 1.0:
				var menu = _cena("Menu")
				_check(menu != null, "voltou ao menu das torretas")
				_clicar(_achar_botao(menu, "JOGAR"))
				_avancar()
		11:
			if tempo_etapa >= 0.8:
				var modos = _cena("Modos")
				_clicar(_achar_botao(modos, "SOBREVIVÊNCIA  —  10 ONDAS"))
				_avancar()
		12:
			var batalha = _cena("Batalha")
			if batalha != null and batalha.get("pronto"):
				_check(jogo.modo == "sobrevivencia", "modo Sobrevivência ativo")
				batalha._iniciar_onda(10)
				var chefe = batalha.chefe
				_check(chefe != null and is_instance_valid(chefe), "onda 10 traz o chefe Destruidor")
				if chefe != null and is_instance_valid(chefe):
					chefe.sofrer_dano(10000.0)
				for t in batalha.tropas:
					if is_instance_valid(t) and t.dono == 1:
						t.sofrer_dano(10000.0)
				batalha._fila_onda.clear()
				_avancar()
			elif tempo_etapa >= 40.0:
				falhas.append("batalha Sobrevivência não ficou pronta em 40s")
				_resumo()
		13:
			if tempo_etapa >= 2.5:
				var fim = _cena("Fim")
				_check(fim != null, "tela de fim após matar o Destruidor")
				_check(jogo.ultimo_resultado == "vitoria", "matar o Destruidor vence o Sobrevivência")
				_check(jogo.conquistas_desbloqueadas.has("cacador_chefes"), "conquista Caçador de Chefes desbloqueada")
				_check(jogo.conquistas_desbloqueadas.has("sobrevivente"), "conquista Sobrevivente (onda 10) desbloqueada")
				_clicar(_achar_botao(fim, "MENU PRINCIPAL"))
				_avancar()
		14:
			if tempo_etapa >= 1.0:
				var menu = _cena("Menu")
				_check(menu != null, "voltou ao menu após o Sobrevivência")
				_resumo()
	return false

func _avancar() -> void:
	etapa += 1
	tempo_etapa = 0.0

func _cena(nome: String) -> Node:
	return root.get_node_or_null(nome)

func _achar_botao(no: Node, texto: String) -> Button:
	if no == null:
		return null
	for f in no.get_children():
		if f.is_queued_for_deletion():
			continue
		if f is Button and (f as Button).text == texto:
			return f
		var achado := _achar_botao(f, texto)
		if achado != null:
			return achado
	return null

func _achar_botao_prefixo(no: Node, prefixo_txt: String) -> Button:
	if no == null:
		return null
	for f in no.get_children():
		if f.is_queued_for_deletion():
			continue
		if f is Button and (f as Button).text.begins_with(prefixo_txt):
			return f
		var achado := _achar_botao_prefixo(f, prefixo_txt)
		if achado != null:
			return achado
	return null

func _clicar(controle: Control) -> void:
	if controle == null:
		falhas.append("tentativa de clicar em controle nulo (etapa %d)" % etapa)
		return
	var centro_canvas := controle.get_global_rect().get_center()
	_clique_pendente = root.get_final_transform() * centro_canvas
	_clique_fase = 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		acertos.append(msg)
		print("[REG V6] OK: " + msg)
	else:
		falhas.append(msg)
		print("[REG V6] FALHOU: " + msg)

func _foto(nome: String) -> void:
	var tex := root.get_texture()
	if tex == null:
		return
	var img := tex.get_image()
	if img == null or img.get_width() <= 0:
		return
	var caminho := WS + prefixo + nome
	var err := img.save_png(caminho)
	if err == OK:
		print("[REG V6] print salvo: " + caminho)
	else:
		falhas.append("salvar print " + nome)

func _resumo() -> void:
	if finalizado:
		return
	finalizado = true
	DirAccess.remove_absolute(CONFIG)
	print("[REG V6] ---------------- RESUMO ----------------")
	print("[REG V6] acertos: %d | falhas: %d" % [acertos.size(), falhas.size()])
	for f in falhas:
		print("[REG V6] FALHA: " + f)
	print("[REG V6] fim")
	quit()
