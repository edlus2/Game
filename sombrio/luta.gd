extends Control
## Luta por turnos em vista lateral: atacar, golpe rúnico, defender,
## poção e PARRY no tempo certo (ESPAÇO ou botão) durante o aviso do inimigo.

var E
var S
var tipo := "lobo"
var id_instancia := ""
var eh_chefe := false
var ini_hp := 30
var ini_hp_max := 30
var ini_ataque := 6
var ini_nome := "Inimigo"
var estado_turno := "menu"
var defendendo := false
var parry_ok := false
var parry_acertado := false
var pesado := false
var tempo := 0.0
var ultimo_ator := ""

var heroi_draw: Control
var inimigo_draw: Control
var hud_ini_hp: ProgressBar
var hud_hp: ProgressBar
var hud_mp: ProgressBar
var lab_ini: Label
var lab_hp: Label
var lab_mp: Label
var lab_log: Label
var lab_aviso: Label
var b_atacar: Button
var b_runico: Button
var b_defender: Button
var b_pocao: Button
var b_parry: Button
var tem_arena := false
var arena_arquivo := ""
var tem_chefe_sprite := false
var chefe_sprite_arquivo := ""
var chefe_tex: TextureRect = null
var chefe_base_pos := Vector2.ZERO
var tem_kael_sprite := false
var kael_sprite_arquivo := ""
var kael_tex: TextureRect = null
var kael_base_pos := Vector2.ZERO
var efeitos_heroi: Control = null
var tem_inimigo_sprite := false
var inimigo_sprite_arquivo := ""
var inimigo_tex: TextureRect = null
var inimigo_base_pos := Vector2.ZERO

# Sprites pintados dos 4 inimigos comuns (PNG com fundo transparente,
# gerados e recortados; sem texto). Ordem por inimigo: tenta .png
# primeiro (é como o Edlu vai copiar do ZIP), depois .jpeg; sem nenhum,
# cai para a pixel art do inimigo desenhada por código (fallback) — o
# jogo nunca depende só do PNG. A luta do chefe não muda (usa o sprite
# do Senhor das Brumas). Tamanhos de exibição por tipo: os altos
# (morto, cultista) ficam 200×428 como o Kael; os largos (lobo, aranha)
# ficam 320 de largura, com os pés alinhados no mesmo chão.
const INIMIGO_ARQUIVO := {
	"lobo": "lobo_sombrio", "morto": "morto_vivo",
	"aranha": "aranha_da_bruma", "cultista": "cultista_cinzento",
}
const INIMIGO_TAMANHO := {
	"lobo": Vector2(320, 160), "morto": Vector2(200, 428),
	"aranha": Vector2(320, 213), "cultista": Vector2(200, 428),
}
const INIMIGO_POS := {
	"lobo": Vector2(700, 400), "morto": Vector2(760, 140),
	"aranha": Vector2(700, 350), "cultista": Vector2(760, 140),
}

func _carregar_inimigo_sprite() -> Texture2D:
	if not INIMIGO_ARQUIVO.has(tipo):
		inimigo_sprite_arquivo = ""
		return null
	for caminho in ["res://img/%s.png" % INIMIGO_ARQUIVO[tipo], "res://img/%s.jpeg" % INIMIGO_ARQUIVO[tipo]]:
		if FileAccess.file_exists(caminho):
			var tex := load(caminho) as Texture2D
			if tex != null:
				inimigo_sprite_arquivo = caminho
				return tex
	inimigo_sprite_arquivo = ""
	return null

# Sprite pintado do Kael (PNG com fundo transparente, gerado e
# recortado; sem texto). Ordem: tenta .png primeiro (é como o Edlu
# vai copiar do ZIP), depois .jpeg; sem nenhum, cai para a pixel art
# do Kael desenhada por código (fallback) — o jogo nunca depende só
# do PNG. O sprite de exploração no mapa continua em pixel art.
const KAEL_PNG := "res://img/kael.png"
const KAEL_JPEG := "res://img/kael.jpeg"

func _carregar_kael_sprite() -> Texture2D:
	for caminho in [KAEL_PNG, KAEL_JPEG]:
		if FileAccess.file_exists(caminho):
			var tex := load(caminho) as Texture2D
			if tex != null:
				kael_sprite_arquivo = caminho
				return tex
	kael_sprite_arquivo = ""
	return null

# Sprite pintado do Senhor das Brumas (PNG com fundo transparente,
# gerado e recortado; sem texto). Ordem: tenta .png primeiro (é como
# o Edlu vai copiar do ZIP), depois .jpeg; sem nenhum, cai para a
# pixel art do chefe desenhada por código (fallback) — o jogo nunca
# depende só do PNG.
const CHEFE_PNG := "res://img/senhor_das_brumas.png"
const CHEFE_JPEG := "res://img/senhor_das_brumas.jpeg"

func _carregar_chefe_sprite() -> Texture2D:
	for caminho in [CHEFE_PNG, CHEFE_JPEG]:
		if FileAccess.file_exists(caminho):
			var tex := load(caminho) as Texture2D
			if tex != null:
				chefe_sprite_arquivo = caminho
				return tex
	chefe_sprite_arquivo = ""
	return null

# Arena pintada da luta do CHEFE (imagem LIMPA: sem texto, UI ou
# personagens — tudo vem do código por cima). No repo o arquivo está
# como .jpeg (o WhatsApp converteu o PNG ao enviar); localmente há
# também o .png original. Ordem: tenta .jpeg primeiro (repo), depois
# .png, e se nenhum existir cai para a arena desenhada por código.
const ARENA_JPEG := "res://img/arena_chefe.jpeg"
const ARENA_PNG := "res://img/arena_chefe.png"

func _carregar_arena_chefe() -> Texture2D:
	for caminho in [ARENA_JPEG, ARENA_PNG]:
		if FileAccess.file_exists(caminho):
			var tex := load(caminho) as Texture2D
			if tex != null:
				arena_arquivo = caminho
				return tex
	arena_arquivo = ""
	return null

## Só o círculo de runas sob o chefe, desenhado por cima da imagem da
## arena (o resto da arena pintada já vem na imagem; sem ela, a
## ArenaDraw completa desenha a cripta por código, como antes).
class CirculoRunas extends Control:
	func _draw() -> void:
		var centro_runa := Vector2(size.x * 0.78, size.y - 120)
		draw_arc(centro_runa, 76, 0, TAU, 48, Color(1.0, 0.55, 0.2, 0.55), 3.0)
		draw_arc(centro_runa, 56, 0, TAU, 48, Color(0.85, 0.68, 0.32, 0.5), 2.0)
		for k in 8:
			var ang := TAU * float(k) / 8.0
			draw_circle(centro_runa + Vector2(cos(ang), sin(ang)) * 76, 4, Color(1.0, 0.55, 0.2, 0.8))

class LutadorDraw extends Control:
	var papel := "heroi"
	var tipo_inimigo := "lobo"
	var tempo_anim := 0.0
	var escala := 1.0
	var pose := "normal"
	func _process(delta: float) -> void:
		tempo_anim += delta
		queue_redraw()
	func _draw() -> void:
		var centro := size * 0.5 + Vector2(0, 20)
		if papel == "heroi":
			Desenhos.heroi(self, centro, escala, tempo_anim, pose)
		else:
			Desenhos.inimigo(self, centro, tipo_inimigo, escala, tempo_anim, pose)

## Só os efeitos de pose do herói (arco do golpe, anel do parry),
## sem o sprite em pixel art: quando o Kael pintado está em cena, a
## pixel art some mas o feedback visual do ataque e do parry continua.
## (A pose de defesa não desenha nada aqui — o escudo já está visível
## no próprio sprite pintado.)
class EfeitosHeroi extends Control:
	var pose := "normal"
	var escala := 1.5
	var tempo_anim := 0.0
	func _process(delta: float) -> void:
		tempo_anim += delta
		queue_redraw()
	func _draw() -> void:
		var centro := size * 0.5 + Vector2(0, 20)
		var px := 3.0 * escala
		var tam := PixelArt.tamanho(PixelArt.HEROI_LUTA)
		var origem := Vector2(centro.x - tam.x * px / 2.0, centro.y - tam.y * px / 2.0 + 10.0 * escala)
		if pose == "ataque":
			origem += Vector2(8.0 * escala, 0)
		Desenhos.elipse(self, centro + Vector2(0, 32 * escala), 26 * escala, 7 * escala, Color(0, 0, 0, 0.35))
		if pose == "ataque":
			var centro_arco := origem + Vector2(tam.x * px + 6 * escala, tam.y * px * 0.30)
			draw_arc(centro_arco, 30 * escala, -1.4, 1.1, 14, Color(1, 1, 1, 0.9), 3.5 * escala)
			draw_arc(centro_arco, 20 * escala, -1.2, 0.9, 12, Color(0.75, 0.85, 1.0, 0.7), 2.5 * escala)
		elif pose == "parry":
			var centro_anel := origem + Vector2(tam.x * px / 2.0, tam.y * px / 2.0)
			draw_arc(centro_anel, 58 * escala, 0, TAU, 32, Color(1.0, 0.85, 0.4, 0.9), 4.0 * escala)
			draw_arc(centro_anel, 48 * escala, 0, TAU, 32, Color(1.0, 0.95, 0.6, 0.6), 2.0 * escala)

## Chão da arena desenhado por código: tema de floresta ou de cripta
## conforme a área, com adereços, runas e tochas.
class ArenaDraw extends Control:
	var tema := "floresta"
	var tipo_inimigo := "lobo"
	var tempo_anim := 0.0
	func _process(delta: float) -> void:
		tempo_anim += delta
		queue_redraw()
	func _draw() -> void:
		var w := size.x
		var h := size.y
		var chao_y := h - 170.0
		# Faixa de horizonte atrás dos lutadores.
		draw_rect(Rect2(0, chao_y - 46, w, 46), Color(0.07, 0.07, 0.11, 0.9))
		if tema == "floresta":
			# Silhueta de pinheiros ao fundo.
			for i in 9:
				var x := 40.0 + float(i) * 130.0
				var alt := 60.0 + 26.0 * float(i % 3)
				draw_colored_polygon(PackedVector2Array([
					Vector2(x, chao_y - 46 - alt), Vector2(x - 30, chao_y - 46),
					Vector2(x + 30, chao_y - 46)]), Color(0.05, 0.11, 0.07))
			# Vaga-lumes.
			var rng := RandomNumberGenerator.new()
			rng.seed = 31
			for i in 18:
				var p := Vector2(rng.randf_range(20, w - 20), rng.randf_range(60, chao_y - 60))
				var brilho := 0.3 + 0.3 * sin(tempo_anim * 2.0 + float(i))
				draw_circle(p, 2.2, Color(0.7, 0.95, 0.5, brilho))
		else:
			# Pilares e tochas da cripta ao fundo.
			for x in [90.0, 1060.0]:
				draw_rect(Rect2(x, chao_y - 190, 34, 190), Color(0.16, 0.15, 0.17))
				draw_rect(Rect2(x - 5, chao_y - 200, 44, 12), Color(0.24, 0.22, 0.24))
				var brilho := 0.5 + 0.2 * sin(tempo_anim * 7.0 + x)
				draw_circle(Vector2(x + 17, chao_y - 150), 22, Color(1.0, 0.6, 0.2, 0.12 * brilho))
				draw_circle(Vector2(x + 17, chao_y - 150), 5, Color(1.0, 0.8, 0.35))
		# Chão da arena com textura.
		var base := Color(0.10, 0.13, 0.09) if tema == "floresta" else Color(0.13, 0.12, 0.13)
		draw_rect(Rect2(0, chao_y, w, 170), base)
		for i in 24:
			var hx := float(i) * 48.0
			draw_line(Vector2(hx, chao_y), Vector2(hx, h), Color(0, 0, 0, 0.15), 2.0)
		draw_line(Vector2(0, chao_y + 60), Vector2(w, chao_y + 60), Color(0, 0, 0, 0.15), 2.0)
		# Adereços por inimigo.
		if tipo_inimigo == "lobo" or tipo_inimigo == "aranha":
			for p in [Vector2(90, h - 40), Vector2(1060, h - 60), Vector2(620, h - 30)]:
				PixelArt.desenhar(self, PixelArt.COGUMELO, p, 4.0)
			for p in [Vector2(200, h - 24), Vector2(950, h - 24)]:
				draw_line(p, p + Vector2(0, -14), Color(0.20, 0.38, 0.18), 2.0)
				draw_line(p + Vector2(6, 0), p + Vector2(8, -11), Color(0.20, 0.38, 0.18), 2.0)
		elif tipo_inimigo == "morto":
			PixelArt.desenhar(self, PixelArt.LAPIDE, Vector2(80, h - 90), 4.0)
			PixelArt.desenhar(self, PixelArt.LAPIDE, Vector2(1040, h - 90), 4.0)
			draw_line(Vector2(620, h - 30), Vector2(650, h - 24), Color(0.85, 0.83, 0.75), 2.0)
		elif tipo_inimigo == "cultista":
			# Círculo de runas sob o cultista.
			draw_arc(Vector2(w * 0.78, h - 110), 70, 0, TAU, 40, Color(0.65, 0.85, 1.0, 0.5), 2.0)
			for k in 6:
				var ang := TAU * float(k) / 6.0
				draw_circle(Vector2(w * 0.78, h - 110) + Vector2(cos(ang), sin(ang)) * 70, 3, Color(0.65, 0.85, 1.0, 0.7))
			for p in [Vector2(120, h - 50), Vector2(1020, h - 50)]:
				draw_rect(Rect2(p, Vector2(8, 22)), Color(0.85, 0.82, 0.72))
				draw_circle(p + Vector2(4, -4), 4, Color(1.0, 0.8, 0.35))
		elif tipo_inimigo == "chefe":
			# Grande círculo de runas sob o Senhor das Brumas.
			var centro_runa := Vector2(w * 0.78, h - 120)
			draw_arc(centro_runa, 76, 0, TAU, 48, Color(1.0, 0.55, 0.2, 0.55), 3.0)
			draw_arc(centro_runa, 56, 0, TAU, 48, Color(0.85, 0.68, 0.32, 0.5), 2.0)
			for k in 8:
				var ang := TAU * float(k) / 8.0
				draw_circle(centro_runa + Vector2(cos(ang), sin(ang)) * 76, 4, Color(1.0, 0.55, 0.2, 0.8))

func _ready() -> void:
	E = get_node_or_null("/root/Estado")
	S = get_node_or_null("/root/Sons")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if E != null and not E.inimigo_atual.is_empty():
		tipo = E.inimigo_atual["tipo"]
		id_instancia = E.inimigo_atual["id"]
		eh_chefe = tipo == "chefe"
	var dados: Dictionary = Estado.INIMIGOS[tipo]
	ini_nome = dados["nome"]
	ini_hp_max = dados["hp"]
	ini_hp = ini_hp_max
	ini_ataque = dados["ataque"]

	# Fundo da luta: SÓ na luta do CHEFE a arena pintada entra como
	# fundo (cripta em ruínas, cristais, luz de cima). Lutas comuns
	# continuam com fundo + arena desenhados por código. Sem a imagem,
	# o chefe também cai para o fundo/arena por código (fallback).
	var tex_arena: Texture2D = null
	if eh_chefe:
		tex_arena = _carregar_arena_chefe()
	tem_arena = tex_arena != null
	if tem_arena:
		var img := TextureRect.new()
		img.texture = tex_arena
		img.set_anchors_preset(Control.PRESET_FULL_RECT)
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_SCALE
		add_child(img)
		# Véu escuro no topo: o centro da imagem é claro (raios de luz)
		# e o nome/HP do chefe precisam de contraste.
		var veu := ColorRect.new()
		veu.color = Color(0, 0, 0, 0.45)
		veu.set_anchors_preset(Control.PRESET_TOP_WIDE)
		veu.offset_bottom = 84
		veu.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(veu)
		# Círculo de runas sob o chefe, por cima da imagem.
		var runas := CirculoRunas.new()
		runas.set_anchors_preset(Control.PRESET_FULL_RECT)
		runas.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(runas)
	else:
		var fundo := FundoSombrio.new()
		fundo.tema = "masmorra" if (E != null and E.area_atual == "masmorra") else "menu"
		fundo.semente = 47
		fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(fundo)

		# Chão da arena (temático: floresta ou cripta).
		var arena := ArenaDraw.new()
		arena.tema = "masmorra" if (E != null and E.area_atual == "masmorra") else "floresta"
		arena.tipo_inimigo = tipo
		arena.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(arena)

	# Lutadores (maiores que na v1, para a pixel art aparecer).
	heroi_draw = LutadorDraw.new()
	heroi_draw.papel = "heroi"
	heroi_draw.escala = 1.5
	heroi_draw.position = Vector2(180, 300)
	heroi_draw.size = Vector2(220, 220)
	add_child(heroi_draw)
	inimigo_draw = LutadorDraw.new()
	inimigo_draw.papel = "inimigo"
	inimigo_draw.tipo_inimigo = tipo
	inimigo_draw.escala = 2.2 if eh_chefe else 1.8
	inimigo_draw.position = Vector2(760, 250) if eh_chefe else Vector2(760, 300)
	inimigo_draw.size = Vector2(220, 240)
	add_child(inimigo_draw)

	# Sprite pintado do chefe: grande à direita, sobre a arena pintada
	# (o PNG já vem de frente para a esquerda, em direção ao Kael).
	# Sem o arquivo, o desenho em pixel art acima continua valendo.
	if eh_chefe:
		var tex_chefe := _carregar_chefe_sprite()
		tem_chefe_sprite = tex_chefe != null
		if tem_chefe_sprite:
			chefe_tex = TextureRect.new()
			chefe_tex.texture = tex_chefe
			chefe_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			chefe_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			chefe_tex.position = Vector2(760, 140)
			chefe_tex.size = Vector2(230, 430)
			chefe_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
			chefe_base_pos = chefe_tex.position
			add_child(chefe_tex)
			inimigo_draw.visible = false

	# Sprite pintado do inimigo comum: grande à direita, no mesmo
	# tamanho do Kael (altos 200×428; largos 320 de largura), sobre a
	# arena desenhada por código. Sem o arquivo, a pixel art do
	# inimigo acima continua valendo.
	if not eh_chefe:
		var tex_ini := _carregar_inimigo_sprite()
		tem_inimigo_sprite = tex_ini != null
		if tem_inimigo_sprite:
			inimigo_tex = TextureRect.new()
			inimigo_tex.texture = tex_ini
			inimigo_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			inimigo_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			inimigo_tex.position = INIMIGO_POS[tipo]
			inimigo_tex.size = INIMIGO_TAMANHO[tipo]
			inimigo_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
			inimigo_base_pos = inimigo_tex.position
			add_child(inimigo_tex)
			inimigo_draw.visible = false

	# Sprite pintado do Kael: grande à esquerda, no mesmo tamanho do
	# chefe (200×428), sobre a arena (pintada no chefe, desenhada nas
	# lutas comuns). Sem o arquivo, a pixel art do herói acima
	# continua valendo; o sprite de exploração no mapa não muda.
	var tex_kael := _carregar_kael_sprite()
	tem_kael_sprite = tex_kael != null
	if tem_kael_sprite:
		kael_tex = TextureRect.new()
		kael_tex.texture = tex_kael
		kael_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		kael_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		kael_tex.position = Vector2(190, 142)
		kael_tex.size = Vector2(200, 428)
		kael_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		kael_base_pos = kael_tex.position
		add_child(kael_tex)
		heroi_draw.visible = false
		# Efeitos de pose (arco do golpe, anel do parry) por cima do
		# sprite pintado, para o feedback da luta não se perder.
		efeitos_heroi = EfeitosHeroi.new()
		efeitos_heroi.position = heroi_draw.position
		efeitos_heroi.size = heroi_draw.size
		efeitos_heroi.escala = 1.5
		efeitos_heroi.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(efeitos_heroi)

	# HUD do inimigo (topo).
	lab_ini = Estilo.rotulo(ini_nome, 26, Color(0.95, 0.6, 0.5))
	lab_ini.anchor_left = 0.5
	lab_ini.anchor_right = 0.5
	lab_ini.offset_left = -200
	lab_ini.offset_right = 200
	lab_ini.offset_top = 16
	lab_ini.offset_bottom = 48
	lab_ini.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Sombra no texto: sobre a arena pintada (clara no centro) o nome
	# do chefe precisa de contraste; nas lutas comuns não muda nada.
	lab_ini.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	lab_ini.add_theme_constant_override("shadow_offset_x", 2)
	lab_ini.add_theme_constant_override("shadow_offset_y", 2)
	add_child(lab_ini)
	hud_ini_hp = Estilo.barra(Color(0.75, 0.25, 0.22))
	hud_ini_hp.anchor_left = 0.5
	hud_ini_hp.anchor_right = 0.5
	hud_ini_hp.offset_left = -200
	hud_ini_hp.offset_right = 200
	hud_ini_hp.offset_top = 52
	hud_ini_hp.offset_bottom = 70
	hud_ini_hp.max_value = ini_hp_max
	hud_ini_hp.value = ini_hp
	add_child(hud_ini_hp)

	# HUD do herói (canto superior esquerdo, sem cobrir os botões).
	var painel_heroi := Estilo.painel()
	painel_heroi.offset_left = 16
	painel_heroi.offset_top = 16
	painel_heroi.offset_right = 296
	painel_heroi.offset_bottom = 140
	add_child(painel_heroi)
	var vh := VBoxContainer.new()
	vh.add_theme_constant_override("separation", 6)
	painel_heroi.add_child(vh)
	vh.add_child(Estilo.rotulo("Kael, o Vigia", 20, Estilo.DOURADO))
	lab_hp = Estilo.rotulo("HP", 15)
	vh.add_child(lab_hp)
	hud_hp = Estilo.barra(Color(0.75, 0.25, 0.22))
	hud_hp.custom_minimum_size = Vector2(230, 16)
	vh.add_child(hud_hp)
	lab_mp = Estilo.rotulo("MP", 15)
	vh.add_child(lab_mp)
	hud_mp = Estilo.barra(Color(0.25, 0.45, 0.85))
	hud_mp.custom_minimum_size = Vector2(230, 16)
	vh.add_child(hud_mp)

	# Log da luta.
	lab_log = Estilo.rotulo("", 19)
	lab_log.anchor_left = 0.5
	lab_log.anchor_right = 0.5
	lab_log.anchor_top = 1.0
	lab_log.anchor_bottom = 1.0
	lab_log.offset_left = -320
	lab_log.offset_right = 320
	lab_log.offset_top = -150
	lab_log.offset_bottom = -100
	lab_log.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab_log.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	lab_log.add_theme_constant_override("shadow_offset_x", 2)
	lab_log.add_theme_constant_override("shadow_offset_y", 2)
	add_child(lab_log)

	# Aviso de parry.
	lab_aviso = Estilo.rotulo("", 30, Color(1.0, 0.85, 0.4))
	lab_aviso.anchor_left = 0.5
	lab_aviso.anchor_right = 0.5
	lab_aviso.offset_left = -320
	lab_aviso.offset_right = 320
	lab_aviso.offset_top = 84
	lab_aviso.offset_bottom = 124
	lab_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab_aviso.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	lab_aviso.add_theme_constant_override("shadow_offset_x", 2)
	lab_aviso.add_theme_constant_override("shadow_offset_y", 2)
	add_child(lab_aviso)

	# Botões de ação.
	var botoes := HBoxContainer.new()
	botoes.anchor_left = 0.5
	botoes.anchor_right = 0.5
	botoes.anchor_top = 1.0
	botoes.anchor_bottom = 1.0
	botoes.offset_left = -330
	botoes.offset_right = 330
	botoes.offset_top = -96
	botoes.offset_bottom = -16
	botoes.add_theme_constant_override("separation", 10)
	botoes.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(botoes)
	b_atacar = Estilo.botao("ATACAR", 20)
	b_atacar.custom_minimum_size = Vector2(150, 56)
	b_atacar.pressed.connect(_ao_atacar)
	botoes.add_child(b_atacar)
	b_runico = Estilo.botao("GOLPE RÚNICO (5 MP)", 16)
	b_runico.custom_minimum_size = Vector2(190, 56)
	b_runico.pressed.connect(_ao_runico)
	botoes.add_child(b_runico)
	b_defender = Estilo.botao("DEFENDER", 18)
	b_defender.custom_minimum_size = Vector2(150, 56)
	b_defender.pressed.connect(_ao_defender)
	botoes.add_child(b_defender)
	b_pocao = Estilo.botao("POÇÃO (3)", 18)
	b_pocao.custom_minimum_size = Vector2(150, 56)
	b_pocao.pressed.connect(_ao_pocao)
	botoes.add_child(b_pocao)
	b_parry = Estilo.botao("⚔ PARRY! (ESPAÇO)", 20)
	b_parry.custom_minimum_size = Vector2(240, 64)
	b_parry.anchor_left = 0.5
	b_parry.anchor_right = 0.5
	b_parry.anchor_top = 1.0
	b_parry.anchor_bottom = 1.0
	b_parry.offset_left = -120
	b_parry.offset_right = 120
	b_parry.offset_top = -500
	b_parry.offset_bottom = -436
	b_parry.visible = false
	b_parry.pressed.connect(_tentar_parry)
	add_child(b_parry)

	_log("%s apareceu! %s" % [ini_nome, dados["descricao"]])
	_atualizar_hud()

func _process(delta: float) -> void:
	tempo += delta
	# Poses dos lutadores conforme o turno (só visual, não muda as regras).
	if heroi_draw != null:
		if parry_ok and estado_turno == "aviso":
			heroi_draw.pose = "parry"
		elif defendendo and estado_turno != "menu":
			heroi_draw.pose = "defesa"
		elif estado_turno == "anim" and ultimo_ator == "heroi":
			heroi_draw.pose = "ataque"
		else:
			heroi_draw.pose = "normal"
	# O sprite pintado do Kael acompanha a pose: avança no ataque e
	# flutua levemente. A pixel art escondida continua definindo a
	# pose, e os efeitos (arco do golpe, anel do parry) seguem por cima.
	if efeitos_heroi != null:
		efeitos_heroi.pose = heroi_draw.pose if heroi_draw != null else "normal"
	if kael_tex != null and kael_tex.visible:
		var alvo_k := kael_base_pos
		if heroi_draw != null and heroi_draw.pose == "ataque":
			alvo_k += Vector2(24, 0)
		kael_tex.position = alvo_k + Vector2(0, sin(tempo * 4.0) * 2.0)
	if inimigo_draw != null:
		if estado_turno == "aviso" or (estado_turno == "anim" and ultimo_ator == "inimigo"):
			inimigo_draw.pose = "ataque"
		else:
			inimigo_draw.pose = "normal"
	# O sprite pintado do chefe acompanha a pose: avança no ataque e
	# flutua levemente (a névoa). A pixel art escondida continua
	# definindo a pose, para o arco do golpe não se perder.
	if chefe_tex != null and chefe_tex.visible:
		var alvo := chefe_base_pos
		if inimigo_draw != null and inimigo_draw.pose == "ataque":
			alvo += Vector2(-20, 0)
		chefe_tex.position = alvo + Vector2(0, sin(tempo * 4.0) * 3.0)
	# O sprite pintado do inimigo comum acompanha a pose: avança no
	# ataque e flutua levemente, como o do chefe. A pixel art escondida
	# continua definindo a pose.
	if inimigo_tex != null and inimigo_tex.visible:
		var alvo_i := inimigo_base_pos
		if inimigo_draw != null and inimigo_draw.pose == "ataque":
			alvo_i += Vector2(-20, 0)
		inimigo_tex.position = alvo_i + Vector2(0, sin(tempo * 4.0) * 3.0)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_SPACE:
			_tentar_parry()

func _tentar_parry() -> void:
	if estado_turno != "aviso":
		return
	parry_ok = true
	parry_acertado = true
	b_parry.visible = false
	lab_aviso.text = "PARRY!"
	if S != null:
		S.tocar("parry")

func _log(texto: String) -> void:
	lab_log.text = texto

func _atualizar_hud() -> void:
	if E == null:
		return
	hud_hp.max_value = E.hp_max
	hud_hp.value = E.hp
	lab_hp.text = "HP  %d / %d" % [E.hp, E.hp_max]
	hud_mp.max_value = E.mp_max
	hud_mp.value = E.mp
	lab_mp.text = "MP  %d / %d" % [E.mp, E.mp_max]
	hud_ini_hp.max_value = ini_hp_max
	hud_ini_hp.value = ini_hp
	lab_ini.text = "%s   •   HP %d / %d" % [ini_nome, ini_hp, ini_hp_max]
	b_pocao.text = "POÇÃO (%d)" % E.pocoes
	b_runico.disabled = E.mp < 5

func _travar_botoes(travar: bool) -> void:
	b_atacar.disabled = travar
	b_runico.disabled = travar or (E != null and E.mp < 5)
	b_defender.disabled = travar
	b_pocao.disabled = travar

func _dano_inimigo(quant: int) -> int:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var crit := rng.randf() < 0.15
	var dano := quant + rng.randi_range(0, 4)
	if crit:
		dano *= 2
	ini_hp = maxi(0, ini_hp - dano)
	if E != null:
		E.dano_causado += dano
	if S != null:
		S.tocar("golpe")
	_log("Kael acertou %d de dano%s!" % [dano, " — CRÍTICO!" if crit else ""])
	_atualizar_hud()
	return dano

func _ao_atacar() -> void:
	if estado_turno != "menu":
		return
	estado_turno = "anim"
	ultimo_ator = "heroi"
	_travar_botoes(true)
	_animar_ataque(heroi_draw, 60.0)
	await get_tree().create_timer(0.35).timeout
	if not is_inside_tree():
		return
	_dano_inimigo(E.ataque if E != null else 10)
	await get_tree().create_timer(0.55).timeout
	if not is_inside_tree():
		return
	if ini_hp <= 0:
		_vitoria_luta()
	else:
		_turno_inimigo()

func _ao_runico() -> void:
	if estado_turno != "menu" or E == null or E.mp < 5:
		return
	E.mp -= 5
	estado_turno = "anim"
	ultimo_ator = "heroi"
	_travar_botoes(true)
	_animar_ataque(heroi_draw, 60.0)
	await get_tree().create_timer(0.35).timeout
	if not is_inside_tree():
		return
	_dano_inimigo((E.ataque * 2) + 5)
	_log(lab_log.text + "  (golpe rúnico!)")
	await get_tree().create_timer(0.55).timeout
	if not is_inside_tree():
		return
	if ini_hp <= 0:
		_vitoria_luta()
	else:
		_turno_inimigo()

func _ao_defender() -> void:
	if estado_turno != "menu":
		return
	defendendo = true
	if E != null:
		E.mp = mini(E.mp_max, E.mp + 3)
	_log("Kael ergue o escudo. Dano reduzido à metade. (+3 MP)")
	_atualizar_hud()
	estado_turno = "anim"
	_travar_botoes(true)
	_turno_inimigo()

func _ao_pocao() -> void:
	if estado_turno != "menu" or E == null:
		return
	if E.pocoes <= 0:
		_log("Sem poções! Derrote inimigos para ganhar mais.")
		return
	E.pocoes -= 1
	E.hp = mini(E.hp_max, E.hp + 25)
	if S != null:
		S.tocar("cura")
	_log("Kael bebeu uma poção e recuperou 25 de HP.")
	_atualizar_hud()
	estado_turno = "anim"
	_travar_botoes(true)
	_turno_inimigo()

func _turno_inimigo() -> void:
	if ini_hp <= 0:
		_vitoria_luta()
		return
	estado_turno = "aviso"
	ultimo_ator = "inimigo"
	parry_ok = false
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	pesado = eh_chefe and rng.randf() < 0.35
	if pesado:
		lab_aviso.text = "ATAQUE PESADO! Prepare o PARRY!"
	else:
		lab_aviso.text = "Ele vai atacar... PARRY com ESPAÇO!"
	b_parry.visible = true
	await get_tree().create_timer(0.9).timeout
	if not is_inside_tree():
		return
	b_parry.visible = false
	lab_aviso.text = ""
	if estado_turno != "aviso":
		return
	_animar_ataque(inimigo_draw, -60.0)
	await get_tree().create_timer(0.3).timeout
	if not is_inside_tree():
		return
	if parry_ok:
		var contra := int((E.ataque if E != null else 10) * 1.5)
		ini_hp = maxi(0, ini_hp - contra)
		if E != null:
			E.dano_causado += contra
		_log("PARRY PERFEITO! Contra-ataque de %d de dano!" % contra)
		if S != null:
			S.tocar("parry")
		_atualizar_hud()
		await get_tree().create_timer(0.6).timeout
		if not is_inside_tree():
			return
		if ini_hp <= 0:
			_vitoria_luta()
			return
	else:
		var dano := ini_ataque
		if pesado:
			dano *= 2
		if defendendo:
			dano = maxi(1, dano / 2)
		if E != null:
			E.hp = maxi(0, E.hp - dano)
		if S != null:
			S.tocar("dano")
		_log("%s acertou %d de dano em Kael%s." % [ini_nome, dano, " (pesado!)" if pesado else ""])
		_atualizar_hud()
		await get_tree().create_timer(0.6).timeout
		if not is_inside_tree():
			return
		if E != null and E.hp <= 0:
			_derrota()
			return
	defendendo = false
	estado_turno = "menu"
	_travar_botoes(false)
	_atualizar_hud()

func _animar_ataque(no: Control, dx: float) -> void:
	var tw := create_tween()
	tw.tween_property(no, "position:x", no.position.x + dx, 0.15)
	tw.tween_property(no, "position:x", no.position.x, 0.2)

func _vitoria_luta() -> void:
	estado_turno = "fim"
	_travar_botoes(true)
	var subiu := false
	var moedas_antes := 0
	if E != null:
		moedas_antes = E.moedas
		subiu = E.registrar_vitoria(id_instancia, tipo)
		var ganho: int = E.moedas - moedas_antes
		_log("Vitória! +%d XP, +%d moedas.%s" % [
			(Estado.INIMIGOS[tipo] as Dictionary)["xp"], ganho,
			"  SUBIU DE NÍVEL! Nv %d" % E.nivel if subiu else ""])
	if S != null:
		S.tocar("moeda")
		S.tocar("vitoria")
	_atualizar_hud()
	await get_tree().create_timer(1.6).timeout
	if not is_inside_tree():
		return
	if eh_chefe:
		get_tree().change_scene_to_file("res://vitoria.tscn")
	else:
		get_tree().change_scene_to_file("res://exploracao.tscn")

func _derrota() -> void:
	estado_turno = "fim"
	_travar_botoes(true)
	_log("Kael caiu... A névoa venceu desta vez.")
	if S != null:
		S.tocar("derrota")
	await get_tree().create_timer(1.4).timeout
	if not is_inside_tree():
		return
	get_tree().change_scene_to_file("res://derrota.tscn")

# --- helpers de teste ---
func _debug_ini_hp(v: int) -> void:
	ini_hp = v
	_atualizar_hud()

func _debug_jogador_hp(v: int) -> void:
	if E != null:
		E.hp = v
		_atualizar_hud()
