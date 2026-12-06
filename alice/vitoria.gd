extends Control
# Tela de vitória: o Rei Sombrio foi derrotado e a Alice foi resgatada.

const Estilo := preload("res://estilo_telas.gd")


func _ready():
	Estilo.estilizar_botao($BtnMenu, 24)
	$Texto.text = "O Rei Sombrio foi derrotado e a bebê Alice voltou para os braços do pai e da mãe!\n\nOs sete mundos estão em paz novamente.\n\nNv " + str(DadosGlobais.nivel) + "   |   Pontos: " + str(DadosGlobais.pontos) + "   |   Moedas: " + str(DadosGlobais.moedas)


func _on_btn_menu_pressed():
	get_tree().change_scene_to_file("res://MenuPrincipal.tscn")
