extends Control
const EstiloVisual := preload("res://estilo_visual.gd")
## Tela de opções (v7): remapeamento das teclas do P1, volume da
## música e dos efeitos (0–100%), qualidade gráfica (Alta/Média/
## Baixa, v20) e dicas nas primeiras batalhas (v20).
## Tudo é persistido no config e aplicado ao abrir o jogo.
## Os controles do P2 (setas/ENTER/7/8/9/, . /) continuam fixos.

const ROTULOS := {
	"cima": "Mover para cima", "baixo": "Mover para baixo",
	"esquerda": "Mover para esquerda", "direita": "Mover para direita",
	"transformar": "Transformar nave/mech",
	"tropa1": "Lançar tropa 1", "tropa2": "Lançar tropa 2", "tropa3": "Lançar tropa 3",
	"missil": "Poder: Míssil", "escudo": "Poder: Escudo", "reparo": "Poder: Reparo",
}
const ORDEM := ["cima", "baixo", "esquerda", "direita", "transformar", "tropa1", "tropa2", "tropa3", "missil", "escudo", "reparo"]

var _capturando: String = ""
var _botoes_teclas: Dictionary = {}
var _s_musica: HSlider
var _s_efeitos: HSlider
var _b_qualidade: OptionButton

func _ready() -> void:
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var fundo := EstiloVisual.criar_fundo()
	add_child(fundo)
	# Estrutura igual à do tutorial: área de rolagem com o conteúdo
	# e os botões fixos embaixo — tudo cabe em 1152x648.
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	var rolagem := ScrollContainer.new()
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(rolagem)
	var centro := CenterContainer.new()
	rolagem.add_child(centro)
	var conteudo := VBoxContainer.new()
	conteudo.custom_minimum_size = Vector2(760, 0)
	conteudo.add_theme_constant_override("separation", 6)
	centro.add_child(conteudo)
	var titulo := EstiloVisual.titulo_tela("OPÇÕES", 32)
	titulo.name = "TituloOpcoes"
	conteudo.add_child(titulo)
	conteudo.add_child(EstiloVisual.linha_decorativa(420.0))
	var subt := EstiloVisual.subtitulo_tela("Clique numa tecla e aperte a nova. Os controles do P2\n(setas, ENTER, 7/8/9, vírgula, ponto e barra) são fixos.", 14)
	subt.name = "SubtituloOpcoes"
	conteudo.add_child(subt)
	# Teclas em 2 colunas (v7): 11 linhas numa coluna só não cabem
	# em 648 px junto com volumes e qualidade.
	var colunas := HBoxContainer.new()
	colunas.alignment = BoxContainer.ALIGNMENT_CENTER
	colunas.add_theme_constant_override("separation", 40)
	conteudo.add_child(colunas)
	var col1 := VBoxContainer.new()
	col1.add_theme_constant_override("separation", 6)
	colunas.add_child(col1)
	var col2 := VBoxContainer.new()
	col2.add_theme_constant_override("separation", 6)
	colunas.add_child(col2)
	for i in range(ORDEM.size()):
		var acao: String = ORDEM[i]
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		(col1 if i < 6 else col2).add_child(h)
		var l := Label.new()
		l.text = String(ROTULOS[acao])
		l.custom_minimum_size = Vector2(200, 0)
		l.add_theme_font_size_override("font_size", 17)
		h.add_child(l)
		var b := Button.new()
		b.name = "Tecla_" + acao
		b.custom_minimum_size = Vector2(120, 30)
		b.add_theme_font_size_override("font_size", 17)
		b.text = Jogo.tecla_nome_p1(acao)
		b.pressed.connect(_ao_clicar_tecla.bind(acao))
		h.add_child(b)
		_botoes_teclas[acao] = b
	var h_mus := HBoxContainer.new()
	h_mus.alignment = BoxContainer.ALIGNMENT_CENTER
	h_mus.add_theme_constant_override("separation", 12)
	conteudo.add_child(h_mus)
	var l_mus := Label.new()
	l_mus.text = "Volume da música"
	l_mus.custom_minimum_size = Vector2(280, 0)
	l_mus.add_theme_font_size_override("font_size", 17)
	h_mus.add_child(l_mus)
	_s_musica = HSlider.new()
	_s_musica.name = "SliderMusica"
	_s_musica.min_value = 0
	_s_musica.max_value = 100
	_s_musica.step = 1
	_s_musica.custom_minimum_size = Vector2(150, 0)
	_s_musica.value = int(Jogo.volume_musica * 100.0)
	_s_musica.value_changed.connect(_ao_volume_musica)
	h_mus.add_child(_s_musica)
	var h_efe := HBoxContainer.new()
	h_efe.alignment = BoxContainer.ALIGNMENT_CENTER
	h_efe.add_theme_constant_override("separation", 12)
	conteudo.add_child(h_efe)
	var l_efe := Label.new()
	l_efe.text = "Volume dos efeitos"
	l_efe.custom_minimum_size = Vector2(280, 0)
	l_efe.add_theme_font_size_override("font_size", 17)
	h_efe.add_child(l_efe)
	_s_efeitos = HSlider.new()
	_s_efeitos.name = "SliderEfeitos"
	_s_efeitos.min_value = 0
	_s_efeitos.max_value = 100
	_s_efeitos.step = 1
	_s_efeitos.custom_minimum_size = Vector2(150, 0)
	_s_efeitos.value = int(Jogo.volume_efeitos * 100.0)
	_s_efeitos.value_changed.connect(_ao_volume_efeitos)
	h_efe.add_child(_s_efeitos)
	var h_qua := HBoxContainer.new()
	h_qua.alignment = BoxContainer.ALIGNMENT_CENTER
	h_qua.add_theme_constant_override("separation", 12)
	conteudo.add_child(h_qua)
	var l_qua := Label.new()
	l_qua.text = "Qualidade gráfica"
	l_qua.custom_minimum_size = Vector2(280, 0)
	l_qua.add_theme_font_size_override("font_size", 17)
	h_qua.add_child(l_qua)
	_b_qualidade = OptionButton.new()
	_b_qualidade.name = "QualidadeGrafica"
	_b_qualidade.custom_minimum_size = Vector2(150, 30)
	# v20 (bug): a Média (qualidade 1, o padrão) não existia na
	# tela — ela aparecia como "Alta" e, ao mexer, pulava direto
	# para Alta/Baixa. Agora as três estão aqui.
	_b_qualidade.add_item("Alta", 2)
	_b_qualidade.add_item("Média", 1)
	_b_qualidade.add_item("Baixa", 0)
	# "selected" é o ÍNDICE: 0 = Alta, 1 = Média, 2 = Baixa.
	_b_qualidade.selected = 0 if Jogo.qualidade >= 2 else (1 if Jogo.qualidade == 1 else 2)
	_b_qualidade.item_selected.connect(_ao_qualidade)
	h_qua.add_child(_b_qualidade)
	# Dicas na batalha (v20): liga/desliga as dicas contextuais
	# das primeiras partidas.
	var h_dicas := HBoxContainer.new()
	h_dicas.alignment = BoxContainer.ALIGNMENT_CENTER
	h_dicas.add_theme_constant_override("separation", 12)
	conteudo.add_child(h_dicas)
	var l_dicas := Label.new()
	l_dicas.text = "Dicas nas primeiras batalhas"
	l_dicas.custom_minimum_size = Vector2(280, 0)
	l_dicas.add_theme_font_size_override("font_size", 17)
	h_dicas.add_child(l_dicas)
	var b_dicas := Button.new()
	b_dicas.name = "BotaoDicas"
	b_dicas.custom_minimum_size = Vector2(150, 30)
	b_dicas.add_theme_font_size_override("font_size", 17)
	b_dicas.text = "LIGADAS" if Jogo.dicas_batalha else "DESLIGADAS"
	b_dicas.pressed.connect(_ao_dicas.bind(b_dicas))
	h_dicas.add_child(b_dicas)
	var nota := Label.new()
	nota.text = "Baixa: sem partículas do clima, sem sombras e menos decorações."
	nota.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nota.add_theme_font_size_override("font_size", 13)
	nota.add_theme_color_override("font_color", EstiloVisual.COR_TEXTO_SEC)
	conteudo.add_child(nota)
	var centro_botao := CenterContainer.new()
	v.add_child(centro_botao)
	var botoes := HBoxContainer.new()
	botoes.alignment = BoxContainer.ALIGNMENT_CENTER
	botoes.add_theme_constant_override("separation", 16)
	centro_botao.add_child(botoes)
	var b_reset := Button.new()
	b_reset.name = "BotaoRestaurarPadrao"
	b_reset.text = "RESTAURAR PADRÃO"
	EstiloVisual.aplicar_icone(b_reset, "opcoes", 20)
	b_reset.custom_minimum_size = Vector2(230, 46)
	EstiloVisual.aplicar_variante(b_reset, "perigo")
	b_reset.add_theme_font_size_override("font_size", 17)
	b_reset.pressed.connect(_ao_restaurar)
	botoes.add_child(b_reset)
	var b_voltar := Button.new()
	b_voltar.name = "BotaoVoltar"
	b_voltar.text = "VOLTAR"
	EstiloVisual.aplicar_icone(b_voltar, "voltar", 22)
	b_voltar.custom_minimum_size = Vector2(230, 46)
	b_voltar.add_theme_font_size_override("font_size", 17)
	b_voltar.pressed.connect(_ao_voltar)
	botoes.add_child(b_voltar)

func _ao_clicar_tecla(acao: String) -> void:
	_capturando = acao
	var b := _botoes_teclas[acao] as Button
	b.text = "Aperte uma tecla…"
	EstiloVisual.aplicar_variante(b, "dourado")

func _unhandled_key_input(evento: InputEvent) -> void:
	if _capturando == "":
		return
	if evento is InputEventKey and evento.pressed and not evento.echo:
		var tecla := evento as InputEventKey
		# Escape cancela a captura sem mudar nada.
		if tecla.keycode == KEY_ESCAPE:
			_capturando = ""
			_atualizar_botoes_teclas()
			return
		# Não deixa duas ações com a mesma tecla: definir_tecla_p1
		# troca as duas; tecla reservada (P2, pausa, ESC) é recusada.
		if not Jogo.definir_tecla_p1(_capturando, int(tecla.keycode)):
			_capturando = ""
			_atualizar_botoes_teclas()
			Sons.tocar("erro")
			accept_event()
			return
		Jogo.salvar_config()
		_capturando = ""
		_atualizar_botoes_teclas()
		Sons.tocar("clique")
		accept_event()

func _atualizar_botoes_teclas() -> void:
	for acao in _botoes_teclas.keys():
		var b := _botoes_teclas[acao] as Button
		b.text = Jogo.tecla_nome_p1(acao)
		EstiloVisual.aplicar_variante(b, "secundario")

func _ao_volume_musica(v: float) -> void:
	Jogo.volume_musica = v / 100.0
	Sons.aplicar_volumes()
	Jogo.salvar_config()

func _ao_volume_efeitos(v: float) -> void:
	Jogo.volume_efeitos = v / 100.0
	Sons.aplicar_volumes()
	Jogo.salvar_config()

func _ao_qualidade(idx: int) -> void:
	# Qualidade gráfica (v20: Alta/Média/Baixa, como o sistema).
	# "idx" é o ÍNDICE do item: 0 = Alta, 1 = Média, 2 = Baixa.
	Jogo.qualidade = 2 - idx
	Jogo.aplicar_qualidade()
	Jogo.salvar_config()

func _ao_dicas(botao: Button) -> void:
	Jogo.dicas_batalha = not Jogo.dicas_batalha
	botao.text = "LIGADAS" if Jogo.dicas_batalha else "DESLIGADAS"
	Jogo.salvar_config()
	Sons.tocar("clique")

func _ao_restaurar() -> void:
	Jogo.restaurar_controles()
	_atualizar_botoes_teclas()
	Sons.tocar("clique")

func _ao_voltar() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://menu.tscn")
