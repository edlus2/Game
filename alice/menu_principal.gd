extends Control
# Tela inicial do Alice: título, botões grandes e ajuda (como jogar).
# Os botões CARREGAR JOGO e OPÇÕES foram removidos: não existe sistema
# de save nem de opções no jogo, então eles não faziam nada.

const Estilo := preload("res://estilo_telas.gd")


func _ready():
	$Painel.add_theme_stylebox_override("panel", Estilo.caixa_painel())
	Estilo.titulo($Painel/VBox/Titulo, 52)
	Estilo.estilizar_botao($Painel/VBox/BtnIniciar, 26)
	Estilo.estilizar_botao($Painel/VBox/BtnComoJogar, 26)
	Estilo.estilizar_botao($Painel/VBox/BtnSair, 26)
	$AjudaFundo/Centro/PainelAjuda.add_theme_stylebox_override("panel", Estilo.caixa_painel())
	Estilo.titulo($AjudaFundo/Centro/PainelAjuda/VBoxAjuda/TituloAjuda, 36)
	Estilo.estilizar_botao($AjudaFundo/Centro/PainelAjuda/VBoxAjuda/BtnFecharAjuda, 22)


func _on_btn_iniciar_pressed():
	# Nova partida: zera o progresso (chaves, pontos, moedas) antes de escolher o modo.
	DadosGlobais.reiniciar_jogo()
	# Muda da tela de menu para a tela de seleção de modo (1P/2P)
	get_tree().change_scene_to_file("res://SelecaoModo.tscn")


func _on_btn_como_jogar_pressed():
	$AjudaFundo.visible = true


func _on_btn_fechar_ajuda_pressed():
	$AjudaFundo.visible = false


func _on_btn_sair_pressed():
	get_tree().quit()
