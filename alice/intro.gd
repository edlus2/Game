extends Node2D

func _ready():
	# Mensagem para confirmar quem foi escolhido
	if DadosGlobais.personagem_escolhido == "homem":
		print("Carregando jornada do Homem (Quadrado)...")
	else:
		print("Carregando jornada da Mulher (Redondo)...")

# ESTA É A FUNÇÃO QUE TROCA DE CENA
func _on_timer_timeout():
	print("Tempo esgotado! Indo para o Mapa dos Mundos...")
	# A jornada começa no meio do mapa: a vila, no centro do Mapa dos Mundos.
	DadosGlobais.tabuleiro_atual = "hub"
	DadosGlobais.mundo_atual = ""
	DadosGlobais.mapa_atual = "hub"
	DadosGlobais.casa_pausa = 1
	get_tree().change_scene_to_file("res://Mundo.tscn")
