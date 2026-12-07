extends Control
# Tela de vitória: o Rei Sombrio foi derrotado e a Alice foi resgatada.

const Estilo := preload("res://estilo_telas.gd")


func _ready():
	$Centro/Painel.add_theme_stylebox_override("panel", Estilo.caixa_painel())
	Estilo.titulo($Centro/Painel/VBox/Titulo, 44)
	Estilo.estilizar_botao($Centro/Painel/VBox/BtnMenu, 24)
	$Centro/Painel/VBox/Texto.text = "O Rei Sombrio foi derrotado e a bebê Alice voltou para os braços do pai e da mãe!\n\nOs sete mundos estão em paz novamente.\n\nNv " + str(DadosGlobais.nivel) + "   |   Pontos: " + str(DadosGlobais.pontos) + "   |   Moedas: " + str(DadosGlobais.moedas)


func _on_btn_menu_pressed():
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://MenuPrincipal.tscn")
