extends Control

const Estilo := preload("res://estilo_telas.gd")
const Fundo := preload("res://fundo_telas.gd")


func _ready():
	# Mesma imagem do menu cobrindo a tela toda, alinhada no topo.
	Fundo.ajustar_fundo_coberto($FundoImagem)
	get_viewport().size_changed.connect(func() -> void: Fundo.ajustar_fundo_coberto($FundoImagem))
	$Centro/Painel.add_theme_stylebox_override("panel", Estilo.caixa_painel())
	Estilo.titulo($Centro/Painel/VBox/Titulo, 36)
	Estilo.estilizar_botao_azul($Centro/Painel/VBox/HBox/BtnHomem, 28)
	Estilo.estilizar_botao_rosa($Centro/Painel/VBox/HBox/BtnMulher, 28)
	Estilo.estilizar_botao($Centro/Painel/VBox/BtnVoltar, 22)


func _on_btn_homem_pressed():
	Sons.tocar("clique")
	# Atribuímos o valor direto na variável, sem precisar da função
	DadosGlobais.personagem_escolhido = "homem"
	# O herói é o cavaleiro (pai): o gênero chega até a luta e o tabuleiro.
	DadosGlobais.genero_heroi = "masculino"
	print("Escolheu Homem!")
	get_tree().change_scene_to_file("res://Intro.tscn")


func _on_btn_mulher_pressed():
	Sons.tocar("clique")
	DadosGlobais.personagem_escolhido = "mulher"
	# A heroína é a cavaleira (mãe): o gênero chega até a luta e o tabuleiro.
	DadosGlobais.genero_heroi = "feminino"
	print("Escolheu Mulher!")
	get_tree().change_scene_to_file("res://Intro.tscn")


func _on_btn_voltar_pressed():
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://SelecaoModo.tscn")
