extends Control
const EstiloVisual := preload("res://estilo_visual.gd")
## Escolha de modo (v23): SOMENTE 3 modos, grandes e claros.
## 1) LIVRE — batalha direta contra a IA em qualquer um dos 9
##    mapas (todos liberados aqui), na dificuldade escolhida.
## 2) LABIRINTO — os 9 mapas viram fases em sequência num caminho
##    que serpenteia: vencer uma fase libera a próxima, com a
##    história do Comandante Azul × General Vermelha antes de cada
##    fase e o final ao vencer a última.
## 3) ONDA — ondas de inimigos cada vez mais fortes no mapa
##    escolhido, chefe a cada 5 ondas (ciclo dos 7 chefes) e
##    recorde salvo.
## Os modos antigos (versus, torneio, bandeira, colina, defesa,
## boss rush, missões, treino, editor...) saíram da seleção; o
## código deles fica dormente, sem caminho pela interface.

var _modo_selecionado := "livre"
var _mapa_livre := "mapa1"
var _mapa_onda := "mapa1"
var _fase_selecionada := "mapa1"
var _cartoes: Dictionary = {} # modo -> Button
var _paineis: Dictionary = {} # modo -> Control
var _botoes_mapa_livre: Dictionary = {}
var _botoes_mapa_onda: Dictionary = {}
var _botoes_fase: Dictionary = {}
var _botoes_dificuldade: Dictionary = {}
var _rotulo_detalhe: Label
var _botao_jogar: Button

func _ready() -> void:
	add_child(EstiloVisual.criar_fundo())
	# Último modo jogado volta selecionado (saves antigos com
	# chaves de modos removidos caem no Livre).
	if Jogo.ultimo_modo_chave in ["livre", "labirinto", "onda"]:
		_modo_selecionado = Jogo.ultimo_modo_chave
	if Dados.MAPAS.has(Jogo.mapa_id):
		_mapa_livre = Jogo.mapa_id
		_mapa_onda = Jogo.mapa_id
	_fase_selecionada = Jogo.fase_labirinto_atual()
	var margem := MarginContainer.new()
	margem.set_anchors_preset(Control.PRESET_FULL_RECT)
	margem.add_theme_constant_override("margin_left", 28)
	margem.add_theme_constant_override("margin_right", 28)
	margem.add_theme_constant_override("margin_top", 14)
	margem.add_theme_constant_override("margin_bottom", 14)
	add_child(margem)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	margem.add_child(v)
	v.add_child(EstiloVisual.titulo_tela("ESCOLHER MODO", 30))
	v.add_child(EstiloVisual.subtitulo_tela("Três modos: batalha livre, fases do Labirinto ou ondas sem fim.", 15))
	# Os 3 cartões grandes lado a lado.
	var linha_cartoes := HBoxContainer.new()
	linha_cartoes.alignment = BoxContainer.ALIGNMENT_CENTER
	linha_cartoes.add_theme_constant_override("separation", 14)
	v.add_child(linha_cartoes)
	linha_cartoes.add_child(_criar_cartao("livre", "1 • LIVRE",
		"Batalha direta contra a IA\nnos 9 mapas, todos liberados.", "mapa"))
	linha_cartoes.add_child(_criar_cartao("labirinto", "2 • LABIRINTO",
		"Fases em sequência com história:\nvença uma e libere a próxima.\n%d de 9 fases vencidas." % Jogo.fases_labirinto_vencidas_qtd(), "trofeu"))
	linha_cartoes.add_child(_criar_cartao("onda", "3 • ONDA",
		"Ondas cada vez mais fortes,\nchefe a cada 5 ondas.\nRecorde: %d onda(s)." % Jogo.onda_recorde, "onda"))
	# Painel de contexto do modo selecionado.
	var painel := PanelContainer.new()
	EstiloVisual.aplicar_moldura(painel)
	painel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(painel)
	var margem_painel := MarginContainer.new()
	margem_painel.add_theme_constant_override("margin_left", 18)
	margem_painel.add_theme_constant_override("margin_right", 18)
	margem_painel.add_theme_constant_override("margin_top", 10)
	margem_painel.add_theme_constant_override("margin_bottom", 10)
	painel.add_child(margem_painel)
	var pilha := VBoxContainer.new()
	pilha.alignment = BoxContainer.ALIGNMENT_CENTER
	pilha.add_theme_constant_override("separation", 6)
	margem_painel.add_child(pilha)
	_paineis["livre"] = _criar_painel_mapas("livre", _botoes_mapa_livre,
		"ESCOLHA O MAPA — todos os 9 liberados no Livre")
	_paineis["labirinto"] = _criar_painel_labirinto()
	_paineis["onda"] = _criar_painel_mapas("onda", _botoes_mapa_onda,
		"ESCOLHA O MAPA DAS ONDAS — chefe na onda 5, 10, 15... (7 chefes em ciclo)")
	for modo in ["livre", "labirinto", "onda"]:
		pilha.add_child(_paineis[modo])
	_rotulo_detalhe = Label.new()
	_rotulo_detalhe.name = "DetalheModo"
	_rotulo_detalhe.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rotulo_detalhe.add_theme_font_size_override("font_size", EstiloVisual.tamanho_texto(15))
	_rotulo_detalhe.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
	pilha.add_child(_rotulo_detalhe)
	# Dificuldade + jogar + voltar numa linha só.
	var linha_acoes := HBoxContainer.new()
	linha_acoes.alignment = BoxContainer.ALIGNMENT_CENTER
	linha_acoes.add_theme_constant_override("separation", 10)
	v.add_child(linha_acoes)
	var rotulo_dif := Label.new()
	rotulo_dif.text = "Dificuldade:"
	rotulo_dif.add_theme_font_size_override("font_size", EstiloVisual.tamanho_texto(16))
	linha_acoes.add_child(rotulo_dif)
	for par in [["facil", "FÁCIL", "DifFacil"], ["normal", "NORMAL", "DifNormal"], ["dificil", "DIFÍCIL", "DifDificil"]]:
		var b := Button.new()
		b.name = String(par[2])
		b.text = String(par[1])
		b.custom_minimum_size = Vector2(104, 44)
		b.add_theme_font_size_override("font_size", EstiloVisual.tamanho_texto(16))
		b.pressed.connect(_ao_dificuldade.bind(String(par[0])))
		linha_acoes.add_child(b)
		_botoes_dificuldade[String(par[0])] = b
	_botao_jogar = Button.new()
	_botao_jogar.name = "BotaoJogarModo"
	_botao_jogar.custom_minimum_size = Vector2(300, 52)
	_botao_jogar.add_theme_font_override("font", EstiloVisual.fonte_espacada(1))
	_botao_jogar.add_theme_font_size_override("font_size", EstiloVisual.tamanho_texto(21))
	EstiloVisual.aplicar_icone(_botao_jogar, "jogar", 28)
	EstiloVisual.aplicar_variante(_botao_jogar, "primario")
	_botao_jogar.pressed.connect(_ao_jogar)
	linha_acoes.add_child(_botao_jogar)
	var voltar := Button.new()
	voltar.name = "BotaoVoltarModos"
	voltar.text = "VOLTAR"
	voltar.custom_minimum_size = Vector2(140, 44)
	voltar.add_theme_font_size_override("font_size", EstiloVisual.tamanho_texto(16))
	EstiloVisual.aplicar_icone(voltar, "voltar", 22)
	EstiloVisual.aplicar_variante(voltar, "secundario")
	voltar.pressed.connect(_ao_voltar)
	linha_acoes.add_child(voltar)
	_atualizar_tudo()

## Cartão grande de um dos 3 modos.
func _criar_cartao(modo: String, titulo: String, descricao: String, icone: String) -> Button:
	var b := Button.new()
	b.name = "Modo" + modo.capitalize()
	b.text = titulo + "\n" + descricao
	b.custom_minimum_size = Vector2(348, 96)
	b.add_theme_font_override("font", EstiloVisual.fonte_espacada(1))
	b.add_theme_font_size_override("font_size", EstiloVisual.tamanho_texto(17))
	EstiloVisual.aplicar_icone(b, icone, 34)
	b.pressed.connect(_ao_selecionar_modo.bind(modo))
	_cartoes[modo] = b
	return b

## Grade 3x3 dos 9 mapas (Livre e Onda): todos clicáveis.
func _criar_painel_mapas(modo: String, botoes: Dictionary, cabecalho: String) -> VBoxContainer:
	var caixa := VBoxContainer.new()
	caixa.name = "Painel" + modo.capitalize()
	caixa.add_theme_constant_override("separation", 6)
	caixa.add_child(EstiloVisual.cabecalho_secao(cabecalho, 14))
	var grade := GridContainer.new()
	grade.columns = 3
	grade.add_theme_constant_override("h_separation", 10)
	grade.add_theme_constant_override("v_separation", 8)
	caixa.add_child(grade)
	for i in range(Dados.ORDEM_MAPAS.size()):
		var id: String = Dados.ORDEM_MAPAS[i]
		var b := Button.new()
		b.name = ("MapaLivre_" if modo == "livre" else "MapaOnda_") + id
		b.text = "%d • %s" % [i + 1, String(Dados.MAPAS[id]["nome"])]
		b.custom_minimum_size = Vector2(0, 40)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", EstiloVisual.tamanho_texto(16))
		EstiloVisual.aplicar_icone(b, "mapa", 22)
		b.pressed.connect(_ao_selecionar_mapa.bind(modo, id))
		grade.add_child(b)
		botoes[id] = b
	return caixa

## Caminho do Labirinto: 9 fases serpenteando (5 na ida, 4 na
## volta), ligadas por setas; vencida com ✓, atual destacada e
## trancada com cadeado (desativada).
func _criar_painel_labirinto() -> VBoxContainer:
	var caixa := VBoxContainer.new()
	caixa.name = "PainelLabirinto"
	caixa.add_theme_constant_override("separation", 4)
	caixa.add_child(EstiloVisual.cabecalho_secao("CAMINHO DO LABIRINTO — vença a fase para liberar a próxima", 14))
	var atual := Jogo.fase_labirinto_atual()
	# Ida: fases 1 a 5 da esquerda para a direita.
	var ida := HBoxContainer.new()
	ida.alignment = BoxContainer.ALIGNMENT_CENTER
	ida.add_theme_constant_override("separation", 4)
	caixa.add_child(ida)
	for i in range(5):
		if i > 0:
			ida.add_child(_conector("──▶"))
		ida.add_child(_criar_no_fase(i, atual))
	# Descida na ponta direita, alinhada com a fase 5.
	var descida := HBoxContainer.new()
	descida.alignment = BoxContainer.ALIGNMENT_CENTER
	descida.add_theme_constant_override("separation", 4)
	caixa.add_child(descida)
	for i in range(4):
		descida.add_child(_espacador_no())
		descida.add_child(_conector(" "))
	descida.add_child(_conector("│\n▼"))
	# Volta: fases 9 a 6 da esquerda para a direita (a 6 fica sob
	# a 5, fechando o serpenteio) e o troféu no fim do caminho,
	# à esquerda da fase 9. O espaçador alinha a fase 6 com a 5.
	var volta := HBoxContainer.new()
	volta.alignment = BoxContainer.ALIGNMENT_CENTER
	volta.add_theme_constant_override("separation", 4)
	caixa.add_child(volta)
	var alinhamento := Control.new()
	alinhamento.custom_minimum_size = Vector2(46, 4)
	alinhamento.mouse_filter = Control.MOUSE_FILTER_IGNORE
	volta.add_child(alinhamento)
	var trofeu := Label.new()
	trofeu.text = "🏆\nFINAL"
	trofeu.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	trofeu.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	trofeu.custom_minimum_size = Vector2(64, 62)
	trofeu.add_theme_font_size_override("font_size", EstiloVisual.tamanho_texto(14))
	trofeu.add_theme_color_override("font_color", Color(1.0, 0.85, 0.32))
	volta.add_child(trofeu)
	volta.add_child(_conector("◀──"))
	for i in range(8, 4, -1):
		if i < 8:
			volta.add_child(_conector("◀──"))
		volta.add_child(_criar_no_fase(i, atual))
	return caixa

func _conector(texto: String) -> Label:
	var l := Label.new()
	l.text = texto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(40, 20)
	l.add_theme_font_size_override("font_size", EstiloVisual.tamanho_texto(15))
	l.add_theme_color_override("font_color", Color(1.0, 0.82, 0.35))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _espacador_no() -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(118, 4)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

## Nó de uma fase do Labirinto.
func _criar_no_fase(indice: int, atual: String) -> Button:
	var id: String = Dados.ORDEM_MAPAS[indice]
	var nome := String(Dados.MAPAS[id]["nome"])
	var b := Button.new()
	b.name = "FaseLabirinto_" + id
	b.custom_minimum_size = Vector2(118, 62)
	b.add_theme_font_size_override("font_size", EstiloVisual.tamanho_texto(14))
	if Jogo.fase_labirinto_vencida(id):
		b.text = "✓ FASE %d\n%s" % [indice + 1, nome]
	elif id == atual:
		b.text = "▶ FASE %d\n%s" % [indice + 1, nome]
	elif Jogo.fase_labirinto_desbloqueada(id):
		b.text = "FASE %d\n%s" % [indice + 1, nome]
	else:
		b.text = "🔒 FASE %d\n%s" % [indice + 1, nome]
		b.disabled = true
	b.pressed.connect(_ao_selecionar_fase.bind(id))
	_botoes_fase[id] = b
	return b

func _ao_selecionar_modo(modo: String) -> void:
	Sons.tocar("clique")
	_modo_selecionado = modo
	_atualizar_tudo()

func _ao_selecionar_mapa(modo: String, id: String) -> void:
	Sons.tocar("clique")
	if modo == "livre":
		_mapa_livre = id
	else:
		_mapa_onda = id
	_atualizar_tudo()

func _ao_selecionar_fase(id: String) -> void:
	if not Jogo.fase_labirinto_desbloqueada(id):
		return
	Sons.tocar("clique")
	_fase_selecionada = id
	_atualizar_tudo()

func _ao_dificuldade(dificuldade: String) -> void:
	Sons.tocar("clique")
	Jogo.dificuldade = dificuldade
	Jogo.salvar_config()
	_atualizar_tudo()

## Reaplica seleção visual: cartão, painel, mapas/fases,
## dificuldade, detalhe e texto do botão de jogar.
func _atualizar_tudo() -> void:
	for modo in _cartoes:
		EstiloVisual.aplicar_variante(_cartoes[modo], "dourado" if modo == _modo_selecionado else "secundario")
	for modo in _paineis:
		(_paineis[modo] as Control).visible = modo == _modo_selecionado
	for id in _botoes_mapa_livre:
		EstiloVisual.aplicar_variante(_botoes_mapa_livre[id], "dourado" if id == _mapa_livre else "secundario")
	for id in _botoes_mapa_onda:
		EstiloVisual.aplicar_variante(_botoes_mapa_onda[id], "dourado" if id == _mapa_onda else "secundario")
	var atual := Jogo.fase_labirinto_atual()
	for id in _botoes_fase:
		var variante := "secundario"
		if id == _fase_selecionada:
			variante = "dourado"
		elif id == atual:
			variante = "primario"
		EstiloVisual.aplicar_variante(_botoes_fase[id], variante)
	for dif in _botoes_dificuldade:
		EstiloVisual.aplicar_variante(_botoes_dificuldade[dif], "dourado" if dif == Jogo.dificuldade else "secundario")
	match _modo_selecionado:
		"livre":
			_rotulo_detalhe.text = "LIVRE no mapa %s: destrua a base inimiga. Vitória paga moedas + bônus do mapa e da dificuldade." % String(Dados.MAPAS[_mapa_livre]["nome"])
			_botao_jogar.text = "JOGAR NO LIVRE"
		"labirinto":
			var numero := Dados.ORDEM_MAPAS.find(_fase_selecionada) + 1
			var estado_fase := "já vencida (repetir paga menos moedas)" if Jogo.fase_labirinto_vencida(_fase_selecionada) else "vença para liberar a próxima fase"
			_rotulo_detalhe.text = "Fase %d de 9 — %s: %s. A história abre antes da batalha." % [numero, String(Dados.MAPAS[_fase_selecionada]["nome"]), estado_fase]
			_botao_jogar.text = "JOGAR FASE %d" % numero
		"onda":
			_rotulo_detalhe.text = "ONDA no mapa %s: defenda sua base; +20 moedas por onda vencida e +50 por chefe. Recorde: %d onda(s)." % [String(Dados.MAPAS[_mapa_onda]["nome"]), Jogo.onda_recorde]
			_botao_jogar.text = "JOGAR NO ONDA"

func _ao_jogar() -> void:
	Sons.tocar("clique")
	Jogo.registrar_ultimo_modo(_modo_selecionado)
	match _modo_selecionado:
		"livre":
			Jogo.iniciar_livre(_mapa_livre)
			get_tree().change_scene_to_file("res://batalha.tscn")
		"labirinto":
			Jogo.iniciar_labirinto(_fase_selecionada)
			get_tree().change_scene_to_file("res://historia.tscn")
		"onda":
			Jogo.iniciar_onda(_mapa_onda)
			get_tree().change_scene_to_file("res://batalha.tscn")

func _ao_voltar() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://menu.tscn")
