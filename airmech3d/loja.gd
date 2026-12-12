extends Control
const EstiloVisual := preload("res://estilo_visual.gd")
## Loja (v9; vitrine 3D na v15): 4 abas — Naves, Soldados, Skins e Melhorias (upgrades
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
var _rolagem: ScrollContainer = null
# Vitrine 3D (v15): modelo da nave/skin selecionada girando num
# SubViewport por código, ao lado da grade (rolagem intacta).
var _vitrine_nave_id := ""
var _vitrine_skin_id := ""
var _vitrine_pivo: Node3D = null
var _vitrine_modelo: Nave = null
var _vitrine_nome: Label = null
var _vitrine_detalhe: Label = null
var _vitrine_status: Label = null
var _botoes_vitrine: Dictionary = {}
var _cartoes: Dictionary = {}
# Comparação, ordenação e filtro (v21).
var _comparacao: Array[String] = [] # Até 2 chaves "tipo:id".
var _painel_comparacao: PanelContainer = null
var _ordenacao: String = "padrao"
var _filtro: String = "todos"
var _rotulo_comparacao: Label = null

func _ready() -> void:
	_aba = Jogo.ultima_aba_loja # v19: abre na aba onde parou.
	var fundo := EstiloVisual.criar_fundo()
	add_child(fundo)
	_vitrine_nave_id = Jogo.nave_equipada
	_vitrine_skin_id = Jogo.skin_equipada
	# Layout v15: grade à esquerda (com rolagem) + vitrine 3D fixa
	# à direita. Cabe em 1152x648 sem cortar o VOLTAR.
	var margem := MarginContainer.new()
	margem.set_anchors_preset(Control.PRESET_FULL_RECT)
	for lado in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margem.add_theme_constant_override(lado, 14)
	add_child(margem)
	var horizontal := HBoxContainer.new()
	horizontal.add_theme_constant_override("separation", 14)
	margem.add_child(horizontal)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	horizontal.add_child(v)
	v.add_child(EstiloVisual.titulo_tela("LOJA", 32))
	v.add_child(EstiloVisual.linha_decorativa(420.0))
	var linha_moedas := HBoxContainer.new()
	linha_moedas.alignment = BoxContainer.ALIGNMENT_CENTER
	linha_moedas.add_theme_constant_override("separation", 7)
	v.add_child(linha_moedas)
	var icone_moeda := TextureRect.new()
	icone_moeda.custom_minimum_size = Vector2(24, 24)
	icone_moeda.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone_moeda.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icone_moeda.texture = EstiloVisual.icone("moeda", 28)
	linha_moedas.add_child(icone_moeda)
	_rotulo_moedas = Label.new()
	_rotulo_moedas.name = "RotuloMoedas"
	_rotulo_moedas.add_theme_font_override("font", EstiloVisual.fonte_espacada(1))
	_rotulo_moedas.add_theme_font_size_override("font_size", 19)
	_rotulo_moedas.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	linha_moedas.add_child(_rotulo_moedas)
	var abas := HBoxContainer.new()
	abas.alignment = BoxContainer.ALIGNMENT_CENTER
	abas.add_theme_constant_override("separation", 10)
	v.add_child(abas)
	var grupo := ButtonGroup.new()
	for par in [["nave", "NAVES"], ["tropa", "SOLDADOS"], ["skin", "SKINS"], ["melhoria", "MELHORIAS"]]:
		var b := Button.new()
		b.text = String(par[1])
		EstiloVisual.aplicar_icone(b, "hangar" if String(par[0]) == "nave" else ("tropa" if String(par[0]) == "tropa" else ("conquistas" if String(par[0]) == "skin" else "opcoes")), 22)
		b.toggle_mode = true
		b.button_group = grupo
		b.button_pressed = String(par[0]) == _aba
		b.custom_minimum_size = Vector2(172, 44)
		b.add_theme_font_size_override("font_size", 17)
		var tipo := String(par[0])
		b.pressed.connect(func() -> void: _trocar_aba(tipo))
		abas.add_child(b)
		_botoes_aba[tipo] = b
	# Ferramentas da v21: ordenar, filtrar e comparar dois itens.
	var ferramentas := HBoxContainer.new()
	ferramentas.alignment = BoxContainer.ALIGNMENT_CENTER
	ferramentas.add_theme_constant_override("separation", 10)
	v.add_child(ferramentas)
	var rot_ord := Label.new()
	rot_ord.text = "Ordenar:"
	ferramentas.add_child(rot_ord)
	var op_ord := OptionButton.new()
	op_ord.name = "OrdenacaoLojaV21"
	op_ord.custom_minimum_size = Vector2(150, 34)
	op_ord.add_item("Padrão", 0)
	op_ord.add_item("Preço: menor", 1)
	op_ord.add_item("Preço: maior", 2)
	op_ord.add_item("Força", 3)
	op_ord.item_selected.connect(_ao_ordenacao)
	ferramentas.add_child(op_ord)
	var rot_filtro := Label.new()
	rot_filtro.text = "Mostrar:"
	ferramentas.add_child(rot_filtro)
	var op_filtro := OptionButton.new()
	op_filtro.name = "FiltroLojaV21"
	op_filtro.custom_minimum_size = Vector2(160, 34)
	op_filtro.add_item("Todos", 0)
	op_filtro.add_item("Possuídos", 1)
	op_filtro.add_item("Não possuídos", 2)
	op_filtro.item_selected.connect(_ao_filtro)
	ferramentas.add_child(op_filtro)
	_rotulo_comparacao = Label.new()
	_rotulo_comparacao.name = "RotuloComparacaoV21"
	_rotulo_comparacao.text = "⇄ no cartão compara 2 itens"
	_rotulo_comparacao.add_theme_font_size_override("font_size", 13)
	_rotulo_comparacao.add_theme_color_override("font_color", EstiloVisual.COR_TEXTO_SEC)
	ferramentas.add_child(_rotulo_comparacao)
	_rolagem = ScrollContainer.new()
	_rolagem.name = "RolagemLoja"
	_rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(_rolagem)
	var centro_linha := CenterContainer.new()
	_rolagem.add_child(centro_linha)
	# Grade de 3 colunas ao lado da vitrine (v15).
	_linha = GridContainer.new()
	_linha.columns = 3
	_linha.add_theme_constant_override("h_separation", 14)
	_linha.add_theme_constant_override("v_separation", 14)
	centro_linha.add_child(_linha)
	var centro_botao := CenterContainer.new()
	v.add_child(centro_botao)
	var b_voltar := Button.new()
	b_voltar.text = "VOLTAR"
	EstiloVisual.aplicar_icone(b_voltar, "voltar", 22)
	b_voltar.custom_minimum_size = Vector2(420, 46)
	b_voltar.add_theme_font_size_override("font_size", 18)
	b_voltar.pressed.connect(_ao_voltar)
	centro_botao.add_child(b_voltar)
	horizontal.add_child(_criar_painel_vitrine())
	# Skins por conquista (v9): quem já cumpriu a conquista antes
	# da v9 ganha a skin na hora ao abrir a loja.
	Jogo.verificar_skins_conquista()
	_atualizar()
	_selecionar_vitrine("nave", _vitrine_nave_id, false)

func _process(delta: float) -> void:
	if _vitrine_pivo != null and is_instance_valid(_vitrine_pivo):
		_vitrine_pivo.rotation.y += delta * 0.55
	if _vitrine_modelo != null and is_instance_valid(_vitrine_modelo):
		_vitrine_modelo.atualizar_vitrine(delta)

## Painel da vitrine 3D (v15): SubViewport próprio com luz, câmera,
## plataforma e o modelo da nave girando devagar.
func _criar_painel_vitrine() -> PanelContainer:
	var painel := PanelContainer.new()
	painel.name = "Vitrine3DLojaV15"
	painel.custom_minimum_size = Vector2(312, 0)
	EstiloVisual.aplicar_moldura(painel)
	var margem := MarginContainer.new()
	for lado in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margem.add_theme_constant_override(lado, 12)
	painel.add_child(margem)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	margem.add_child(v)
	v.add_child(EstiloVisual.cabecalho_secao("VITRINE 3D", 19))
	var container := SubViewportContainer.new()
	container.name = "ContainerVitrineV15"
	container.custom_minimum_size = Vector2(286, 302)
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(container)
	var viewport := SubViewport.new()
	viewport.name = "SubViewportVitrineV15"
	viewport.size = Vector2i(572, 604)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	container.add_child(viewport)
	var ambiente := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.004, 0.008, 0.02)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.68, 0.92)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = Jogo.qualidade >= 2
	ambiente.environment = env
	viewport.add_child(ambiente)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-42, -34, 0)
	luz.light_energy = 1.25
	luz.shadow_enabled = false
	viewport.add_child(luz)
	var preenchimento := OmniLight3D.new()
	preenchimento.position = Vector3(-4, 3, 6)
	preenchimento.light_color = Color(0.45, 0.75, 1.0)
	preenchimento.light_energy = 1.1
	preenchimento.omni_range = 16.0
	viewport.add_child(preenchimento)
	var camera := Camera3D.new()
	camera.name = "CameraVitrineV15"
	camera.position = Vector3(0, 2.9, 10.6)
	camera.fov = 42.0
	viewport.add_child(camera)
	camera.environment = env
	# v20 (bug): look_at_from_position — o SubViewport ainda não
	# está na árvore aqui e look_at logava erro a cada abertura.
	camera.look_at_from_position(camera.position, Vector3(0, 1.05, 0), Vector3.UP)
	# Plataforma e anel dourado sob a nave.
	var plataforma := MeshInstance3D.new()
	plataforma.name = "PlataformaVitrineV15"
	var cilindro := CylinderMesh.new()
	cilindro.top_radius = 3.15
	cilindro.bottom_radius = 3.5
	cilindro.height = 0.28
	plataforma.mesh = cilindro
	plataforma.position.y = -1.05
	var mat_plataforma := StandardMaterial3D.new()
	mat_plataforma.albedo_color = Color(0.10, 0.14, 0.22)
	mat_plataforma.roughness = 0.45
	mat_plataforma.metallic = 0.35
	plataforma.material_override = mat_plataforma
	viewport.add_child(plataforma)
	var anel := MeshInstance3D.new()
	anel.name = "AnelVitrineV15"
	var toro := TorusMesh.new()
	toro.inner_radius = 2.92
	toro.outer_radius = 3.14
	anel.mesh = toro
	anel.rotation.x = PI * 0.5
	anel.position.y = -0.88
	var mat_anel := StandardMaterial3D.new()
	mat_anel.albedo_color = Color(1.0, 0.78, 0.28)
	mat_anel.emission_enabled = true
	mat_anel.emission = Color(0.95, 0.62, 0.14)
	mat_anel.emission_energy_multiplier = 1.4
	anel.material_override = mat_anel
	viewport.add_child(anel)
	_vitrine_pivo = Node3D.new()
	_vitrine_pivo.name = "ModeloVitrineV15"
	_vitrine_pivo.rotation.y = 0.65
	viewport.add_child(_vitrine_pivo)
	_vitrine_nome = Label.new()
	_vitrine_nome.name = "RotuloVitrineNomeV15"
	_vitrine_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vitrine_nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_vitrine_nome.add_theme_font_size_override("font_size", 20)
	_vitrine_nome.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	v.add_child(_vitrine_nome)
	_vitrine_detalhe = Label.new()
	_vitrine_detalhe.name = "RotuloVitrineDetalheV15"
	_vitrine_detalhe.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vitrine_detalhe.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_vitrine_detalhe.add_theme_font_size_override("font_size", 15)
	v.add_child(_vitrine_detalhe)
	_vitrine_status = Label.new()
	_vitrine_status.name = "RotuloVitrineStatusV15"
	_vitrine_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vitrine_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_vitrine_status.add_theme_font_size_override("font_size", 16)
	_vitrine_status.add_theme_color_override("font_color", Color(0.55, 0.95, 0.65))
	v.add_child(_vitrine_status)
	var dica := Label.new()
	dica.text = "Toque em VER NA VITRINE numa nave ou skin."
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dica.add_theme_font_size_override("font_size", 13)
	dica.add_theme_color_override("font_color", Color(0.78, 0.84, 0.95))
	v.add_child(dica)
	return painel

## Seleciona nave/skin na vitrine (v15) e troca o modelo na hora.
## Nave selecionada usa a skin equipada; skin selecionada usa a
## nave equipada com aquela skin aplicada (mesmo trancada).
func _selecionar_vitrine(tipo: String, id: String, tocar: bool = true) -> void:
	if tipo == "nave" and Dados.NAVES.has(id):
		_vitrine_nave_id = id
		_vitrine_skin_id = Jogo.skin_equipada
	elif tipo == "skin" and Dados.SKINS.has(id):
		_vitrine_nave_id = Jogo.nave_equipada
		_vitrine_skin_id = id
	else:
		return
	if tocar:
		Sons.tocar("clique")
	_atualizar_modelo_vitrine()
	_atualizar_destaques_vitrine()

func _atualizar_modelo_vitrine() -> void:
	if _vitrine_pivo == null or not is_instance_valid(_vitrine_pivo):
		return
	for filho in _vitrine_pivo.get_children():
		_vitrine_pivo.remove_child(filho)
		filho.queue_free()
	_vitrine_modelo = Nave.new()
	_vitrine_modelo.name = "NaveVitrineV15"
	_vitrine_modelo.vitrine = true
	_vitrine_modelo.vitrine_nave_id = _vitrine_nave_id
	_vitrine_modelo.vitrine_skin_id = _vitrine_skin_id
	_vitrine_modelo.dono = 0
	_vitrine_modelo.e_jogador = true
	_vitrine_modelo.position.y = 1.1
	_vitrine_modelo.scale = Vector3.ONE * 1.02
	_vitrine_pivo.add_child(_vitrine_modelo)
	_vitrine_pivo.set_meta("nave_id", _vitrine_nave_id)
	_vitrine_pivo.set_meta("skin_id", _vitrine_skin_id)
	var nome_nave := String(Dados.NAVES[_vitrine_nave_id]["nome"])
	var nome_skin := String(Dados.SKINS[_vitrine_skin_id]["nome"])
	if _vitrine_nome != null:
		_vitrine_nome.text = "%s\nSkin: %s" % [nome_nave.to_upper(), nome_skin]
	if _vitrine_detalhe != null:
		_vitrine_detalhe.text = "%s\n%s" % [String(Dados.NAVES[_vitrine_nave_id]["descricao"]), "  •  ".join(PackedStringArray(_linhas_nave(_vitrine_nave_id)))]
	if _vitrine_status != null:
		if _vitrine_nave_id == Jogo.nave_equipada and _vitrine_skin_id == Jogo.skin_equipada:
			_vitrine_status.text = "Equipada agora ✓"
		elif Dados.SKINS_CONQUISTA.has(_vitrine_skin_id) and not Jogo.possui("skin", _vitrine_skin_id):
			_vitrine_status.text = "🔒 %s" % String(Dados.SKINS_CONQUISTA[_vitrine_skin_id]["requisito"])
		elif not Jogo.possui("nave", _vitrine_nave_id):
			_vitrine_status.text = "Nave: %d moedas" % Jogo.preco_de("nave", _vitrine_nave_id)
		elif not Jogo.possui("skin", _vitrine_skin_id):
			_vitrine_status.text = "Skin: %d moedas" % Jogo.preco_de("skin", _vitrine_skin_id)
		else:
			_vitrine_status.text = "Já é sua — equipe no cartão."

func _atualizar_destaques_vitrine() -> void:
	for chave in _botoes_vitrine.keys():
		var partes := String(chave).split(":")
		var selecionado := (partes[0] == "nave" and partes[1] == _vitrine_nave_id and _aba == "nave") or (partes[0] == "skin" and partes[1] == _vitrine_skin_id and _aba == "skin")
		var b := _botoes_vitrine[chave] as Button
		if b != null and is_instance_valid(b):
			b.text = "NA VITRINE ✓" if selecionado else "👁 VER NA VITRINE"
	for chave in _cartoes.keys():
		var partes := String(chave).split(":")
		var selecionado := (partes[0] == "nave" and partes[1] == _vitrine_nave_id and _aba == "nave") or (partes[0] == "skin" and partes[1] == _vitrine_skin_id and _aba == "skin")
		var painel := _cartoes[chave] as PanelContainer
		if painel != null and is_instance_valid(painel):
			EstiloVisual.aplicar_cartao(painel, selecionado)

func _trocar_aba(tipo: String) -> void:
	Sons.tocar("clique")
	_aba = tipo
	Jogo.registrar_aba_loja(tipo)
	_atualizar(false)
	if _rolagem != null:
		_rolagem.scroll_vertical = 0
	_atualizar_destaques_vitrine()

func _atualizar(restaurar_rolagem: bool = true) -> void:
	_rotulo_moedas.text = "MOEDAS: %d" % Jogo.moedas
	var rolagem_antes := _rolagem.scroll_vertical if _rolagem != null else 0
	for f in _linha.get_children():
		_linha.remove_child(f)
		f.queue_free()
	_botoes_item.clear()
	_botoes_vitrine.clear()
	_cartoes.clear()
	# Grade de 3 colunas ao lado da vitrine (v15).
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
	var colunas := mini(qtd, 3)
	_linha.columns = colunas
	var largura := clampi(int((762 - (colunas - 1) * 14) / colunas), 150, 280)
	# v21: ordem e filtro escolhidos nas ferramentas.
	for id in _ids_ordenados():
		match _aba:
			"nave":
				_linha.add_child(_cartao_nave(id, largura))
			"tropa":
				_linha.add_child(_cartao_tropa(id, largura))
			"skin":
				_linha.add_child(_cartao_skin(id, largura))
			"melhoria":
				_linha.add_child(_cartao_melhoria(id, largura))
	_atualizar_destaques_vitrine()
	if restaurar_rolagem and _rolagem != null and rolagem_antes > 0:
		_restaurar_rolagem.call_deferred(rolagem_antes)

func _restaurar_rolagem(valor: int) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if _rolagem != null and is_instance_valid(_rolagem):
		_rolagem.scroll_vertical = valor

func _linhas_nave(id: String) -> Array:
	var d: Dictionary = Dados.NAVES[id]
	var linhas: Array = []
	linhas.append("Velocidade: %s" % _pct(float(d["vel_mult"])))
	linhas.append("Vida: %s" % _pct(float(d["hp_mult"])))
	linhas.append("Dano: %s" % _pct(float(d["dano_mult"])))
	linhas.append("Ataque: %s" % _pct(1.0 / float(d["int_mult"])))
	if float(d.get("area_ataque", 0.0)) > 0.0:
		linhas.append("Tiro em área: %.1f m" % float(d["area_ataque"]))
	return linhas

func _pct(mult: float) -> String:
	if mult > 1.0:
		return "+%d%%" % int(round((mult - 1.0) * 100.0))
	if mult < 1.0:
		return "-%d%%" % int(round((1.0 - mult) * 100.0))
	return "normal"

func _cartao_base(nome: String, descricao: String, linhas: Array, preco: int, tipo: String, id: String, largura: int = 280, amostra_cor: Color = Color(-1, -1, -1), travado: bool = false) -> PanelContainer:
	var painel := PanelContainer.new()
	painel.name = "CartaoLoja_%s_%s" % [tipo, id]
	painel.set_meta("tipo", tipo)
	painel.set_meta("item_id", id)
	painel.custom_minimum_size = Vector2(largura, 442 if tipo in ["nave", "skin"] else 404)
	EstiloVisual.aplicar_cartao(painel)
	_cartoes["%s:%s" % [tipo, id]] = painel
	var raiz := Control.new()
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.add_child(raiz)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 8)
	raiz.add_child(v)
	# Selo em fileira própria no topo do cartão (v18), sem cobrir o
	# nome: EQUIPADO/POSSUÍDO/NOVO/CONQUISTA. Sem selo, espaçador da
	# mesma altura para os cartões alinharem.
	var linha_selo := HBoxContainer.new()
	linha_selo.custom_minimum_size = Vector2(0, 24)
	v.add_child(linha_selo)
	# Comparar (v21): ⇄ marca o item; com 2 marcados abre o painel
	# lado a lado. Só naves e tropas têm números para comparar.
	if tipo in ["nave", "tropa"]:
		var b_comp := Button.new()
		b_comp.name = "BotaoComparar_%s_%s" % [tipo, id]
		b_comp.text = "⇄ COMPARAR ✓" if _comparacao.has("%s:%s" % [tipo, id]) else "⇄"
		b_comp.tooltip_text = "Comparar com outro item (marque 2)"
		b_comp.custom_minimum_size = Vector2(96, 24)
		b_comp.add_theme_font_size_override("font_size", 12)
		EstiloVisual.aplicar_variante(b_comp, "dourado" if _comparacao.has("%s:%s" % [tipo, id]) else "secundario")
		var tipo_c := tipo
		var id_c := id
		b_comp.pressed.connect(func() -> void: _ao_comparar(tipo_c, id_c))
		linha_selo.add_child(b_comp)
	var espaco_selo := Control.new()
	espaco_selo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	espaco_selo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha_selo.add_child(espaco_selo)
	var selo := _selo_do_item(tipo, id, travado)
	if selo != null:
		linha_selo.add_child(selo)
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
	if tipo in ["nave", "skin"]:
		var b_vitrine := Button.new()
		b_vitrine.name = "BotaoVitrine_%s_%s" % [tipo, id]
		b_vitrine.text = "👁 VER NA VITRINE"
		b_vitrine.custom_minimum_size = Vector2(0, 38)
		b_vitrine.add_theme_font_size_override("font_size", 14)
		b_vitrine.clip_text = true
		var tipo_v := tipo
		var id_v := id
		b_vitrine.pressed.connect(func() -> void: _selecionar_vitrine(tipo_v, id_v))
		v.add_child(b_vitrine)
		_botoes_vitrine["%s:%s" % [tipo, id]] = b_vitrine
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 44)
	b.add_theme_font_size_override("font_size", 15)
	b.clip_text = true # Não deixa o texto do botão alargar a carta
	# e estourar a linha em 1152x648 (v4: 6 naves e 7 skins).
	if travado:
		# Skin por conquista trancada (v9): botão travado, sem compra.
		b.text = "🔒 BLOQUEADA"
		b.disabled = true
		EstiloVisual.aplicar_variante(b, "secundario")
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

## Selo do cartão (v18): o estado do item num relance. NOVO marca
## os itens que chegaram na v17.
const ITENS_NOVOS: Array = [] # v19: nada novo — selo NOVO aposentado.

func _selo_do_item(tipo: String, id: String, travado: bool) -> PanelContainer:
	if travado:
		return EstiloVisual.criar_selo("CONQUISTA", Color(0.42, 0.25, 0.65))
	if (tipo == "nave" and Jogo.nave_equipada == id) or (tipo == "skin" and Jogo.skin_equipada == id):
		return EstiloVisual.criar_selo("EQUIPADO", Color(0.72, 0.48, 0.10))
	if Jogo.possui(tipo, id):
		return EstiloVisual.criar_selo("COMPRADA" if tipo == "tropa" else "POSSUÍDO", Color(0.12, 0.45, 0.20))
	if id in ITENS_NOVOS:
		return EstiloVisual.criar_selo("NOVO", Color(0.08, 0.45, 0.62))
	return null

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
		EstiloVisual.aplicar_variante(b, "dourado")
		return
	if Jogo.possui(tipo, id):
		if tipo == "tropa":
			b.text = "COMPRADA ✓"
			b.disabled = true
		else:
			b.text = "EQUIPAR"
			b.disabled = false
		EstiloVisual.aplicar_variante(b, "dourado")
		return
	var preco := Jogo.preco_de(tipo, id)
	if Jogo.moedas >= preco:
		b.text = "COMPRAR — %d" % preco
		b.disabled = false
		EstiloVisual.aplicar_variante(b, "primario")
	else:
		# Clicável de propósito (v4): clicar sem saldo toca o som de erro.
		b.text = "Faltam %d moedas" % (preco - Jogo.moedas)
		b.disabled = false
		EstiloVisual.aplicar_variante(b, "perigo")

func _acao_item(tipo: String, id: String) -> void:
	if tipo in ["nave", "skin"]:
		_selecionar_vitrine(tipo, id, false)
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
	var linhas := _linhas_nave(id)
	linhas.append(_linha_vs_equipada(id))
	return _cartao_base(String(d["nome"]), String(d["descricao"]), linhas, int(d["preco"]), "nave", id, largura)

## Diferença de força vs a nave equipada (v21), em % por atributo.
func _linha_vs_equipada(id: String) -> String:
	if id == Jogo.nave_equipada:
		return "É a equipada atual ✓"
	var a: Dictionary = Dados.NAVES[id]
	var b: Dictionary = Dados.NAVES[Jogo.nave_equipada]
	var partes: Array[String] = []
	for par in [["Vida", "hp_mult"], ["Dano", "dano_mult"], ["Vel.", "vel_mult"]]:
		var diff := int(round((float(a[par[1]]) / maxf(0.01, float(b[par[1]])) - 1.0) * 100.0))
		partes.append("%s %s%d%%" % [String(par[0]), "+" if diff > 0 else "", diff])
	return "vs equipada: " + " • ".join(PackedStringArray(partes))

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
	# Força estimada (v21) comparada à média do deck atual.
	linhas.append("Força: %d (deck atual: %d)" % [int(round(_forca_tropa(id))), int(round(_forca_media_deck()))])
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
		"fogo":
			linhas.append("✨ Efeito animado: chamas subindo pela nave.")
		"gelo":
			linhas.append("✨ Efeito animado: cristais de gelo brilhando.")
		"arco_iris":
			linhas.append("✨ Efeito animado: cores girando pelo espectro.")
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
	EstiloVisual.aplicar_cartao(painel)
	var raiz := Control.new()
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.add_child(raiz)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 8)
	raiz.add_child(v)
	var linha_selo := HBoxContainer.new()
	linha_selo.alignment = BoxContainer.ALIGNMENT_END
	linha_selo.custom_minimum_size = Vector2(0, 24)
	linha_selo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(linha_selo)
	linha_selo.add_child(EstiloVisual.criar_selo("MÁXIMO" if nivel >= Dados.MELHORIA_NIVEIS else "Nv %d/%d" % [nivel, Dados.MELHORIA_NIVEIS], Color(0.72, 0.48, 0.10) if nivel >= Dados.MELHORIA_NIVEIS else Color(0.10, 0.30, 0.52)))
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
		EstiloVisual.aplicar_variante(b, "dourado")
	elif Jogo.moedas >= preco:
		b.text = "COMPRAR — %d" % preco
		b.disabled = false
		EstiloVisual.aplicar_variante(b, "primario")
	else:
		# Clicável de propósito: clicar sem saldo toca o som de erro.
		b.text = "Faltam %d moedas" % (preco - Jogo.moedas)
		b.disabled = false
		EstiloVisual.aplicar_variante(b, "perigo")
	return painel

func _ao_voltar() -> void:
	Sons.tocar("clique")
	get_tree().change_scene_to_file("res://menu.tscn")


## --- Comparação, ordenação e filtro (v21) ---

## Força estimada da nave: produto dos multiplicadores (ataque
## mais rápido conta a favor). Só para ordenar/comparar.
func _forca_nave(id: String) -> float:
	var d: Dictionary = Dados.NAVES[id]
	return float(d["hp_mult"]) * float(d["dano_mult"]) * float(d["vel_mult"]) / maxf(0.1, float(d["int_mult"])) * 100.0

## Força estimada da tropa: vida + dano + alcance + cura/área,
## descontando o custo de energia. Só para ordenar/comparar.
func _forca_tropa(id: String) -> float:
	var d: Dictionary = Dados.TROPAS[id]
	return float(d["hp"]) + float(d["dano"]) * 6.0 + float(d["alcance"]) * 3.0 + float(d.get("cura", 0.0)) * 10.0 + float(d.get("area", 0.0)) * 8.0 - float(d["custo"])

func _forca_media_deck() -> float:
	if Jogo.deck.is_empty():
		return 0.0
	var soma := 0.0
	for id in Jogo.deck:
		soma += _forca_tropa(id)
	return soma / float(Jogo.deck.size())

func _ao_ordenacao(idx: int) -> void:
	_ordenacao = ["padrao", "preco_menor", "preco_maior", "forca"][clampi(idx, 0, 3)]
	Sons.tocar("clique")
	_atualizar(false)

func _ao_filtro(idx: int) -> void:
	_filtro = ["todos", "possuidos", "nao_possuidos"][clampi(idx, 0, 2)]
	Sons.tocar("clique")
	_atualizar(false)

## Ids da aba atual já filtrados e ordenados (v21).
func _ids_ordenados() -> Array:
	var ids: Array = []
	match _aba:
		"nave":
			ids = Dados.ORDEM_NAVES.duplicate()
		"tropa":
			ids = Dados.ORDEM_TROPAS_LOJA.duplicate()
		"skin":
			ids = Dados.ORDEM_SKINS.duplicate()
		"melhoria":
			ids = Dados.ORDEM_MELHORIAS.duplicate()
	if _filtro != "todos" and _aba != "melhoria":
		var filtrados: Array = []
		for id in ids:
			var tem := Jogo.possui(_aba, id)
			if (_filtro == "possuidos" and tem) or (_filtro == "nao_possuidos" and not tem):
				filtrados.append(id)
		ids = filtrados
	match _ordenacao:
		"preco_menor", "preco_maior":
			var tipo_preco := _aba
			ids.sort_custom(func(a: String, b: String) -> bool:
				var pa := Jogo.preco_de(tipo_preco, a) if tipo_preco != "melhoria" else Jogo.preco_melhoria(a)
				var pb := Jogo.preco_de(tipo_preco, b) if tipo_preco != "melhoria" else Jogo.preco_melhoria(b)
				return pa < pb if _ordenacao == "preco_menor" else pa > pb)
		"forca":
			if _aba == "nave":
				ids.sort_custom(func(a: String, b: String) -> bool: return _forca_nave(a) > _forca_nave(b))
			elif _aba == "tropa":
				ids.sort_custom(func(a: String, b: String) -> bool: return _forca_tropa(a) > _forca_tropa(b))
	return ids

## Marca/desmarca um item para comparar; com 2 do mesmo tipo,
## abre o painel lado a lado na hora.
func _ao_comparar(tipo: String, id: String) -> void:
	var chave := "%s:%s" % [tipo, id]
	if _comparacao.has(chave):
		_comparacao.erase(chave)
	else:
		# Trocar de tipo recomeça a comparação.
		if not _comparacao.is_empty() and not _comparacao[0].begins_with(tipo + ":"):
			_comparacao.clear()
		_comparacao.append(chave)
		if _comparacao.size() > 2:
			_comparacao.pop_front()
	Sons.tocar("clique")
	if _rotulo_comparacao != null:
		_rotulo_comparacao.text = "⇄ no cartão compara 2 itens" if _comparacao.is_empty() else "Comparando: %d/2 marcados" % _comparacao.size()
	_atualizar()
	if _comparacao.size() == 2:
		_abrir_comparacao()

func _abrir_comparacao() -> void:
	if _comparacao.size() != 2:
		return
	var pa := _comparacao[0].split(":")
	var pb := _comparacao[1].split(":")
	var tipo := pa[0]
	var linhas: Array = []
	var nome_a := ""
	var nome_b := ""
	if tipo == "nave":
		nome_a = String(Dados.NAVES[pa[1]]["nome"])
		nome_b = String(Dados.NAVES[pb[1]]["nome"])
		for par in [["Velocidade", "vel_mult", false], ["Vida", "hp_mult", false], ["Dano", "dano_mult", false], ["Ataque (ritmo)", "int_mult", true]]:
			var va := float(Dados.NAVES[pa[1]][par[1]])
			var vb := float(Dados.NAVES[pb[1]][par[1]])
			var ta := _pct(1.0 / va) if bool(par[2]) else _pct(va)
			var tb := _pct(1.0 / vb) if bool(par[2]) else _pct(vb)
			linhas.append([String(par[0]), ta, tb, _melhor(va, vb, bool(par[2]))])
		linhas.append(["Força estimada", str(int(round(_forca_nave(pa[1])))), str(int(round(_forca_nave(pb[1])))), _melhor(_forca_nave(pa[1]), _forca_nave(pb[1]), false)])
		linhas.append(["Preço", "%d moedas" % Jogo.preco_de("nave", pa[1]), "%d moedas" % Jogo.preco_de("nave", pb[1]), _melhor(float(Jogo.preco_de("nave", pa[1])), float(Jogo.preco_de("nave", pb[1])), true)])
	else:
		nome_a = String(Dados.TROPAS[pa[1]]["nome"])
		nome_b = String(Dados.TROPAS[pb[1]]["nome"])
		for par in [["Vida", "hp", false], ["Dano", "dano", false], ["Velocidade", "velocidade", false], ["Alcance", "alcance", false], ["Recarga (s)", "cooldown", true], ["Custo de energia", "custo", true]]:
			var va := float(Dados.TROPAS[pa[1]][par[1]])
			var vb := float(Dados.TROPAS[pb[1]][par[1]])
			linhas.append([String(par[0]), _num(va), _num(vb), _melhor(va, vb, bool(par[2]))])
		linhas.append(["Força estimada", str(int(round(_forca_tropa(pa[1])))), str(int(round(_forca_tropa(pb[1])))), _melhor(_forca_tropa(pa[1]), _forca_tropa(pb[1]), false)])
		linhas.append(["Preço", "%d moedas" % Jogo.preco_de("tropa", pa[1]), "%d moedas" % Jogo.preco_de("tropa", pb[1]), _melhor(float(Jogo.preco_de("tropa", pa[1])), float(Jogo.preco_de("tropa", pb[1])), true)])
	if _painel_comparacao != null and is_instance_valid(_painel_comparacao):
		remove_child(_painel_comparacao)
		_painel_comparacao.queue_free()
	_painel_comparacao = EstiloVisual.construir_painel_comparacao("COMPARAR", nome_a, nome_b, linhas)
	add_child(_painel_comparacao)
	_painel_comparacao.move_to_front()

## -1 se A é melhor, 1 se B é melhor, 0 empate. menor_melhor
## inverte (recarga, custo e preço: menos é melhor).
func _melhor(va: float, vb: float, menor_melhor: bool) -> int:
	if is_equal_approx(va, vb):
		return 0
	var a_vence := va < vb if menor_melhor else va > vb
	return -1 if a_vence else 1

func _num(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else "%.1f" % v
