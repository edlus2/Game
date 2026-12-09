extends Control
## Tela MAPA-MÚNDI do SOMBRIO (v3, imagem limpa): mostra o mapa inteiro.
## A imagem pintada fica em res://img/mapa_mundi.png (PNG que o Edlu copia
## para o repo) e é LIMPA: sem texto, rótulo, título, missão, bússola ou UI
## embutidos. TODAS as informações vêm do código: título e missão numa
## faixa própria no topo (sobre o céu vazio da imagem), nomes dos lugares
## em placas pequenas sob um marcador dourado em cada ponto, e botões em
## painel próprio embaixo. Nada do código cobre rótulo da imagem, porque
## não há rótulo nenhum nela. Sem o PNG, o mapa é desenhado por código.
## IMPORTANTE: o mapa-múndi é só o mapa geral — cada ponto é uma cidade ou
## vilarejo com MAPA SEPARADO. Clicar num ponto entra naquela área
## (exploracao.gd, que já tem as 3 áreas). A Cripta só abre depois de
## visitar a Floresta, para não pular direto para o chefe.

const CAMINHO_IMG := "res://img/mapa_mundi.png"
const DIR_BOTOES := "res://img/botoes/"
# Imagens dos botões (PNG com fundo transparente, pergaminho/pedra com
# borda dourada, no estilo do mapa pintado). O Edlu copia os PNGs para
# sombrio/img/botoes/ (ZIP botoes-mapa.zip). Sem os PNGs, os botões usam
# o estilo desenhado por código de Estilo.botao (fallback) — o jogo
# nunca depende só das imagens.
const ARQ_BOTOES := ["placa_normal.png", "placa_hover.png", "placa_bloqueada.png",
	"botao_normal.png", "botao_hover.png", "botao_pressed.png",
	"pino_normal.png", "pino_hover.png", "pino_bloqueado.png"]

# Posições fracionárias medidas na imagem LIMPA (1920x1280):
# vila = casinhas na falésia à esquerda; floresta = ruínas de pedra no
# centro; cripta = entrada da caverna com cristais azuis à direita.
const PONTOS := [
	{"id": "vilarejo", "texto": "VILA DO VALE CINZENTO", "ax": 0.13, "ay": 0.44, "spawn": Vector2(576, 420)},
	{"id": "floresta", "texto": "FLORESTA DO SUSSURRO", "ax": 0.56, "ay": 0.50, "spawn": Vector2(80, 345)},
	{"id": "masmorra", "texto": "CRIPTA DAS BRASAS FRIAS", "ax": 0.85, "ay": 0.56, "spawn": Vector2(576, 560)},
]

var E
var S
var tem_textura := false
var tem_botoes := false
var tex_botoes := {}
var botoes := {}
var pins := {}

func _ready() -> void:
	E = get_node_or_null("/root/Estado")
	S = get_node_or_null("/root/Sons")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	tem_textura = FileAccess.file_exists(CAMINHO_IMG)
	if tem_textura:
		var tex := load(CAMINHO_IMG) as Texture2D
		if tex != null:
			var tr := TextureRect.new()
			tr.texture = tex
			tr.set_anchors_preset(Control.PRESET_FULL_RECT)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_SCALE
			add_child(tr)
		else:
			tem_textura = false

	# Imagens dos botões: carrega todas se existirem; se faltar alguma,
	# tem_botoes fica falso e os botões usam o estilo por código.
	tem_botoes = true
	for nome in ARQ_BOTOES:
		var caminho: String = DIR_BOTOES + str(nome)
		if not FileAccess.file_exists(caminho):
			tem_botoes = false
			break
		var t := load(caminho) as Texture2D
		if t == null:
			tem_botoes = false
			break
		tex_botoes[nome] = t

	# Faixa superior própria, só do código, sobre o céu vazio da imagem:
	# título e missão. Não cobre nenhum lugar do mapa.
	var faixa := Estilo.painel()
	faixa.set_anchors_preset(Control.PRESET_TOP_WIDE)
	faixa.offset_bottom = 88
	add_child(faixa)
	var caixa := VBoxContainer.new()
	caixa.set_anchors_preset(Control.PRESET_FULL_RECT)
	caixa.alignment = BoxContainer.ALIGNMENT_CENTER
	faixa.add_child(caixa)
	var titulo := Estilo.rotulo("MAPA DO MUNDO — REINO DE SOMBRIO", 30, Estilo.DOURADO)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caixa.add_child(titulo)
	var missao := "★ MISSÃO: Desvendar o segredo da Cripta das Brasas Frias  •  Região: Vale Sombrio  •  Nível de ameaça: III"
	if E != null and E.chefe_vencido:
		missao = "★ MISSÃO CUMPRIDA: O Senhor das Brumas foi derrotado!  •  Região: Vale Sombrio  •  Nível de ameaça: I"
	var lab_missao := Estilo.rotulo(missao, 16, Estilo.DOURADO)
	lab_missao.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caixa.add_child(lab_missao)

	for p in PONTOS:
		_criar_ponto(p)
	_criar_marcadores()

	var barra := HBoxContainer.new()
	barra.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	barra.offset_left = -360
	barra.offset_right = 360
	barra.offset_top = -84
	barra.offset_bottom = -24
	barra.alignment = BoxContainer.ALIGNMENT_CENTER
	barra.add_theme_constant_override("separation", 16)
	add_child(barra)
	var b_jogo := Estilo.botao("VOLTAR AO JOGO", 22)
	_aplicar_estilo_botao_largo(b_jogo)
	b_jogo.pressed.connect(_ao_jogo)
	barra.add_child(b_jogo)
	var b_menu := Estilo.botao("VOLTAR AO MENU", 22)
	_aplicar_estilo_botao_largo(b_menu)
	b_menu.pressed.connect(_ao_menu)
	barra.add_child(b_menu)

	resized.connect(queue_redraw)

func _sb_tex(tex: Texture2D, margem := 16) -> StyleBoxTexture:
	# StyleBox com a imagem do botão: a textura estica para o tamanho do
	# botão, por isso as imagens têm o tamanho exato do botão (placa
	# 280x48, botão largo 360x64) para não deformar.
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.content_margin_left = margem
	sb.content_margin_right = margem
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb

func _aplicar_estilo_placa(b: Button, bloqueado: bool) -> void:
	# Placa de pergaminho com borda dourada. O texto tem que ser MARROM
	# ESCURO: sobre o pergaminho claro, o texto creme do estilo padrão
	# some. Sem as imagens, mantém o estilo escuro por código.
	if not tem_botoes:
		return
	var cor_texto := Color(0.16, 0.12, 0.07)
	b.add_theme_color_override("font_color", cor_texto)
	b.add_theme_color_override("font_hover_color", Color(0.10, 0.07, 0.03))
	b.add_theme_color_override("font_pressed_color", Color(0.35, 0.22, 0.05))
	b.add_theme_color_override("font_disabled_color", Color(0.42, 0.40, 0.34))
	if bloqueado:
		b.add_theme_stylebox_override("normal", _sb_tex(tex_botoes["placa_bloqueada.png"]))
		b.add_theme_stylebox_override("hover", _sb_tex(tex_botoes["placa_bloqueada.png"]))
		b.add_theme_stylebox_override("pressed", _sb_tex(tex_botoes["placa_bloqueada.png"]))
		b.add_theme_stylebox_override("disabled", _sb_tex(tex_botoes["placa_bloqueada.png"]))
	else:
		b.add_theme_stylebox_override("normal", _sb_tex(tex_botoes["placa_normal.png"]))
		b.add_theme_stylebox_override("hover", _sb_tex(tex_botoes["placa_hover.png"]))
		b.add_theme_stylebox_override("pressed", _sb_tex(tex_botoes["placa_hover.png"]))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

func _aplicar_estilo_botao_largo(b: Button) -> void:
	# Botão largo de pergaminho (VOLTAR AO JOGO / VOLTAR AO MENU).
	if not tem_botoes:
		return
	b.custom_minimum_size = Vector2(360, 64)
	b.add_theme_color_override("font_color", Color(0.16, 0.12, 0.07))
	b.add_theme_color_override("font_hover_color", Color(0.10, 0.07, 0.03))
	b.add_theme_color_override("font_pressed_color", Color(0.35, 0.22, 0.05))
	b.add_theme_stylebox_override("normal", _sb_tex(tex_botoes["botao_normal.png"]))
	b.add_theme_stylebox_override("hover", _sb_tex(tex_botoes["botao_hover.png"]))
	b.add_theme_stylebox_override("pressed", _sb_tex(tex_botoes["botao_pressed.png"]))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

func _ao_hover_ponto(p: Dictionary, dentro: bool) -> void:
	# O pino dourado brilha quando o mouse está sobre a placa do lugar:
	# troca a imagem do pino para a versão com brilho (hover).
	var pin: Control = pins.get(p["id"]) as Control
	if pin == null or not (pin is TextureRect):
		return
	if not tem_botoes:
		return
	if _desbloqueado(p["id"]):
		pin.texture = tex_botoes["pino_hover.png"] if dentro else tex_botoes["pino_normal.png"]

func _ponto_px(p: Dictionary) -> Vector2:
	return Vector2(float(p["ax"]) * size.x, float(p["ay"]) * size.y)

func _desbloqueado(id: String) -> bool:
	if id == "masmorra":
		return E == null or "floresta" in E.areas_visitadas
	return true

func _criar_ponto(p: Dictionary) -> void:
	# Pino/medalha dourado no ponto exato do lugar, por cima da imagem.
	# Com as imagens: TextureRect com o pino desenhado (diamante dourado
	# com gema azul); sem elas, o "◆" de texto de antes (fallback).
	var pin: Control
	if tem_botoes:
		var tr := TextureRect.new()
		tr.texture = tex_botoes["pino_bloqueado.png"] if not _desbloqueado(p["id"]) else tex_botoes["pino_normal.png"]
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pin = tr
	else:
		var lab := Estilo.rotulo("◆", 26, Estilo.DOURADO)
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lab.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
		lab.add_theme_constant_override("shadow_offset_x", 2)
		lab.add_theme_constant_override("shadow_offset_y", 2)
		pin = lab
	pin.anchor_left = float(p["ax"])
	pin.anchor_right = float(p["ax"])
	pin.anchor_top = float(p["ay"])
	pin.anchor_bottom = float(p["ay"])
	pin.offset_left = -20
	pin.offset_right = 20
	pin.offset_top = -22
	pin.offset_bottom = 22
	add_child(pin)
	pins[p["id"]] = pin
	# Placa pequena com o nome, logo ABAIXO do marcador dourado do ponto.
	# Na imagem limpa não há texto nenhum, então nada é duplicado nem
	# coberto: o nome existe uma única vez, e é o do código. Com as
	# imagens, a placa é de pergaminho com borda dourada; sem elas, o
	# botão escuro por código de antes.
	var b := Estilo.botao(p["texto"], 15)
	b.custom_minimum_size = Vector2(280, 48)
	var bloqueado := not _desbloqueado(p["id"])
	if bloqueado:
		# Placa da Cripta bloqueada: texto mais comprido, fonte menor
		# para caber sem cortar na borda da tela.
		b.text = p["texto"] + " (bloqueada)"
		b.add_theme_font_size_override("font_size", 13)
		b.disabled = true
		if not tem_botoes:
			b.add_theme_color_override("font_disabled_color", Color(0.78, 0.74, 0.66))
			var des := StyleBoxFlat.new()
			des.bg_color = Color(0.07, 0.08, 0.14, 0.95)
			des.border_color = Estilo.DOURADO_ESCURO
			des.set_border_width_all(2)
			des.set_corner_radius_all(6)
			des.content_margin_left = 16
			des.content_margin_right = 16
			b.add_theme_stylebox_override("disabled", des)
	_aplicar_estilo_placa(b, bloqueado)
	b.anchor_left = float(p["ax"])
	b.anchor_right = float(p["ax"])
	b.anchor_top = float(p["ay"])
	b.anchor_bottom = float(p["ay"])
	b.offset_left = -140
	b.offset_right = 140
	b.offset_top = 30
	b.offset_bottom = 78
	b.pressed.connect(_ao_ponto.bind(p))
	b.mouse_entered.connect(_ao_hover_ponto.bind(p, true))
	b.mouse_exited.connect(_ao_hover_ponto.bind(p, false))
	add_child(b)
	botoes[p["id"]] = b

func _placa_marcador(texto: String, cor: Color, p: Dictionary, topo: float) -> void:
	# Rótulo com fundo escuro próprio, para ser legível por cima da
	# paisagem pintada (texto solto some no meio das casas/árvores).
	var placa := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.11, 0.88)
	sb.border_color = Estilo.DOURADO_ESCURO
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	placa.add_theme_stylebox_override("panel", sb)
	placa.anchor_left = float(p["ax"])
	placa.anchor_right = float(p["ax"])
	placa.anchor_top = float(p["ay"])
	placa.anchor_bottom = float(p["ay"])
	placa.offset_left = -110
	placa.offset_right = 110
	placa.offset_top = topo
	placa.offset_bottom = topo + 28
	var lab := Estilo.rotulo(texto, 15, cor)
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	placa.add_child(lab)
	add_child(placa)

func _criar_marcadores() -> void:
	if E == null:
		return
	var atual: String = E.area_atual
	for p in PONTOS:
		if p["id"] == atual:
			_placa_marcador("VOCÊ ESTÁ AQUI", Estilo.VERDE, p, -62.0)
	if not E.chefe_vencido:
		for p in PONTOS:
			if p["id"] == "masmorra":
				var topo := -58.0
				if atual == "masmorra":
					topo = -92.0
				_placa_marcador("★ MISSÃO", Estilo.DOURADO, p, topo)

func _ao_ponto(p: Dictionary) -> void:
	if S != null:
		S.tocar("clique")
	if E != null:
		E.area_atual = p["id"]
		E.pos_antes_luta = p["spawn"]
	get_tree().change_scene_to_file("res://exploracao.tscn")

func _ao_jogo() -> void:
	if S != null:
		S.tocar("clique")
	get_tree().change_scene_to_file("res://exploracao.tscn")

func _ao_menu() -> void:
	if S != null:
		S.tocar("clique")
	get_tree().change_scene_to_file("res://menu.tscn")

func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 0.0 or h <= 0.0:
		return
	if tem_textura:
		# Imagem limpa: os marcadores dourados são Labels por cima da
		# imagem (criados em _criar_ponto); o _draw() fica atrás do
		# TextureRect e não apareceria aqui.
		return
	# Fallback: só desenha se a imagem pintada não estiver lá.
	# Mar à esquerda, terra à direita.
	draw_rect(Rect2(0, 0, w, h), Color(0.08, 0.10, 0.15))
	draw_rect(Rect2(0, 0, w * 0.26, h), Color(0.10, 0.22, 0.30))
	for i in 6:
		var wy := 90.0 + float(i) * 90.0
		draw_arc(Vector2(w * 0.10, wy), 26, 0, PI, 16, Color(0.55, 0.75, 0.85, 0.35), 2.0)
	draw_rect(Rect2(w * 0.24, 0, w * 0.76, h), Color(0.16, 0.20, 0.13))
	# Montanhas à direita (cripta), ao redor do ponto da cripta.
	for i in 4:
		var mx := w * (0.82 + 0.05 * float(i))
		var my := h * (0.30 + 0.08 * float(i % 2))
		draw_colored_polygon(PackedVector2Array([
			Vector2(mx - 70, h * 0.62), Vector2(mx, my), Vector2(mx + 70, h * 0.62)]),
			Color(0.22, 0.22, 0.26))
		draw_colored_polygon(PackedVector2Array([
			Vector2(mx - 18, my + 26), Vector2(mx, my), Vector2(mx + 18, my + 26)]),
			Color(0.85, 0.88, 0.92, 0.8))
	# Floresta no centro, ao redor do ponto da floresta.
	for i in 14:
		var fx := w * (0.48 + 0.02 * float(i % 5))
		var fy := h * (0.38 + 0.06 * float(i / 5))
		draw_circle(Vector2(fx, fy), 22, Color(0.08, 0.16, 0.09))
		draw_circle(Vector2(fx - 6, fy - 8), 12, Color(0.12, 0.22, 0.12))
	# Vila à esquerda: casinhas acima do ponto (sem encostar no marcador
	# "VOCÊ ESTÁ AQUI" nem na placa do ponto).
	var v := _ponto_px(PONTOS[0])
	for k in 3:
		var hx := v.x - 50.0 + float(k) * 50.0
		draw_rect(Rect2(hx, v.y - 118, 36, 30), Color(0.35, 0.28, 0.20))
		draw_colored_polygon(PackedVector2Array([
			Vector2(hx - 4, v.y - 88), Vector2(hx + 18, v.y - 110), Vector2(hx + 40, v.y - 88)]),
			Color(0.20, 0.16, 0.22))
	# Caminho pontilhado ligando os três pontos.
	var pts := [_ponto_px(PONTOS[0]), _ponto_px(PONTOS[1]), _ponto_px(PONTOS[2])]
	for seg in 2:
		var a: Vector2 = pts[seg]
		var b: Vector2 = pts[seg + 1]
		for k in 12:
			draw_circle(a.lerp(b, float(k) / 12.0), 4, Color(0.85, 0.68, 0.32, 0.8))
	# Bússola no canto inferior direito.
	var fonte := ThemeDB.fallback_font
	var cc := Vector2(w - 70, h - 70)
	draw_arc(cc, 34, 0, TAU, 32, Estilo.DOURADO, 2.0)
	draw_string(fonte, cc + Vector2(-7, -40), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Estilo.TEXTO)
	draw_colored_polygon(PackedVector2Array([
		cc + Vector2(0, -24), cc + Vector2(-8, 10), cc + Vector2(8, 10)]),
		Estilo.DOURADO)
