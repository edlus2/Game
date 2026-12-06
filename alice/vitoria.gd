extends Control

# Tela de vitória: o Rei Sombrio foi derrotado e a Alice foi resgatada.
func _ready():
	$Texto.text = "O Rei Sombrio foi derrotado e a bebê Alice voltou para os braços do pai e da mãe!\n\nOs sete mundos estão em paz novamente.\n\nPontos: " + str(DadosGlobais.pontos) + "   |   Moedas: " + str(DadosGlobais.moedas)

func _on_btn_menu_pressed():
	get_tree().change_scene_to_file("res://MenuPrincipal.tscn")
