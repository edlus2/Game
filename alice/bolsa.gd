extends Control

# Bolsa redesenhada: painel central com título, linha de status
# (nível, XP, HP, MP, ataque, defesa e moedas) e abas em ordem
# Poções (0), Magias (1) e Equipamentos (2). Cada item fica numa
# linha com nome, quantidade e botão — sem texto cortado ou solto.

@onready var status_label = $Painel/Margem/VBox/StatusLabel
@onready var tab_container = $Painel/Margem/VBox/TabContainer
@onready var linha_hp = $Painel/Margem/VBox/TabContainer/Pocoes/LinhaHP
@onready var linha_mp = $Painel/Margem/VBox/TabContainer/Pocoes/LinhaMP
@onready var btn_usar_hp = $Painel/Margem/VBox/TabContainer/Pocoes/LinhaHP/BtnUsarHPBolsa
@onready var btn_usar_mp = $Painel/Margem/VBox/TabContainer/Pocoes/LinhaMP/BtnUsarMPBolsa
@onready var qtd_hp = $Painel/Margem/VBox/TabContainer/Pocoes/LinhaHP/QtdHP
@onready var qtd_mp = $Painel/Margem/VBox/TabContainer/Pocoes/LinhaMP/QtdMP
@onready var linha_fogo = $Painel/Margem/VBox/TabContainer/Magia/LinhaFogo
@onready var linha_agua = $Painel/Margem/VBox/TabContainer/Magia/LinhaAgua
@onready var linha_espada = $Painel/Margem/VBox/TabContainer/Equipamento/LinhaEspada

func _ready():
	# Títulos bonitos das abas (o nome do nó fica simples em ASCII).
	tab_container.set_tab_title(0, "Poções")
	tab_container.set_tab_title(1, "Magias")
	tab_container.set_tab_title(2, "Equipamentos")
	atualizar_dados()
	verificar_contexto()

func atualizar_dados():
	# 1. Linha de status com nível, XP e todos os atributos.
	status_label.text = "Nv " + str(DadosGlobais.nivel) + "  •  XP: " + str(DadosGlobais.xp) + "/" + str(DadosGlobais.xp_para_proximo_nivel()) + "  •  HP: " + str(DadosGlobais.hp_atual) + "/" + str(DadosGlobais.hp_max) + "  •  MP: " + str(DadosGlobais.mp_atual) + "/" + str(DadosGlobais.mp_max) + "  •  Ataque: " + str(DadosGlobais.ataque) + "  •  Defesa: " + str(DadosGlobais.defesa) + "  •  Moedas: " + str(DadosGlobais.moedas)

	# 2. Poções: quantidade na linha e botão "Usar" apagado se for 0.
	qtd_hp.text = "x" + str(DadosGlobais.inventario["porcoes"])
	btn_usar_hp.disabled = DadosGlobais.inventario["porcoes"] <= 0
	qtd_mp.text = "x" + str(DadosGlobais.inventario["porcoes_mp"])
	btn_usar_mp.disabled = DadosGlobais.inventario["porcoes_mp"] <= 0

	# 3. Magias: a linha some se a magia não estiver desbloqueada.
	linha_fogo.visible = DadosGlobais.magias_desbloqueadas["fogo"]
	linha_agua.visible = DadosGlobais.magias_desbloqueadas["agua"]

	# 4. Equipamentos: a linha some se o item não estiver com o jogador.
	linha_espada.visible = DadosGlobais.equipamentos_possuidos["espada_ferro"]

func verificar_contexto():
	# Sem cena atual (ex.: cena instanciada fora do fluxo normal), mostra tudo.
	if get_tree().current_scene == null:
		return
	var cena_atual = get_tree().current_scene.name

	if cena_atual == "Luta":
		# Na luta só dá para usar poção: esconde as abas de Magias
		# (1) e Equipamentos (2) e abre direto na aba de Poções (0).
		tab_container.set_tab_hidden(1, true)
		tab_container.set_tab_hidden(2, true)
		tab_container.current_tab = 0

		# Esconde as abas no topo para parecer um menu único e
		# esconde o status (o HP/MP já está no HUD da luta).
		tab_container.tabs_visible = false
		status_label.visible = false

	else:
		# No mapa, mostra tudo de novo.
		tab_container.set_tab_hidden(1, false)
		tab_container.set_tab_hidden(2, false)
		tab_container.tabs_visible = true
		status_label.visible = true

# QUANDO FECHA A BOLSA (No botão FECHAR)
func _on_button_pressed():
	Sons.tocar("clique")
	visible = false
	DadosGlobais.menu_aberto = false # AQUI ESTÁ A TRAVA! Quando fecha a bolsa, libera o movimento.

# LÓGICA DE USAR A POÇÃO DE HP
func _on_btn_usar_porcao_pressed():
	# Verifica se tem poção E se a vida não está cheia
	if DadosGlobais.inventario["porcoes"] > 0 and DadosGlobais.hp_atual < DadosGlobais.hp_max:
		Sons.tocar("pocao")

		# 1. Gasta 1 poção e cura 20 de HP
		DadosGlobais.inventario["porcoes"] -= 1
		DadosGlobais.hp_atual += 20

		# 2. Impede que a vida passe do máximo
		if DadosGlobais.hp_atual > DadosGlobais.hp_max:
			DadosGlobais.hp_atual = DadosGlobais.hp_max

		# 3. Atualiza os textos da bolsa na mesma hora
		atualizar_dados()

		# 4. O "PULO DO GATO": Se estiver na batalha, gasta o turno!
		if get_tree().current_scene.name == "Luta":
			visible = false # Fecha a bolsa
			get_tree().current_scene.usar_item_passar_turno()

	elif DadosGlobais.inventario["porcoes"] <= 0:
		print("Você não tem mais poções!")
	else:
		print("Sua vida já está cheia!")

# LÓGICA DE USAR A POÇÃO DE MP
func _on_btn_usar_mp_bolsa_pressed():
	if DadosGlobais.inventario["porcoes_mp"] > 0:
		if DadosGlobais.mp_atual < DadosGlobais.mp_max:
			Sons.tocar("pocao")
			# Tira 1 poção e recupera o MP
			DadosGlobais.inventario["porcoes_mp"] -= 1
			DadosGlobais.mp_atual = min(DadosGlobais.mp_atual + DadosGlobais.mp_recuperado, DadosGlobais.mp_max)

			print("Você usou Poção de MP na bolsa!")

			# Atualiza os textos da bolsa na hora
			atualizar_dados()

			# Se estivermos na luta, avisa a cena de luta para atualizar também
			var cena_atual = get_tree().current_scene.name
			if cena_atual == "Luta":
				get_tree().current_scene.usar_item_passar_turno()
				visible = false # Fecha a bolsa na luta após usar
		else:
			print("Seu MP já está cheio!")
	else:
		print("Você não tem poções de MP!")


# --- FUNÇÕES DE CLICAR NAS MAGIAS E EQUIPAMENTOS NA BOLSA ---
# Como a bolsa é só para visualização, coloquei um print para mostrar que funciona.
# No futuro, podemos usar esses botões para trocar a espada equipada!

func _on_btn_fogo_pressed() -> void:
	print("Você está olhando a sua Magia de Fogo!")

func _on_btn_agua_pressed() -> void:
	print("Você está olhando a sua Magia de Água!")

func _on_btn_espada_pressed() -> void:
	print("A Espada de Ferro já está equipada!")
