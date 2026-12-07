extends Control

const Estilo := preload("res://estilo_telas.gd")


func _ready():
	$Centro/Painel.add_theme_stylebox_override("panel", Estilo.caixa_painel())
	Estilo.titulo($Centro/Painel/VBox/Titulo, 40)
	Estilo.estilizar_botao($Centro/Painel/VBox/HBox/Btn1Player, 28)
	Estilo.estilizar_botao($Centro/Painel/VBox/HBox/Btn2Player, 28)
	Estilo.estilizar_botao($Centro/Painel/VBox/BtnVoltar, 22)


func _on_btn_1_player_pressed():
	Sons.tocar("clique")
	DadosGlobais.modo_dois_jogadores = false
	get_tree().change_scene_to_file("res://SelecaoPersonagem.tscn")


func _on_btn_2_player_pressed() -> void:
	Sons.tocar("clique")
	# Dois heróis no mesmo tabuleiro, em turnos alternados: o Jogador 1
	# é o cavaleiro e o Jogador 2 é a cavaleira. Não passa pela escolha
	# de personagem — a intro já conta a história dos dois.
	DadosGlobais.iniciar_dois_jogadores()
	get_tree().change_scene_to_file("res://Intro.tscn")


func _on_btn_voltar_pressed():
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://MenuPrincipal.tscn")
