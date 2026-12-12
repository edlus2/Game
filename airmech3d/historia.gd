extends Control
const EstiloVisual := preload("res://estilo_visual.gd")
## Tela de história da campanha (v7; apresentação mais rica na
## v22): diálogos antes de cada mapa, dos capítulos das Missões
## da História e o final ao vencer o Mapa 9. Retratos desenhados
## por código (sem imagens), fala com efeito de máquina de
## escrever (clique completa a fala, outro clique avança), placa
## com o nome de quem fala, retrato de quem fala em destaque e
## contador de falas. Botão PULAR sempre visível. A Batalha
## Rápida e o Sobrevivência não passam por aqui.

var _falas: Array = []
var _indice := 0
var _rotulo_fala: Label
var _rotulo_quem: Label # Placa com o nome de quem fala (v22).
var _rotulo_progresso: Label # "Fala 2 de 5" (v22).
var _retrato_azul: Control
var _retrato_vermelha: Control
var _moldura_azul: PanelContainer
var _moldura_vermelha: PanelContainer
var _botao_proximo: Button
# Máquina de escrever (v22): caracteres visíveis da fala atual.
var _texto_completo := ""
var _caracteres_visiveis := 0.0
var _digitando := false

func _ready() -> void:
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var fundo := EstiloVisual.criar_fundo()
	add_child(fundo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(760, 0)
	v.add_theme_constant_override("separation", 18)
	centro.add_child(v)
	var titulo := EstiloVisual.titulo_tela("", 32)
	titulo.name = "TituloHistoria"
	v.add_child(titulo)
	v.add_child(EstiloVisual.linha_decorativa(460.0))
	if Jogo.historia_modo == "final":
		titulo.text = "A GUERRA ACABOU"
		_falas = Dados.historia_final()
	elif Jogo.historia_modo == "missao_antes" or Jogo.historia_modo == "missao_depois":
		# Missões da História (v12): diálogo do capítulo, antes ou
		# depois da batalha.
		var info := Jogo.missao_info(Jogo.missao_capitulo)
		titulo.text = "CAPÍTULO %d — %s" % [Jogo.missao_capitulo, String(info.get("nome", "")).to_upper()]
		_falas = Dados.historia_missao(Jogo.missao_capitulo, "antes" if Jogo.historia_modo == "missao_antes" else "depois")
	else:
		titulo.text = "A HISTÓRIA CONTINUA"
		_falas = Dados.historia_mapa(Jogo.historia_mapa)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 24)
	v.add_child(h)
	_retrato_azul = _criar_retrato(Color(0.25, 0.55, 1.0), Color(0.85, 0.9, 1.0), "AZUL")
	_retrato_vermelha = _criar_retrato(Color(0.85, 0.2, 0.15), Color(1.0, 0.85, 0.8), "VERMELHA")
	# Moldura de cartão em volta de cada retrato (v18); na v22 a
	# moldura de quem fala cresce um pouco (presença em cena).
	_moldura_azul = PanelContainer.new()
	EstiloVisual.aplicar_cartao(_moldura_azul)
	_moldura_azul.add_child(_retrato_azul)
	h.add_child(_moldura_azul)
	_moldura_vermelha = PanelContainer.new()
	EstiloVisual.aplicar_cartao(_moldura_vermelha)
	_moldura_vermelha.add_child(_retrato_vermelha)
	h.add_child(_moldura_vermelha)
	# Placa com o nome de quem fala (v22), colorida pelo exército.
	_rotulo_quem = Label.new()
	_rotulo_quem.name = "QuemFalaHistoriaV22"
	_rotulo_quem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rotulo_quem.add_theme_font_override("font", EstiloVisual.fonte_espacada(2))
	_rotulo_quem.add_theme_font_size_override("font_size", 19)
	v.add_child(_rotulo_quem)
	# Balão de fala em painel (v18).
	var balao := PanelContainer.new()
	balao.custom_minimum_size = Vector2(0, 96)
	EstiloVisual.aplicar_moldura(balao)
	v.add_child(balao)
	_rotulo_fala = Label.new()
	_rotulo_fala.name = "FalaHistoria"
	_rotulo_fala.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rotulo_fala.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rotulo_fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rotulo_fala.add_theme_font_size_override("font_size", 22)
	balao.add_child(_rotulo_fala)
	# Contador de falas (v22): o jogador sabe quanto falta.
	_rotulo_progresso = Label.new()
	_rotulo_progresso.name = "ProgressoHistoriaV22"
	_rotulo_progresso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rotulo_progresso.add_theme_font_size_override("font_size", 14)
	_rotulo_progresso.add_theme_color_override("font_color", EstiloVisual.COR_TEXTO_SEC)
	v.add_child(_rotulo_progresso)
	var botoes := HBoxContainer.new()
	botoes.alignment = BoxContainer.ALIGNMENT_CENTER
	botoes.add_theme_constant_override("separation", 20)
	v.add_child(botoes)
	_botao_proximo = Button.new()
	_botao_proximo.name = "BotaoProximo"
	_botao_proximo.text = "CONTINUAR ▸"
	EstiloVisual.aplicar_icone(_botao_proximo, "avancar", 20)
	_botao_proximo.custom_minimum_size = Vector2(220, 52)
	EstiloVisual.aplicar_variante(_botao_proximo, "primario")
	_botao_proximo.add_theme_font_size_override("font_size", 20)
	_botao_proximo.pressed.connect(_ao_proximo)
	botoes.add_child(_botao_proximo)
	var b_pular := Button.new()
	b_pular.name = "BotaoPular"
	b_pular.text = "PULAR"
	EstiloVisual.aplicar_icone(b_pular, "avancar", 18)
	b_pular.custom_minimum_size = Vector2(220, 52)
	b_pular.add_theme_font_size_override("font_size", 20)
	b_pular.pressed.connect(_ao_pular)
	botoes.add_child(b_pular)
	_mostrar_fala(0)

## Retrato por código: círculo de fundo (cor do exército), elmo
## desenhado com polígono (azul: crista; vermelha: chifres), rosto
## e boca — sem nenhuma imagem externa.
func _criar_retrato(cor_exercito: Color, cor_pele: Color, quem: String) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(120, 140)
	var fundo := ColorRect.new()
	fundo.color = cor_exercito
	fundo.size = Vector2(120, 140)
	c.add_child(fundo)
	var rosto := ColorRect.new()
	rosto.color = cor_pele
	rosto.position = Vector2(35, 45)
	rosto.size = Vector2(50, 55)
	c.add_child(rosto)
	var elmo := Polygon2D.new()
	if quem == "AZUL":
		elmo.polygon = PackedVector2Array([Vector2(25, 50), Vector2(95, 50), Vector2(60, 5)])
		elmo.color = Color(0.15, 0.35, 0.7)
	else:
		elmo.polygon = PackedVector2Array([Vector2(25, 55), Vector2(95, 55), Vector2(60, 15)])
		elmo.color = Color(0.5, 0.1, 0.1)
	c.add_child(elmo)
	if quem == "VERMELHA":
		for lado in [-1.0, 1.0]:
			var chifre := Polygon2D.new()
			var bx: float = 60.0 + float(lado) * 38.0
			chifre.polygon = PackedVector2Array([Vector2(bx - float(lado) * 8, 45), Vector2(bx + float(lado) * 22, 10), Vector2(bx + float(lado) * 6, 55)])
			chifre.color = Color(0.95, 0.85, 0.6)
			c.add_child(chifre)
	var olho_e := ColorRect.new()
	olho_e.color = Color(0.1, 0.1, 0.1)
	olho_e.position = Vector2(45, 65)
	olho_e.size = Vector2(8, 8)
	c.add_child(olho_e)
	var olho_d := ColorRect.new()
	olho_d.color = Color(0.1, 0.1, 0.1)
	olho_d.position = Vector2(67, 65)
	olho_d.size = Vector2(8, 8)
	c.add_child(olho_d)
	var boca := ColorRect.new()
	boca.name = "BocaRetrato"
	boca.color = Color(0.1, 0.1, 0.1)
	boca.position = Vector2(50, 85)
	boca.size = Vector2(20, 4)
	c.add_child(boca)
	var nome := Label.new()
	nome.text = "GENERAL" if quem == "VERMELHA" else "COMANDANTE"
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nome.position = Vector2(0, 118)
	nome.size = Vector2(120, 20)
	nome.add_theme_font_size_override("font_size", 13)
	c.add_child(nome)
	return c

func _mostrar_fala(i: int) -> void:
	_indice = i
	if _falas.is_empty():
		_rotulo_fala.text = ""
		_rotulo_quem.text = ""
		_rotulo_progresso.text = ""
		return
	var f: Dictionary = _falas[i]
	var quem := String(f["quem"])
	_rotulo_quem.text = quem.to_upper()
	_rotulo_quem.add_theme_color_override("font_color", Color(0.45, 0.75, 1.0) if quem == "Comandante Azul" else Color(1.0, 0.50, 0.42))
	_texto_completo = "“%s”" % String(f["texto"])
	_caracteres_visiveis = 0.0
	_digitando = true
	_rotulo_fala.text = ""
	_rotulo_progresso.text = "Fala %d de %d" % [i + 1, _falas.size()]
	# Quem fala fica em destaque: retrato cheio e moldura maior;
	# quem escuta apaga um pouco (v22).
	var azul_fala := quem == "Comandante Azul"
	_retrato_azul.modulate = Color(1, 1, 1, 1) if azul_fala else Color(1, 1, 1, 0.35)
	_retrato_vermelha.modulate = Color(1, 1, 1, 1) if not azul_fala else Color(1, 1, 1, 0.35)
	_moldura_azul.scale = Vector2(1.08, 1.08) if azul_fala else Vector2.ONE
	_moldura_vermelha.scale = Vector2.ONE if azul_fala else Vector2(1.08, 1.08)
	_botao_proximo.text = "VER RESULTADO ▸" if ((Jogo.historia_modo == "final" or Jogo.historia_modo == "missao_depois") and i >= _falas.size() - 1) else ("COMEÇAR A BATALHA ▸" if i >= _falas.size() - 1 else "CONTINUAR ▸")

## Máquina de escrever (v22): revela a fala aos poucos; a boca do
## retrato de quem fala abre e fecha enquanto digita.
func _process(delta: float) -> void:
	if not _digitando:
		return
	_caracteres_visiveis += delta * 55.0
	var n := mini(int(_caracteres_visiveis), _texto_completo.length())
	_rotulo_fala.text = _texto_completo.left(n)
	var boca_aberta := int(_caracteres_visiveis / 3.0) % 2 == 0
	_ajustar_boca(_retrato_azul, boca_aberta and _rotulo_quem.text == "COMANDANTE AZUL")
	_ajustar_boca(_retrato_vermelha, boca_aberta and _rotulo_quem.text == "GENERAL VERMELHA")
	if n >= _texto_completo.length():
		_digitando = false
		_ajustar_boca(_retrato_azul, false)
		_ajustar_boca(_retrato_vermelha, false)

func _ajustar_boca(retrato: Control, aberta: bool) -> void:
	var boca := retrato.get_node_or_null("BocaRetrato") as ColorRect
	if boca != null:
		boca.size.y = 10.0 if aberta else 4.0

func _ao_proximo() -> void:
	Sons.tocar("clique")
	# Primeiro clique completa a fala; o próximo avança (v22).
	if _digitando:
		_digitando = false
		_rotulo_fala.text = _texto_completo
		_ajustar_boca(_retrato_azul, false)
		_ajustar_boca(_retrato_vermelha, false)
		return
	if _indice + 1 < _falas.size():
		_mostrar_fala(_indice + 1)
	else:
		_avancar()

func _ao_pular() -> void:
	Sons.tocar("clique")
	_avancar()

func _avancar() -> void:
	if Jogo.historia_modo == "final" or Jogo.historia_modo == "missao_depois":
		get_tree().change_scene_to_file("res://fim.tscn")
	else:
		get_tree().change_scene_to_file("res://batalha.tscn")
