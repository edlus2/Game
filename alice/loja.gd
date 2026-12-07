extends Control
# Loja de poções: Poção de HP (10 moedas) e Poção de MP (15 moedas).
# Preços e efeitos não mudaram — só a tela ficou organizada, com
# preço, quantidade e uma mensagem quando compra ou falta moeda.

const Estilo := preload("res://estilo_telas.gd")

# O @onready carrega o nó assim que a cena abre.
@onready var texto_moedas = %MoedasLabel
@onready var qtd_hp = $Centro/Painel/VBox/LinhaHP/QtdHP
@onready var qtd_mp = $Centro/Painel/VBox/LinhaMP/QtdMP
@onready var btn_hp = $Centro/Painel/VBox/LinhaHP/BtnComprarHP
@onready var btn_mp = $Centro/Painel/VBox/LinhaMP/BtnComprarMP
@onready var mensagem = $Centro/Painel/VBox/Mensagem

const PRECO_HP := 10
const PRECO_MP := 15


func _ready():
	$Centro/Painel.add_theme_stylebox_override("panel", Estilo.caixa_painel())
	Estilo.titulo($Centro/Painel/VBox/Titulo, 44)
	Estilo.estilizar_botao(btn_hp, 22)
	Estilo.estilizar_botao(btn_mp, 22)
	Estilo.estilizar_botao($Centro/Painel/VBox/BtnSair, 24)
	atualizar_tela()


func atualizar_tela():
	texto_moedas.text = "Suas Moedas: " + str(DadosGlobais.moedas)
	qtd_hp.text = "x" + str(DadosGlobais.inventario["porcoes"])
	qtd_mp.text = "x" + str(DadosGlobais.inventario["porcoes_mp"])
	# O botão apaga quando não dá para pagar.
	btn_hp.disabled = DadosGlobais.moedas < PRECO_HP
	btn_mp.disabled = DadosGlobais.moedas < PRECO_MP


func _mostrar_mensagem(texto: String, ok: bool) -> void:
	mensagem.text = texto
	mensagem.add_theme_color_override("font_color", Estilo.VERDE_MSG if ok else Estilo.VERMELHO_MSG)


func _on_btn_comprar_hp_pressed():
	if DadosGlobais.moedas >= PRECO_HP:
		DadosGlobais.moedas -= PRECO_HP
		DadosGlobais.inventario["porcoes"] += 1
		Sons.tocar("loja")
		print("Comprou Poção HP!")
		_mostrar_mensagem("Comprou Poção de HP!", true)
		atualizar_tela()
	else:
		Sons.tocar("erro")
		print("Moedas insuficientes!")
		_mostrar_mensagem("Moedas insuficientes!", false)


func _on_btn_comprar_mp_pressed():
	if DadosGlobais.moedas >= PRECO_MP:
		DadosGlobais.moedas -= PRECO_MP
		DadosGlobais.inventario["porcoes_mp"] += 1
		Sons.tocar("loja")
		print("Comprou Poção MP!")
		_mostrar_mensagem("Comprou Poção de MP!", true)
		atualizar_tela()
	else:
		Sons.tocar("erro")
		print("Moedas insuficientes!")
		_mostrar_mensagem("Moedas insuficientes!", false)


func _on_btn_sair_pressed():
	Sons.tocar("clique")
	# Desbloqueia o movimento do mapa caso estivesse travado
	DadosGlobais.menu_aberto = false
	# Volta para o tabuleiro de onde a loja foi aberta (mapa antigo ou hub).
	get_tree().change_scene_to_file(DadosGlobais.cena_anterior if DadosGlobais.cena_anterior != "" else "res://MapaMundi.tscn")
