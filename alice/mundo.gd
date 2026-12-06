extends Node2D

# Tabuleiro genérico dos sete mundos. A mesma cena (Mundo.tscn) vira o
# Mapa dos Mundos (hub, centro = vila) ou o tabuleiro de um dos seis mundos,
# conforme DadosGlobais.tabuleiro_atual. O layout (posições das casas,
# conexões e eventos) vem dos dados abaixo, não de cenas copiadas.

@onready var jogador = $Jogador
@onready var passos_label = $CanvasLayer/PassosLabel
@onready var animacao = $Jogador/Sprite2D/AnimatedSprite2D
@onready var roleta_dado = $CanvasLayer/RoletaDado

var passos_restantes = 0
var esta_andando = false
var pode_girar_roleta = true
var girando_roleta = false
var casa_atual = 1
var historico_caminho = []

# Layout do tabuleiro atual (preenchido em _ready).
var config = {}
var conexoes = {}
var eventos = {}
var num_casas = 9

# --- Layout do Mapa dos Mundos (hub): vila no centro e os 7 portais ao redor ---
const TABULEIRO_HUB = {
	"nome": "Mapa dos Mundos",
	"cor": Color(0.15, 0.1, 0.35),
	"num_casas": 9,
	"posicoes": {
		1: Vector2(576, 300), # Vila (centro)
		2: Vector2(576, 185), # Terra
		3: Vector2(657, 219), # Mar
		4: Vector2(691, 300), # Gelo
		5: Vector2(657, 381), # Céu
		6: Vector2(576, 415), # Lava
		7: Vector2(495, 381), # Sombras
		8: Vector2(461, 300), # Loja
		9: Vector2(495, 219) # Portal Final
	},
	"conexoes": {
		1: {"dir": 2},
		2: {"esq": 1, "dir": 3},
		3: {"esq": 2, "dir": 4},
		4: {"esq": 3, "dir": 5},
		5: {"esq": 4, "dir": 6},
		6: {"esq": 5, "dir": 7},
		7: {"esq": 6, "dir": 8},
		8: {"esq": 7, "dir": 9},
		9: {"esq": 8}
	},
	"eventos": {
		1: "vila",
		2: "portal_terra",
		3: "portal_mar",
		4: "portal_gelo",
		5: "portal_ceu",
		6: "portal_lava",
		7: "portal_sombras",
		8: "loja",
		9: "portal_final"
	}
}

# --- Layout de um mundo: 12 casas em serpentina (3 fileiras de 4) ---
func _fazer_config_mundo(id_mundo):
	var dados_mundo = DadosGlobais.MUNDOS[id_mundo]
	return {
		"nome": dados_mundo["nome"],
		"cor": dados_mundo["cor"],
		"num_casas": 12,
		"posicoes": {
			1: Vector2(411, 200),
			2: Vector2(521, 200),
			3: Vector2(631, 200),
			4: Vector2(741, 200),
			5: Vector2(741, 310),
			6: Vector2(631, 310),
			7: Vector2(521, 310),
			8: Vector2(411, 310),
			9: Vector2(411, 415),
			10: Vector2(521, 415),
			11: Vector2(631, 415),
			12: Vector2(741, 415)
		},
		"conexoes": {
			1: {"dir": 2},
			2: {"esq": 1, "dir": 3},
			3: {"esq": 2, "dir": 4},
			4: {"esq": 3, "baixo": 5},
			5: {"dir": 6, "cima": 4},
			6: {"esq": 5, "dir": 7},
			7: {"esq": 6, "dir": 8},
			8: {"esq": 7, "baixo": 9},
			9: {"dir": 10, "cima": 8},
			10: {"esq": 9, "dir": 11},
			11: {"esq": 10, "dir": 12},
			12: {"esq": 11}
		},
		"eventos": {
			1: "saida",
			2: "luta",
			3: "bau",
			4: "luta",
			5: "cura",
			6: "luta",
			7: "pocao",
			8: "luta",
			9: "surpresa",
			10: "luta",
			11: "luta",
			12: "chefe"
		}
	}

# Cor e ícone de cada casa conforme o evento que ela tem.
const TAMANHO_CASA := Vector2(44, 44)
const CORES_CASAS := {
	"luta": Color(0.85, 0.25, 0.25),
	"bau": Color(0.95, 0.75, 0.20),
	"cura": Color(0.30, 0.75, 0.35),
	"pocao": Color(0.55, 0.40, 0.90),
	"surpresa": Color(0.95, 0.55, 0.15),
	"chefe": Color(0.60, 0.10, 0.15),
	"saida": Color(0.50, 0.55, 0.65),
	"vila": Color(0.35, 0.65, 0.30),
	"loja": Color(0.15, 0.60, 0.60),
	"portal_final": Color(0.90, 0.70, 0.15),
}
const ICONES_CASAS := {
	"luta": "espada",
	"bau": "bau",
	"cura": "coracao",
	"pocao": "pocao",
	"surpresa": "estrela",
	"chefe": "coroa",
	"saida": "seta",
	"vila": "casa",
	"loja": "loja",
	"portal_final": "portal_final",
}

func _ready():
	# Escolhe o layout do tabuleiro atual.
	if DadosGlobais.tabuleiro_atual == "hub":
		config = TABULEIRO_HUB.duplicate(true)
	else:
		config = _fazer_config_mundo(DadosGlobais.tabuleiro_atual)
	conexoes = config["conexoes"]
	eventos = config["eventos"]
	num_casas = config["num_casas"]

	# O nó Casas estava invisível na cena (as casas não apareciam!).
	$Casas.visible = true
	# O TileMap antigo, o castelo solto e a tinta de mundo foram
	# substituídos pelo cenário desenhado por código.
	$TileMap.visible = false
	$Sprite2D.visible = false
	$TomMundo.visible = false

	# Cenário temático (chão, caminho e decorações) e cor do fundo
	# fora do chão.
	var tema_id: String = DadosGlobais.tabuleiro_atual
	var posicoes_ordenadas: Array = []
	for i in range(1, num_casas + 1):
		posicoes_ordenadas.append(config["posicoes"][i])
	var paleta: Dictionary = $Cenario.aplicar_tema(tema_id, posicoes_ordenadas)
	$ColorRect.color = paleta["externa"]

	# Casas maiores, com a cor e o ícone do evento de cada uma.
	for i in range(1, 20):
		var no_casa = get_node_or_null("Casas/Casa" + str(i))
		if no_casa == null:
			continue
		if i <= num_casas:
			var centro_casa: Vector2 = config["posicoes"][i]
			no_casa.position = centro_casa - TAMANHO_CASA * 0.5
			no_casa.size = TAMANHO_CASA
			no_casa.visible = true
			no_casa.color = _cor_da_casa(eventos[i])
			var icone = no_casa.get_node_or_null("Icone")
			if icone == null:
				icone = preload("res://icone_casa.gd").new()
				icone.name = "Icone"
				icone.set_anchors_preset(Control.PRESET_FULL_RECT)
				no_casa.add_child(icone)
			icone.tipo = _icone_da_casa(eventos[i])
			var rotulo = no_casa.get_node_or_null("Label")
			if rotulo:
				rotulo.offset_right = TAMANHO_CASA.x
				rotulo.offset_bottom = 14.0
				rotulo.add_theme_font_size_override("font_size", 12)
				rotulo.add_theme_color_override("font_color", Color(1, 1, 1))
				rotulo.add_theme_color_override("font_outline_color", Color(0, 0, 0))
				rotulo.add_theme_constant_override("outline_size", 4)
		else:
			no_casa.visible = false

	# Herói maior na tela (a câmera agora mostra o tabuleiro inteiro,
	# então o sprite precisa crescer para continuar bem visível).
	$Jogador/Sprite2D.scale = Vector2(2, 2)
	$Jogador/Fumaca.scale = Vector2(0.18, 0.18)

	# Rótulos com contorno escuro (legíveis sobre qualquer tema claro).
	for rotulo in [$CanvasLayer/PontosLabel, $CanvasLayer/PassosLabel, $CanvasLayer/MundoLabel]:
		rotulo.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		rotulo.add_theme_constant_override("outline_size", 5)

	# Nome do tabuleiro na tela.
	$CanvasLayer/MundoLabel.text = config["nome"]

	# Visual do herói conforme o gênero escolhido (cavaleira fica rosada).
	if DadosGlobais.genero_heroi == "feminino":
		jogador.modulate = Color(1, 0.75, 0.85)
	else:
		jogador.modulate = Color(1, 1, 1)

	casa_atual = clampi(DadosGlobais.casa_pausa, 1, num_casas)
	ir_para_casa(casa_atual, false)
	# O dado visível gira e para no número sorteado; clicar nele
	# também gira a roleta, como no Dokapon.
	roleta_dado.giro_terminou.connect(_ao_terminar_giro)
	roleta_dado.clicado.connect(_ao_clicar_dado)
	atualizar_ui()

func _process(_delta):
	# Se a bolsa estiver aberta, o código para aqui e ignora roleta e setinhas!
	if DadosGlobais.menu_aberto:
		return

	if pode_girar_roleta and Input.is_action_just_pressed("ui_accept"):
		girar_roleta()

	# SÓ PERMITE ANDAR SE TIVER PASSOS, NÃO ESTIVER NO MEIO DE UM
	# MOVIMENTO E O DADO NÃO ESTIVER GIRANDO
	if passos_restantes > 0 and not esta_andando and not girando_roleta:
		verificar_movimento()

func girar_roleta():
	if DadosGlobais.menu_aberto:
		return
	if girando_roleta or not pode_girar_roleta:
		return
	girando_roleta = true
	pode_girar_roleta = false
	# O dado gira na tela e para no número sorteado; só então os
	# passos são liberados (o número continua sendo de 1 a 6).
	roleta_dado.girar(randi_range(1, 6))
	atualizar_ui()

# O dado parou: o número sorteado vira os passos do turno.
func _ao_terminar_giro(resultado: int):
	passos_restantes = resultado
	historico_caminho = [casa_atual]
	girando_roleta = false
	atualizar_ui()

# Clicar no dado gira a roleta, igual apertar ESPAÇO.
func _ao_clicar_dado():
	if pode_girar_roleta and not girando_roleta:
		girar_roleta()

func verificar_movimento():
	var direcao = ""
	if Input.is_action_just_pressed("ui_right"): direcao = "dir"
	if Input.is_action_just_pressed("ui_left"): direcao = "esq"
	if Input.is_action_just_pressed("ui_up"): direcao = "cima"
	if Input.is_action_just_pressed("ui_down"): direcao = "baixo"

	if direcao != "" and conexoes[casa_atual].has(direcao):
		# ---> TRANCA A PORTA AQUI ANTES DELE DAR O PASSO <---
		esta_andando = true

		var proxima_casa = conexoes[casa_atual][direcao]
		animacao.play("andar_" + direcao)

		if historico_caminho.size() > 1 and proxima_casa == historico_caminho[-2]:
			historico_caminho.pop_back()
			passos_restantes += 1
			ir_para_casa(proxima_casa, true)
		elif passos_restantes > 0:
			historico_caminho.append(proxima_casa)
			passos_restantes -= 1
			ir_para_casa(proxima_casa, true)

func ir_para_casa(numero, animar):
	casa_atual = numero
	var no_casa = get_node("Casas/Casa" + str(numero))
	# O herói vai para o CENTRO da casa (a casa agora é maior e a
	# posição dela é o canto superior esquerdo).
	var centro_casa: Vector2 = no_casa.position + no_casa.size * 0.5

	if no_casa:
		if animar:
			var tween = create_tween()
			tween.tween_property(jogador, "position", centro_casa, 0.5)

			# O jogo espera o movimento acabar fisicamente
			await tween.finished

			# Para a perninha e fica respirando
			animacao.stop()
			animacao.play("parado")

		else:
			jogador.position = centro_casa

	atualizar_ui()

	if passos_restantes == 0 and not pode_girar_roleta:
		finalizar_turno()

	# ---> DESTRAVA A PORTA PARA O PRÓXIMO PASSO SÓ AQUI NO FINAL <---
	esta_andando = false

func atualizar_ui():
	var total_chaves = 0
	for id_mundo in DadosGlobais.chaves:
		if DadosGlobais.chaves[id_mundo]:
			total_chaves += 1
	$CanvasLayer/PontosLabel.text = "Pontos: " + str(DadosGlobais.pontos) + "  |  Chaves: " + str(total_chaves) + "/6"
	if passos_label:
		if girando_roleta:
			passos_label.text = "Girando a roleta..."
		elif pode_girar_roleta:
			passos_label.text = "Aperte ESPAÇO ou clique no dado"
		else:
			passos_label.text = "Passos Restantes: " + str(passos_restantes)

func abrir_bau():
	print("Você encontrou um Baú!")

	# Dá 1 poção ao jogador
	DadosGlobais.inventario["porcoes"] += 1

	atualizar_ui()

	print("Você ganhou 1 Poção! Total: ", DadosGlobais.inventario["porcoes"])

func finalizar_turno():
	# Descobre o que tem na casa atual
	var tipo_evento = eventos.get(casa_atual, "luta")

	if tipo_evento == "luta":
		print("Iniciando transição de Batalha!")
		# Sorteia um monstro do mundo atual
		var lista_monstros = DadosGlobais.pools_de_monstros[DadosGlobais.mundo_atual]
		var indice_sorteado = randi() % lista_monstros.size()
		DadosGlobais.inimigo_atual = lista_monstros[indice_sorteado]
		print("Monstro sorteado para a luta: ", DadosGlobais.inimigo_atual)
		DadosGlobais.casa_pausa = casa_atual
		DadosGlobais.cena_anterior = "res://Mundo.tscn"
		ir_para_luta()

	elif tipo_evento == "bau":
		# O baú dá 1 poção e o turno termina sem travar
		abrir_bau()
		liberar_roleta()

	elif tipo_evento == "cura":
		# A casa de cura recupera 10 de HP
		DadosGlobais.hp_atual = min(DadosGlobais.hp_atual + 10, DadosGlobais.hp_max)
		print("Você descansou e recuperou 10 de HP!")
		liberar_roleta()

	elif tipo_evento == "pocao":
		# A casa de poção dá 1 poção de MP
		DadosGlobais.inventario["porcoes_mp"] += 1
		print("Você ganhou 1 Poção de MP! Total: ", DadosGlobais.inventario["porcoes_mp"])
		liberar_roleta()

	elif tipo_evento == "surpresa":
		# A casa surpresa sorteia um efeito
		var sorte = randi_range(1, 3)
		if sorte == 1:
			DadosGlobais.moedas += 20
			print("Surpresa! Você achou 20 moedas!")
		elif sorte == 2:
			DadosGlobais.hp_atual = min(DadosGlobais.hp_atual + 10, DadosGlobais.hp_max)
			print("Surpresa! Você recuperou 10 de HP!")
		else:
			print("Surpresa! Não aconteceu nada...")
		liberar_roleta()

	elif tipo_evento == "chefe":
		# Última casa do mundo: luta contra o chefe. Vencer dá a chave.
		var chefe_id = DadosGlobais.MUNDOS[DadosGlobais.mundo_atual]["chefe"]
		if DadosGlobais.chaves[DadosGlobais.mundo_atual]:
			print("Você já derrotou o chefe deste mundo!")
			liberar_roleta()
			return
		print("Chegou ao chefe do ", DadosGlobais.MUNDOS[DadosGlobais.mundo_atual]["nome"], "!")
		DadosGlobais.inimigo_atual = chefe_id
		# Depois da luta o jogador volta para o hub (vila).
		DadosGlobais.tabuleiro_atual = "hub"
		DadosGlobais.mapa_atual = "hub"
		DadosGlobais.casa_pausa = 1
		DadosGlobais.cena_anterior = "res://Mundo.tscn"
		ir_para_luta()

	elif tipo_evento == "saida":
		# Casa 1 do mundo: volta para o hub (vila).
		print("Você voltou para o Mapa dos Mundos!")
		DadosGlobais.tabuleiro_atual = "hub"
		DadosGlobais.mundo_atual = ""
		DadosGlobais.mapa_atual = "hub"
		DadosGlobais.casa_pausa = 1
		get_tree().change_scene_to_file("res://Mundo.tscn")

	elif tipo_evento == "vila":
		# A vila é segura: descansa e recupera 10 de HP
		DadosGlobais.hp_atual = min(DadosGlobais.hp_atual + 10, DadosGlobais.hp_max)
		print("Você descansou na vila e recuperou 10 de HP!")
		liberar_roleta()

	elif tipo_evento == "loja":
		print("Você chegou na Loja de Poções!")
		DadosGlobais.casa_pausa = casa_atual
		DadosGlobais.cena_anterior = "res://Mundo.tscn"
		get_tree().change_scene_to_file("res://Loja.tscn")

	elif tipo_evento.begins_with("portal_"):
		# Portal de um mundo no hub.
		var id_mundo = tipo_evento.replace("portal_", "")
		if id_mundo == "final":
			abrir_portal_final()
			return
		if DadosGlobais.chaves[id_mundo]:
			print("Você já conquistou o ", DadosGlobais.MUNDOS[id_mundo]["nome"], "!")
			liberar_roleta()
			return
		print("Entrando no ", DadosGlobais.MUNDOS[id_mundo]["nome"], "...")
		DadosGlobais.tabuleiro_atual = id_mundo
		DadosGlobais.mundo_atual = id_mundo
		DadosGlobais.mapa_atual = id_mundo
		DadosGlobais.casa_pausa = 1
		get_tree().change_scene_to_file("res://Mundo.tscn")

	else:
		liberar_roleta()

# O Portal Final só abre com as 6 chaves. Com elas, vem a luta
# contra o Rei Sombrio e o resgate da Alice.
func abrir_portal_final():
	var total_chaves = 0
	for id_mundo in DadosGlobais.chaves:
		if DadosGlobais.chaves[id_mundo]:
			total_chaves += 1
	if total_chaves < 6:
		print("O Portal Final está trancado! Você tem ", total_chaves, " de 6 chaves.")
		liberar_roleta()
		return
	print("O Portal Final se abriu! O Rei Sombrio está com a Alice!")
	DadosGlobais.inimigo_atual = "rei_sombrio"
	DadosGlobais.tabuleiro_atual = "hub"
	DadosGlobais.casa_pausa = 1
	DadosGlobais.cena_anterior = "res://Mundo.tscn"
	ir_para_luta()

# Transição de fumaça + tela preta para a luta (mesmo padrão do mapa antigo).
func ir_para_luta():
	# 1. Faz a fumaça aparecer e tocar!
	var fumaca = $Jogador/Fumaca
	fumaca.visible = true
	fumaca.play("explosao")

	# 2. Espera a fumaça terminar
	await fumaca.animation_finished
	fumaca.visible = false

	# 3. Faz a tela escurecer
	var tela_preta = $CanvasLayer/TelaPreta
	var tween = create_tween()
	tween.tween_property(tela_preta, "color:a", 1.0, 0.5)

	# 4. Espera a tela ficar preta
	await tween.finished

	# 5. Muda de cena
	get_tree().change_scene_to_file("res://Luta.tscn")

# Cor da casa conforme o evento (portal usa a cor do mundo).
func _cor_da_casa(tipo_evento: String) -> Color:
	if tipo_evento.begins_with("portal_"):
		var id_mundo = tipo_evento.replace("portal_", "")
		if id_mundo == "final":
			return CORES_CASAS["portal_final"]
		return DadosGlobais.MUNDOS[id_mundo]["cor"]
	return CORES_CASAS.get(tipo_evento, Color(0.8, 0.8, 0.8))


# Ícone da casa conforme o evento (portal usa o anel de portal).
func _icone_da_casa(tipo_evento: String) -> String:
	if tipo_evento.begins_with("portal_"):
		return "portal_final" if tipo_evento == "portal_final" else "portal"
	return ICONES_CASAS.get(tipo_evento, "espada")


# Libera a roleta para o próximo turno (usado pelos eventos que não mudam de cena)
func liberar_roleta():
	pode_girar_roleta = true
	atualizar_ui()

func _on_button_pressed() -> void:
	$CanvasLayer/Bolsa.visible = true
	DadosGlobais.menu_aberto = true
	$CanvasLayer/Bolsa.atualizar_dados()
	$CanvasLayer/Bolsa.verificar_contexto()
