extends Node2D

@onready var jogador_visual = $JogadorLuta
@onready var inimigo_visual = $Inimigo
@onready var hp_jogador_label = $CanvasLayer/HPJogador
@onready var hp_inimigo_label = $CanvasLayer/HPInimigo
@onready var menu_principal = $CanvasLayer/MenuPrincipal
@onready var menu_ataque = $CanvasLayer/MenuAtaque
@onready var menu_magia = $CanvasLayer/MenuMagia
@onready var menu_pocoes = $CanvasLayer/MenuPocoes

# Variáveis arrumadas sem repetição
var defendendo = false
var hp_inimigo = 0
var turno_jogador = true

# Monstros cujos PNGs têm fundo branco sólido (sem transparência):
# morcego (npc_enemy_03), sapo (npc_enemy_04), criatura_azul
# (npc_enemy_02) e limo (npc_enemy_01). O shader de chroma key tira
# o branco para o inimigo não aparecer dentro de um quadrado.
# goblin/gosma usam folhas com transparência e o rei_sombrio /
# cavaleiro_sombrio já são PNGs transparentes — não precisam.
const FRAMES_FUNDO_BRANCO := ["morcego", "sapo", "criatura_azul", "limo"]
const CHROMA_KEY := preload("res://chroma_key.gdshader")
const Icones := preload("res://icones.gd")
const Heroina := preload("res://heroina.gd")

# Balanço de idle (herói e inimigo flutuam o tempo todo).
var _tempo_idle := 0.0
var _base_y_heroi := 0.0
var _base_y_inimigo := 0.0
var _amp_heroi := 5.0
var _amp_inimigo := 6.0

# Bolsa na luta: o que estava visível atrás dela (para restaurar
# quando fechar) e se ela estava aberta no frame anterior.
var _bolsa_aberta_antes := false
var _menus_visiveis_antes_bolsa: Array = []

func _ready():
	# Na luta a música fica mais tensa; ao voltar ao mapa ela volta
	# para o tema de aventura (o _ready do mapa cuida disso).
	Sons.tocar_musica("luta")
	# Arena temática desenhada por código (o TileMap antigo era só
	# um campo de grama igual para toda luta).
	$TileMap.visible = false
	$CenarioLuta.aplicar_tema(_tema_da_luta())

	# --- 1. CARREGA O VISUAL DO HERÓI BASEADO NO GÊNERO ---
	# A cavaleira usa o sprite próprio quando o PNG existe (heroina_luta.png
	# em img/sprites/); sem ele, fica o cavaleiro com tinta rosa (como antes).
	# A cor vai no nó JogadorLuta (pai), não no sprite, para o flash
	# vermelho de dano não apagar a cor do gênero.
	if DadosGlobais.genero_heroi == "feminino":
		var frames_heroina := Heroina.frames_luta()
		if frames_heroina != null:
			$JogadorLuta/AnimatedSprite2D.sprite_frames = frames_heroina
			$JogadorLuta.modulate = Color(1, 1, 1)
			print("Carregado visual Feminino (sprite próprio)")
		else:
			$JogadorLuta.modulate = Color(1, 0.75, 0.85)
			print("Carregado visual Feminino (tinta rosa, sem PNG)")
	else:
		$JogadorLuta.modulate = Color(1, 1, 1)
		print("Carregado visual Masculino")
		
	$JogadorLuta/AnimatedSprite2D.play("parado")
	
	# --- 2. CARREGA STATUS E CONFIGURAÇÕES DO MONSTRO SORTEADO ---
	var nome_do_monstro = DadosGlobais.inimigo_atual
	var dados_do_monstro = DadosGlobais.banco_de_monstros[nome_do_monstro]
	# Visual do monstro vem do banco (frames, cor e escala). Monstros sem
	# SpriteFrames próprios reusam os do goblin/gosma com cor e escala
	# diferentes (como o chefe de fogo: goblin maior e laranja).
	# A cor vai no nó Inimigo (pai), não no sprite, para o flash
	# vermelho de dano não apagar a cor do monstro.
	var frames_nome = dados_do_monstro.get("frames", nome_do_monstro)
	$Inimigo/AnimatedSprite2D.sprite_frames = load("res://animacoes_" + frames_nome + ".tres")
	# PNG com fundo branco: aplica o chroma key no sprite do inimigo
	# para o branco sumir (sem isso ele aparece dentro de um quadrado).
	if frames_nome in FRAMES_FUNDO_BRANCO:
		var mat := ShaderMaterial.new()
		mat.shader = CHROMA_KEY
		$Inimigo/AnimatedSprite2D.material = mat
	var escala_monstro = dados_do_monstro.get("escala", 2.0)
	$Inimigo.scale = Vector2(escala_monstro, escala_monstro)
	$Inimigo.modulate = dados_do_monstro.get("cor", Color(1, 1, 1))
	# O sprite do inimigo fica centrado no nó (antes a posição dele
	# era multiplicada pela escala e os monstros grandes saíam da
	# tela, para baixo e para a direita).
	$Inimigo/AnimatedSprite2D.position = Vector2.ZERO
	# Base do balanço de idle: a posição do sprite é no espaço do nó
	# pai, então a amplitude do inimigo é dividida pela escala dele
	# (senão um monstro com escala 11 balançaria 66 px na tela).
	_base_y_heroi = $JogadorLuta/AnimatedSprite2D.position.y
	_base_y_inimigo = $Inimigo/AnimatedSprite2D.position.y
	_amp_inimigo = 6.0 / escala_monstro

	$Inimigo/AnimatedSprite2D.play("parado")
	# Aplica a vida máxima que configuramos para ele lá no DadosGlobais
	hp_inimigo = dados_do_monstro["hp"]
	# Mostra HP/MP e nível logo ao abrir a luta (antes os rótulos
	# começavam vazios e só apareciam depois do primeiro ataque).
	atualizar_texto_hp()

	# Ícones dos botões, desenhados por código (sem emoji): espada no
	# atacar, escudo no defender, bota correndo no fugir; e nos
	# submenus espada/magia/poção/fogo/voltar. O texto continua ao lado.
	$CanvasLayer/MenuPrincipal/BtnAtacar.icon = Icones.espada(64)
	$CanvasLayer/MenuPrincipal/BtnDefender.icon = Icones.escudo(64)
	$CanvasLayer/MenuPrincipal/BtnFugir.icon = Icones.bota(64)
	for b in [$CanvasLayer/MenuPrincipal/BtnAtacar, $CanvasLayer/MenuPrincipal/BtnDefender, $CanvasLayer/MenuPrincipal/BtnFugir]:
		b.add_theme_font_size_override("font_size", 28)
	$CanvasLayer/MenuAtaque/BtnFisico.icon = Icones.espada(48)
	$CanvasLayer/MenuAtaque/BtnMagia.icon = Icones.magia(48)
	$CanvasLayer/MenuAtaque/BtnPocoes.icon = Icones.pocao(48, Color(0.85, 0.15, 0.2))
	$CanvasLayer/MenuMagia/BtnFogo.icon = Icones.fogo(48)
	$CanvasLayer/MenuMagia/BtnVoltarMagia.icon = Icones.voltar(48)
	$CanvasLayer/MenuPocoes/BtnUsarHP.icon = Icones.pocao(48, Color(0.85, 0.15, 0.2))
	$CanvasLayer/MenuPocoes/BtnUsarMP.icon = Icones.pocao(48, Color(0.2, 0.45, 0.95))
	$CanvasLayer/MenuPocoes/BtnVoltarPocao.icon = Icones.voltar(48)
	for b in [$CanvasLayer/MenuAtaque/BtnFisico, $CanvasLayer/MenuAtaque/BtnMagia, $CanvasLayer/MenuAtaque/BtnPocoes, $CanvasLayer/MenuMagia/BtnFogo, $CanvasLayer/MenuMagia/BtnVoltarMagia, $CanvasLayer/MenuPocoes/BtnUsarHP, $CanvasLayer/MenuPocoes/BtnUsarMP, $CanvasLayer/MenuPocoes/BtnVoltarPocao]:
		b.add_theme_font_size_override("font_size", 20)

	# Luta de chefe (chefe de mundo ou Rei Sombrio): rugido/alarme curto.
	var eh_chefe: bool = DadosGlobais.inimigo_atual == "rei_sombrio"
	if not eh_chefe:
		for id_mundo in DadosGlobais.MUNDOS:
			if DadosGlobais.MUNDOS[id_mundo]["chefe"] == DadosGlobais.inimigo_atual:
				eh_chefe = true
				break
	if eh_chefe:
		Sons.tocar("chefe")

# Balanço suave de idle: herói e inimigo flutuam para cima e para
# baixo o tempo todo, em fases opostas. O balanço mexe só no sprite
# (filho); os avanços e recuos do ataque mexem no nó pai, então os
# dois não se atrapalham.
func _process(delta: float) -> void:
	_tempo_idle += delta
	$JogadorLuta/AnimatedSprite2D.position.y = _base_y_heroi + sin(_tempo_idle * 2.0) * _amp_heroi
	$Inimigo/AnimatedSprite2D.position.y = _base_y_inimigo + sin(_tempo_idle * 2.0 + PI) * _amp_inimigo
	_sincronizar_bolsa()


# Quando a bolsa abre na luta, esconde os menus e os rótulos de HP
# que ficam atrás dela; quando fecha, devolve só o que estava
# visível antes (não mexe na lógica da luta, só no visual).
func _sincronizar_bolsa() -> void:
	var bolsa := $CanvasLayer/Bolsa
	var aberta: bool = bolsa.visible
	if aberta == _bolsa_aberta_antes:
		return
	_bolsa_aberta_antes = aberta
	var atras: Array = [menu_principal, menu_ataque, menu_magia, menu_pocoes, $CanvasLayer/HPJogador, $CanvasLayer/HPInimigo]
	if aberta:
		_menus_visiveis_antes_bolsa = []
		for m in atras:
			_menus_visiveis_antes_bolsa.append(m.visible)
			m.visible = false
	else:
		for i in range(atras.size()):
			if i < _menus_visiveis_antes_bolsa.size():
				atras[i].visible = _menus_visiveis_antes_bolsa[i]


# Tema da arena: chefe final tem o portal, senão o mundo onde a
# luta acontece (lava no vulcão antigo, vilarejo no mapa antigo).
func _tema_da_luta() -> String:
	if DadosGlobais.inimigo_atual == "rei_sombrio":
		return "portal"
	if DadosGlobais.mundo_atual != "" and DadosGlobais.MUNDOS.has(DadosGlobais.mundo_atual):
		return DadosGlobais.mundo_atual
	if DadosGlobais.mapa_atual == "vulcao":
		return "lava"
	return "vilarejo"


func atualizar_texto_hp():
	$CanvasLayer/HPJogador.text = "Nv " + str(DadosGlobais.nivel) + " (XP " + str(DadosGlobais.xp) + "/" + str(DadosGlobais.xp_para_proximo_nivel()) + ")  HP: " + str(DadosGlobais.hp_atual) + " / MP: " + str(DadosGlobais.mp_atual)
	$CanvasLayer/HPInimigo.text = "HP Inimigo: " + str(hp_inimigo)

# --- NOVA FUNÇÃO PARA O EFEITO DE DANO ---
func piscar_vermelho(sprite):
	sprite.modulate = Color(1, 0, 0) # Pinta a imagem de vermelho
	await get_tree().create_timer(0.2).timeout # Espera um instante
	sprite.modulate = Color(1, 1, 1) # Volta para a cor original
	
func turno_inimigo():
	var goblin = $Inimigo
	var heroi = $JogadorLuta
	var animacao_heroi = $JogadorLuta/AnimatedSprite2D
	var posicao_original = goblin.position
	
	var alvo_ataque = Vector2(heroi.position.x + 50, goblin.position.y)
	
	$Inimigo/AnimatedSprite2D.play("andar")
	var tween_ida = create_tween()
	tween_ida.tween_property(goblin, "position", alvo_ataque, 0.4) 
	
	await tween_ida.finished
	
	# O golpe do inimigo é um avanço rápido com a animação "andar"
	# (os .tres do goblin e da gosma até têm "Ataque", mas o avanço
	# já foi testado e funciona para todos os monstros).
	$Inimigo/AnimatedSprite2D.play("andar")
	var golpe = create_tween()
	golpe.tween_property(goblin, "position", alvo_ataque + Vector2(-30, 0), 0.15)
	golpe.tween_property(goblin, "position", alvo_ataque, 0.15)
	await golpe.finished
	
	# Pega o dano real do monstro sorteado lá do DadosGlobais
	var nome_do_monstro = DadosGlobais.inimigo_atual
	var dano_monstro = DadosGlobais.banco_de_monstros[nome_do_monstro]["ataque"]
	
	if defendendo:
		dano_monstro = dano_monstro / 2
		Sons.tocar("defesa")
		print("Você defendeu! Recebeu apenas ", dano_monstro, " de dano.")
		defendendo = false
	else:
		Sons.tocar("dano")
		print("O monstro atacou! Você recebeu ", dano_monstro, " de dano.")
		
	DadosGlobais.hp_atual -= dano_monstro
	atualizar_texto_hp()
	
	# ---> FAZ O HERÓI PISCAR VERMELHO <---
	piscar_vermelho(animacao_heroi)
	
	$Inimigo/AnimatedSprite2D.play("recuar")
	var tween_volta = create_tween()
	tween_volta.tween_property(goblin, "position", posicao_original, 0.4)
	
	await tween_volta.finished
	
	$Inimigo/AnimatedSprite2D.play("parado")
	
	if DadosGlobais.hp_atual <= 0:
		derrota()
	else:
		turno_jogador = true
		$CanvasLayer/MenuPrincipal.visible = true

func _on_btn_fisico_pressed():
	menu_ataque.visible = false
	menu_principal.visible = false
	
	var heroi = $JogadorLuta
	var animacao_heroi = $JogadorLuta/AnimatedSprite2D
	var goblin = $Inimigo
	var animacao_goblin = $Inimigo/AnimatedSprite2D
	var posicao_original = heroi.position
	
	# Calcula a posição de ataque
	var alvo_ataque = Vector2(goblin.position.x - 50, heroi.position.y)
	
	# A INVESTIDA DO HERÓI 
	animacao_heroi.play("parado") 
	var tween_ida = create_tween()
	tween_ida.tween_property(heroi, "position", alvo_ataque, 0.4)
	
	await tween_ida.finished
	
	# O ATAQUE 
	animacao_heroi.play("parado") 
	Sons.tocar("ataque")
	await get_tree().create_timer(0.2).timeout
	
	var dano_causado = DadosGlobais.ataque
	hp_inimigo -= dano_causado 
	Sons.tocar("acerto")
	atualizar_texto_hp()
	print("Você atacou e causou ", dano_causado, " de dano no monstro!")
	
	# ---> FAZ O INIMIGO PISCAR VERMELHO <---
	piscar_vermelho(animacao_goblin)
	
	# O RETORNO
	animacao_heroi.play("parado") 
	var tween_volta = create_tween()
	tween_volta.tween_property(heroi, "position", posicao_original, 0.4)
	
	await tween_volta.finished
	
	animacao_heroi.play("parado")
	
	if hp_inimigo <= 0:
		vitoria()
	else:
		turno_jogador = false
		await get_tree().create_timer(0.5).timeout
		turno_inimigo()

func vitoria():
	# A vitória dá XP junto com os pontos (mesmo valor: 50 luta
	# comum, 100 chefe de mundo, 200 Rei Sombrio). Se subir de
	# nível, mostra o aviso na tela antes de trocar de cena.
	var xp_ganho := 50
	if DadosGlobais.inimigo_atual == "rei_sombrio":
		xp_ganho = 200
	else:
		for id_mundo in DadosGlobais.MUNDOS:
			if DadosGlobais.MUNDOS[id_mundo]["chefe"] == DadosGlobais.inimigo_atual:
				xp_ganho = 100
				break
	DadosGlobais.pontos += xp_ganho
	var subiu := DadosGlobais.ganhar_xp(xp_ganho)
	if subiu > 0:
		Sons.tocar("nivel")
		$CanvasLayer/AvisoNivel.text = "SUBIU DE NÍVEL! Nv " + str(DadosGlobais.nivel)
		$CanvasLayer/AvisoNivel.visible = true
		atualizar_texto_hp()
		print("SUBIU DE NÍVEL! Nv ", DadosGlobais.nivel, " (HP máx ", DadosGlobais.hp_max, ", MP máx ", DadosGlobais.mp_max, ", Ataque ", DadosGlobais.ataque, ")")
		await get_tree().create_timer(2.0).timeout
	# Chefe final: resgata a Alice e termina o jogo.
	if DadosGlobais.inimigo_atual == "rei_sombrio":
		DadosGlobais.chefe_final_derrotado = true
		DadosGlobais.moedas += 50
		print("VOCÊ DERROTOU O REI SOMBRIO! A Alice foi resgatada! Fim de jogo! +200 pontos e +50 moedas.")
		Sons.tocar("vitoria")
		if DadosGlobais.modo_dois_jogadores:
			# Guarda quem venceu e os dados dos dois heróis para a vitória.
			DadosGlobais.vencedor = DadosGlobais.jogador_da_vez
			DadosGlobais.salvar_heroi_atual()
		get_tree().change_scene_to_file("res://Vitoria.tscn")
		return
	# Chefe de um mundo: ganha a chave daquele mundo.
	var mundo_do_chefe = ""
	for id_mundo in DadosGlobais.MUNDOS:
		if DadosGlobais.MUNDOS[id_mundo]["chefe"] == DadosGlobais.inimigo_atual:
			mundo_do_chefe = id_mundo
	if mundo_do_chefe != "":
		DadosGlobais.chaves[mundo_do_chefe] = true
		if mundo_do_chefe == "lava":
			DadosGlobais.chefe_derrotado = true
		DadosGlobais.moedas += 30
		print("Você derrotou o chefe do ", DadosGlobais.MUNDOS[mundo_do_chefe]["nome"], "! Ganhou a chave! +100 pontos e +30 moedas.")
		print("Agora volte andando até a saída (casa 1) para voltar ao Mapa dos Mundos!")
		Sons.tocar("vitoria")
		_voltar_para_mapa_2p()
		get_tree().change_scene_to_file(DadosGlobais.cena_anterior)
		return
	print("Vitória! Você ganhou ", xp_ganho, " pontos.")
	print("Venceu!")
	DadosGlobais.moedas += 10
	Sons.tocar("vitoria")
	_voltar_para_mapa_2p()
	get_tree().change_scene_to_file(DadosGlobais.cena_anterior)

# No modo 2P, voltar ao mapa depois de uma luta passa a vez para o
# outro herói (o mapa recarrega e troca a vez sozinho). No 1P não faz nada.
func _voltar_para_mapa_2p() -> void:
	if DadosGlobais.modo_dois_jogadores:
		DadosGlobais.salvar_heroi_atual()
		DadosGlobais.trocar_vez_ao_voltar = true


func derrota():
	DadosGlobais.hp_atual = DadosGlobais.hp_max
	Sons.tocar("derrota")
	if DadosGlobais.modo_dois_jogadores:
		# No 2P, a derrota não acaba o jogo: o herói volta para o
		# INÍCIO com a vida cheia e a vez passa para o outro herói.
		DadosGlobais.salvar_casa(1)
		_voltar_para_mapa_2p()
		get_tree().change_scene_to_file(DadosGlobais.cena_anterior if DadosGlobais.cena_anterior != "" else "res://MapaMundi.tscn")
		return
	get_tree().change_scene_to_file("res://MenuPrincipal.tscn")

func _on_btn_fugir_pressed():
	if turno_jogador:
		Sons.tocar("fuga")
		print("Você fugiu correndo para a vila!")
		DadosGlobais.salvar_casa(1)
		if DadosGlobais.inventario["porcoes"] > 0:
			DadosGlobais.inventario["porcoes"] -= 1
			print("Você deixou cair 1 poção enquanto fugia!")
		# Fugir encerra o turno: no 2P, a vez passa para o outro herói.
		_voltar_para_mapa_2p()
		# Volta para o tabuleiro de onde a luta começou (hub ou mundo).
		get_tree().change_scene_to_file(DadosGlobais.cena_anterior if DadosGlobais.cena_anterior != "" else "res://MapaMundi.tscn")

func usar_item_passar_turno():
	atualizar_texto_hp() 
	turno_jogador = false
	print("Item usado! Turno do monstro.")
	await get_tree().create_timer(1.0).timeout
	turno_inimigo()

func _on_btn_bolsa_pressed() -> void:
	Sons.tocar("clique")
	$CanvasLayer/Bolsa.visible = true
	$CanvasLayer/Bolsa.atualizar_dados()
	$CanvasLayer/Bolsa.verificar_contexto()

func _on_btn_atacar_pressed():
	if turno_jogador:
		Sons.tocar("clique")
		menu_principal.visible = false
		menu_ataque.visible = true

func _on_btn_magia_pressed():
	Sons.tocar("clique")
	menu_ataque.visible = false
	menu_magia.visible = true

func _on_btn_voltar_magia_pressed():
	Sons.tocar("clique")
	menu_magia.visible = false
	menu_ataque.visible = true

func _on_btn_pocoes_pressed():
	Sons.tocar("clique")
	menu_ataque.visible = false
	menu_pocoes.visible = true
	atualizar_botoes_pocoes() 

func atualizar_botoes_pocoes():
	$CanvasLayer/MenuPocoes/BtnUsarHP.text = "Poção HP (" + str(DadosGlobais.inventario["porcoes"]) + ")"
	$CanvasLayer/MenuPocoes/BtnUsarMP.text = "Poção MP (" + str(DadosGlobais.inventario["porcoes_mp"]) + ")"

func _on_btn_voltar_pocao_pressed():
	Sons.tocar("clique")
	menu_pocoes.visible = false
	menu_ataque.visible = true

func _on_btn_defender_pressed():
	if turno_jogador:
		Sons.tocar("clique")
		print("Jogador assumiu postura de defesa!")
		defendendo = true
		turno_jogador = false
		await get_tree().create_timer(1.0).timeout
		turno_inimigo()

func game_over():
	print("Você foi derrotado na batalha!")
	DadosGlobais.casa_pausa = 1
	if DadosGlobais.inventario["porcoes"] > 0:
		DadosGlobais.inventario["porcoes"] -= 1
		print("Os monstros roubararam 1 poção sua enquanto você estava desmaiado!")
	DadosGlobais.hp_atual = DadosGlobais.hp_max
	# Volta para o tabuleiro de onde a luta começou (hub ou mundo).
	get_tree().change_scene_to_file(DadosGlobais.cena_anterior if DadosGlobais.cena_anterior != "" else "res://MapaMundi.tscn")

func _on_btn_fogo_pressed():
	var custo_mp = 5
	if DadosGlobais.mp_atual >= custo_mp:
		Sons.tocar("fogo")
		menu_magia.visible = false
		DadosGlobais.mp_atual -= custo_mp
		var dano_causado = DadosGlobais.ataque_magico
		hp_inimigo -= dano_causado
		
		print("Você lançou Bola de Fogo e causou ", dano_causado, " de dano mágico!")
		print("MP restante: ", DadosGlobais.mp_atual)
		atualizar_texto_hp() 
		
		piscar_vermelho($Inimigo/AnimatedSprite2D)
		
		if hp_inimigo <= 0:
			vitoria()
		else:
			turno_jogador = false
			await get_tree().create_timer(1.0).timeout
			turno_inimigo()
	else:
		print("MP Insuficiente! Escolha outro ataque ou use uma poção.")

func _on_btn_usar_hp_pressed():
	if DadosGlobais.inventario["porcoes"] > 0:
		Sons.tocar("pocao")
		DadosGlobais.inventario["porcoes"] -= 1
		DadosGlobais.hp_atual = min(DadosGlobais.hp_atual + 20, DadosGlobais.hp_max)
		finalizar_uso_item("Você usou Poção de HP!")
	else:
		print("Você não tem mais poções de HP!")

func _on_btn_usar_mp_pressed():
	if DadosGlobais.inventario["porcoes_mp"] > 0:
		Sons.tocar("pocao")
		DadosGlobais.inventario["porcoes_mp"] -= 1
		DadosGlobais.mp_atual = min(DadosGlobais.mp_atual + DadosGlobais.mp_recuperado, DadosGlobais.mp_max)
		finalizar_uso_item("Você usou Poção de MP!")
	else:
		print("Você não tem mais poções de MP!")

func finalizar_uso_item(mensagem):
	print(mensagem)
	menu_pocoes.visible = false
	menu_principal.visible = false 
	atualizar_texto_hp()
	
	turno_jogador = false
	await get_tree().create_timer(1.0).timeout
	turno_inimigo()
