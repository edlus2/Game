extends Control
# Tela inicial do Alice: título, botões grandes e ajuda (como jogar).
# Os botões CARREGAR JOGO e OPÇÕES foram removidos: não existe sistema
# de save nem de opções no jogo, então eles não faziam nada.

const Estilo := preload("res://estilo_telas.gd")
const Fundo := preload("res://fundo_telas.gd")


func _ready():
	# Imagem cobrindo a tela toda, alinhada no topo (o logo não é
	# cortado); se a janela mudar de tamanho, ajusta de novo.
	Fundo.ajustar_fundo_coberto($Fundo)
	get_viewport().size_changed.connect(func() -> void: Fundo.ajustar_fundo_coberto($Fundo))
	$Centro/Painel.add_theme_stylebox_override("panel", Estilo.caixa_painel())
	Estilo.titulo($Centro/Painel/VBox/Titulo, 52)
	Estilo.estilizar_botao($Centro/Painel/VBox/BtnIniciar, 26)
	Estilo.estilizar_botao($Centro/Painel/VBox/BtnComoJogar, 26)
	Estilo.estilizar_botao($Centro/Painel/VBox/BtnSair, 26)
	Estilo.estilizar_botao($Centro/Painel/VBox/BtnSom, 26)
	_atualizar_texto_som()
	$AjudaFundo/Centro/PainelAjuda.add_theme_stylebox_override("panel", Estilo.caixa_painel())
	Estilo.titulo($AjudaFundo/Centro/PainelAjuda/VBoxAjuda/TituloAjuda, 36)
	Estilo.estilizar_botao($AjudaFundo/Centro/PainelAjuda/VBoxAjuda/BtnFecharAjuda, 22)


func _on_btn_iniciar_pressed():
	Sons.tocar("clique")
	# Nova partida: zera o progresso (chaves, pontos, moedas) antes de escolher o modo.
	DadosGlobais.reiniciar_jogo()
	# Muda da tela de menu para a tela de seleção de modo (1P/2P)
	get_tree().change_scene_to_file("res://SelecaoModo.tscn")


func _on_btn_como_jogar_pressed():
	Sons.tocar("clique")
	$AjudaFundo.visible = true


func _on_btn_fechar_ajuda_pressed():
	Sons.tocar("clique")
	$AjudaFundo.visible = false


func _on_btn_sair_pressed():
	Sons.tocar("clique")
	get_tree().quit()


# Botão de mudo: desliga todos os efeitos (só em memória, sem salvar).
func _on_btn_som_pressed():
	var mudo := Sons.alternar_mudo()
	_atualizar_texto_som()
	# O clique só toca quando o som volta a ligar (mutado, não toca).
	Sons.tocar("clique")


func _atualizar_texto_som() -> void:
	$Centro/Painel/VBox/BtnSom.text = "SOM: DESLIGADO" if Sons.esta_mudo() else "SOM: LIGADO"
