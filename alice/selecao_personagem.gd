extends Control

const Estilo := preload("res://estilo_telas.gd")
const Heroina := preload("res://heroina.gd")


func _ready():
	$Centro/Painel.add_theme_stylebox_override("panel", Estilo.caixa_painel())
	Estilo.titulo($Centro/Painel/VBox/Titulo, 36)
	Estilo.estilizar_botao_azul($Centro/Painel/VBox/HBox/ColHomem/BtnHomem, 28)
	Estilo.estilizar_botao_rosa($Centro/Painel/VBox/HBox/ColMulher/BtnMulher, 28)
	Estilo.estilizar_botao($Centro/Painel/VBox/BtnVoltar, 22)
	# Retratos dos heróis acima dos botões: o cavaleiro (32x32 do
	# repositório) e a cavaleira (heroina_32x32.png, se o Edlu já
	# copiou para img/sprites/; senão, o cavaleiro com tinta rosa,
	# igual ao mapa e à luta sem o PNG).
	var tex_homem := Heroina.textura_32_cavaleiro()
	if tex_homem != null:
		$Centro/Painel/VBox/HBox/ColHomem/FotoHomem.texture = tex_homem
	var tex_mulher := Heroina.textura_32()
	if tex_mulher != null:
		$Centro/Painel/VBox/HBox/ColMulher/FotoMulher.texture = tex_mulher
	elif tex_homem != null:
		$Centro/Painel/VBox/HBox/ColMulher/FotoMulher.texture = tex_homem
		$Centro/Painel/VBox/HBox/ColMulher/FotoMulher.modulate = Color(1, 0.75, 0.85)


func _on_btn_homem_pressed():
	Sons.tocar("clique")
	# Atribuímos o valor direto na variável, sem precisar da função
	DadosGlobais.personagem_escolhido = "homem"
	# O herói é o cavaleiro (pai): o gênero chega até a luta e o tabuleiro.
	DadosGlobais.genero_heroi = "masculino"
	DadosGlobais.modo_dois_jogadores = false
	print("Escolheu Homem!")
	get_tree().change_scene_to_file("res://Intro.tscn")


func _on_btn_mulher_pressed():
	Sons.tocar("clique")
	DadosGlobais.personagem_escolhido = "mulher"
	# A heroína é a cavaleira (mãe): o gênero chega até a luta e o tabuleiro.
	DadosGlobais.genero_heroi = "feminino"
	DadosGlobais.modo_dois_jogadores = false
	print("Escolheu Mulher!")
	get_tree().change_scene_to_file("res://Intro.tscn")


func _on_btn_voltar_pressed():
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://SelecaoModo.tscn")
