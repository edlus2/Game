extends Control
const EstiloVisual := preload("res://estilo_visual.gd")
## Loja (v9): 4 abas — Naves, Soldados, Skins e Melhorias (upgrades
## permanentes da nave). Tudo com moedas do jogo (ganhas em batalha
## + bônus de lançamento da v2); nada de dinheiro real. Comprar
## desbloqueia; Equipar escolhe o que vai para a batalha. Sem saldo,
## o botão mostra "Sem moedas" e é clicável de propósito: clicar
## toca o som de erro (v4). Textos curtos ("COMPRAR — 900") para as
## 9 naves e 11 skins caberem numa só linha em 1152x648 sem cortar
## a última carta. As 3 skins por conquista (Caçador, Lenda Viva e
## Campeão) aparecem trancadas com o requisito até a conquista ser
## cumprida; depois, equipam sem custo.

var _aba: String = "nave"
var _linha: GridContainer
var _rotulo_moedas: Label
var _botoes_aba: Dictionary = {}
var _botoes_item: Dictionary = {}

func _ready() -> void:
	var fundo := EstiloVisual.criar_fundo()
	add_child(fundo)
	# Estrutura igual à do tutorial/opções (v7): área de rolagem com
	# o conteúdo e o VOLTAR fixo embaixo — com 8 tropas na grade,
	# tudo cabe em 1152x648.
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 8)
	add_child(v)
	var rolagem := ScrollContainer.new()
	rolagem.name = "RolagemLoja"
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(rolagem)
	var centro := CenterContainer.new()
	rolagem.add_child(centro)
	var conteudo := VBoxContainer.new()
	conteudo.add_theme_constant_override("separation", 12)
	conteudo.alignment = BoxContainer.ALIGNMENT_CENTER
	centro.add_child(conteudo)
	var titulo := Label.new()
	titulo.text = "LOJA"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 36)
	titulo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	conteudo.add_child(titulo)
	_rotulo_moedas = Label.new()
	_rotulo_moedas.name = "RotuloMoedas"
	_rotulo_moedas.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rotulo_moedas.add_theme_font_size_override("font_size", 20)
	_rotulo_moedas.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	conteudo.add_child(_rotulo_moedas)
	var abas := HBoxContainer.new()
	abas.alignment = BoxContainer.ALIGNMENT_CENTER
	abas.add_theme_constant_override("separation", 10)
	conteudo.add_child(abas)
	var grupo := ButtonGroup.new()
	for par in [["nave", "NAVES"], ["tropa", "SOLDADOS"], ["skin", "SKINS"], ["melhoria", "MELHORIAS"]]:
		var b := Button.new()
		b.text = String(par[1])
		EstiloVisual.aplicar_icone(b, "hangar" if String(par[0]) == "nave" else ("tropa" if String(par[0]) == "tropa" else ("conquistas" if String(par[0]) == "skin" else "opcoes")), 24)
		b.toggle_mode = true
		b.button_group = grupo
		b.button_pressed = String(par[0]) == _aba
		b.custom_minimum_size = Vector2(180, 46)
		b.add_theme_font_size_override("font_size", 18)
		var tipo := String(par[0])
		b.pressed.connect(func() -> void: _trocar_aba(tipo))
		abas.add_child(b)
		_botoes_aba[tipo] = b
	var centro_linha := CenterContainer.new()
	conteudo.add_child(centro_linha)
	# Grade de até 4 colunas (v7): com 13 tropas e 11 skins, 3-4
	# fileiras de 4 — os nomes cabem (antes, 8 cartas de 118 px
	# cortavam o nome e o VOLTAR caía fora da tela em 1152x648).
	_linha = GridContainer.new()
	_linha.columns = 4
	_linha.add_theme_constant_override("h_separation", 14)
	_linha.add_theme_constant_override("v_separation", 14)
	centro_linha.add_child(_linha)
	var centro_botao := CenterContainer.new()
	v.add_child(centro_botao)
	var b_voltar := Button.new()
	b_voltar.text = "VOLTAR"
	EstiloVisual.aplicar_icone(b_voltar, "voltar", 22)
	b_voltar.custom_minimum_size = Vector2(460, 48)
	b_voltar.add_theme_font_size_override("font_size", 18)
	b_voltar.pressed.connect(_ao_voltar)
	centro_botao.add_child(b_voltar)
	# Skins por conquista (v9): quem já cumpriu a conquista antes
	# da v9 ganha a skin na hora ao abrir a loja.
	Jogo.verificar_skins_conquista()
	_atualizar()

func _trocar_aba(tipo: String) -> void:
	Sons.tocar("clique")
	_aba = tipo
	_atualizar()

func _atualizar() -> void:
	_rotulo_moedas.text = "MOEDAS: %d" % Jogo.moedas
	for f in _linha.get_children():
		f.queue_free()
	_botoes_item.clear()
	# Largura adaptativa para a grade de até 4 colunas (v7): 4 cartas
	# de ~250 px por fileira, com o nome legível.
	var qtd := 0
	match _aba:
		"nave":
			qtd = Dados.ORDEM_NAVES.size()
		"tropa":
			qtd = Dados.ORDEM_TROPAS_LOJA.size()
		"skin":
			qtd = Dados.ORDEM_SKINS.size()
		"melhoria":
			qtd = Dados.ORDEM_MELHORIAS.size()
	var colunas := mini(qtd, 4)
	_linha.columns = colunas
	var largura := clampi(int((1060 - (colunas - 1) * 14) / colunas), 110, 280)
	match _aba:
		"nave":
			for id in Dados.ORDEM_NAVES:
				_linha.add_child(_cartao_nave(id, largura))
		"tropa":
			for id in Dados.ORDEM_TROPAS_LOJA:
				_linha.add_child(_cartao_tropa(id, largura))
		"skin":
			for id in Dados.ORDEM_SKINS:
				_linha.add_child(_cartao_skin(id, largura))
		"melhoria":
			for id in Dados.ORDEM_MELHORIAS:
				_linha.add_child(_cartao_melhoria(id, largura))

func _linhas_nave(id: String) -> Array:
	var d: Dictionary = Dados.NAVES[id]
	var linhas: Array = []
	linhas.append("Velocidade: %s" % _pct(float(d["vel_mult"])))
	linhas.append("Vida: %s" % _pct(float(d["hp_mult"])))
	linhas.append("Dano: %s" % _pct(float(d["dano_mult"])))
	linhas.append("Ataque: %s" % _pct(1.0 / float(d["int_mult"])))
	return linhas

func _pct(mult: float) -> String:
	if mult > 1.0:
		return "+%d%%" % int(round((mult - 1.0) * 100.0))
	if mult < 1.0:
		return "-%d%%" % int(round((1.0 - mult) * 100.0))
	return "normal"

func _cartao_base(nome: String, descricao: String, linhas: Array, preco: int, tipo: String, id: String, largura: int = 280, amostra_cor: Color = Color(-1, -1, -1), travado: bool = false) -> PanelContainer:
	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(largura, 310)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	painel.add_child(v)
	var rot := Label.new()
	rot.text = nome.to_upper()
	rot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rot.add_theme_font_size_override("font_size", 20)
	rot.clip_text = true # Carta estreita (8 skins): o nome não alarga nada.
	rot.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	v.add_child(rot)
	if amostra_cor.r >= 0.0:
		var centro_amostra := CenterContainer.new()
		var amostra := ColorRect.new()
		amostra.color = amostra_cor
		amostra.custom_minimum_size = Vector2(90, 40)
		centro_amostra.add_child(amostra)
		v.add_child(centro_amostra)
	var desc := Label.new()
	desc.text = descricao
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(desc)
	for linha in linhas:
		var l := Label.new()
		l.text = String(linha)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 16)
		v.add_child(l)
	var rot_preco := Label.new()
	# Skin por conquista trancada (v9): o preço é o requisito.
	rot_preco.text = "Desbloqueada por conquista" if travado else ("Já é sua" if preco <= 0 else "%d moedas" % preco)
	rot_preco.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rot_preco.add_theme_font_size_override("font_size", 16)
	rot_preco.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	v.add_child(rot_preco)
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 44)
	b.add_theme_font_size_override("font_size", 15)
	b.clip_text = true # Não deixa o texto do botão alargar a carta
	# e estourar a linha em 1152x648 (v4: 6 naves e 7 skins).
	if travado:
		# Skin por conquista trancada (v9): botão travado, sem compra.
		b.text = "🔒 BLOQUEADA"
		b.disabled = true
		v.add_child(b)
		_botoes_item[id] = b
		return painel
	var t := tipo
	var i: String = id
	b.pressed.connect(func() -> void: _acao_item(t, i))
	v.add_child(b)
	_botoes_item[id] = b
	_atualizar_botao(tipo, id, b)
	return painel

func _atualizar_botao(tipo: String, id: String, b: Button) -> void:
	var equipado := false
	if tipo == "nave":
		equipado = Jogo.nave_equipada == id
	elif tipo == "skin":
		equipado = Jogo.skin_equipada == id
	elif tipo == "tropa":
		equipado = false # Tropas não têm "equipar": vão para o Hangar.
	if equipado:
		b.text = "EQUIPADA ✓"
		b.disabled = true
		return
	if Jogo.possui(tipo, id):
		if tipo == "tropa":
			b.text = "COMPRADA ✓"
			b.disabled = true
		else:
			b.text = "EQUIPAR"
			b.disabled = false
		return
	var preco := Jogo.preco_de(tipo, id)
	if Jogo.moedas >= preco:
		b.text = "COMPRAR — %d" % preco
		b.disabled = false
	else:
		# Clicável de propósito (v4): clicar sem saldo toca o som de erro.
		b.text = "Sem moedas"
		b.disabled = false

func _acao_item(tipo: String, id: String) -> void:
	if tipo == "melhoria":
		if Jogo.comprar_melhoria(id):
			Sons.tocar("comprar")
		else:
			Sons.tocar("erro")
		_atualizar()
		return
	if Jogo.possui(tipo, id):
		if tipo == "nave":
			Jogo.equipar_nave(id)
			Sons.tocar("equipar")
		elif tipo == "skin":
			Jogo.equipar_skin(id)
			Sons.tocar("equipar")
		_atualizar()
		return
	if Jogo.comprar(tipo, id):
		Sons.tocar("comprar")
	else:
		Sons.tocar("erro")
	_atualizar()

func _cartao_nave(id: String, largura: int = 280) -> PanelContainer:
	var d: Dictionary = Dados.NAVES[id]
	return _cartao_base(String(d["nome"]), String(d["descricao"]), _linhas_nave(id), int(d["preco"]), "nave", id, largura)

func _cartao_tropa(id: String, largura: int = 280) -> PanelContainer:
	var d: Dictionary = Dados.TROPAS[id]
	var linhas: Array = [
		"Custo: $%d de energia" % int(d["custo"]),
		"Vida: %d" % int(d["hp"]),
		"Dano: %d" % int(d["dano"]),
		"Velocidade: %.0f" % float(d["velocidade"]),
		"Alcance: %.0f" % float(d["alcance"]),
		"Recarga: %.0fs" % float(d["cooldown"]),
	]
	if float(d.get("area", 0.0)) > 0.0:
		linhas.append("Dano em área: %.0f m" % float(d["area"]))
	if float(d.get("cura", 0.0)) > 0.0:
		linhas.append("Cura aliados: %.0f HP/s" % float(d["cura"]))
	return _cartao_base(String(d["nome"]), String(d["descricao"]), linhas, int(d["preco_moedas"]), "tropa", id, largura)

func _cartao_skin(id: String, largura: int = 280) -> PanelContainer:
	var d: Dictionary = Dados.SKINS[id]
	var linhas: Array = ["Muda a cor da nave e das tropas do jogador."]
	# Skins animadas (v11): o efeito visual pulsa na batalha.
	match String(d.get("efeito", "")):
		"neon":
			linhas.append("✨ Efeito animado: brilho pulsante ciano ↔ magenta.")
		"camuflagem":
			linhas.append("✨ Efeito animado: tons de verde alternando devagar.")
		"galaxia":
			linhas.append("✨ Efeito animado: roxo escuro com estrelas cintilantes.")
	# Skin por conquista (v9): trancada até cumprir o requisito,
	# com o requisito escrito na carta; depois, equipa sem custo.
	if Dados.SKINS_CONQUISTA.has(id) and not Jogo.possui("skin", id):
		var req: Dictionary = Dados.SKINS_CONQUISTA[id]
		linhas.append("🔒 Desbloqueada por conquista")
		linhas.append("Requisito: %s" % String(req["requisito"]))
		return _cartao_base(String(d["nome"]), "Visual por código, sem arquivos.", linhas, 0, "skin", id, largura, Color(d["cor"]), true)
	return _cartao_base(String(d["nome"]), "Visual por código, sem arquivos.", linhas, int(d["preco"]), "skin", id, largura, Color(d["cor"]))

## Cartão de melhoria permanente (v6): mostra o nível atual (Nv x/5),
## o bônus do próximo nível e o preço dele; no máximo, "MÁXIMO ✓".
func _cartao_melhoria(id: String, largura: int = 280) -> PanelContainer:
	var d: Dictionary = Dados.MELHORIAS[id]
	var nivel := Jogo.nivel_melhoria(id)
	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(largura, 310)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	painel.add_child(v)
	var rot := Label.new()
	rot.text = String(d["nome"]).to_upper()
	rot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rot.add_theme_font_size_override("font_size", 20)
	rot.clip_text = true
	rot.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	v.add_child(rot)
	var desc := Label.new()
	desc.text = String(d["descricao"])
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(desc)
	var l_nivel := Label.new()
	l_nivel.text = "Nível atual: %d / %d" % [nivel, Dados.MELHORIA_NIVEIS]
	l_nivel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l_nivel.add_theme_font_size_override("font_size", 16)
	v.add_child(l_nivel)
	var l_bonus := Label.new()
	if nivel < Dados.MELHORIA_NIVEIS:
		var pct := int(round(float(d["bonus"]) * 100.0))
		if id == "reator":
			l_bonus.text = "Próximo nível: +20 energia máx e +%d%% regen" % pct
		elif id == "blindagem":
			l_bonus.text = "Próximo nível: +%d%% de HP" % pct
		else:
			l_bonus.text = "Próximo nível: +%d%% de dano" % pct
	else:
		l_bonus.text = "Bônus total: +%d%%" % int(round(float(d["bonus"]) * 100.0 * float(nivel)))
	l_bonus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l_bonus.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l_bonus.add_theme_font_size_override("font_size", 16)
	v.add_child(l_bonus)
	var rot_preco := Label.new()
	var preco := Jogo.preco_melhoria(id)
	rot_preco.text = "Nível máximo" if preco < 0 else "%d moedas" % preco
	rot_preco.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rot_preco.add_theme_font_size_override("font_size", 16)
	rot_preco.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	v.add_child(rot_preco)
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 44)
	b.add_theme_font_size_override("font_size", 15)
	b.clip_text = true
	var mid: String = id
	b.pressed.connect(func() -> void: _acao_item("melhoria", mid))
	v.add_child(b)
	_botoes_item[id] = b
	if preco < 0:
		b.text = "MÁXIMO ✓"
		b.disabled = true
	elif Jogo.moedas >= preco:
		b.text = "COMPRAR — %d" % preco
		b.disabled = false
	else:
		# Clicável de propósito: clicar sem saldo toca o som de erro.
		b.text = "Sem moedas"
		b.disabled = false
	return painel

func _ao_voltar() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://menu.tscn")
