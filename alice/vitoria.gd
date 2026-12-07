extends Control
# Tela de vitória: o Rei Sombrio foi derrotado e a Alice foi resgatada.

const Estilo := preload("res://estilo_telas.gd")


func _ready():
	# A vitória volta para o tema calmo de aventura.
	Sons.tocar_musica("aventura")
	$Centro/Painel.add_theme_stylebox_override("panel", Estilo.caixa_painel())
	Estilo.titulo($Centro/Painel/VBox/Titulo, 44)
	Estilo.estilizar_botao($Centro/Painel/VBox/BtnMenu, 24)
	if DadosGlobais.modo_dois_jogadores:
		# Os dois heróis aparecem com suas estatísticas (cada um com
		# seus próprios Nv, pontos e moedas; as chaves são do grupo).
		var h1: Dictionary = DadosGlobais.heroi1
		var h2: Dictionary = DadosGlobais.heroi2
		var quem_venceu := "Jogador 1 (Cavaleiro)"
		if DadosGlobais.vencedor == 2:
			quem_venceu = "Jogador 2 (Cavaleira)"
		$Centro/Painel/VBox/Texto.text = "O Rei Sombrio foi derrotado e a bebê Alice voltou para os braços do pai e da mãe!\n\nOs sete mundos estão em paz novamente.\n\n" + quem_venceu + " desferiu o golpe final!\n\nJogador 1 — Cavaleiro:  Nv " + str(h1["nivel"]) + "   |   Pontos: " + str(h1["pontos"]) + "   |   Moedas: " + str(h1["moedas"]) + "\nJogador 2 — Cavaleira:  Nv " + str(h2["nivel"]) + "   |   Pontos: " + str(h2["pontos"]) + "   |   Moedas: " + str(h2["moedas"])
	else:
		$Centro/Painel/VBox/Texto.text = "O Rei Sombrio foi derrotado e a bebê Alice voltou para os braços do pai e da mãe!\n\nOs sete mundos estão em paz novamente.\n\nNv " + str(DadosGlobais.nivel) + "   |   Pontos: " + str(DadosGlobais.pontos) + "   |   Moedas: " + str(DadosGlobais.moedas)


func _on_btn_menu_pressed():
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://MenuPrincipal.tscn")
