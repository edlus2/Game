extends Control
const EstiloVisual := preload("res://estilo_visual.gd")
## Tutorial "Como Jogar" (v5; reescrito na v20): passo a passo da
## primeira partida, controles com os nomes das teclas atuais,
## todos os modos explicados e dicas de estratégia — com um mini
## tabuleiro desenhado por código (vista de lado: base do jogador
## à esquerda, inimiga à direita, nave e mech) e VOLTAR fixo.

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
	rolagem.name = "RolagemTutorial"
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(rolagem)
	var centro := CenterContainer.new()
	# Largura da janela: o conteúdo fica centrado de verdade
	# (antes colava na borda esquerda).
	centro.custom_minimum_size = Vector2(get_viewport_rect().size.x, 0)
	rolagem.add_child(centro)
	var conteudo := VBoxContainer.new()
	conteudo.custom_minimum_size = Vector2(620, 0)
	conteudo.add_theme_constant_override("separation", 8)
	conteudo.alignment = BoxContainer.ALIGNMENT_CENTER
	centro.add_child(conteudo)
	var titulo := EstiloVisual.titulo_tela("COMO JOGAR", 32)
	titulo.name = "TituloTutorial"
	conteudo.add_child(titulo)
	conteudo.add_child(EstiloVisual.linha_decorativa(440.0))
	var ilustracao := Ilustracao.new()
	ilustracao.custom_minimum_size = Vector2(620, 150)
	conteudo.add_child(ilustracao)
	var secoes: Array = [
		["OBJETIVO", "Destrua a base inimiga (à direita) antes que destruam a sua (à esquerda). As bases neutras (cinzas, no meio) podem ser capturadas: cada base sua faz a energia regenerar mais rápido."],
		["SUA PRIMEIRA PARTIDA, PASSO A PASSO", "1) Voe para a direita e lance tropas com as teclas %s/%s/%s — elas marcham sozinhas e lutam pelo caminho.\n2) Perto de uma base neutra, aperte %s para virar MECH e fique parado no raio dela por 5 s para capturar.\n3) Com mais bases, sua energia regenera mais rápido: lance tropas sem parar e avance.\n4) Use os poderes (%s míssil, %s escudo, %s reparo) nos momentos apertados.\n5) Derrube a base inimiga com suas tropas e seus tiros — a nave ataca sozinha quem estiver perto." % [Jogo.tecla_nome_p1("tropa1"), Jogo.tecla_nome_p1("tropa2"), Jogo.tecla_nome_p1("tropa3"), Jogo.tecla_nome_p1("transformar"), Jogo.tecla_nome_p1("missil"), Jogo.tecla_nome_p1("escudo"), Jogo.tecla_nome_p1("reparo")]],
		["MOVER", "%s/%s ou ←/→ movem a nave. %s/%s ou ↑/↓ ajustam a altitude de voo. A câmera acompanha você — e o mini-mapa (canto superior) pode ser clicado para olhar outro ponto do campo." % [Jogo.tecla_nome_p1("esquerda"), Jogo.tecla_nome_p1("direita"), Jogo.tecla_nome_p1("cima"), Jogo.tecla_nome_p1("baixo")]],
		["TRANSFORMAR", "%s vira MECH: o mech anda no chão (mais devagar) e CAPTURA bases ficando parado 5 s no raio. A nave voa rápido e ataca, mas NÃO captura. Se tomar tiro capturando, o progresso pausa — limpe a área antes." % Jogo.tecla_nome_p1("transformar")],
		["TROPAS E ENERGIA", "Teclas %s/%s/%s ou clique nas cartas para lançar as 3 tropas do seu deck. Custam energia, que regenera com o tempo — e mais rápido com mais bases. Monte o deck no HANGAR (3 tropas) e compre tropas novas na LOJA: são 19, de soldados a bombardeiros." % [Jogo.tecla_nome_p1("tropa1"), Jogo.tecla_nome_p1("tropa2"), Jogo.tecla_nome_p1("tropa3")]],
		["PODERES E TORRETA", "%s = Míssil Teleguiado (65 de dano), %s = Escudo (5 s invulnerável), %s = Reparo (+55 HP). Custam energia e têm cooldown. O botão TORRETA constrói uma defesa automática na sua base por 40 de energia (máx. 2 por base)." % [Jogo.tecla_nome_p1("missil"), Jogo.tecla_nome_p1("escudo"), Jogo.tecla_nome_p1("reparo")]],
		["MODOS DE JOGO", "CAMPANHA: 9 mapas em sequência, com a história do Comandante Azul contra a General Vermelha. BATALHA RÁPIDA: partida direta em qualquer mapa aberto. SOBREVIVÊNCIA: ondas infinitas defendendo sua base. DEFESA DA BASE: ondas com bases neutras para capturar. BOSS RUSH: os 7 chefes em sequência. CAPTURA A BANDEIRA: pegue a bandeira inimiga de mech e traga para a sua base (primeiro a 3). REI DA COLINA: segure a colina central por 60 s. TORNEIO: 5 rodadas seguidas. MISSÕES DA HISTÓRIA: 10 capítulos com objetivos. TREINO: sandbox sem inimigo. EDITOR: monte seu próprio mapa."],
		["CHEFES", "No Sobrevivência, um chefe aparece a cada 5 ondas a partir da onda 10: Destruidor (10), Rainha da Colmeia (15), Titã de Aço (20 — míssil dá metade do dano nele), Leviatã do Pântano (25 — nuvem de veneno), Núcleo Ômega (30 — escudo que regenera), Serpente de Lava (35 — rastro de fogo) e Rainha do Gelo (40 — congela suas unidades). Depois eles voltam em ciclo, cada vez mais fortes."],
		["MOEDAS, LOJA E PROGRESSO", "Vitória +100 moedas, derrota +25, +15 por base neutra capturada; mapa avançado e dificuldade Difícil pagam bônus (a tela de fim mostra a conta). Gaste na LOJA: 13 naves, 19 tropas, skins e melhorias permanentes. Missões diárias, desafio semanal, conquistas e sua patente rendem moedas extras."],
		["DICAS DE ESTRATÉGIA", "• Capture as neutras cedo: energia é o recurso que decide a partida.\n• Misture tropas: blindado na frente, tiro longo atrás, médico/engenheiro curando o grupo.\n• Antiaérea derruba nave e tropa voadora; sem ela, o inimigo voa livre.\n• Guarde o míssil para chefes e grupos juntos; o reparo rende mais com a vida baixa.\n• Se o inimigo atacar sua base, volte: perder a base principal é perder a partida."],
		["2 JOGADORES", "No CO-OP, os dois lutam juntos contra a IA (batalha, sobrevivência, defesa e bandeira). No VERSUS, um contra o outro no mesmo PC: P1 (base da esquerda) e P2 (base da direita) — vence quem destruir a base do outro (ou capturar 3 bandeiras). As bases neutras começam vazias, para os dois disputarem."],
		["CONTROLES DO P2", "P2 usa setas para mover, ENTER para transformar, 7/8/9 para as tropas e vírgula, ponto e barra para os poderes. Os controles do P2 são fixos — só os do P1 mudam."],
		["OPÇÕES", "Em OPÇÕES no menu você muda as teclas do P1, o volume da música e dos efeitos, a qualidade gráfica (Alta/Média/Baixa — a Baixa deixa o jogo mais leve) e liga/desliga as dicas das primeiras batalhas."],
	]
	for par in secoes:
		conteudo.add_child(EstiloVisual.cabecalho_secao(String(par[0]), 17))
		var txt := Label.new()
		txt.text = String(par[1])
		txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		txt.add_theme_font_size_override("font_size", 16)
		txt.add_theme_color_override("font_color", Color(0.88, 0.92, 1.0))
		conteudo.add_child(txt)
	var centro_botao := CenterContainer.new()
	v.add_child(centro_botao)
	var b_voltar := Button.new()
	b_voltar.name = "BotaoVoltarTutorial"
	b_voltar.text = "VOLTAR"
	EstiloVisual.aplicar_icone(b_voltar, "voltar", 22)
	b_voltar.custom_minimum_size = Vector2(340, 50)
	b_voltar.add_theme_font_size_override("font_size", 19)
	b_voltar.pressed.connect(_ao_voltar)
	centro_botao.add_child(b_voltar)

func _ao_voltar() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://menu.tscn")
