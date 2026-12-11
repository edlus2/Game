extends Control
const EstiloVisual := preload("res://estilo_visual.gd")
## Tutorial "Como Jogar" (v5): regras e controles, com um mini
## tabuleiro desenhado por código (vista de lado: base do jogador à
## esquerda, inimiga à direita, nave e mech) e botão VOLTAR fixo.

class Ilustracao extends Control:
	func _draw() -> void:
		# Chão.
		draw_line(Vector2(10, 118), Vector2(size.x - 10, 118), Color(0.45, 0.33, 0.2), 6.0)
		# Estrada entre as bases.
		draw_line(Vector2(60, 118), Vector2(size.x - 60, 118), Color(0.7, 0.55, 0.35), 4.0)
		# Bases: jogador (azul), neutras (cinza), inimiga (vermelha).
		_desena_base(Vector2(60, 100), Color(0.25, 0.55, 1.0))
		_desena_base(Vector2(size.x * 0.42, 100), Color(0.65, 0.65, 0.7))
		_desena_base(Vector2(size.x * 0.62, 100), Color(0.65, 0.65, 0.7))
		_desena_base(Vector2(size.x - 60, 100), Color(1.0, 0.3, 0.2))
		# Nave voando (triângulo) sobre a esquerda.
		draw_colored_polygon(PackedVector2Array([Vector2(150, 30), Vector2(120, 58), Vector2(180, 58)]), Color(0.25, 0.55, 1.0))
		# Mech no chão (retângulo + cabeça) perto da neutra.
		draw_rect(Rect2(Vector2(size.x * 0.42 - 12, 78), Vector2(24, 40)), Color(0.25, 0.55, 1.0))
		draw_rect(Rect2(Vector2(size.x * 0.42 - 6, 66), Vector2(12, 12)), Color(0.15, 0.15, 0.18))
		# Seta de ataque para a direita.
		draw_line(Vector2(size.x * 0.62 + 30, 60), Vector2(size.x - 90, 60), Color(1.0, 0.85, 0.3), 3.0)
		draw_colored_polygon(PackedVector2Array([Vector2(size.x - 90, 60), Vector2(size.x - 104, 52), Vector2(size.x - 104, 68)]), Color(1.0, 0.85, 0.3))
		# Rótulos.
		var fonte := get_theme_default_font()
		draw_string(fonte, Vector2(38, 140), "SUA BASE", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.7, 0.85, 1.0))
		draw_string(fonte, Vector2(size.x - 130, 140), "BASE INIMIGA", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.7, 0.65))
	func _desena_base(centro: Vector2, cor: Color) -> void:
		draw_circle(centro + Vector2(0, 14), 22, cor.darkened(0.55))
		draw_circle(centro, 13, cor)

func _ready() -> void:
	var fundo := EstiloVisual.criar_fundo()
	add_child(fundo)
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
	conteudo.custom_minimum_size = Vector2(560, 0)
	conteudo.add_theme_constant_override("separation", 8)
	conteudo.alignment = BoxContainer.ALIGNMENT_CENTER
	centro.add_child(conteudo)
	var titulo := Label.new()
	titulo.text = "COMO JOGAR"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 34)
	titulo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	conteudo.add_child(titulo)
	var ilustracao := Ilustracao.new()
	ilustracao.custom_minimum_size = Vector2(560, 150)
	conteudo.add_child(ilustracao)
	var secoes: Array = [
		["OBJETIVO", "Destrua a base inimiga (à direita) antes que destruam a sua (à esquerda). Capture as bases neutras para ganhar mais energia."],
		["MOVER", "%s/%s ou ←/→ movem a nave. %s/%s ou ↑/↓ ajustam a altitude de voo." % [Jogo.tecla_nome_p1("esquerda"), Jogo.tecla_nome_p1("direita"), Jogo.tecla_nome_p1("cima"), Jogo.tecla_nome_p1("baixo")]],
		["TRANSFORMAR", "%s vira MECH: o mech anda no chão e CAPTURA bases ficando parado 5 s no raio. A nave voa e ataca, mas NÃO captura." % Jogo.tecla_nome_p1("transformar")],
		["TROPAS", "Teclas %s/%s/%s ou clique nas cartas para lançar tropas. Custam energia, que regenera com o tempo — e mais rápido com mais bases." % [Jogo.tecla_nome_p1("tropa1"), Jogo.tecla_nome_p1("tropa2"), Jogo.tecla_nome_p1("tropa3")]],
		["PODERES", "%s = Míssil Teleguiado (60 de dano), %s = Escudo (5 s invulnerável), %s = Reparo (+40 HP). Custam energia e têm cooldown." % [Jogo.tecla_nome_p1("missil"), Jogo.tecla_nome_p1("escudo"), Jogo.tecla_nome_p1("reparo")]],
		["SOBREVIVÊNCIA", "Defenda sua base por 10 ondas. Na onda 10 vem o Destruidor, uma nave-chefe enorme. Depois, modo infinito — um novo chefe a cada 5 ondas."],
		["MOEDAS E MISSÕES", "Vitória +100 moedas, derrota +25, +15 por base neutra capturada. Complete as 3 missões diárias do menu para ganhar mais."],
		["2 JOGADORES", "No CO-OP, os dois lutam juntos contra a IA. No VERSUS, um contra o outro no mesmo PC: P1 (base da esquerda) e P2 (base da direita) — vence quem destruir a base do outro. As bases neutras começam vazias, para os dois disputarem."],
		["CONTROLES DO P2", "P2 usa setas para mover, ENTER para transformar, 7/8/9 para as tropas e vírgula, ponto e barra para os poderes. Os controles do P2 são fixos — só os do P1 mudam."],
		["OPÇÕES", "Em OPÇÕES no menu você muda as teclas do P1, o volume da música e dos efeitos e a qualidade gráfica (Alta/Baixa)."],
	]
	for par in secoes:
		var cab := Label.new()
		cab.text = String(par[0])
		cab.add_theme_font_size_override("font_size", 18)
		cab.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
		conteudo.add_child(cab)
		var txt := Label.new()
		txt.text = String(par[1])
		txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		txt.add_theme_font_size_override("font_size", 16)
		conteudo.add_child(txt)
	var centro_botao := CenterContainer.new()
	v.add_child(centro_botao)
	var b_voltar := Button.new()
	b_voltar.text = "VOLTAR"
	EstiloVisual.aplicar_icone(b_voltar, "voltar", 22)
	b_voltar.custom_minimum_size = Vector2(340, 50)
	b_voltar.add_theme_font_size_override("font_size", 19)
	b_voltar.pressed.connect(_ao_voltar)
	centro_botao.add_child(b_voltar)

func _ao_voltar() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://menu.tscn")
