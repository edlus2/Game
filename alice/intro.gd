extends Control
# Intro: conta a história do rapto da Alice e segue para o Mapa dos Mundos.
# Avança pelo botão CONTINUAR, por clique, por ESPAÇO/ENTER ou sozinho
# depois de 15 segundos (tempo para ler a história com calma).

const Estilo := preload("res://estilo_telas.gd")

var ja_avancou := false


func _ready():
	$Centro/Painel.add_theme_stylebox_override("panel", Estilo.caixa_painel())
	Estilo.titulo($Centro/Painel/VBox/Titulo, 40)
	Estilo.estilizar_botao($Centro/Painel/VBox/BtnContinuar, 24)
	# Personaliza a história conforme o herói escolhido (pai ou mãe).
	# No modo 2 jogadores, os dois heróis resgatam a Alice juntos.
	var heroi := "o cavaleiro (pai)"
	if DadosGlobais.modo_dois_jogadores:
		heroi = "o cavaleiro (pai) e a cavaleira (mãe)"
	elif DadosGlobais.personagem_escolhido == "mulher":
		heroi = "a cavaleira (mãe)"
		print("Carregando jornada da Mulher (Cavaleira)...")
	else:
		print("Carregando jornada do Homem (Cavaleiro)...")
	$Centro/Painel/VBox/Historia.text = "Há muito tempo, no Reino de Alice, vivia uma bebê chamada Alice, amada por todos.\n\nNuma noite escura, o Rei Sombrio surgiu das trevas, raptou a bebê Alice e fugiu pelo Portal Final, para além dos sete mundos!\n\nAgora " + heroi + " precisa atravessar os seis mundos — Terra, Mar, Gelo, Céu, Lava e Sombras —, derrotar cada chefe, ganhar as seis chaves e abrir o Portal Final para resgatar a Alice!"


func _input(evento):
	if ja_avancou:
		return
	if evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
		_avancar()
	elif evento is InputEventKey and evento.pressed and not evento.echo and (evento.keycode == KEY_SPACE or evento.keycode == KEY_ENTER):
		_avancar()


func _on_btn_continuar_pressed():
	_avancar()


func _on_timer_timeout():
	_avancar()


func _avancar():
	if ja_avancou:
		return
	ja_avancou = true
	Sons.tocar("clique")
	print("Indo para o Mapa dos Mundos...")
	# A jornada começa no meio do mapa: a vila, no centro do Mapa dos Mundos.
	DadosGlobais.tabuleiro_atual = "hub"
	DadosGlobais.mundo_atual = ""
	DadosGlobais.mapa_atual = "hub"
	DadosGlobais.casa_pausa = 1
	get_tree().change_scene_to_file("res://Mundo.tscn")
