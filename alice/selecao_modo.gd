extends Control

const Estilo := preload("res://estilo_telas.gd")
const Fundo := preload("res://fundo_telas.gd")


func _ready():
	# Mesma imagem do menu cobrindo a tela toda, alinhada no topo.
	Fundo.ajustar_fundo_coberto($FundoImagem)
	get_viewport().size_changed.connect(func() -> void: Fundo.ajustar_fundo_coberto($FundoImagem))
	$Centro/Painel.add_theme_stylebox_override("panel", Estilo.caixa_painel())
	Estilo.titulo($Centro/Painel/VBox/Titulo, 40)
	Estilo.estilizar_botao($Centro/Painel/VBox/HBox/Btn1Player, 28)
	Estilo.estilizar_botao($Centro/Painel/VBox/HBox/Btn2Player, 28)
	Estilo.estilizar_botao($Centro/Painel/VBox/BtnVoltar, 22)
	# Desabilita o modo 2 Players por enquanto
	$Centro/Painel/VBox/HBox/Btn2Player.disabled = true


func _on_btn_1_player_pressed():
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://SelecaoPersonagem.tscn")


func _on_btn_2_player_pressed() -> void:
	pass # Replace with function body.


func _on_btn_voltar_pressed():
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://MenuPrincipal.tscn")
