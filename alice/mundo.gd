extends Node2D

# Tabuleiro dos sete mundos, redesenhado: ~50 casas por tabuleiro em
# grafo com ramificações (não mais uma corrente fixa). O Mapa dos
# Mundos (hub) tem a casinha do INÍCIO no centro, a loja e 7 portas
# (uma por mundo + Portal Final). Cada mundo tem entrada, ~50 casas e
# o chefe no ponto mais distante da entrada. As portas abrem na ordem
# Lava → Terra → Mar → Gelo → Céu → Sombras (ver DadosGlobais);
# com as 6 chaves abre a porta do chefe final, o Rei Sombrio.
# A mecânica não mudou: roleta de 1 a 6, andar com as setas, eventos,
# loja, luta, chaves e tela de vitória.

const GeradorTabuleiro = preload("res://gerador_tabuleiro.gd")
const Icones := preload("res://icones.gd")
const Heroina := preload("res://heroina.gd")

@onready var jogador = $Jogador
@onready var passos_label = $CanvasLayer/PassosLabel
@onready var roleta_dado = $CanvasLayer/RoletaDado

# Segundo herói (só no modo 2P): duplicado do Jogador em _ready.
var jogador2: Node = null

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
var num_casas = 50

# Grade do tabuleiro: 10 colunas x 5 linhas = ~50 casas.
const COLS := 10
const LINHAS := 5
const CELULA := Vector2(102, 96)
const ORIGEM := Vector2(66, 92)
# Sementes fixas: o mesmo tabuleiro sai igual toda vez que o jogador
# entra nele (importante para voltar da luta/loja e encontrar tudo
# no mesmo lugar).
const SEMENTE_HUB := 1000

# --- Montagem do Mapa dos Mundos (hub) ---
func _montar_hub() -> Dictionary:
	var grafo = GeradorTabuleiro.gerar(COLS, LINHAS, CELULA, ORIGEM, SEMENTE_HUB)
	var centro := Vector2(576, 284)
	# Casa do INÍCIO: a mais perto do centro; renumerada para ser a
	# casa 1, que é onde o herói começa (casa_pausa = 1).
	var inicio0 := _no_mais_proximo(grafo["posicoes"], centro)
	grafo = _renumerar(grafo, inicio0)
	var posicoes: Dictionary = grafo["posicoes"]
	var num: int = grafo["num_casas"]
	var inicio := 1
	# Portas: 7 nós distantes do centro e longe uns dos outros.
	var distancias := {}
	for id in posicoes:
		distancias[id] = posicoes[id].distance_to(centro)
	var por_distancia: Array = posicoes.keys()
	por_distancia.sort_custom(func(a, b): return distancias[a] > distancias[b])
	var portas: Array = _escolher_portas(posicoes, por_distancia)
	# A porta mais distante é a do Portal Final; as outras 6, da mais
	# perto para a mais longe, seguem a ordem de abertura dos mundos
	# (a da Lava é a mais perto, a das Sombras a mais longe).
	var porta_final: int = portas[0]
	var portas_mundos: Array = portas.slice(1)
	portas_mundos.sort_custom(func(a, b): return distancias[a] < distancias[b])
	# Loja: uma casa a distância média do centro (nem porta, nem início).
	var dist_ordenadas: Array = distancias.values()
	dist_ordenadas.sort()
	var mediana: float = dist_ordenadas[dist_ordenadas.size() / 2]
	var loja := inicio
	var melhor := 1e9
	for id in posicoes:
		if id == inicio or portas.has(id):
			continue
		var diff: float = absf(distancias[id] - mediana)
		if diff < melhor:
			melhor = diff
			loja = id
	# Eventos: o resto das casas, embaralhado com semente fixa.
	var eventos_hub := {}
	eventos_hub[inicio] = "vila"
	eventos_hub[loja] = "loja"
	eventos_hub[porta_final] = "porta_final"
	for i in range(DadosGlobais.ORDEM_PORTAS.size()):
		eventos_hub[portas_mundos[i]] = "porta_" + DadosGlobais.ORDEM_PORTAS[i]
	var restantes: Array = []
	for id in posicoes:
		if not eventos_hub.has(id):
			restantes.append(id)
	var rng := RandomNumberGenerator.new()
	rng.seed = SEMENTE_HUB + 1
	_embaralhar(restantes, rng)
	# A maioria é batalha; algumas são baú, cura, poção e surpresa.
	var tipos: Array = []
	for i in range(29):
		tipos.append("luta")
	for i in range(3):
		tipos.append("bau")
	for i in range(3):
		tipos.append("cura")
	for i in range(3):
		tipos.append("pocao")
	for i in range(3):
		tipos.append("surpresa")
	for i in range(restantes.size()):
		eventos_hub[restantes[i]] = tipos[i]
	return {
		"nome": "Mapa dos Mundos",
		"num_casas": num,
		"posicoes": posicoes,
		"conexoes": grafo["conexoes"],
		"eventos": eventos_hub,
		"arestas": grafo["arestas"],
	}


# --- Montagem de um mundo: entrada, ~50 casas e chefe no fim ---
func _montar_mundo(id_mundo: String) -> Dictionary:
	var indice := DadosGlobais.ORDEM_PORTAS.find(id_mundo)
	var grafo = GeradorTabuleiro.gerar(COLS, LINHAS, CELULA, ORIGEM, 2000 + indice)
	# Entrada: casa do meio da borda esquerda; chefe: casa mais
	# distante da entrada, andando pelo grafo. A entrada é renumerada
	# para ser a casa 1, que é onde o herói começa no mundo.
	var entrada0 := 2 * COLS + 1
	var dists := GeradorTabuleiro.distancias(grafo["conexoes"], entrada0)
	var chefe0 := entrada0
	for id in dists:
		if dists[id] > dists[chefe0]:
			chefe0 = id
	grafo = _renumerar(grafo, entrada0)
	var posicoes: Dictionary = grafo["posicoes"]
	var conexoes_g: Dictionary = grafo["conexoes"]
	var entrada := 1
	var chefe: int = grafo["mapa"][chefe0]
	var eventos_w := {}
	eventos_w[entrada] = "saida"
	eventos_w[chefe] = "chefe"
	var restantes: Array = []
	for id in posicoes:
		if id != entrada and id != chefe:
			restantes.append(id)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3000 + indice
	_embaralhar(restantes, rng)
	var tipos: Array = []
	for i in range(36):
		tipos.append("luta")
	for i in range(3):
		tipos.append("bau")
	for i in range(3):
		tipos.append("cura")
	for i in range(3):
		tipos.append("pocao")
	for i in range(3):
		tipos.append("surpresa")
	for i in range(restantes.size()):
		eventos_w[restantes[i]] = tipos[i]
	return {
		"nome": DadosGlobais.MUNDOS[id_mundo]["nome"],
		"num_casas": grafo["num_casas"],
		"posicoes": posicoes,
		"conexoes": conexoes_g,
		"eventos": eventos_w,
		"arestas": grafo["arestas"],
	}


# Escolhe 7 nós para as portas, longe uns dos outros (afrouxa a
# distância mínima se não couberem 7 com a folga maior).
func _escolher_portas(posicoes: Dictionary, por_distancia: Array) -> Array:
	for folga in [150.0, 120.0, 90.0, 0.0]:
		var escolhidas: Array = []
		for id in por_distancia:
			if escolhidas.size() >= 7:
				break
			var longe := true
			for p in escolhidas:
				if posicoes[id].distance_to(posicoes[p]) < folga:
					longe = false
					break
			if longe:
				escolhidas.append(id)
		if escolhidas.size() >= 7:
			return escolhidas
	return por_distancia.slice(0, 7)


# Renumera o grafo para a casa "primeiro" virar a casa 1 (é nela
# que o herói começa: casa_pausa = 1 quando entra no tabuleiro).
# Devolve o grafo renumerado + "mapa" {id_antigo: id_novo}.
func _renumerar(grafo: Dictionary, primeiro: int) -> Dictionary:
	var ordem: Array = [primeiro]
	for id in grafo["posicoes"]:
		if id != primeiro:
			ordem.append(id)
	var mapa := {}
	for novo in range(1, ordem.size() + 1):
		mapa[ordem[novo - 1]] = novo
	var posicoes := {}
	var conexoes := {}
	var arestas: Array = []
	for velho in grafo["posicoes"]:
		posicoes[mapa[velho]] = grafo["posicoes"][velho]
	for velho in grafo["conexoes"]:
		var c := {}
		for dir in grafo["conexoes"][velho]:
			c[dir] = mapa[grafo["conexoes"][velho][dir]]
		conexoes[mapa[velho]] = c
	for a in grafo["arestas"]:
		arestas.append([mapa[a[0]], mapa[a[1]]])
	return {
		"num_casas": grafo["num_casas"],
		"posicoes": posicoes,
		"conexoes": conexoes,
		"arestas": arestas,
		"mapa": mapa,
	}


# Nó mais perto de um ponto.
func _no_mais_proximo(posicoes: Dictionary, ponto: Vector2) -> int:
	var melhor_id := 1
	var melhor_dist := 1e9
	for id in posicoes:
		var d: float = posicoes[id].distance_to(ponto)
		if d < melhor_dist:
			melhor_dist = d
			melhor_id = id
	return melhor_id


# Embaralha com o gerador passado (Array.shuffle usa o gerador
# global e não seria determinístico).
func _embaralhar(lista: Array, rng: RandomNumberGenerator) -> void:
	for i in range(lista.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = lista[i]
		lista[i] = lista[j]
		lista[j] = tmp


# Ícone de cada casa conforme o evento que ela tem.
const TAMANHO_CASA := Vector2(44, 44)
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
	# Música do mapa (o mesmo tema do menu; não reinicia do zero).
	Sons.tocar_musica("aventura")
	# Escolhe o layout do tabuleiro atual.
	if DadosGlobais.tabuleiro_atual == "hub":
		config = _montar_hub()
	else:
		config = _montar_mundo(DadosGlobais.tabuleiro_atual)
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
	var paleta: Dictionary = $Cenario.aplicar_tema(tema_id, posicoes_ordenadas, config["arestas"])
	$ColorRect.color = paleta["externa"]

	# Cria as ~50 casas: a cena só tem 19, então reaproveita as da
	# cena e duplica a Casa1 para as que faltam.
	for i in range(1, num_casas + 1):
		var no_casa = get_node_or_null("Casas/Casa" + str(i))
		if no_casa == null:
			no_casa = $Casas/Casa1.duplicate()
			no_casa.name = "Casa" + str(i)
			$Casas.add_child(no_casa)
		var centro_casa: Vector2 = config["posicoes"][i]
		no_casa.position = centro_casa - TAMANHO_CASA * 0.5
		no_casa.size = TAMANHO_CASA
		no_casa.visible = true
		# Sem quadrado colorido: a casa de batalha fica vazia (só o
		# caminho de terra passa por ela — cair ali já é batalha) e
		# a casa especial mostra só o sprite. O número continua no
		# Label da casa, acima do sprite.
		no_casa.color = Color(0, 0, 0, 0)
		var icone = no_casa.get_node_or_null("Icone")
		if icone == null:
			icone = preload("res://icone_casa.gd").new()
			icone.name = "Icone"
			icone.set_anchors_preset(Control.PRESET_FULL_RECT)
			no_casa.add_child(icone)
		icone.tipo = _icone_da_casa(eventos[i])
		# Batalha não tem ícone nenhum; especial mostra o sprite.
		icone.visible = eventos[i] != "luta"
		# PNG do sprite quando o Edlu colocou o arquivo em
		# img/sprites/; senão fica o desenho por código.
		var png := _png_do_evento(eventos[i])
		if png != "":
			icone.textura_png = _textura_sprite(png)
		else:
			icone.textura_png = null
		# Etiquetas embaixo das casas especiais.
		_adicionar_etiqueta(no_casa, eventos[i])
		var rotulo = no_casa.get_node_or_null("Label")
		if rotulo:
			rotulo.text = str(i)
			rotulo.offset_right = TAMANHO_CASA.x
			rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			rotulo.add_theme_font_size_override("font_size", 12)
			rotulo.add_theme_color_override("font_color", Color(1, 1, 1))
			rotulo.add_theme_color_override("font_outline_color", Color(0, 0, 0))
			rotulo.add_theme_constant_override("outline_size", 4)
			if eventos[i] == "luta":
				# Casa de batalha: número no meio do medalhão de pedra.
				rotulo.offset_top = 0.0
				rotulo.offset_bottom = TAMANHO_CASA.y
				rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				rotulo.add_theme_font_size_override("font_size", 13)
			else:
				# Casa especial: número em cima, acima do sprite.
				rotulo.offset_top = 0.0
				rotulo.offset_bottom = 14.0
				rotulo.vertical_alignment = VERTICAL_ALIGNMENT_TOP

	# Câmera fixa mostrando o tabuleiro inteiro (zoom 1).
	$Camera2D.position = Vector2(576, 324)
	$Camera2D.zoom = Vector2(1, 1)

	# Herói maior na tela para continuar bem visível.
	$Jogador/Sprite2D.scale = Vector2(2, 2)
	$Jogador/Fumaca.scale = Vector2(0.18, 0.18)

	# Rótulos com contorno escuro (legíveis sobre qualquer tema claro).
	for rotulo in [$CanvasLayer/PontosLabel, $CanvasLayer/PassosLabel]:
		rotulo.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		rotulo.add_theme_constant_override("outline_size", 5)

	# Botão BOLSA redondo e dourado, com a mochila dentro (como na
	# referência) e a fitinha "BOLSA" embaixo dele.
	_estilizar_botao_bolsa()

	# Nome do tabuleiro na placa dourada do topo.
	$CanvasLayer/PlacaTitulo.texto = config["nome"]

	# Visual dos heróis: o Jogador 1 usa o gênero atual; no modo 2P,
	# o Jogador 2 é a cavaleira (sprite próprio quando o PNG existe,
	# senão o cavaleiro com tinta rosa, como no 1P).
	_configurar_heroi(jogador, DadosGlobais.genero_heroi)
	if DadosGlobais.modo_dois_jogadores:
		jogador2 = jogador.duplicate()
		jogador2.name = "Jogador2"
		add_child(jogador2)
		_configurar_heroi(jogador2, "feminino")
		_criar_marcador(jogador)
		_criar_marcador(jogador2)
		# O HUD do 2P ("Vez do Jogador 1...") e mais comprido e passa
		# por baixo da placa do titulo: desce o HUD e o contador de
		# passos para baixo da placa (so no 2P; o 1P fica como esta).
		$CanvasLayer/PontosLabel.position = Vector2(3, 44)
		$CanvasLayer/PassosLabel.position = Vector2(3, 68)

	casa_atual = clampi(DadosGlobais.ler_casa(), 1, num_casas)
	ir_para_casa(casa_atual, false)
	if DadosGlobais.modo_dois_jogadores:
		_posicionar_outro_heroi()
		if DadosGlobais.trocar_vez_ao_voltar:
			# Voltou de uma luta/fuga: a vez passa para o outro herói.
			DadosGlobais.trocar_vez_ao_voltar = false
			_trocar_vez()
		else:
			_atualizar_marcador_vez()
	# O dado visível gira e para no número sorteado; clicar nele
	# também gira a roleta, como no Dokapon.
	roleta_dado.giro_terminou.connect(_ao_terminar_giro)
	roleta_dado.clicado.connect(_ao_clicar_dado)
	atualizar_ui()

func _process(_delta):
	# O dado e a faixa ROLETA só aparecem no mapa, nunca com a bolsa
	# aberta (senão ficam por cima do painel da bolsa e atrapalham).
	roleta_dado.visible = not DadosGlobais.menu_aberto
	$CanvasLayer/FaixaRoleta.visible = not DadosGlobais.menu_aberto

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
		_animacao_atual().play("andar_" + direcao)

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
	# posição dela é o canto superior esquerdo). No 2P, cada herói
	# fica de um lado do centro para não se sobreporem.
	var centro_casa: Vector2 = no_casa.position + no_casa.size * 0.5
	var destino := centro_casa + _deslocamento_heroi()
	var heroi := _heroi_atual()
	var anim := _animacao_atual()

	if no_casa:
		if animar:
			# Um passo baixinho a cada casa andada (o passo é curto e
			# baixo de propósito, para não virar ruído).
			Sons.tocar("passo")
			var tween = create_tween()
			tween.tween_property(heroi, "position", destino, 0.5)

			# O jogo espera o movimento acabar fisicamente
			await tween.finished

			# Para a perninha e fica respirando
			anim.stop()
			anim.play("parado")

		else:
			heroi.position = destino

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
	# No modo 2P, o HUD mostra de quem é a vez e os dados do herói da vez.
	var prefixo := ""
	if DadosGlobais.modo_dois_jogadores:
		prefixo = "Vez do " + DadosGlobais.nome_jogador_da_vez() + "  •  "
	$CanvasLayer/PontosLabel.text = prefixo + "Nv " + str(DadosGlobais.nivel) + "  •  XP: " + str(DadosGlobais.xp) + "/" + str(DadosGlobais.xp_para_proximo_nivel()) + "  •  Pontos: " + str(DadosGlobais.pontos) + "  •  Chaves: " + str(total_chaves) + "/6"
	if passos_label:
		if girando_roleta:
			passos_label.text = "Girando a roleta..."
		elif pode_girar_roleta:
			passos_label.text = "Aperte ESPAÇO ou clique no dado"
		else:
			passos_label.text = "Passos Restantes: " + str(passos_restantes)

# --- Heróis do modo 2 jogadores ---

# O nó do herói da vez (Jogador 1 ou Jogador 2; no 1P é sempre o Jogador).
func _heroi_atual() -> Node:
	if jogador2 != null and DadosGlobais.jogador_da_vez == 2:
		return jogador2
	return jogador


func _animacao_atual() -> AnimatedSprite2D:
	return _heroi_atual().get_node("Sprite2D/AnimatedSprite2D") as AnimatedSprite2D


# Deslocamento do centro da casa: no 2P, o Jogador 1 fica à esquerda
# e o Jogador 2 à direita, para os dois aparecerem sem se sobrepor.
func _deslocamento_jogador(n: int) -> Vector2:
	if not DadosGlobais.modo_dois_jogadores:
		return Vector2.ZERO
	return Vector2(-14, 0) if n == 1 else Vector2(14, 0)


func _deslocamento_heroi() -> Vector2:
	return _deslocamento_jogador(DadosGlobais.jogador_da_vez)


# Visual de um herói: cavaleira usa o sprite próprio quando o PNG
# existe; sem ele, usa o cavaleiro com tinta rosa (como no 1P).
func _configurar_heroi(no: Node, genero: String) -> void:
	var anim: AnimatedSprite2D = no.get_node("Sprite2D/AnimatedSprite2D")
	if genero == "feminino":
		var frames := Heroina.frames_mapa()
		if frames != null:
			anim.sprite_frames = frames
			no.modulate = Color(1, 1, 1)
		else:
			no.modulate = Color(1, 0.75, 0.85)
	else:
		no.modulate = Color(1, 1, 1)
	anim.play("parado")


# Setinha dourada acima da cabeça do herói da vez (só no 2P).
func _criar_marcador(no: Node) -> void:
	var m := Label.new()
	m.name = "MarcadorVez"
	m.text = "▼"
	m.position = Vector2(-11, -54)
	m.size = Vector2(22, 26)
	m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	m.add_theme_font_size_override("font_size", 22)
	m.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	m.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	m.add_theme_constant_override("outline_size", 5)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	no.add_child(m)


func _atualizar_marcador_vez() -> void:
	if jogador2 == null:
		return
	var m1 := jogador.get_node_or_null("MarcadorVez")
	var m2 := jogador2.get_node_or_null("MarcadorVez")
	if m1 != null:
		m1.visible = DadosGlobais.jogador_da_vez == 1
	if m2 != null:
		m2.visible = DadosGlobais.jogador_da_vez == 2


# Coloca o herói que NÃO está jogando na casa dele (só na abertura).
func _posicionar_outro_heroi() -> void:
	if jogador2 == null:
		return
	var outro := 2 if DadosGlobais.jogador_da_vez == 1 else 1
	var dict_outro: Dictionary = DadosGlobais.heroi1 if outro == 1 else DadosGlobais.heroi2
	var casa_outro := clampi(int(dict_outro.get("casa", 1)), 1, num_casas)
	var no_casa = get_node("Casas/Casa" + str(casa_outro))
	var centro: Vector2 = no_casa.position + no_casa.size * 0.5
	var no: Node = jogador if outro == 1 else jogador2
	no.position = centro + _deslocamento_jogador(outro)


# Passa a vez para o outro herói: salva a casa do herói atual, troca
# os dados (Nv, XP, HP/MP, moedas, poções) e atualiza o HUD.
func _trocar_vez() -> void:
	if not DadosGlobais.modo_dois_jogadores:
		return
	DadosGlobais.salvar_casa(casa_atual)
	DadosGlobais.trocar_para_jogador(3 - DadosGlobais.jogador_da_vez)
	casa_atual = clampi(DadosGlobais.ler_casa(), 1, num_casas)
	historico_caminho = [casa_atual]
	_atualizar_marcador_vez()
	atualizar_ui()


func abrir_bau():
	print("Você encontrou um Baú!")
	Sons.tocar("bau")

	# Dá 1 poção ao jogador
	DadosGlobais.inventario["porcoes"] += 1

	atualizar_ui()

	print("Você ganhou 1 Poção! Total: ", DadosGlobais.inventario["porcoes"])

func finalizar_turno():
	# Descobre o que tem na casa atual
	var tipo_evento = eventos.get(casa_atual, "luta")

	if tipo_evento == "luta":
		print("Iniciando transição de Batalha!")
		# Sorteia um monstro do território atual (no hub, vilarejo).
		var territorio = DadosGlobais.mundo_atual if DadosGlobais.mundo_atual != "" else "vilarejo"
		var lista_monstros = DadosGlobais.pools_de_monstros[territorio]
		var indice_sorteado = randi() % lista_monstros.size()
		DadosGlobais.inimigo_atual = lista_monstros[indice_sorteado]
		print("Monstro sorteado para a luta: ", DadosGlobais.inimigo_atual)
		DadosGlobais.salvar_casa(casa_atual)
		DadosGlobais.cena_anterior = "res://Mundo.tscn"
		ir_para_luta()

	elif tipo_evento == "bau":
		# O baú dá 1 poção e o turno termina sem travar
		abrir_bau()
		liberar_roleta()

	elif tipo_evento == "cura":
		# A casa de cura recupera 10 de HP
		DadosGlobais.hp_atual = min(DadosGlobais.hp_atual + 10, DadosGlobais.hp_max)
		Sons.tocar("cura")
		print("Você descansou e recuperou 10 de HP!")
		liberar_roleta()

	elif tipo_evento == "pocao":
		# A casa de poção dá 1 poção de MP
		DadosGlobais.inventario["porcoes_mp"] += 1
		Sons.tocar("pocao")
		print("Você ganhou 1 Poção de MP! Total: ", DadosGlobais.inventario["porcoes_mp"])
		liberar_roleta()

	elif tipo_evento == "surpresa":
		# A casa surpresa sorteia um efeito
		var sorte = randi_range(1, 3)
		if sorte == 1:
			DadosGlobais.moedas += 20
			Sons.tocar("moeda")
			print("Surpresa! Você achou 20 moedas!")
		elif sorte == 2:
			DadosGlobais.hp_atual = min(DadosGlobais.hp_atual + 10, DadosGlobais.hp_max)
			Sons.tocar("cura")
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
		# Ao vencer, o jogador volta para ESTE tabuleiro, na casa do chefe,
		# e anda de volta até a saída (casa 1), que leva ao hub.
		DadosGlobais.salvar_casa(casa_atual)
		DadosGlobais.cena_anterior = "res://Mundo.tscn"
		ir_para_luta()

	elif tipo_evento == "saida":
		# Entrada do mundo: volta para o hub (casa do INÍCIO).
		print("Você voltou para o Mapa dos Mundos!")
		DadosGlobais.tabuleiro_atual = "hub"
		DadosGlobais.mundo_atual = ""
		DadosGlobais.mapa_atual = "hub"
		# No 2P, os dois heróis voltam juntos para o INÍCIO e a vez passa.
		DadosGlobais.definir_casas_todas(1)
		DadosGlobais.trocar_para_jogador(3 - DadosGlobais.jogador_da_vez)
		get_tree().change_scene_to_file("res://Mundo.tscn")

	elif tipo_evento == "vila":
		# A casinha do INÍCIO é segura: descansa e recupera 10 de HP
		DadosGlobais.hp_atual = min(DadosGlobais.hp_atual + 10, DadosGlobais.hp_max)
		Sons.tocar("cura")
		print("Você descansou no INÍCIO e recuperou 10 de HP!")
		liberar_roleta()

	elif tipo_evento == "loja":
		print("Você chegou na Loja de Poções!")
		Sons.tocar("clique")
		DadosGlobais.salvar_casa(casa_atual)
		DadosGlobais.cena_anterior = "res://Mundo.tscn"
		get_tree().change_scene_to_file("res://Loja.tscn")

	elif tipo_evento.begins_with("porta_"):
		# Porta de um mundo no mapa inicial.
		var id_mundo = tipo_evento.replace("porta_", "")
		if id_mundo == "final":
			abrir_portal_final()
			return
		if DadosGlobais.chaves[id_mundo]:
			print("Você já conquistou o ", DadosGlobais.MUNDOS[id_mundo]["nome"], "!")
			liberar_roleta()
			return
		if not DadosGlobais.porta_aberta(id_mundo):
			var anterior = DadosGlobais.ORDEM_PORTAS[DadosGlobais.ORDEM_PORTAS.find(id_mundo) - 1]
			print("A porta do ", DadosGlobais.MUNDOS[id_mundo]["nome"], " está trancada! Derrote o chefe do ", DadosGlobais.MUNDOS[anterior]["nome"], " primeiro.")
			liberar_roleta()
			return
		print("Entrando no ", DadosGlobais.MUNDOS[id_mundo]["nome"], "...")
		Sons.tocar("porta")
		DadosGlobais.tabuleiro_atual = id_mundo
		DadosGlobais.mundo_atual = id_mundo
		DadosGlobais.mapa_atual = id_mundo
		# No 2P, os dois heróis entram juntos no mundo (começam na
		# entrada) e a vez passa para o outro herói.
		DadosGlobais.definir_casas_todas(1)
		DadosGlobais.trocar_para_jogador(3 - DadosGlobais.jogador_da_vez)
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
	Sons.tocar("porta")
	DadosGlobais.inimigo_atual = "rei_sombrio"
	DadosGlobais.tabuleiro_atual = "hub"
	DadosGlobais.salvar_casa(1)
	DadosGlobais.cena_anterior = "res://Mundo.tscn"
	ir_para_luta()

# Transição de fumaça + tela preta para a luta (mesmo padrão do mapa antigo).
func ir_para_luta():
	# No modo 2P, a vez passa para o outro herói quando o mapa recarregar.
	if DadosGlobais.modo_dois_jogadores:
		DadosGlobais.trocar_vez_ao_voltar = true
	# 1. Faz a fumaça aparecer e tocar!
	var fumaca = _heroi_atual().get_node("Fumaca")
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

# Ícone da casa conforme o evento (porta trancada mostra o portal
# apagado com cadeado; porta aberta, o portal azul brilhante).
func _icone_da_casa(tipo_evento: String) -> String:
	if tipo_evento.begins_with("porta_"):
		var id_mundo = tipo_evento.replace("porta_", "")
		if id_mundo == "final":
			return "portal_final"
		if DadosGlobais.porta_aberta(id_mundo):
			return "portal"
		return "portal_trancado"
	return ICONES_CASAS.get(tipo_evento, "espada")


# Nome do PNG do sprite desta casa (em img/sprites/), ou "" quando
# o desenho é só por código (cura, poção, surpresa, chefe e saída).
func _png_do_evento(tipo_evento: String) -> String:
	if tipo_evento == "vila":
		return "casa.png"
	if tipo_evento == "bau":
		return "bau.png"
	if tipo_evento == "loja":
		return "loja.png"
	if tipo_evento.begins_with("porta_"):
		var id_mundo = tipo_evento.replace("porta_", "")
		if id_mundo == "final":
			return "portal_final.png"
		if DadosGlobais.porta_aberta(id_mundo):
			return "portal_aberto.png"
		return "portal_trancado.png"
	return ""


# Carrega o PNG do sprite como textura. Tenta primeiro a textura
# importada (ResourceLoader), que funciona no editor E no jogo
# exportado (o .png vira textura dentro do .pck); se não houver
# textura importada, carrega o arquivo solto direto do disco
# (editor, antes da importação). Devolve null se não existir.
func _textura_sprite(nome: String) -> Texture2D:
	var caminho := "res://img/sprites/" + nome
	if ResourceLoader.exists(caminho):
		var tex := ResourceLoader.load(caminho) as Texture2D
		if tex != null:
			return tex
	if not FileAccess.file_exists(caminho):
		return null
	var img := Image.load_from_file(caminho)
	if img == null:
		return null
	return ImageTexture.create_from_image(img)


# Etiqueta embaixo da casa (só para as especiais): "Liberado" ou
# "Bloqueado" nas portas, "Início" na casinha central.
func _adicionar_etiqueta(no_casa: Control, tipo_evento: String) -> void:
	var texto := ""
	var cor_fundo := Color(0, 0, 0, 0.55)
	var cor_texto := Color(1, 1, 1)
	if tipo_evento.begins_with("porta_"):
		var id_mundo = tipo_evento.replace("porta_", "")
		var aberta := false
		if id_mundo == "final":
			var total_chaves := 0
			for id in DadosGlobais.chaves:
				if DadosGlobais.chaves[id]:
					total_chaves += 1
			aberta = total_chaves >= 6
		else:
			aberta = DadosGlobais.porta_aberta(id_mundo)
		texto = "Liberado" if aberta else "Bloqueado"
		if aberta:
			cor_fundo = Color(0.10, 0.45, 0.15, 0.85)
			cor_texto = Color(0.75, 1.0, 0.75)
	elif tipo_evento == "vila":
		texto = "Início"
		cor_fundo = Color(0.10, 0.30, 0.65, 0.85)
		cor_texto = Color(0.75, 0.85, 1.0)
	var etiqueta = no_casa.get_node_or_null("Etiqueta")
	if texto == "":
		if etiqueta != null:
			etiqueta.visible = false
		return
	if etiqueta == null:
		etiqueta = Label.new()
		etiqueta.name = "Etiqueta"
		etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		etiqueta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		etiqueta.offset_left = -16
		etiqueta.offset_right = 60
		etiqueta.offset_top = 46
		etiqueta.offset_bottom = 62
		etiqueta.add_theme_font_size_override("font_size", 11)
		etiqueta.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		etiqueta.add_theme_constant_override("outline_size", 4)
		no_casa.add_child(etiqueta)
	etiqueta.visible = true
	etiqueta.text = texto
	etiqueta.add_theme_color_override("font_color", cor_texto)
	var pill := StyleBoxFlat.new()
	pill.bg_color = cor_fundo
	pill.set_corner_radius_all(8)
	etiqueta.add_theme_stylebox_override("normal", pill)


# Botão BOLSA redondo e dourado (como na referência): círculo de
# ouro com a mochila dentro e a fitinha "BOLSA" embaixo.
func _estilizar_botao_bolsa() -> void:
	var botao: Button = $CanvasLayer/Button
	# Mochila maior (80 px, quase o tamanho do círculo de 96 px);
	# o botão e a fitinha "BOLSA" continuam do mesmo tamanho.
	botao.icon = Icones.mochila(80)
	botao.alignment = HORIZONTAL_ALIGNMENT_CENTER
	var ouro := StyleBoxFlat.new()
	ouro.bg_color = Color(0.85, 0.65, 0.22)
	ouro.border_color = Color(0.42, 0.28, 0.07)
	ouro.set_border_width_all(4)
	ouro.set_corner_radius_all(48)
	ouro.shadow_color = Color(0, 0, 0, 0.5)
	ouro.shadow_size = 6
	ouro.shadow_offset = Vector2(0, 3)
	botao.add_theme_stylebox_override("normal", ouro)
	var ouro_claro := ouro.duplicate() as StyleBoxFlat
	ouro_claro.bg_color = Color(0.95, 0.78, 0.35)
	botao.add_theme_stylebox_override("hover", ouro_claro)
	var ouro_escuro := ouro.duplicate() as StyleBoxFlat
	ouro_escuro.bg_color = Color(0.70, 0.52, 0.16)
	botao.add_theme_stylebox_override("pressed", ouro_escuro)
	botao.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	# Fitinha dourada "BOLSA" embaixo do botão redondo.
	var fita: Label = $CanvasLayer/BolsaLabel
	var pill := StyleBoxFlat.new()
	pill.bg_color = Color(0.85, 0.65, 0.22, 0.95)
	pill.border_color = Color(0.42, 0.28, 0.07)
	pill.set_border_width_all(2)
	pill.set_corner_radius_all(9)
	fita.add_theme_stylebox_override("normal", pill)
	fita.add_theme_color_override("font_color", Color(0.28, 0.16, 0.05))


# Libera a roleta para o próximo turno (usado pelos eventos que não mudam de cena).
# No modo 2P, o turno resolvido passa para o outro herói.
func liberar_roleta():
	pode_girar_roleta = true
	if DadosGlobais.modo_dois_jogadores:
		_trocar_vez()
	else:
		atualizar_ui()

func _on_button_pressed() -> void:
	Sons.tocar("clique")
	$CanvasLayer/Bolsa.visible = true
	DadosGlobais.menu_aberto = true
	$CanvasLayer/Bolsa.atualizar_dados()
	$CanvasLayer/Bolsa.verificar_contexto()
