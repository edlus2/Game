class_name Batalha
extends Node3D
## Batalha 3D do AirMech 3D (v3, vista de lado): base do jogador à
## ESQUERDA e inimiga à DIREITA (mapa 160 x 60, câmera lateral que
## segue a nave). Terreno com relevo, bases, naves (nave/mech),
## tropas, guardas neutros, IA inimiga, captura, vitória/derrota,
## pausa e modo Sobrevivência (ondas). O nó roda com process_mode
## ALWAYS para o Esc funcionar pausado; a lógica só avança quando
## Jogo.estado == JOGANDO e não pausado.

var pronto := false
var bases: Array[Base] = []
var tropas: Array[Tropa] = []
var naves: Array[Nave] = []
var guardas: Array[Guarda] = []
var torretas: Array[Torreta] = []
var nave_jogador: Nave = null
var nave_jogador2: Nave = null # Jogador 2 no cooperativo (v6).
var nave_inimiga: Nave = null
var camera: Camera3D
var luz: DirectionalLight3D
var ambiente: WorldEnvironment = null
var ciclo_dia_noite: Node3D = null # Ciclo visual dia/noite (v14).
var hud: Hud
var _clima: Node3D = null # Clima do mapa (v6), segue a câmera.
var _nuvens: Node3D = null # Nuvens do céu (v20), só visual.
var _decoracoes: Node3D = null
var _decoracoes_editor: Node3D = null # Decorações do editor (v16).
# Captura a Bandeira (v16): {dono: {no, estado, carregador, pos}}.
var bandeiras: Dictionary = {}
var _tempo_bandeira_visual := 0.0
# Renascimento (v16 bandeira; v22 em TODOS os modos, a pedido do
# Edlu jogando: "quando morro tenho que retornar, não está
# voltando" — fora da bandeira a nave morta nunca voltava).
# Contagem visível de 5 s e volta na própria base com vida cheia.
const TEMPO_RENASCIMENTO := 5.0
var _renascimento_jogador := -1.0
var _renascimento_inimigo := -1.0
var _renascimento_jogador2 := -1.0 # Bandeira 2P/versus (v17).
var _tem_nave_inimiga := false # Modo tem nave da IA (para renascer).
var _ultimo_bipe_renascimento := -1 # Segundo do último bipe (P1/P2).
var _tempo_luzes_noite := 0.0
# v19 (desempenho): cache de "base sob ataque" (era varrido por
# cada tropa/nave a cada quadro) e limpeza de listas espaçada.
var _cache_sob_ataque := {0: false, 1: false}
# Alertas (v21): bases do jogador com inimigo por perto agora —
# alimenta o aviso no HUD, a marca no mini-mapa e a seta de borda.
var bases_jogador_ameacadas: Array[Base] = []
var _tempo_cache_ataque := 0.0
var _tempo_limpeza := 0.0

var _regiao: NavigationRegion3D
var _tempo_ia := 0.0
var _intervalo_ia := 7.0
var _idx_ia := 0
var _pausado := false
var _fim_agendado := false
# Chefe do Sobrevivência (v5): "Destruidor" na onda 10 e a cada 5
# ondas no infinito. Na v16 há 7 tipos: Destruidor (10), Rainha da
# Colmeia (15), Titã de Aço (20), Leviatã do Pântano (25), Núcleo
# Ômega (30), Serpente de Lava (35) e Rainha do Gelo (40),
# alternando o ciclo a cada 5 ondas.
var chefe: Nave = null
var _chefe_contado := false # Já contou este chefe para a conquista.
var _chefe_tipo_atual := "destruidor"
var _boss_rush_lutando := false # Boss Rush (v10): um chefe vivo na arena.
# Rei da Colina (v8): base central a segurar por 60 s acumulados.
var colina: Base = null
var tempo_colina: Dictionary = {0: 0.0, 1: 0.0}
# Mini-mapa clicável (v8): foca a câmera num ponto do mapa até o
# jogador mover a nave (ou trocar de cena).
var _camera_foco_ativo := false
var _camera_foco_x := 0.0
# v20 (câmera): centro suavizado com antecipação do movimento —
# a câmera olha um pouco para onde o jogador está indo.
var _camera_centro_suave := 0.0
var _camera_centro_iniciado := false
# Tremida de tela (v13): só deslocamento visual da câmera (h/v_offset),
# sem mexer na posição nem nas regras. Chefe caindo e base do jogador
# tomando dano pesado chamam tremer_camera().
var _tremida_tempo := 0.0
var _tremida_duracao := 0.0
var _tremida_forca := 0.0
# Treino (v8): inimigos invocados para teste (para o reset limpar).
var inimigos_teste: Array = []
var aliados_teste: Array = [] # Treino (v22): tropas aliadas invocadas.
var chefes_teste: Array = [] # Treino (v22): chefes invocados.
var nave_treino_id: String = "" # Treino (v22): nave trocada no painel.
var jogador_invulneravel_treino := false
# Dicas das primeiras batalhas (v5/v20): textos curtos no topo.
# Os nomes das teclas seguem o remapeamento do P1 (v7).
var _dicas_ativas := false
var _dica_idx := 0
var _tempo_dica := 0.0
var _dicas_textos: Array[String] = []
const DICA_DURACAO := 5.0 # v20: dicas um pouco mais rápidas.
# Sobrevivência (v3).
var onda_atual := 0
var em_preparo := false
var tempo_preparo := 0.0
var _fila_onda: Array[String] = []
var _tempo_spawn_onda := 0.0
var _intervalo_spawn_onda := 0.4
# Zoom da câmera no modo mech (v4: ~25% mais perto; v5: suavizado
# para ~13%): 1.0 na nave, 0.87 no mech (transição de ~0,4 s). Com
# 0,87 o centro e as bordas internas das duas bases ficam na tela
# mesmo com o mech no meio do mapa em 1152x648 (medido: com 0,85 o
# centro da base inimiga ficava ~8 px fora da borda).
var _zoom_atual := 1.0
const ZOOM_MECH := 0.87
const TEMPO_ZOOM := 0.4
# Câmera cinematográfica (v15, só visual): voo de abertura pulável,
# zoom curto quando um chefe cai e câmera lenta no golpe final.
# Qualidade Baixa desliga abertura/zoom e suaviza a câmera lenta.
var _tema_batalha := "planicie"
var abertura_ativa := false
var abertura_tempo := 0.0
var abertura_duracao := 0.0
var abertura_pulada := false
var _abertura_inicio := Vector3(58, 30, 58)
var _abertura_alvo_inicio := Vector3(35, 3, 0)
var _letterbox: CanvasLayer = null
var zoom_chefe_ativo := false
var zoom_chefe_tempo := 0.0
var zoom_chefe_duracao := 0.0
var zoom_chefe_fator := 1.0
var zoom_chefe_alvo := Vector3.ZERO
var camera_lenta_ativa := false
var camera_lenta_restante := 0.0
var camera_lenta_duracao := 0.0
var camera_lenta_fator := 1.0
var _tempo_escala_base := 1.0
var _ultimo_tick_real_ms := 0
var _delta_real_frame := 0.0
# Relâmpagos do Pântano (v15): clarão + trovão ocasional, só visual.
var relampagos_disparados := 0
var _tempo_relampago := -1.0
var _flash_relampago: ColorRect = null

func _ready() -> void:
	Efeitos.zerar_numeros_dano()
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Tema e neutras da batalha (v9): o mapa personalizado do editor
	# traz tema e neutras próprios; os outros modos usam o mapa.
	var tema_bat := Jogo.tema_batalha()
	_tema_batalha = tema_bat
	_ultimo_tick_real_ms = Time.get_ticks_msec()
	var neutras_bat: Array = Jogo.neutras_batalha()
	Terreno.definir_tema(tema_bat)
	if Jogo.modo == "sobrevivencia":
		# Sobrevivência: só a base do jogador (esquerda); as ondas vêm da direita.
		Terreno.definir_bases([Terreno.POS_BASE_JOGADOR])
	elif Jogo.modo == "defesa" or Jogo.modo == "onda":
		# Defesa da Base (v12) / Onda (v23): base do jogador +
		# neutras capturáveis (sem base inimiga); ondas da direita.
		var bases_d: Array = [Terreno.POS_BASE_JOGADOR]
		bases_d.append_array(neutras_bat)
		Terreno.definir_bases(bases_d)
	elif Jogo.modo == "treino":
		# Treino (v8): só a base do jogador e as neutras (sem base inimiga).
		Terreno.definir_bases([Terreno.POS_BASE_JOGADOR, neutras_bat[0], neutras_bat[1]])
	elif Jogo.colina_batalha():
		# Rei da Colina (v8/v9): as bases normais + a colina central (0, 0).
		var bases_c: Array = [Terreno.POS_BASE_JOGADOR, Terreno.POS_BASE_INIMIGO]
		bases_c.append_array(neutras_bat)
		bases_c.append(Dados.COLINA_POS)
		Terreno.definir_bases(bases_c)
	else:
		var bases_n: Array = [Terreno.POS_BASE_JOGADOR, Terreno.POS_BASE_INIMIGO]
		bases_n.append_array(neutras_bat)
		Terreno.definir_bases(bases_n)
	ambiente = Efeitos.criar_ambiente(tema_bat, Jogo.qualidade)
	add_child(ambiente)
	# Estação Orbital (v12): planeta com anel e estrelas ao fundo.
	if tema_bat == "orbital":
		add_child(Efeitos.criar_ceu_orbital())
	# Clima do mapa (v6; reforçado na v15): a posição segue a câmera
	# a cada frame. Qualidade Baixa reduz muito, mas não some de vez.
	_clima = Efeitos.criar_clima(tema_bat, Jogo.qualidade)
	add_child(_clima)
	# Nuvens derivando ao fundo (v20; Baixa/Orbital: nenhuma).
	_nuvens = Efeitos.criar_nuvens(tema_bat, Jogo.qualidade)
	if _nuvens != null:
		add_child(_nuvens)
	if tema_bat == "pantano" and Jogo.qualidade > 0:
		_tempo_relampago = randf_range(4.5, 9.0)
		_criar_flash_relampago()
	# Música (v6; temas de modo na v16): torneio, defesa e captura
	# a bandeira têm música própria; os outros modos usam a do mapa.
	# O ambiente sonoro segue sempre o tema do mapa.
	var musica_bat := tema_bat
	if Jogo.modo == "torneio" or Jogo.modo == "torneio_versus":
		musica_bat = "torneio"
	elif Jogo.modo == "defesa" or Jogo.modo == "onda":
		musica_bat = "defesa"
	elif Jogo.modo == "bandeira":
		musica_bat = "bandeira"
	Sons.tocar_musica(musica_bat)
	Sons.tocar_ambiente_tema(tema_bat)
	luz = Efeitos.criar_luz(tema_bat, Jogo.qualidade)
	luz.shadow_enabled = Jogo.qualidade > 0
	add_child(luz)
	# Ciclo dia/noite (v14): começa de manhã e gira em ~4 min.
	ciclo_dia_noite = Efeitos.CicloDiaNoite.new()
	add_child(ciclo_dia_noite)
	ciclo_dia_noite.configurar(ambiente, luz, tema_bat, Jogo.qualidade)
	# v20 (bug): método nomeado em vez de lambda — a lambda
	# capturava luz/ciclo e, ao trocar de cena, mudar a qualidade
	# nas opções logava "Lambda capture was freed".
	Jogo.qualidade_mudou.connect(_ao_qualidade_mudou)
	camera = Camera3D.new()
	camera.fov = 55.0
	camera.current = true
	add_child(camera)
	_construir_terreno()
	hud = Hud.new()
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(hud)
	hud.setup(self)
	await get_tree().process_frame
	_regiao.bake_navigation_mesh()
	_criar_bases()
	_criar_naves()
	if Jogo.modo == "bandeira":
		_criar_bandeiras()
	Jogo.registrar_bases(1, 1 if (Jogo.modo != "sobrevivencia" and Jogo.modo != "treino" and Jogo.modo != "defesa" and Jogo.modo != "onda") else 0)
	# Intervalo da IA: base do mapa x dificuldade (Fácil +50% tempo,
	# Difícil -30%). Na Batalha Rápida o intervalo base é 6 s.
	var base_intervalo := Jogo.intervalo_ia_mapa()
	_intervalo_ia = base_intervalo * Jogo.dif_spawn_mult()
	if Jogo.modo == "sobrevivencia":
		onda_atual = Jogo.onda_inicial_sobrevivencia - 1
		em_preparo = true
		tempo_preparo = Dados.SOBREVIVENCIA_PREPARO
	if Jogo.modo == "boss_rush":
		# Boss Rush (v10): 10 s de preparo antes do primeiro chefe.
		em_preparo = true
		tempo_preparo = Dados.BOSS_RUSH_PREPARO
	if Jogo.modo == "defesa":
		# Defesa da Base (v12): 10 s de preparo antes da onda 1.
		onda_atual = 0
		em_preparo = true
		tempo_preparo = Dados.DEFESA_PREPARO
	if Jogo.modo == "onda":
		# Onda (v23): 10 s de preparo antes da onda 1, no mapa escolhido.
		onda_atual = 0
		em_preparo = true
		tempo_preparo = Dados.ONDA_PREPARO
	if Jogo.modo == "missao" and String(Jogo.missao_info(Jogo.missao_capitulo).get("tipo", "")) == "derrotar_chefe":
		# Cap. 4 (Destruidor) e Cap. 9 (Rainha da Colmeia, v15): o
		# chefe do capítulo já entra na arena; derrotá-lo cumpre.
		_chefe_tipo_atual = String(Jogo.missao_info(Jogo.missao_capitulo).get("chefe", "destruidor"))
		_chefe_contado = false
		_criar_chefe(_chefe_tipo_atual)
	# Dicas contextuais das primeiras batalhas (v5; v20: nas 3
	# primeiras partidas, com dica do modo e desligável em
	# OPÇÕES), com os nomes das teclas atuais do P1 (v7).
	_dicas_textos = [
		"Mova com %s/%s — %s/%s ajustam a altitude da nave" % [Jogo.tecla_nome_p1("esquerda"), Jogo.tecla_nome_p1("direita"), Jogo.tecla_nome_p1("cima"), Jogo.tecla_nome_p1("baixo")],
		"%s transforma em MECH — só o mech captura bases (parado 5 s no raio)" % Jogo.tecla_nome_p1("transformar"),
		"Teclas %s/%s/%s lançam tropas — custam energia, que regenera com o tempo" % [Jogo.tecla_nome_p1("tropa1"), Jogo.tecla_nome_p1("tropa2"), Jogo.tecla_nome_p1("tropa3")],
		"%s, %s e %s são os poderes — míssil, escudo e reparo" % [Jogo.tecla_nome_p1("missil"), Jogo.tecla_nome_p1("escudo"), Jogo.tecla_nome_p1("reparo")],
		"Capture as bases neutras (cinzas): mais bases = energia regenerando mais rápido",
		"Na sua base, o botão TORRETA constrói uma defesa automática (40 de energia)",
	]
	if Jogo.modo == "onda":
		_dicas_textos.insert(0, "ONDA: defenda sua base das ondas — a cada 5 ondas vem um chefe, o primeiro na onda 5")
	elif Jogo.modo == "labirinto":
		_dicas_textos.insert(0, "LABIRINTO: vença esta fase para liberar a próxima — destrua a base inimiga")
	elif Jogo.modo == "livre":
		_dicas_textos.insert(0, "LIVRE: batalha direta contra a IA — destrua a base inimiga")
	elif Jogo.modo == "bandeira":
		_dicas_textos.insert(0, "CAPTURA A BANDEIRA: vire mech, pegue a bandeira inimiga e traga para a sua base — primeiro a 3 pontos vence")
	elif Jogo.modo == "defesa":
		_dicas_textos.insert(0, "DEFESA DA BASE: as ondas vêm da direita — capture as neutras e monte torretas antes que aperte")
	elif Jogo.modo == "sobrevivencia":
		_dicas_textos.insert(0, "SOBREVIVÊNCIA: defenda sua base das ondas — a cada 5 ondas vem um chefe, o primeiro na onda 10")
	elif Jogo.modo == "boss_rush":
		_dicas_textos.insert(0, "BOSS RUSH: os 7 chefes em sequência — guarde os poderes para os momentos certos")
	_dicas_ativas = Jogo.dicas_batalha and int(Jogo.estatisticas.get("partidas", 0)) < 3
	_iniciar_abertura_cinematica()
	pronto = true

func _construir_terreno() -> void:
	_regiao = NavigationRegion3D.new()
	_regiao.name = "RegiaoNavegacao"
	var nav_mesh := NavigationMesh.new()
	nav_mesh.cell_size = 0.5
	nav_mesh.cell_height = 0.25 # v20: divisível p/ agent_height/climb (sem warnings)
	nav_mesh.agent_radius = 1.0
	nav_mesh.agent_height = 2.0
	nav_mesh.agent_max_climb = 1.0
	nav_mesh.agent_max_slope = 45.0
	nav_mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	nav_mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_MESH_INSTANCES
	_regiao.navigation_mesh = nav_mesh
	add_child(_regiao)
	var t := Terreno.construir()
	_regiao.add_child(t["malha"])
	add_child(t["corpo"])
	add_child(t["chao"])
	# Água e marcações (v14) ficam FORA da região de navegação:
	# são só visuais, sem colisão e sem mudar o caminho das tropas.
	add_child(t["agua"])
	add_child(t["marcacoes"])
	# Decorações (v13: o dobro na qualidade alta): na Baixa, menos objetos.
	_decoracoes = Terreno.decoracoes(18 if Jogo.qualidade == 0 else (38 if Jogo.qualidade == 1 else 52))
	add_child(_decoracoes)
	if Jogo.modo == "personalizado":
		# Decorações colocadas no editor avançado (v16): só visuais,
		# fora da navegação e sem colisão.
		_decoracoes_editor = Terreno.decoracoes_personalizadas(Array(Jogo.mapa_personalizado.get("decoracoes", [])))
		add_child(_decoracoes_editor)
	_aplicar_luzes_noite()

func _criar_bases() -> void:
	if Jogo.modo == "sobrevivencia":
		_adicionar_base(0, true, Terreno.POS_BASE_JOGADOR)
		return
	if Jogo.modo == "defesa" or Jogo.modo == "onda":
		# Defesa (v12) / Onda (v23): base principal + neutras com
		# guardas (energia extra); sem base inimiga.
		_adicionar_base(0, true, Terreno.POS_BASE_JOGADOR)
		for pos_d in Jogo.neutras_batalha():
			_adicionar_base(2, false, pos_d)
		_criar_guardas_neutras()
		return
	if Jogo.modo == "treino":
		# Treino (v8): base do jogador invulnerável + as neutras sem
		# guardas (para treinar captura); sem base inimiga.
		var b_jog := _adicionar_base(0, true, Terreno.POS_BASE_JOGADOR)
		b_jog.invulneravel = true
		var neutras_t: Array = Jogo.neutras_batalha()
		for pos_t in neutras_t:
			_adicionar_base(2, false, pos_t)
		return
	# Bases neutras da batalha (v9): as do mapa da campanha, ou as
	# do mapa personalizado (0, 2 ou 4 — 0 deixa a lista vazia).
	var neutras: Array = Jogo.neutras_batalha()
	var base_jog := _adicionar_base(0, true, Terreno.POS_BASE_JOGADOR)
	var base_ini := _adicionar_base(1, true, Terreno.POS_BASE_INIMIGO)
	if Jogo.modo == "bandeira":
		# Captura a Bandeira (v16): as principais são pontos de
		# entrega e não caem; vence quem fizer 3 pontos. Tropas e
		# bases neutras funcionam como na batalha normal.
		base_jog.invulneravel = true
		base_ini.invulneravel = true
	for pos_n in neutras:
		_adicionar_base(2, false, pos_n)
	if Jogo.colina_batalha():
		# Rei da Colina (v8/v9): base central neutra e fortificada (HP 200).
		colina = _adicionar_base(2, false, Dados.COLINA_POS)
		colina.marcar_colina()
	# Versus (v7): as neutras começam vazias, sem guardas, para os
	# dois jogadores disputarem desde o início.
	if Jogo.versus:
		return
	_criar_guardas_neutras()

## Guardas das bases neutras: 2 por base, ao redor dela.
func _criar_guardas_neutras() -> void:
	for b in bases:
		if b.e_principal or b.e_colina:
			continue
		for i in range(2):
			var ang := TAU * float(i) / 2.0
			var g := Guarda.new()
			g.base = b
			# v20 (bug): método da base em vez de lambda capturando a
			# base (35 erros "Lambda capture was freed" por sessão).
			g.tree_exited.connect(b.ao_guarda_saiu)
			add_child(g)
			var pos := b.global_position + Vector3(cos(ang) * 6.0, 0, sin(ang) * 6.0)
			pos.y = Terreno.altura(pos.x, pos.z)
			g.global_position = pos
			b.guardas_vivos += 1
			guardas.append(g)

func _adicionar_base(dono: int, principal: bool, pos2: Vector2) -> Base:
	var b := Base.new()
	var pos := Vector3(pos2.x, Terreno.altura(pos2.x, pos2.y), pos2.y)
	add_child(b)
	b.configurar(dono, principal, pos)
	b.destruida.connect(_ao_base_destruida)
	b.capturada.connect(_ao_base_capturada)
	bases.append(b)
	return b

func _criar_naves() -> void:
	nave_jogador = Nave.new()
	nave_jogador.dono = 0
	nave_jogador.e_jogador = true
	nave_jogador.velocidade = 20.0
	add_child(nave_jogador)
	nave_jogador.global_position = Vector3(-56, Terreno.altura(-56, 0) + 7.0, 0)
	nave_jogador.apontar_para_x(1.0) # v22: nasce olhando p/ o inimigo.
	naves.append(nave_jogador)
	# Cooperativo (v6): jogador 2 com a segunda nave possuída (ou o
	# Falcão), nascendo ao lado do P1, na cor verde.
	if Jogo.dois_jogadores:
		nave_jogador2 = Nave.new()
		nave_jogador2.dono = 0
		nave_jogador2.e_jogador = true
		nave_jogador2.jogador_num = 2
		nave_jogador2.velocidade = 20.0
		add_child(nave_jogador2)
		nave_jogador2.global_position = Vector3(-48, Terreno.altura(-48, -8) + 7.0, -8)
		nave_jogador2.apontar_para_x(1.0)
		naves.append(nave_jogador2)
	# Versus (v7): jogador 2 com a base da direita (dono 1, vermelho),
	# usando a segunda nave possuída (ou o Falcão). Sem nave da IA.
	if Jogo.versus:
		nave_jogador2 = Nave.new()
		nave_jogador2.dono = 1
		nave_jogador2.e_jogador = true
		nave_jogador2.jogador_num = 2
		nave_jogador2.velocidade = 20.0
		add_child(nave_jogador2)
		nave_jogador2.global_position = Vector3(56, Terreno.altura(56, 0) + 7.0, 0)
		nave_jogador2.apontar_para_x(-1.0)
		naves.append(nave_jogador2)
		return
	if Jogo.modo == "sobrevivencia":
		return # Sobrevivência: sem nave inimiga; só as ondas.
	if Jogo.modo == "defesa" or Jogo.modo == "onda":
		return # Defesa (v12) / Onda (v23): sem nave inimiga; só ondas.
	if Jogo.modo == "treino":
		return # Treino (v8): sem nave inimiga; só o jogador e os testes.
	if Jogo.modo == "boss_rush":
		return # Boss Rush (v10): sem nave da IA; só os chefes.
	_tem_nave_inimiga = true
	var mult_hp: float = Jogo.hp_mult_mapa() * Jogo.dif_hp_mult()
	nave_inimiga = Nave.new()
	nave_inimiga.dono = 1
	nave_inimiga.e_jogador = false
	nave_inimiga.velocidade = 16.0
	nave_inimiga.hp_max = 120.0 * mult_hp
	nave_inimiga.hp = nave_inimiga.hp_max
	nave_inimiga.dano_mult = Jogo.dif_dano_mult()
	add_child(nave_inimiga)
	nave_inimiga.global_position = Vector3(56, Terreno.altura(56, 0) + 7.0, 0)
	nave_inimiga.apontar_para_x(-1.0)
	nave_inimiga.definir_patrulha([Vector3(40, 0, 0), Vector3(20, 0, 6), Vector3(48, 0, -6)])
	naves.append(nave_inimiga)

## Qualquer tecla/clique pula a abertura (v15), exceto pausa.
## O controle nunca fica preso: a batalha roda durante o voo.
func _input(event: InputEvent) -> void:
	if not abertura_ativa:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		pular_abertura_cinematica()
	elif event is InputEventKey:
		var tecla := event as InputEventKey
		if tecla.pressed and not tecla.echo and tecla.keycode not in [KEY_ESCAPE, KEY_P]:
			pular_abertura_cinematica()

func _iniciar_abertura_cinematica() -> void:
	abertura_pulada = false
	abertura_duracao = 0.0 if Jogo.qualidade <= 0 else (1.5 if Jogo.qualidade == 1 else 2.0)
	abertura_tempo = abertura_duracao
	abertura_ativa = abertura_duracao > 0.0
	if not abertura_ativa:
		_atualizar_camera(1.0)
		return
	_criar_letterbox()
	if camera != null:
		camera.global_position = _abertura_inicio
		camera.look_at(_abertura_alvo_inicio, Vector3.UP)

func pular_abertura_cinematica() -> void:
	if not abertura_ativa:
		return
	abertura_ativa = false
	abertura_pulada = true
	abertura_tempo = 0.0
	if _letterbox != null and is_instance_valid(_letterbox):
		_letterbox.visible = false
	_atualizar_camera(1.0)

func _criar_letterbox() -> void:
	_letterbox = CanvasLayer.new()
	_letterbox.name = "LetterboxCinematicoV15"
	_letterbox.layer = 40
	add_child(_letterbox)
	for topo in [true, false]:
		var barra := ColorRect.new()
		barra.name = "BarraCinematicaV15"
		barra.color = Color(0, 0, 0, 0.88)
		barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
		barra.set_anchors_preset(Control.PRESET_TOP_WIDE if topo else Control.PRESET_BOTTOM_WIDE)
		if topo:
			barra.offset_bottom = 54
		else:
			barra.offset_top = -54
		_letterbox.add_child(barra)
	var rotulo := Label.new()
	rotulo.name = "RotuloAberturaV15"
	rotulo.text = "%s  •  qualquer tecla ou clique pula" % Jogo.mapa.to_upper()
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.add_theme_font_size_override("font_size", 20)
	rotulo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.set_anchors_preset(Control.PRESET_TOP_WIDE)
	rotulo.offset_top = 12
	rotulo.offset_bottom = 44
	_letterbox.add_child(rotulo)

## Chefe caiu (v15): zoom dramático curto nele. Baixa desliga.
func chefe_caiu(pos: Vector3) -> void:
	if Jogo.qualidade <= 0:
		zoom_chefe_ativo = false
		return
	zoom_chefe_ativo = true
	zoom_chefe_tempo = 0.0
	zoom_chefe_duracao = 0.7 if Jogo.qualidade == 1 else 1.0
	zoom_chefe_fator = 0.80 if Jogo.qualidade == 1 else 0.68
	zoom_chefe_alvo = pos

## Câmera lenta do golpe final (v15): 0,3x por 1,5 s na Alta,
## reduzida na Média/Baixa. Preserva a escala anterior do motor
## (o teste roda a 1,8x) e sempre restaura ao terminar/sair.
func iniciar_camera_lenta() -> void:
	if camera_lenta_ativa:
		return
	_tempo_escala_base = Engine.time_scale
	camera_lenta_fator = 0.6 if Jogo.qualidade <= 0 else (0.4 if Jogo.qualidade == 1 else 0.3)
	camera_lenta_duracao = 0.7 if Jogo.qualidade <= 0 else (1.2 if Jogo.qualidade == 1 else 1.5)
	camera_lenta_restante = camera_lenta_duracao
	camera_lenta_ativa = true
	Engine.time_scale = _tempo_escala_base * camera_lenta_fator

func restaurar_camera_lenta() -> void:
	if not camera_lenta_ativa:
		return
	camera_lenta_ativa = false
	camera_lenta_restante = 0.0
	Engine.time_scale = _tempo_escala_base

func _atualizar_camera_lenta(delta_real: float) -> void:
	if not camera_lenta_ativa or _pausado:
		return
	camera_lenta_restante -= delta_real
	if camera_lenta_restante <= 0.0:
		restaurar_camera_lenta()

## Agenda a tela de fim esperando a câmera lenta acabar (v15),
## com relógio real para nunca travar nem cortar o efeito.
func _agendar_fim(atraso: float = 1.0) -> void:
	var espera := atraso
	if camera_lenta_ativa:
		espera = maxf(espera, camera_lenta_restante + 0.25)
	# v20 (bug): tween preso à cena (morre com ela) em vez de
	# timer da árvore, que disparava mesmo após sair da batalha.
	var tw_fim := create_tween()
	tw_fim.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw_fim.set_ignore_time_scale(true)
	tw_fim.tween_interval(espera)
	tw_fim.tween_callback(_ir_para_fim)

func estado_cinematica() -> Dictionary:
	return {
		"abertura_ativa": abertura_ativa,
		"abertura_duracao": abertura_duracao,
		"abertura_pulada": abertura_pulada,
		"zoom_chefe_ativo": zoom_chefe_ativo,
		"zoom_chefe_fator": zoom_chefe_fator,
		"camera_lenta_ativa": camera_lenta_ativa,
		"camera_lenta_fator": camera_lenta_fator,
		"camera_lenta_restante": camera_lenta_restante,
		"relampagos": relampagos_disparados,
	}

func _criar_flash_relampago() -> void:
	var camada := CanvasLayer.new()
	camada.name = "FlashRelampagoV15"
	camada.layer = 35
	add_child(camada)
	_flash_relampago = ColorRect.new()
	_flash_relampago.name = "ClaraoRelampagoV15"
	_flash_relampago.color = Color(0.82, 0.90, 1.0, 0.0)
	_flash_relampago.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_relampago.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_relampago.anchor_right = 1.0
	_flash_relampago.anchor_bottom = 1.0
	_flash_relampago.offset_right = 0.0
	_flash_relampago.offset_bottom = 0.0
	camada.add_child(_flash_relampago)

## Dispara um relâmpago agora (v15): raio ao fundo, clarão na tela
## e trovão sintetizado. Só no Pântano e fora da qualidade Baixa.
func disparar_relampago_visual() -> bool:
	if _tema_batalha != "pantano" or Jogo.qualidade <= 0:
		return false
	var x := (camera.global_position.x if camera != null else 0.0) + randf_range(-16.0, 16.0)
	Efeitos.criar_relampago(self, Vector3(clampf(x, -72.0, 72.0), 0, -18))
	if _flash_relampago != null and is_instance_valid(_flash_relampago):
		_flash_relampago.color.a = 0.45 * Jogo.fator_clarao() # v21.
	Sons.tocar("trovao")
	relampagos_disparados += 1
	_tempo_relampago = randf_range(6.0, 12.0)
	return true

func _atualizar_relampagos(delta_real: float) -> void:
	if _flash_relampago != null and is_instance_valid(_flash_relampago) and _flash_relampago.color.a > 0.0:
		_flash_relampago.color.a = maxf(0.0, _flash_relampago.color.a - delta_real * 1.15)
	if _tempo_relampago < 0.0 or _pausado:
		return
	_tempo_relampago -= delta_real
	if _tempo_relampago <= 0.0:
		disparar_relampago_visual()

func _exit_tree() -> void:
	Sons.parar_ambiente()
	restaurar_camera_lenta()

func _process(delta: float) -> void:
	var agora_ms := Time.get_ticks_msec()
	_delta_real_frame = clampf(float(agora_ms - _ultimo_tick_real_ms) / 1000.0, 0.0, 0.25) if _ultimo_tick_real_ms > 0 else delta
	_ultimo_tick_real_ms = agora_ms
	_atualizar_camera_lenta(_delta_real_frame)
	_atualizar_relampagos(_delta_real_frame)
	if Input.is_action_just_pressed("pausar"):
		alternar_pausa()
	# Versus (v7): P1 com as ações p1_* (remapeáveis) e P2 com as
	# p2_* (fixas). As ações genéricas (1/2/3, ESPAÇO, Q/E/F) ficam
	# desligadas aqui: a tecla 1 está nas duas e lançaria 2 tropas.
	if Jogo.versus:
		if Input.is_action_just_pressed("p1_transformar"):
			if nave_jogador != null and is_instance_valid(nave_jogador):
				nave_jogador.alternar_modo()
		if Input.is_action_just_pressed("p1_invocar_1"):
			invocar_tropa(0)
		if Input.is_action_just_pressed("p1_invocar_2"):
			invocar_tropa(1)
		if Input.is_action_just_pressed("p1_invocar_3"):
			invocar_tropa(2)
		if Input.is_action_just_pressed("p1_poder_missil"):
			_usar_poder_jogador("missil")
		if Input.is_action_just_pressed("p1_poder_escudo"):
			_usar_poder_jogador("escudo")
		if Input.is_action_just_pressed("p1_poder_reparo"):
			_usar_poder_jogador("reparo")
		if Input.is_action_just_pressed("p2_transformar"):
			if nave_jogador2 != null and is_instance_valid(nave_jogador2):
				nave_jogador2.alternar_modo()
		if Input.is_action_just_pressed("p2_invocar_1"):
			invocar_tropa_p2(0)
		if Input.is_action_just_pressed("p2_invocar_2"):
			invocar_tropa_p2(1)
		if Input.is_action_just_pressed("p2_invocar_3"):
			invocar_tropa_p2(2)
		if Input.is_action_just_pressed("p2_poder_missil"):
			_usar_poder_jogador2("missil")
		if Input.is_action_just_pressed("p2_poder_escudo"):
			_usar_poder_jogador2("escudo")
		if Input.is_action_just_pressed("p2_poder_reparo"):
			_usar_poder_jogador2("reparo")
	else:
		if Input.is_action_just_pressed("invocar_1"):
			invocar_tropa(0)
		if Input.is_action_just_pressed("invocar_2"):
			invocar_tropa(1)
		if Input.is_action_just_pressed("invocar_3"):
			invocar_tropa(2)
		if Input.is_action_just_pressed("transformar"):
			if nave_jogador != null and is_instance_valid(nave_jogador):
				nave_jogador.alternar_modo()
		if Input.is_action_just_pressed("poder_missil"):
			_usar_poder_jogador("missil")
		if Input.is_action_just_pressed("poder_escudo"):
			_usar_poder_jogador("escudo")
		if Input.is_action_just_pressed("poder_reparo"):
			_usar_poder_jogador("reparo")
		# Controles do jogador 2 no cooperativo (v6): setas + ENTER +
		# 7/8/9 (tropas) + , . / (poderes). Energia e deck compartilhados.
		if Jogo.dois_jogadores:
			if Input.is_action_just_pressed("p2_transformar"):
				if nave_jogador2 != null and is_instance_valid(nave_jogador2):
					nave_jogador2.alternar_modo()
			if Input.is_action_just_pressed("p2_invocar_1"):
				invocar_tropa(0, 2)
			if Input.is_action_just_pressed("p2_invocar_2"):
				invocar_tropa(1, 2)
			if Input.is_action_just_pressed("p2_invocar_3"):
				invocar_tropa(2, 2)
			if Input.is_action_just_pressed("p2_poder_missil"):
				_usar_poder_jogador2("missil")
			if Input.is_action_just_pressed("p2_poder_escudo"):
				_usar_poder_jogador2("escudo")
			if Input.is_action_just_pressed("p2_poder_reparo"):
				_usar_poder_jogador2("reparo")
	if not pronto or _pausado:
		return
	if Jogo.estado != Jogo.Estado.JOGANDO:
		# Fim da partida: zoom do chefe/câmera lenta/clima seguem
		# vivos até a tela de fim, sem avançar regra nenhuma.
		_atualizar_camera(delta)
		if _clima != null and camera != null:
			_clima.global_position = Vector3(camera.global_position.x, 14.0, 0)
		return
	Jogo.tick(delta)
	# Renascimento (v22): vale em todos os modos, com contagem de
	# 5 s — morrer nunca deixa o jogador preso sem voltar.
	_atualizar_renascimentos(delta)
	# Treino (v8): energia infinita de verdade.
	if Jogo.modo == "treino":
		Jogo.energia = Jogo.energia_max()
	_atualizar_dicas(delta)
	if Jogo.modo == "sobrevivencia":
		_atualizar_sobrevivencia(delta)
	elif Jogo.modo == "defesa" or Jogo.modo == "onda":
		# Defesa (v12) / Onda (v23): ondas + captura das neutras.
		_atualizar_defesa(delta)
		_atualizar_capturas()
	elif Jogo.modo == "boss_rush":
		# Boss Rush (v10): só chefes, sem IA de spawn nem capturas.
		_atualizar_boss_rush(delta)
	else:
		_tempo_ia += delta
		# Treino (v8): sem spawn da IA; no versus não há IA (só o P2).
		if _tempo_ia >= _intervalo_ia and not Jogo.versus and Jogo.modo != "treino":
			_tempo_ia = 0.0
			_spawn_ia()
		_atualizar_capturas()
		if Jogo.modo == "bandeira":
			_atualizar_bandeiras(delta)
		if Jogo.modo == "missao":
			_atualizar_missao()
		if Jogo.colina_batalha():
			_atualizar_colina(delta)
	# Ciclo dia/noite (v14): avança só com a batalha rodando.
	if ciclo_dia_noite != null:
		ciclo_dia_noite.avancar(delta)
		_tempo_luzes_noite -= delta
		if _tempo_luzes_noite <= 0.0:
			_tempo_luzes_noite = 0.12
			_aplicar_luzes_noite()
	_atualizar_camera(delta)
	# O clima segue a câmera (a caixa de emissão cobre a tela toda).
	if _clima != null and camera != null:
		_clima.global_position = Vector3(camera.global_position.x, 14.0, 0)
	hud.atualizar()
	_tempo_cache_ataque -= delta
	if _tempo_cache_ataque <= 0.0:
		_tempo_cache_ataque = 0.25
		_cache_sob_ataque[0] = _calcular_base_sob_ataque(0)
		_cache_sob_ataque[1] = _calcular_base_sob_ataque(1)
		bases_jogador_ameacadas = _calcular_bases_ameacadas()
	_tempo_limpeza -= delta
	if _tempo_limpeza <= 0.0:
		_tempo_limpeza = 0.5
		_limpar_listas()

## Força um horário do ciclo visual (0 manhã, 0,48 entardecer,
## 0,62 noite) e reaplica as luzes na hora. Só visual (v14).
func definir_hora_visual(nova_fase: float) -> void:
	if ciclo_dia_noite != null:
		ciclo_dia_noite.definir_fase(nova_fase)
	_aplicar_luzes_noite()

func fator_noite_visual() -> float:
	return float(ciclo_dia_noite.fator_noite) if ciclo_dia_noite != null else 0.0

## Qualidade mudou nas opções (v20): método nomeado conectado ao
## sinal do Jogo — a conexão é removida sozinha ao sair da cena.
func _ao_qualidade_mudou(nivel: int) -> void:
	if luz != null and is_instance_valid(luz):
		luz.shadow_enabled = nivel > 0
	if ciclo_dia_noite != null:
		ciclo_dia_noite.definir_qualidade(nivel)
	if _nuvens != null and is_instance_valid(_nuvens):
		_nuvens.visible = nivel > 0
	_aplicar_luzes_noite()

## Espalha o fator de noite para bases, postes e faróis das
## unidades. Chamado ~8x/s (unidades novas pegam a luz atual).
func _aplicar_luzes_noite() -> void:
	if ciclo_dia_noite == null:
		return
	var fator := float(ciclo_dia_noite.fator_noite)
	var emergencia := float(ciclo_dia_noite.emergencia)
	for b in bases:
		if b != null and is_instance_valid(b):
			b.definir_noite(fator, emergencia)
	for u in todas_unidades():
		if u != null and is_instance_valid(u) and u.has_method("definir_noite"):
			u.definir_noite(fator, emergencia)
	if _decoracoes != null and is_instance_valid(_decoracoes) and _decoracoes.has_meta("material_luz_postes"):
		var mat_postes := _decoracoes.get_meta("material_luz_postes") as StandardMaterial3D
		if mat_postes != null:
			var cor_base: Color = _decoracoes.get_meta("cor_luz_postes", Color(1.0, 0.82, 0.38))
			var cor := cor_base.lerp(Color(1.0, 0.30, 0.22), emergencia)
			mat_postes.albedo_color = cor
			mat_postes.emission = cor
			mat_postes.emission_energy_multiplier = lerpf(1.7, 3.6, fator)

## Poder do jogador 2 (Q/E/F dele são , . /): mesma energia
## compartilhada; sem energia ou em cooldown, som de erro.
func _usar_poder_jogador2(id: String) -> void:
	if not pronto or _pausado or Jogo.estado != Jogo.Estado.JOGANDO:
		return
	if nave_jogador2 == null or not is_instance_valid(nave_jogador2):
		return
	if not nave_jogador2.usar_poder(id, true):
		Sons.tocar("erro")

## Câmera de lado (v3): olha do sul (+Z) para o norte, com a base do
## jogador à ESQUERDA e a inimiga à DIREITA. Segue a nave do jogador
## (X travado nos limites) e mostra as duas bases quando ele está
## perto do meio do mapa. No modo mech a câmera aproxima ~13%
## (zoom 0.87 na v5, transição de ~0,4 s) e afasta ao voltar para nave —
## sem perder as bases de vista nem travar o movimento.
## Poder do jogador (Q/E/F): sem energia ou em cooldown, som de erro.
func _usar_poder_jogador(id: String) -> void:
	if not pronto or _pausado or Jogo.estado != Jogo.Estado.JOGANDO:
		return
	if nave_jogador == null or not is_instance_valid(nave_jogador):
		return
	if not nave_jogador.usar_poder(id, true):
		Sons.tocar("erro")

## Dicas da primeira batalha: um texto por vez, 6 s cada, depois somem.
func _atualizar_dicas(delta: float) -> void:
	if not _dicas_ativas:
		return
	if _dica_idx >= _dicas_textos.size():
		_dicas_ativas = false
		hud.ocultar_dica()
		return
	_tempo_dica += delta
	if _tempo_dica >= DICA_DURACAO:
		_tempo_dica = 0.0
		_dica_idx += 1
		if _dica_idx >= _dicas_textos.size():
			_dicas_ativas = false
			hud.ocultar_dica()
			return
	hud.mostrar_dica(String(_dicas_textos[_dica_idx]))

func _atualizar_camera(delta: float) -> void:
	if camera == null:
		return
	# v22: com o P1 morto (contagem de renascimento), a câmera não
	# congela onde ele caiu: volta para a base dele (ou segue o P2
	# vivo no cooperativo/versus), pronta para o retorno.
	var p1_vivo := nave_jogador != null and is_instance_valid(nave_jogador)
	if not p1_vivo:
		var centro_morto := -30.0
		if (Jogo.dois_jogadores or Jogo.versus) and nave_jogador2 != null and is_instance_valid(nave_jogador2):
			centro_morto = clampf(nave_jogador2.global_position.x, -30.0, 30.0)
		if not _camera_centro_iniciado:
			_camera_centro_suave = centro_morto
			_camera_centro_iniciado = true
		_camera_centro_suave = lerpf(_camera_centro_suave, centro_morto, 1.0 - exp(-delta * 3.0))
		_zoom_atual = move_toward(_zoom_atual, 1.0, (1.0 - ZOOM_MECH) * delta / TEMPO_ZOOM)
		var desejada_morto := Vector3(_camera_centro_suave, 3.0 + 35.0 * _zoom_atual, 66.0 * _zoom_atual)
		camera.global_position = camera.global_position.lerp(desejada_morto, 1.0 - exp(-delta * 4.0))
		camera.look_at(Vector3(_camera_centro_suave, 3.0, 0), Vector3.UP)
		_aplicar_tremida(delta)
		return
	# Mini-mapa clicável (v8): mover a nave cancela o foco da câmera.
	if _camera_foco_ativo and _jogador_movendo():
		_camera_foco_ativo = false
	var alvo_zoom := ZOOM_MECH if nave_jogador.modo == "mech" else 1.0
	var centro_x := nave_jogador.global_position.x
	if _camera_foco_ativo:
		centro_x = _camera_foco_x
	elif (Jogo.dois_jogadores or Jogo.versus) and nave_jogador2 != null and is_instance_valid(nave_jogador2):
		# Cooperativo e versus (v6/v7): a câmera fica no meio dos dois
		# e afasta quando eles se separam (até 1,33x de distância,
		# para caber os dois na tela). O zoom do mech continua valendo.
		centro_x = (nave_jogador.global_position.x + nave_jogador2.global_position.x) * 0.5
		if nave_jogador2.modo == "mech":
			alvo_zoom = ZOOM_MECH
		var dist := absf(nave_jogador.global_position.x - nave_jogador2.global_position.x)
		alvo_zoom *= clampf(1.0 + (dist - 15.0) * 0.008, 1.0, 1.33)
	_zoom_atual = move_toward(_zoom_atual, alvo_zoom, (1.0 - ZOOM_MECH) * delta / TEMPO_ZOOM)
	# v20 (câmera): antecipação — o centro desloca na direção do
	# movimento do jogador (até ~6 m), para ver mais do caminho à
	# frente; e o centro é suavizado exponencialmente, sem tranco
	# quando o jogador inverte a direção. No 2P, vale a média.
	if not _camera_foco_ativo:
		var vel_x := nave_jogador.velocity.x
		if (Jogo.dois_jogadores or Jogo.versus) and nave_jogador2 != null and is_instance_valid(nave_jogador2):
			vel_x = (vel_x + nave_jogador2.velocity.x) * 0.5
		centro_x += clampf(vel_x * 0.32, -6.0, 6.0)
	if not _camera_centro_iniciado:
		_camera_centro_suave = centro_x
		_camera_centro_iniciado = true
	var taxa_centro := 10.0 if _camera_foco_ativo else 4.5
	_camera_centro_suave = lerpf(_camera_centro_suave, centro_x, 1.0 - exp(-delta * taxa_centro))
	var cam_x := clampf(_camera_centro_suave, -30.0, 30.0)
	# Altura acompanha de leve a altitude da nave (enquadramento
	# respira junto, sem tirar o chão da tela).
	var altura_extra_cam := clampf((nave_jogador.global_position.y - 7.0) * 0.22, -1.5, 2.5)
	var desejada := Vector3(cam_x, 3.0 + altura_extra_cam + 35.0 * _zoom_atual, 66.0 * _zoom_atual)
	var alvo_olhar := Vector3(cam_x, 3.0 + altura_extra_cam * 0.6, 0)
	# Abertura cinematográfica (v15): voo rápido do lado inimigo até
	# o enquadramento normal. O destino acompanha o jogador, então
	# mover durante o voo não atrasa nem prende o controle.
	if abertura_ativa:
		abertura_tempo = maxf(0.0, abertura_tempo - _delta_real_frame)
		var t := 1.0 - abertura_tempo / maxf(0.01, abertura_duracao)
		var suave := t * t * (3.0 - 2.0 * t)
		var controle := Vector3(0, 50, 84)
		var a := _abertura_inicio.lerp(controle, suave)
		var b := controle.lerp(desejada, suave)
		camera.global_position = a.lerp(b, suave)
		camera.look_at(_abertura_alvo_inicio.lerp(alvo_olhar, suave), Vector3.UP)
		if abertura_tempo <= 0.0:
			abertura_ativa = false
			if _letterbox != null and is_instance_valid(_letterbox):
				_letterbox.visible = false
		_aplicar_tremida(delta)
		return
	# Zoom dramático ao cair o chefe (v15): aproxima nele e volta.
	if zoom_chefe_ativo:
		zoom_chefe_tempo += _delta_real_frame
		var progresso := clampf(zoom_chefe_tempo / maxf(0.01, zoom_chefe_duracao), 0.0, 1.0)
		var envelope := sin(progresso * PI)
		var fator := lerpf(1.0, zoom_chefe_fator, envelope)
		var centro_zoom := lerpf(cam_x, clampf(zoom_chefe_alvo.x, -68.0, 68.0), envelope)
		desejada = Vector3(centro_zoom, 3.0 + 35.0 * _zoom_atual * fator, 66.0 * _zoom_atual * fator)
		alvo_olhar = Vector3(centro_zoom, 3.0 + envelope * 2.0, 0)
		if progresso >= 1.0:
			zoom_chefe_ativo = false
	# Foco do mini-mapa (v8): transição rápida (~0,3 s) até o ponto.
	# v20: suavização exponencial (independe do FPS, sem tranco).
	var taxa := 12.0 if _camera_foco_ativo else 5.0
	if zoom_chefe_ativo:
		taxa = 10.0
	camera.global_position = camera.global_position.lerp(desejada, 1.0 - exp(-delta * taxa))
	camera.look_at(alvo_olhar, Vector3.UP)
	_aplicar_tremida(delta)

## Tremida curta (v13): decai até zero e volta exatamente ao normal.
func _aplicar_tremida(delta: float) -> void:
	if camera == null:
		return
	if _tremida_tempo > 0.0:
		_tremida_tempo = maxf(0.0, _tremida_tempo - delta)
		var fracao := _tremida_tempo / maxf(0.01, _tremida_duracao)
		var amp := _tremida_forca * fracao
		camera.h_offset = randf_range(-amp, amp)
		camera.v_offset = randf_range(-amp, amp)
		if _tremida_tempo <= 0.0:
			camera.h_offset = 0.0
			camera.v_offset = 0.0
			_tremida_forca = 0.0
	elif camera.h_offset != 0.0 or camera.v_offset != 0.0:
		camera.h_offset = 0.0
		camera.v_offset = 0.0

## Mini-mapa clicável (v8): foca a câmera no X do mundo clicado
## (o X da câmera é travado em ±30, como no seguimento normal).
func focar_camera_mundo(x_mundo: float) -> void:
	_camera_foco_x = clampf(x_mundo, -30.0, 30.0)
	_camera_foco_ativo = true

## Tremida de tela (v13): chefe caindo, base destruída ou dano pesado
## na base do jogador. Só visual; a câmera volta ao normal sozinha.
func tremer_camera(forca: float = 0.45, duracao: float = 0.45) -> void:
	forca *= Jogo.fator_tremida() # v21: tremida reduzível nas opções.
	_tremida_forca = maxf(_tremida_forca, forca)
	_tremida_duracao = maxf(_tremida_duracao, duracao)
	_tremida_tempo = maxf(_tremida_tempo, duracao)
	if camera != null:
		camera.h_offset = randf_range(-forca, forca)
		camera.v_offset = randf_range(-forca, forca)

## O jogador está movendo a nave? Qualquer direção do P1 ou do P2.
func _jogador_movendo() -> bool:
	if Input.get_vector("mover_esquerda", "mover_direita", "mover_cima", "mover_baixo").length() > 0.1:
		return true
	if Input.get_vector("p1_esquerda", "p1_direita", "p1_cima", "p1_baixo").length() > 0.1:
		return true
	if Input.get_vector("p2_esquerda", "p2_direita", "p2_cima", "p2_baixo").length() > 0.1:
		return true
	return false

## Distância atual da câmera até a unidade do jogador (o teste mede
## o zoom por aqui: no mech fica ~13% mais perto que na nave).
func distancia_camera() -> float:
	if camera == null or nave_jogador == null or not is_instance_valid(nave_jogador):
		return -1.0
	return camera.global_position.distance_to(nave_jogador.global_position)

func _atualizar_capturas() -> void:
	for b in bases:
		if b.e_principal or b.esta_morto():
			continue
		var qj := 0
		var qi := 0
		for u in todas_unidades():
			if u == null or not is_instance_valid(u):
				continue
			# Só o MECH captura: nave voando não conta para captura.
			if u is Nave and not (u as Nave).e_mech():
				continue
			if u.global_position.distance_to(b.global_position) <= Base.RAIO_CAPTURA:
				if int(u.get("dono")) == 0:
					qj += 1
				elif int(u.get("dono")) == 1:
					qi += 1
		b.definir_presenca(qj, qi)

## Rei da Colina (v8): quem tem a colina acumula tempo; quem
## chegar a 60 s primeiro vence. O tempo do outro congela (não
## zera) quando ele perde a colina.
func _atualizar_colina(delta: float) -> void:
	if colina == null or not is_instance_valid(colina) or _fim_agendado:
		return
	if colina.dono == 0:
		tempo_colina[0] = float(tempo_colina[0]) + delta
	elif colina.dono == 1:
		tempo_colina[1] = float(tempo_colina[1]) + delta
	else:
		return
	if float(tempo_colina[0]) >= Dados.COLINA_TEMPO_VITORIA:
		_fim_agendado = true
		Jogo.fim_por_colina = true
		Jogo.terminar("vitoria")
		Sons.tocar("vitoria")
		_agendar_fim()
	elif float(tempo_colina[1]) >= Dados.COLINA_TEMPO_VITORIA:
		_fim_agendado = true
		Jogo.fim_por_colina = true
		Jogo.terminar("derrota")
		Sons.tocar("derrota")
		_agendar_fim()

func _ao_base_capturada(_base: Base, _novo_dono: int) -> void:
	if not _base.e_principal:
		# A colina não conta como neutra capturada (moedas/XP): ela
		# troca de dono várias vezes e pagaria +15 a cada virada.
		if not _base.e_colina:
			# Versus (v7): a captura conta para quem capturou (P1 ou P2).
			if Jogo.versus:
				if _novo_dono == 0:
					Jogo.neutras_capturadas += 1
					Jogo.capturas_p1 += 1
				elif _novo_dono == 1:
					Jogo.capturas_p2 += 1
			elif _novo_dono == 0:
				Jogo.neutras_capturadas += 1
				# Cooperativo (v6): quem capturou — o mech de P1 ou de P2
				# que está por perto (se nenhum, ou se foi tropa, vai para o P1).
				if Jogo.dois_jogadores:
					var d1 := 1e9
					var d2 := 1e9
					if nave_jogador != null and is_instance_valid(nave_jogador) and nave_jogador.modo == "mech":
						d1 = nave_jogador.global_position.distance_to(_base.global_position)
					if nave_jogador2 != null and is_instance_valid(nave_jogador2) and nave_jogador2.modo == "mech":
						d2 = nave_jogador2.global_position.distance_to(_base.global_position)
					if d2 < d1:
						Jogo.capturas_p2 += 1
					else:
						Jogo.capturas_p1 += 1
		elif Jogo.versus:
			# Colina no versus: conta só para o placar dos jogadores.
			if _novo_dono == 0:
				Jogo.capturas_p1 += 1
			elif _novo_dono == 1:
				Jogo.capturas_p2 += 1
	# A torreta some se a base trocar de dono (v6).
	_remover_torretas_da_base(_base)
	var j := 0
	var i := 0
	for b in bases:
		if b.dono == 0:
			j += 1
		elif b.dono == 1:
			i += 1
	Jogo.registrar_bases(j, i)

## --- Torres defensivas (v6) ---

## Dá para construir? Precisa de 40 de energia e de uma base do
## jogador (principal ou neutra) com menos de 2 torretas.
func pode_construir_torreta() -> bool:
	if not pronto or _pausado or Jogo.estado != Jogo.Estado.JOGANDO:
		return false
	if Jogo.energia < float(Dados.TORRETA_CUSTO):
		return false
	return _base_torreta_livre() != null

## Base do jogador mais próxima da nave P1 com vaga de torreta.
func _base_torreta_livre() -> Base:
	if nave_jogador == null or not is_instance_valid(nave_jogador):
		return null
	var melhor: Base = null
	var melhor_dist := 1e9
	for b in bases:
		if b == null or not is_instance_valid(b):
			continue
		if b.dono != 0 or b.esta_morto():
			continue
		if _torretas_da_base(b).size() >= Dados.TORRETA_MAX_POR_BASE:
			continue
		var d := nave_jogador.global_position.distance_to(b.global_position)
		if d < melhor_dist:
			melhor_dist = d
			melhor = b
	return melhor

func _torretas_da_base(b: Base) -> Array[Torreta]:
	var lista: Array[Torreta] = []
	for t in torretas:
		if is_instance_valid(t) and t.base == b:
			lista.append(t)
	return lista

## Constrói uma torreta na base livre mais próxima da nave P1.
func construir_torreta() -> bool:
	if not pode_construir_torreta():
		return false
	var b := _base_torreta_livre()
	if b == null:
		return false
	Jogo.adicionar_energia(-float(Dados.TORRETA_CUSTO))
	_construir_torreta_em(b, 0)
	Sons.tocar("construir")
	return true

func _construir_torreta_em(b: Base, dono: int) -> Torreta:
	var t := Torreta.new()
	t.dono = dono
	t.base = b
	add_child(t)
	# Vaga 0 à direita da base, vaga 1 à esquerda (7 m do centro).
	var slot := _torretas_da_base(b).size()
	var desloc := Vector3(7.0, 0, 5.0) if slot == 0 else Vector3(-7.0, 0, 5.0)
	var pos := b.global_position + desloc
	pos.y = Terreno.altura(pos.x, pos.z)
	t.global_position = pos
	torretas.append(t)
	return t

func _remover_torretas_da_base(b: Base) -> void:
	for t in _torretas_da_base(b):
		if is_instance_valid(t):
			t.queue_free()

func _ao_base_destruida(base: Base) -> void:
	if not base.e_principal:
		return
	if Jogo.modo == "bandeira":
		return # Bandeira: só os 3 pontos encerram a partida.
	# Câmera lenta no golpe final (v15): destruir a base inimiga
	# (ou qualquer principal no torneio versus). Na missão de
	# capturar todas, destruir cedo é falha — sem câmera lenta.
	var falha_capturar_todas := Jogo.modo == "missao" and base.dono == 1 and String(Jogo.missao_info(Jogo.missao_capitulo).get("tipo", "")) == "capturar_todas" and neutras_do_jogador() < int(Jogo.missao_info(Jogo.missao_capitulo).get("meta", 2))
	if not falha_capturar_todas and (base.dono == 1 or (Jogo.modo == "torneio_versus" and Jogo.torneio_versus_ativo)):
		iniciar_camera_lenta()
	# Torneio versus 2P (v11): espera um instante antes de fechar a
	# partida — se a OUTRA base principal também cair nesse tempo,
	# é empate (não conta ponto e a partida se repete).
	if Jogo.modo == "torneio_versus" and Jogo.torneio_versus_ativo:
		if _fim_agendado:
			return
		_fim_agendado = true
		var tw_empate := create_tween()
		tw_empate.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw_empate.set_ignore_time_scale(true)
		tw_empate.tween_interval(0.6)
		tw_empate.tween_callback(_resolver_fim_torneio_versus)
		return
	if _fim_agendado:
		return
	_fim_agendado = true
	if base.dono == 0:
		# Missões da História (v12): a tela de fim mostra o motivo.
		if Jogo.modo == "missao":
			var info_f := Jogo.missao_info(Jogo.missao_capitulo)
			Jogo.missao_motivo_falha = "Sua base foi destruída antes de cumprir o objetivo: %s." % String(info_f.get("objetivo", ""))
		Jogo.terminar("derrota")
		Sons.tocar("derrota")
	elif Jogo.modo == "missao" and String(Jogo.missao_info(Jogo.missao_capitulo).get("tipo", "")) == "capturar_todas" and neutras_do_jogador() < int(Jogo.missao_info(Jogo.missao_capitulo).get("meta", 2)):
		# Cap. 5 (v12): destruir a base inimiga antes de capturar
		# todas as neutras deixa os reforços escaparem — é falha.
		Jogo.missao_motivo_falha = "Você destruiu a base inimiga antes de capturar todas as bases neutras — os reforços da General escaparam."
		Jogo.terminar("derrota")
		Sons.tocar("derrota")
	else:
		Jogo.terminar("vitoria")
		Sons.tocar("vitoria")
	_agendar_fim()

## Fecha a partida do torneio versus (v11): as duas bases caídas =
## empate (sem terminar a partida: sem ponto, sem moedas, repete);
## uma só = vitória de quem destruiu a base do outro.
func _resolver_fim_torneio_versus() -> void:
	var b0 := base_principal(0)
	var b1 := base_principal(1)
	var caiu0 := b0 == null or b0.hp <= 0.0
	var caiu1 := b1 == null or b1.hp <= 0.0
	if caiu0 and caiu1:
		Jogo.torneio_versus_empate = true
		Jogo.ultimo_resultado = "empate"
		Jogo.estado = Jogo.Estado.MENU
		Sons.tocar("derrota")
	elif caiu0:
		Jogo.terminar("derrota")
		Sons.tocar("vitoria")
	elif caiu1:
		Jogo.terminar("vitoria")
		Sons.tocar("vitoria")
	else:
		_fim_agendado = false
		return
	_agendar_fim()

func _ir_para_fim() -> void:
	restaurar_camera_lenta()
	get_tree().paused = false
	# Final da campanha (v7; na v17 ao vencer o Mapa 9 - Ilha
	# Tropical): a tela de história do final aparece antes da tela
	# de fim de partida. Antes era ao vencer o Mapa 8.
	if (Jogo.modo == "labirinto" or Jogo.modo == "campanha") and Jogo.mapa_id == "mapa9" and Jogo.ultimo_resultado == "vitoria":
		Jogo.historia_modo = "final"
		Jogo.historia_mapa = "mapa9"
		get_tree().change_scene_to_file("res://historia.tscn")
		return
	# Missões da História (v12): vencer o capítulo mostra o diálogo
	# de depois antes da tela de fim; falhar vai direto ao fim
	# (com o motivo da falha).
	if Jogo.modo == "missao" and Jogo.ultimo_resultado == "vitoria":
		Jogo.historia_modo = "missao_depois"
		get_tree().change_scene_to_file("res://historia.tscn")
		return
	# Intervalo do torneio (v9): entre as rodadas, a tela de
	# intervalo mostra o placar e o próximo adversário; na 5ª
	# rodada (ou derrota), vai direto à tela de fim.
	if Jogo.modo == "torneio" and Jogo.torneio_ativo:
		if Jogo.ultimo_resultado == "vitoria":
			get_tree().change_scene_to_file("res://torneio.tscn")
			return
	# Intervalo do torneio versus (v11): entre as partidas (e após
	# empate), a tela de intervalo mostra o placar; quando alguém
	# fecha 2 vitórias, torneio_versus_ativo desliga e vai ao fim.
	if Jogo.modo == "torneio_versus" and Jogo.torneio_versus_ativo:
		get_tree().change_scene_to_file("res://torneio_versus.tscn")
		return
	get_tree().change_scene_to_file("res://fim.tscn")

# --- Sobrevivência (v3): ondas da direita contra a base da esquerda ---

## Composição da onda n: quantidade e tipos (a partir da onda 3 entra
## Atirador; a partir da 5, Fogueteiro). HP escala com a onda e a dificuldade.
func _composicao_onda(n: int) -> Array[String]:
	var lista: Array[String] = []
	# v19: quantidade com teto (ondas infinitas não viram 100
	# tropas — o HP continua escalando) e variedade maior nas
	# ondas avançadas, só com tropas que já existem.
	var qtd := mini(2 + n * 2, 34)
	for i in range(qtd):
		if n >= 18 and i % 9 == 8:
			lista.append("atirador_elite")
		elif n >= 15 and i % 8 == 7:
			lista.append("tanque_pesado")
		elif n >= 12 and i % 7 == 6:
			lista.append("robo_assalto")
		elif n >= 9 and i % 11 == 10:
			lista.append("medico")
		elif n >= 8 and i % 6 == 5:
			lista.append("lanca_granadas")
		elif n >= 6 and i % 5 == 3:
			lista.append("drone")
		elif n >= 5 and i % 5 == 4:
			lista.append("fogueteiro")
		elif n >= 3 and i % 4 == 3:
			lista.append("atirador")
		elif i % 3 == 2:
			lista.append("artilharia")
		elif i % 3 == 1:
			lista.append("tanque")
		else:
			lista.append("soldado")
	return lista

func _iniciar_onda(n: int) -> void:
	onda_atual = n
	_chefe_contado = false
	if Jogo.modo == "defesa":
		# Conquista "Defensor Lendário" (v15): conta ao ABRIR a onda.
		Jogo.registrar_onda_defesa(n)
	if Jogo.modo == "onda":
		# Onda (v23): maior onda alcançada (recorde/conquista).
		Jogo.registrar_onda_alcancada(n)
	# Defesa da Base (v12): chefe a cada 5 ondas (5, 10, 15...),
	# alternando o ciclo dos 7 chefes. Sobrevivência: chefe na
	# onda 10 e a cada 5 depois dela.
	var onda_chefe := _e_onda_chefe_defesa(n) if (Jogo.modo == "defesa" or Jogo.modo == "onda") else _e_onda_chefe(n)
	if onda_chefe:
		# Onda do chefe: tipo pela onda + escolta do tipo.
		_chefe_tipo_atual = _tipo_chefe_defesa(n) if (Jogo.modo == "defesa" or Jogo.modo == "onda") else _tipo_chefe_onda(n)
		_criar_chefe(_chefe_tipo_atual)
		_fila_onda = []
		for id in (Dados.CHEFES[_chefe_tipo_atual]["escolta"] as Array):
			_fila_onda.append(String(id))
	else:
		_fila_onda = _composicao_onda(n)
	_tempo_spawn_onda = 0.0
	em_preparo = false
	Sons.tocar("onda")

## Onda 10 é do chefe; no infinito, de novo a cada 5 ondas (15, 20...).
func _e_onda_chefe(n: int) -> bool:
	return n == Dados.SOBREVIVENCIA_ONDAS_VITORIA or (n > Dados.SOBREVIVENCIA_ONDAS_VITORIA and (n - Dados.SOBREVIVENCIA_ONDAS_VITORIA) % 5 == 0)

## Tipo do chefe da onda n: Destruidor na 10, Rainha na 15, Titã
## na 20, Leviatã na 25, Núcleo Ômega na 30, Serpente de Lava na
## 35, Rainha do Gelo na 40 e depois o ciclo alterna os 7 chefes
## a cada 5 ondas (Destruidor 45, Rainha 50...).
func _tipo_chefe_onda(n: int) -> String:
	if n <= Dados.SOBREVIVENCIA_ONDAS_VITORIA:
		return "destruidor"
	var k := (n - Dados.SOBREVIVENCIA_ONDAS_VITORIA) / 5
	return String(Dados.ORDEM_CHEFES[k % Dados.ORDEM_CHEFES.size()])

## Defesa da Base (v12): chefe a cada 5 ondas, ciclo dos 7 chefes
## (Destruidor na 5, Rainha na 10, Titã na 15, Leviatã na 20,
## Núcleo Ômega na 25, Serpente na 30, Rainha do Gelo na 35...).
func _e_onda_chefe_defesa(n: int) -> bool:
	return n > 0 and n % 5 == 0

func _tipo_chefe_defesa(n: int) -> String:
	var k := n / 5 - 1
	return String(Dados.ORDEM_CHEFES[k % Dados.ORDEM_CHEFES.size()])

## Cria o chefe da onda: nave grande do tipo, lenta ou rápida
## conforme o tipo, que patrulha em direção à base do jogador.
func _criar_chefe(tipo: String) -> void:
	var def: Dictionary = Dados.CHEFES.get(tipo, Dados.CHEFES["destruidor"])
	chefe = Nave.new()
	chefe.dono = 1
	chefe.e_jogador = false
	chefe.e_chefe = true
	chefe.chefe_tipo = tipo
	chefe.chefe_nome = String(def["nome"])
	chefe.chefe_cor = def["cor"]
	chefe.chefe_escala = float(def["escala"])
	chefe.resistente_missil = bool(def["resistente_missil"])
	chefe.invocar_intervalo = float(def["invocar_intervalo"])
	chefe.invocar_qtd = int(def["invocar_qtd"])
	var tipos_inv: Array[String] = []
	for t in (def["invocar_tipos"] as Array):
		tipos_inv.append(String(t))
	chefe.invocar_tipos = tipos_inv
	# Habilidades dos chefes novos (v11): veneno do Leviatã e escudo
	# regenerativo do Núcleo Ômega (0 = chefe sem a habilidade).
	chefe.veneno_intervalo = float(def.get("veneno_intervalo", 0.0))
	chefe.veneno_dps = float(def.get("veneno_dps", 5.0))
	chefe.veneno_duracao = float(def.get("veneno_duracao", 4.0))
	chefe.veneno_raio = float(def.get("veneno_raio", 10.0))
	chefe.escudo_chefe_max = float(def.get("escudo", 0.0))
	chefe.escudo_chefe_atual = chefe.escudo_chefe_max
	chefe.escudo_regen_tempo = float(def.get("escudo_regen_tempo", 8.0))
	# Habilidades dos chefes da v16 (0 = chefe sem a habilidade).
	chefe.fogo_duracao = float(def.get("fogo_duracao", 0.0))
	chefe.fogo_dps = float(def.get("fogo_dps", 8.0))
	chefe.fogo_raio = float(def.get("fogo_raio", 2.4))
	chefe.gelo_intervalo = float(def.get("gelo_intervalo", 0.0))
	chefe.gelo_duracao = float(def.get("gelo_duracao", 2.0))
	chefe.gelo_raio = float(def.get("gelo_raio", 12.0))
	chefe.velocidade = float(def["velocidade"])
	# v19: no ciclo infinito (depois da onda 40), o chefe repetido
	# volta um pouco mais forte a cada volta — sem isso a onda 75
	# era igual à 40. Boss Rush/missão (onda 0) não escalam.
	var ciclos := 0
	if Jogo.modo == "sobrevivencia" and onda_atual > 40:
		ciclos = (onda_atual - 40) / 5
	elif (Jogo.modo == "defesa" or Jogo.modo == "onda") and onda_atual > 35:
		ciclos = (onda_atual - 35) / 5
	chefe.hp_max = float(def["hp"]) * Jogo.dif_hp_mult() * (1.0 + 0.07 * float(ciclos))
	chefe.hp = chefe.hp_max
	chefe.dano = float(def["dano"]) * (1.0 + 0.04 * float(ciclos))
	chefe.dano_mult = Jogo.dif_dano_mult()
	chefe.intervalo_ataque = 1.2
	add_child(chefe)
	chefe.global_position = Vector3(68, Terreno.altura(68, 0) + 7.0, 0)
	chefe.apontar_para_x(-1.0) # v22: chefe entra olhando p/ o jogador.
	chefe.definir_patrulha([Vector3(40, 0, 0), Vector3(-40, 0, 6), Vector3(-55, 0, -6)])
	naves.append(chefe)
	Sons.tocar("chefe")

## O chefe invoca tropas do tipo dele a cada intervalo enquanto vive.
func _invocar_tropas_chefe(origem: Nave) -> void:
	var qtd: int = origem.invocar_qtd
	var tipos: Array[String] = origem.invocar_tipos
	if tipos.is_empty():
		tipos = ["soldado", "tanque"]
	for i in range(qtd):
		var t := Tropa.new()
		t.dono = 1
		t.tipo = tipos[i % tipos.size()]
		t.hp_mult = (1.0 + 0.08 * float(onda_atual - 1)) * Jogo.dif_hp_mult()
		t.dano_mult = Jogo.dif_dano_mult()
		add_child(t)
		var pos := origem.global_position + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
		pos.y = Terreno.altura(pos.x, pos.z)
		t.global_position = pos
		tropas.append(t)

func _spawn_onda_um() -> void:
	if _fila_onda.is_empty():
		return
	var id: String = _fila_onda.pop_front()
	var t := Tropa.new()
	t.dono = 1
	t.tipo = id
	t.hp_mult = (1.0 + 0.08 * float(onda_atual - 1)) * Jogo.dif_hp_mult()
	t.dano_mult = Jogo.dif_dano_mult()
	add_child(t)
	var pos := Vector3(randf_range(68.0, 76.0), 0, randf_range(-10.0, 10.0))
	pos.y = Terreno.altura(pos.x, pos.z)
	t.global_position = pos
	tropas.append(t)

func _inimigos_onda_vivos() -> int:
	var qtd := _fila_onda.size()
	for t in tropas:
		if is_instance_valid(t) and t.dono == 1:
			qtd += 1
	# O chefe conta como inimigo da onda: a onda 10 só termina morto.
	if chefe != null and is_instance_valid(chefe) and not chefe.esta_morto():
		qtd += 1
	return qtd

func _atualizar_sobrevivencia(delta: float) -> void:
	if em_preparo:
		tempo_preparo -= delta
		if tempo_preparo <= 0.0:
			_iniciar_onda(onda_atual + 1)
		return
	# Spawna a fila da onda aos poucos.
	if not _fila_onda.is_empty():
		_tempo_spawn_onda += delta
		if _tempo_spawn_onda >= _intervalo_spawn_onda:
			_tempo_spawn_onda = 0.0
			_spawn_onda_um()
		return
	# Onda limpa: conta a onda (as moedas são pagas no terminar()
	# como +20 por onda + 100 na vitória) e prepara a próxima.
	if _inimigos_onda_vivos() == 0:
		# Chefe morto: conta para a conquista do tipo (v6/v8) e dá XP.
		# Numa onda de chefe, a onda só fecha com o chefe morto (ele
		# conta em _inimigos_onda_vivos enquanto vive), então não se
		# testa `chefe != null`: o chefe já foi liberado (queue_free)
		# quando a última tropa morre e a referência vale null —
		# o teste antigo falhava sempre que o chefe morria antes
		# da escolta (o caso normal jogando de verdade).
		if _e_onda_chefe(onda_atual) and not _chefe_contado:
			_chefe_contado = true
			Jogo.registrar_chefe_derrotado(_chefe_tipo_atual)
		Jogo.ondas_sobrevividas = onda_atual
		if onda_atual >= Dados.SOBREVIVENCIA_ONDAS_VITORIA and not Jogo.sobrevivencia_infinita:
			_fim_agendado = true
			Jogo.terminar("vitoria")
			Sons.tocar("vitoria")
			_agendar_fim()
			return
		em_preparo = true
		tempo_preparo = Dados.SOBREVIVENCIA_PREPARO

## --- Defesa da Base (v12): ondas infinitas, sem vitória ---

## Como o Sobrevivência, mas sem onda final: cada onda limpa conta
## (+20 moedas no terminar()) e prepara a próxima, para sempre.
## O jogo só acaba quando a base do jogador cai.
func _atualizar_defesa(delta: float) -> void:
	if em_preparo:
		tempo_preparo -= delta
		if tempo_preparo <= 0.0:
			_iniciar_onda(onda_atual + 1)
		return
	if not _fila_onda.is_empty():
		_tempo_spawn_onda += delta
		if _tempo_spawn_onda >= _intervalo_spawn_onda:
			_tempo_spawn_onda = 0.0
			_spawn_onda_um()
		return
	if _inimigos_onda_vivos() == 0:
		if _e_onda_chefe_defesa(onda_atual) and not _chefe_contado:
			_chefe_contado = true
			Jogo.chefes_derrotados_partida += 1 # v23: +50 moedas/chefe no Onda.
			Jogo.registrar_chefe_derrotado(_chefe_tipo_atual)
		Jogo.ondas_sobrevividas = onda_atual
		em_preparo = true
		tempo_preparo = Dados.ONDA_PREPARO if Jogo.modo == "onda" else Dados.DEFESA_PREPARO

## --- Missões da História (v12): objetivo de cada capítulo ---

## Quantas bases neutras estão sob o controle do jogador agora.
func neutras_do_jogador() -> int:
	var qtd := 0
	for b in bases:
		if b != null and is_instance_valid(b) and not b.e_principal and b.dono == 0:
			qtd += 1
	return qtd

## Checa o objetivo do capítulo a cada frame: cumprir vence a
## missão na hora (o diálogo de depois aparece antes da tela de
## fim). Destruir a base inimiga também vence — exceto no Cap. 5,
## que exige capturar todas as neutras antes (ver
## _ao_base_destruida).
func _atualizar_missao() -> void:
	if _fim_agendado:
		return
	var info := Jogo.missao_info(Jogo.missao_capitulo)
	if info.is_empty():
		return
	var tipo := String(info["tipo"])
	var meta := int(info["meta"])
	var cumprido := false
	match tipo:
		"capturar":
			cumprido = Jogo.neutras_capturadas >= meta
		"derrotar_tropas":
			cumprido = Jogo.tropas_inimigas_derrotadas >= meta
		"sobreviver":
			cumprido = Jogo.tempo_partida >= float(meta)
		"derrotar_chefe":
			# O chefe conta como derrotado quando some da arena
			# (morto e liberado) — a referência vira null.
			cumprido = chefe == null or not is_instance_valid(chefe) or chefe.esta_morto()
			if cumprido and not _chefe_contado:
				_chefe_contado = true
				Jogo.registrar_chefe_derrotado(_chefe_tipo_atual)
		"capturar_todas":
			# Só cumpre destruindo a base inimiga DEPOIS de capturar
			# todas as neutras (checado em _ao_base_destruida).
			cumprido = false
	if cumprido:
		_fim_agendado = true
		Jogo.terminar("vitoria")
		Sons.tocar("vitoria")
		_agendar_fim()

## --- Boss Rush (v10): só chefes, um atrás do outro ---

## Começa o chefe da vez (ordem fixa dos 7 chefes, v16).
func _iniciar_chefe_boss_rush() -> void:
	var idx := clampi(Jogo.boss_rush_derrotados, 0, Dados.ORDEM_CHEFES.size() - 1)
	_chefe_tipo_atual = String(Dados.ORDEM_CHEFES[idx])
	_chefe_contado = false
	_criar_chefe(_chefe_tipo_atual)
	_boss_rush_lutando = true
	em_preparo = false

## Preparo antes de cada chefe; ao matar o chefe, conta o progresso
## da sessão, cura a nave em +50% do HP máx e prepara o próximo.
## Vencer os 7 encerra com vitória (o prêmio entra no terminar()).
func _atualizar_boss_rush(delta: float) -> void:
	if _fim_agendado:
		return
	if em_preparo:
		tempo_preparo -= delta
		if tempo_preparo <= 0.0:
			_iniciar_chefe_boss_rush()
		return
	if not _boss_rush_lutando:
		return
	# Chefe ainda vivo: a luta continua.
	if chefe != null and is_instance_valid(chefe) and not chefe.esta_morto():
		return
	# Chefe morto: conta uma vez só.
	if _chefe_contado:
		return
	_chefe_contado = true
	_boss_rush_lutando = false
	Jogo.chefe_boss_rush_derrotado(_chefe_tipo_atual)
	if Jogo.boss_rush_derrotados >= Dados.ORDEM_CHEFES.size():
		_fim_agendado = true
		# Câmera lenta ao vencer o Boss Rush (v15).
		iniciar_camera_lenta()
		Jogo.terminar("vitoria")
		Sons.tocar("vitoria")
		_agendar_fim()
		return
	# Cura parcial da nave (+50% do HP máx) antes do próximo chefe.
	if nave_jogador != null and is_instance_valid(nave_jogador):
		nave_jogador.hp = minf(nave_jogador.hp_max, nave_jogador.hp + nave_jogador.hp_max * 0.5)
	em_preparo = true
	tempo_preparo = Dados.BOSS_RUSH_PREPARO

func _spawn_ia() -> void:
	var qtd := 0
	var voadoras_jogador := 0
	for t in tropas:
		if is_instance_valid(t) and t.dono == 1:
			qtd += 1
		if is_instance_valid(t) and t.dono == 0 and t.voa():
			voadoras_jogador += 1
	# v19: teto de tropas da IA por dificuldade (Fácil respira).
	var teto := 8 if Jogo.dificuldade_efetiva() == "facil" else (12 if Jogo.dificuldade_efetiva() == "dificil" else 10)
	if qtd >= teto:
		return
	# v19: composição situacional, só com tropas existentes —
	# mapa avançado libera tipos melhores; base sob ataque pede
	# blindado; jogador voando muito pede antiaérea.
	var numero_mapa := maxi(1, Dados.ORDEM_MAPAS.find(Jogo.mapa_id) + 1)
	var tipos := ["soldado", "tanque", "artilharia", "soldado"]
	if numero_mapa >= 3:
		tipos.append("atirador")
	if numero_mapa >= 5:
		tipos.append_array(["fogueteiro", "medico"])
	if numero_mapa >= 7:
		tipos.append_array(["robo_assalto", "lanca_granadas"])
	if Jogo.dificuldade_efetiva() == "dificil" and numero_mapa >= 6:
		tipos.append("atirador_elite")
	var id: String = tipos[_idx_ia % tipos.size()]
	if base_sob_ataque(1) and _idx_ia % 2 == 0:
		id = "robo_assalto" if numero_mapa >= 7 else "tanque"
	elif voadoras_jogador >= 2 and Jogo.dificuldade_efetiva() != "facil":
		id = "antiaerea"
	_idx_ia += 1
	var origem := base_principal(1)
	if origem == null:
		return
	var t := Tropa.new()
	t.dono = 1
	t.tipo = id
	t.hp_mult = Jogo.hp_mult_mapa() * Jogo.dif_hp_mult()
	t.dano_mult = Jogo.dif_dano_mult()
	add_child(t)
	var pos := origem.global_position + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
	pos.y = Terreno.altura(pos.x, pos.z)
	t.global_position = pos
	tropas.append(t)
	# Torretas da IA (v19): prioridade para a base ameaçada (qualquer
	# base dela com vaga, não só a principal); chance maior sob
	# ataque. Nunca no Fácil (dificuldade efetiva).
	if Jogo.dificuldade_efetiva() != "facil":
		var ameacada := base_sob_ataque(1)
		if randf() < (0.65 if ameacada else 0.25):
			var alvo_torreta: Base = null
			for b in bases:
				if b == null or not is_instance_valid(b) or b.dono != 1 or b.esta_morto():
					continue
				if _torretas_da_base(b).size() >= Dados.TORRETA_MAX_POR_BASE:
					continue
				if ameacada and b.e_principal:
					alvo_torreta = b
					break
				if alvo_torreta == null:
					alvo_torreta = b
			if alvo_torreta != null:
				_construir_torreta_em(alvo_torreta, 1)

## Invocar tropa do deck (jogador 1 ou 2 no cooperativo/Sobrevivência
## 2P): a tropa leva o jogador_num para o dano separado (v10).
func invocar_tropa(idx: int, jogador: int = 1) -> void:
	if not pronto or _pausado or Jogo.estado != Jogo.Estado.JOGANDO:
		return
	if idx < 0 or idx >= Jogo.deck.size():
		return
	var id: String = Jogo.deck[idx]
	if not Jogo.invocar(id, jogador):
		return
	var origem := _base_spawn(0)
	if origem == null:
		return
	var t := Tropa.new()
	t.dono = 0
	t.jogador_num = jogador
	t.tipo = id
	add_child(t)
	var pos := origem.global_position + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
	pos.y = Terreno.altura(pos.x, pos.z)
	t.global_position = pos
	tropas.append(t)
	Sons.tocar("clique")

## Invocar do Jogador 2 no versus (v7): energia do P2, tropa do
## lado dele (dono 1), nascendo na base dele.
func invocar_tropa_p2(idx: int) -> void:
	if not pronto or _pausado or Jogo.estado != Jogo.Estado.JOGANDO:
		return
	if idx < 0 or idx >= Jogo.deck.size():
		return
	var id: String = Jogo.deck[idx]
	if not Jogo.invocar_p2(id):
		return
	var origem := _base_spawn(1)
	if origem == null:
		return
	var t := Tropa.new()
	t.dono = 1
	t.jogador_num = 2
	t.tipo = id
	add_child(t)
	var pos := origem.global_position + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
	pos.y = Terreno.altura(pos.x, pos.z)
	t.global_position = pos
	tropas.append(t)
	Sons.tocar("clique")

## --- Treino / sandbox (v8) ---

## Invoca um inimigo de teste no lado direito do mapa (tropa de
## qualquer tipo ou o Destruidor). Só vale no modo treino.
func invocar_inimigo_teste(id: String) -> void:
	if Jogo.modo != "treino" or not pronto or _pausado or Jogo.estado != Jogo.Estado.JOGANDO:
		return
	var x := randf_range(45.0, 60.0)
	var z := randf_range(-8.0, 8.0)
	if id == "destruidor":
		var c := Nave.new()
		var def: Dictionary = Dados.CHEFES["destruidor"]
		c.dono = 1
		c.e_jogador = false
		c.e_chefe = true
		c.chefe_tipo = "destruidor"
		c.chefe_nome = String(def["nome"])
		c.chefe_cor = def["cor"]
		c.chefe_escala = float(def["escala"])
		c.velocidade = float(def["velocidade"])
		c.hp_max = float(def["hp"])
		c.hp = c.hp_max
		c.dano = float(def["dano"])
		c.intervalo_ataque = 1.2
		add_child(c)
		c.global_position = Vector3(x, Terreno.altura(x, z) + 7.0, z)
		c.definir_patrulha([Vector3(40, 0, 0), Vector3(-40, 0, 6), Vector3(-55, 0, -6)])
		naves.append(c)
		inimigos_teste.append(c)
		Sons.tocar("chefe")
		return
	if not Dados.TROPAS.has(id):
		return
	var t := Tropa.new()
	t.dono = 1
	t.tipo = id
	add_child(t)
	var pos := Vector3(x, Terreno.altura(x, z), z)
	t.global_position = pos
	tropas.append(t)
	inimigos_teste.append(t)
	Sons.tocar("clique")

## Treino (v22): invoca uma tropa ALIADA do tipo escolhido,
## perto da base do jogador, para testar combinações.
func invocar_aliado_teste(id: String) -> void:
	if Jogo.modo != "treino" or not Dados.TROPAS.has(id):
		return
	var t := Tropa.new()
	t.dono = 0
	t.tipo = id
	add_child(t)
	var pos := Vector3(-50.0 + randf_range(-3.0, 3.0), 0, randf_range(-8.0, 8.0))
	pos.y = Terreno.altura(pos.x, pos.z)
	t.global_position = pos
	tropas.append(t)
	aliados_teste.append(t)
	Sons.tocar("comprar")

## Treino (v22): invoca qualquer um dos 7 chefes (antes só o
## Destruidor), com as habilidades dele. A barra de chefe do
## HUD mostra o último invocado.
func invocar_chefe_teste(tipo: String) -> void:
	if Jogo.modo != "treino" or not Dados.CHEFES.has(tipo):
		return
	_criar_chefe(tipo)
	chefes_teste.append(chefe)
	if hud != null:
		hud.mostrar_aviso("Chefe invocado: %s" % String(Dados.CHEFES[tipo]["nome"]), Color(1.0, 0.55, 0.35))

## Treino (v22): troca a nave do jogador na hora, rodando pelas
## 13 naves, sem mexer na nave equipada do progresso. Mantém o
## lugar e a forma (nave/mech); vida cheia da nave nova. Se
## morrer com a nave trocada, renasce com ela.
func trocar_nave_treino() -> String:
	if Jogo.modo != "treino":
		return ""
	var atual := nave_treino_id if nave_treino_id != "" else Jogo.nave_equipada
	var idx := Dados.ORDEM_NAVES.find(atual)
	nave_treino_id = String(Dados.ORDEM_NAVES[(idx + 1) % Dados.ORDEM_NAVES.size()])
	if nave_jogador != null and is_instance_valid(nave_jogador):
		var pos := nave_jogador.global_position
		var era_mech := nave_jogador.e_mech()
		naves.erase(nave_jogador)
		nave_jogador.queue_free()
		nave_jogador = Nave.new()
		nave_jogador.dono = 0
		nave_jogador.e_jogador = true
		nave_jogador.nave_id_forcado = nave_treino_id
		nave_jogador.invulneravel_treino = jogador_invulneravel_treino
		add_child(nave_jogador)
		nave_jogador.global_position = pos
		nave_jogador.apontar_para_x(1.0)
		naves.append(nave_jogador)
		if era_mech:
			nave_jogador.alternar_modo()
	Sons.tocar("transformar")
	return String(Dados.NAVES[nave_treino_id]["nome"])

## Treino (v22): cura a nave do jogador na hora.
func curar_jogador_treino() -> void:
	if Jogo.modo != "treino":
		return
	if nave_jogador != null and is_instance_valid(nave_jogador):
		nave_jogador.hp = nave_jogador.hp_max
		Efeitos.atualizar_barra_hp(nave_jogador._barra, 1.0)
		Efeitos.anel_energia(self, nave_jogador.global_position, Color(0.35, 1.0, 0.45))
		Sons.tocar("reparo")

## Treino (v22): liga/desliga a invulnerabilidade do jogador.
func definir_invulneravel_treino(ligado: bool) -> void:
	jogador_invulneravel_treino = ligado
	if nave_jogador != null and is_instance_valid(nave_jogador):
		nave_jogador.invulneravel_treino = ligado
	Sons.tocar("clique")

## Treino (v22): limpa só o que foi invocado no painel
## (inimigos, aliados e chefes), sem resetar o mapa inteiro.
func limpar_testes_treino() -> void:
	if Jogo.modo != "treino":
		return
	for lista in [inimigos_teste, aliados_teste, chefes_teste]:
		for u in lista:
			if is_instance_valid(u):
				tropas.erase(u)
				naves.erase(u)
				u.queue_free()
		lista.clear()
	if chefe != null and not is_instance_valid(chefe):
		chefe = null
	Sons.tocar("clique")

## Reseta o mapa de treino: tira os inimigos de teste e as torretas,
## devolve as neutras, restaura a base e a nave do jogador.
func resetar_treino() -> void:
	if Jogo.modo != "treino":
		return
	for lista in [inimigos_teste, aliados_teste, chefes_teste]:
		for u in lista:
			if is_instance_valid(u):
				tropas.erase(u)
				naves.erase(u)
				u.queue_free()
		lista.clear()
	if chefe != null and not is_instance_valid(chefe):
		chefe = null
	for t in tropas:
		if is_instance_valid(t) and t.dono == 1:
			t.queue_free()
	for t in torretas:
		if is_instance_valid(t):
			t.queue_free()
	for b in bases:
		if b == null or not is_instance_valid(b):
			continue
		if b.e_principal:
			b.restaurar()
		elif b.dono != 2:
			b._trocar_dono(2)
	if nave_jogador != null and is_instance_valid(nave_jogador):
		nave_jogador.hp = nave_jogador.hp_max
		nave_jogador.global_position = Vector3(-56, Terreno.altura(-56, 0) + 7.0, 0)
		nave_jogador.apontar_para_x(1.0)
	elif _renascimento_jogador >= 0.0:
		# v22: resetar com a nave morta acelera o renascimento.
		_renascimento_jogador = minf(_renascimento_jogador, 0.05)
	Jogo.energia = Jogo.energia_max()
	Jogo.cooldowns.clear()
	Jogo.tempo_partida = 0.0
	Sons.tocar("clique")

func alternar_pausa() -> void:
	if Jogo.estado != Jogo.Estado.JOGANDO and Jogo.estado != Jogo.Estado.PAUSADO:
		return
	_pausado = not _pausado
	get_tree().paused = _pausado
	Jogo.estado = Jogo.Estado.PAUSADO if _pausado else Jogo.Estado.JOGANDO
	hud.mostrar_pausa(_pausado)
	Sons.tocar("clique")

func sair_para_menu() -> void:
	restaurar_camera_lenta()
	get_tree().paused = false
	_pausado = false
	# Sair no meio do torneio versus (v11) encerra sem prêmio.
	Jogo.encerrar_torneio_versus()
	Jogo.estado = Jogo.Estado.MENU
	get_tree().change_scene_to_file("res://menu.tscn")

func base_principal(dono: int) -> Base:
	for b in bases:
		if b.e_principal and b.dono == dono:
			return b
	return null

## Base de spawn: a controlada mais próxima do inimigo (maior X para
## o jogador, menor X para a IA — vista de lado).
func _base_spawn(dono: int) -> Base:
	var melhor: Base = null
	for b in bases:
		if b.dono == dono and not b.esta_morto():
			if melhor == null:
				melhor = b
			elif dono == 0 and b.global_position.x > melhor.global_position.x:
				melhor = b
			elif dono == 1 and b.global_position.x < melhor.global_position.x:
				melhor = b
	if melhor != null:
		return melhor
	return base_principal(dono)

func objetivo_para(dono: int, de_pos: Vector3) -> Node3D:
	# Sobrevivência e Defesa: tudo do inimigo mira a base do jogador.
	if (Jogo.modo == "sobrevivencia" or Jogo.modo == "defesa" or Jogo.modo == "onda") and dono == 1:
		return base_principal(0)
	# IA (v19): defende a própria base sob ataque; senão pontua o
	# alvo — base neutra e base fraca valem o desvio, distância
	# pesa. No Fácil, metade das vezes vai para a mais próxima.
	if dono == 1:
		if base_sob_ataque(1):
			return base_principal(1)
		var melhor_ia: Base = null
		var melhor_pontos := 1e9
		var perto: Base = null
		var dist_p := 1e9
		for b in bases:
			if b.dono == dono or b.esta_morto():
				continue
			var d := de_pos.distance_to(b.global_position)
			if d < dist_p:
				dist_p = d
				perto = b
			var pontos := d * 0.35
			if b.dono == 2:
				pontos -= 16.0
			else:
				pontos -= (1.0 - clampf(b.hp / maxf(1.0, b.hp_max), 0.0, 1.0)) * 22.0
				if b.e_principal:
					pontos -= 6.0
			if pontos < melhor_pontos:
				melhor_pontos = pontos
				melhor_ia = b
		if Jogo.dificuldade_efetiva() == "facil" and randf() < 0.5:
			return perto
		return melhor_ia
	var melhor: Base = null
	var melhor_dist := 1e9
	for b in bases:
		if b.dono == dono or b.esta_morto():
			continue
		var d := de_pos.distance_to(b.global_position)
		if d < melhor_dist:
			melhor_dist = d
			melhor = b
	return melhor

## Quantas bases um lado controla (a IA usa para priorizar captura).
func bases_de(dono: int) -> int:
	var qtd := 0
	for b in bases:
		if b != null and is_instance_valid(b) and b.dono == dono:
			qtd += 1
	return qtd

## A base principal de um lado está sob ataque? Sim quando há
## inimigos perto dela (14 m) ou quando ela já perdeu metade do HP.
func base_sob_ataque(dono: int) -> bool:
	return bool(_cache_sob_ataque.get(dono, false))

func _calcular_base_sob_ataque(dono: int) -> bool:
	var base := base_principal(dono)
	if base == null or base.esta_morto():
		return false
	if base.hp < base.hp_max * 0.5:
		return true
	for u in todas_unidades():
		if u == null or not is_instance_valid(u):
			continue
		if int(u.get("dono")) == dono:
			continue
		if u is Base:
			continue
		if (u as Node3D).global_position.distance_to(base.global_position) <= 14.0:
			return true
	return false

## Bases do jogador (dono 0) com unidade inimiga a até 14 m —
## o "sob ataque agora" do alerta da v21 (sem o HP<50% do cache
## da IA, que ficaria aceso para sempre numa base danificada).
func _calcular_bases_ameacadas() -> Array[Base]:
	var ameacadas: Array[Base] = []
	for b in bases:
		if b == null or not is_instance_valid(b) or b.dono != 0 or b.esta_morto():
			continue
		for u in todas_unidades():
			if u == null or not is_instance_valid(u) or u is Base:
				continue
			if int(u.get("dono")) != 1:
				continue
			if (u as Node3D).global_position.distance_to(b.global_position) <= 14.0:
				ameacadas.append(b)
				break
	return ameacadas

func todas_unidades() -> Array:
	var lista: Array = []
	lista.append_array(tropas)
	lista.append_array(naves)
	lista.append_array(guardas)
	lista.append_array(torretas)
	return lista

func _limpar_listas() -> void:
	var tv: Array[Tropa] = []
	for t in tropas:
		if is_instance_valid(t):
			tv.append(t)
	tropas = tv
	var nv: Array[Nave] = []
	for n in naves:
		if is_instance_valid(n):
			nv.append(n)
	naves = nv
	var gv: Array[Guarda] = []
	for g in guardas:
		if is_instance_valid(g):
			gv.append(g)
	guardas = gv
	var tv2: Array[Torreta] = []
	for t in torretas:
		if is_instance_valid(t):
			tv2.append(t)
	torretas = tv2

## --- Captura a Bandeira (v16) ---

## Cria as duas bandeiras nas bases principais. Estado: "base"
## (em casa), "carregada" (com um mech/nave) ou "caida" (no chão).
func _criar_bandeiras() -> void:
	bandeiras.clear()
	for dono in [0, 1]:
		var base := base_principal(dono)
		if base == null:
			continue
		var pos_base := base.global_position + Vector3(4.5 if dono == 0 else -4.5, 0, 4.5)
		pos_base.y = Terreno.altura(pos_base.x, pos_base.z)
		var no := _criar_visual_bandeira(dono)
		add_child(no)
		no.global_position = pos_base
		bandeiras[dono] = {
			"dono": dono,
			"no": no,
			"estado": "base",
			"carregador": null,
			"pos_base": pos_base,
			"pos": pos_base,
		}

func _criar_visual_bandeira(dono: int) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "BandeiraCapturaV16_%d" % dono
	raiz.set_meta("dono_bandeira", dono)
	var cor: Color = Dados.CORES_DONO[dono]
	var mat_mastro := StandardMaterial3D.new()
	mat_mastro.albedo_color = Color(0.82, 0.84, 0.88)
	mat_mastro.roughness = 0.45
	var mastro := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.09
	cil.bottom_radius = 0.13
	cil.height = 5.2
	mastro.mesh = cil
	mastro.position.y = 2.6
	mastro.material_override = mat_mastro
	raiz.add_child(mastro)
	var mat_pano := StandardMaterial3D.new()
	mat_pano.albedo_color = cor
	mat_pano.emission_enabled = true
	mat_pano.emission = cor
	mat_pano.emission_energy_multiplier = 0.85
	var pano := Node3D.new()
	pano.name = "PanoBandeiraV16"
	pano.position = Vector3(0.12, 4.55, 0)
	raiz.add_child(pano)
	for i in range(3):
		var segmento := MeshInstance3D.new()
		segmento.name = "SegmentoBandeiraCapturaV16"
		var caixa := BoxMesh.new()
		caixa.size = Vector3(0.78, 1.25, 0.08)
		segmento.mesh = caixa
		segmento.position = Vector3(0.42 + 0.76 * float(i), 0, 0)
		segmento.material_override = mat_pano
		pano.add_child(segmento)
	var mat_anel := StandardMaterial3D.new()
	mat_anel.albedo_color = cor
	mat_anel.emission_enabled = true
	mat_anel.emission = cor
	mat_anel.emission_energy_multiplier = 1.6
	var anel := MeshInstance3D.new()
	anel.name = "AnelBandeiraV16"
	var toro := TorusMesh.new()
	toro.inner_radius = 2.55
	toro.outer_radius = 2.85
	anel.mesh = toro
	anel.rotation.x = PI * 0.5
	anel.position.y = 0.18
	anel.material_override = mat_anel
	anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(anel)
	var rotulo := Label3D.new()
	rotulo.name = "RotuloBandeiraV16"
	rotulo.text = ("BANDEIRA DO P1" if dono == 0 else "BANDEIRA DO P2") if Jogo.bandeira_versus else ("BANDEIRA AZUL" if dono == 0 else "BANDEIRA VERMELHA")
	rotulo.font_size = 64
	rotulo.pixel_size = 0.018
	rotulo.modulate = cor.lightened(0.35)
	rotulo.outline_size = 10
	rotulo.outline_modulate = Color(0, 0, 0, 0.9)
	rotulo.position.y = 6.15
	rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	raiz.add_child(rotulo)
	return raiz

func _pos_xz(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

## Atualiza pegar/entregar/cair/devolver e o placar. Só o mech pega
## a bandeira inimiga ou devolve a própria caída; carregando, pode
## transformar e voar (30% mais lento, em nave.gd).
func _atualizar_bandeiras(_delta: float) -> void:
	if Jogo.modo != "bandeira" or _fim_agendado:
		return
	_tempo_bandeira_visual += _delta
	for dono in [0, 1]:
		if not bandeiras.has(dono):
			continue
		var bandeira: Dictionary = bandeiras[dono]
		var no: Node3D = bandeira["no"]
		if no == null or not is_instance_valid(no):
			continue
		var pano := no.get_node_or_null("PanoBandeiraV16") as Node3D
		if pano != null:
			pano.rotation.y = sin(_tempo_bandeira_visual * 4.6 + float(dono) * 1.7) * 0.28
		var estado := String(bandeira["estado"])
		if estado == "carregada":
			var carregador: Nave = bandeira["carregador"]
			if carregador == null or not is_instance_valid(carregador) or carregador.esta_morto():
				_soltar_bandeira(dono, Vector3(bandeira["pos"]))
				continue
			bandeira["pos"] = carregador.global_position
			no.global_position = carregador.global_position + Vector3(0, 2.2 if carregador.e_mech() else 1.4, 0)
			bandeiras[dono] = bandeira
			var base_entrega := base_principal(carregador.dono)
			if base_entrega != null and _pos_xz(carregador.global_position, base_entrega.global_position) <= Dados.BANDEIRA_RAIO_ENTREGA:
				_pontuar_bandeira(carregador.dono, dono)
			continue
		# Bandeira em casa ou caída: checa mech inimigo (pegar) e
		# mech dono (devolver, só se estiver caída).
		no.global_position = Vector3(bandeira["pos"])
		for n in naves:
			if n == null or not is_instance_valid(n) or n.esta_morto() or not n.e_mech():
				continue
			if _pos_xz(n.global_position, Vector3(bandeira["pos"])) > Dados.BANDEIRA_RAIO_PEGAR:
				continue
			if n.dono != dono and not n.carregando_bandeira:
				bandeira["estado"] = "carregada"
				bandeira["carregador"] = n
				bandeira["pos"] = n.global_position
				n.carregando_bandeira = true
				bandeiras[dono] = bandeira
				Sons.tocar("bandeira")
				break
			if n.dono == dono and estado == "caida":
				_devolver_bandeira(dono)
				break

func _soltar_bandeira(dono: int, pos: Vector3) -> void:
	if not bandeiras.has(dono):
		return
	var bandeira: Dictionary = bandeiras[dono]
	var carregador: Nave = bandeira.get("carregador", null)
	if carregador != null and is_instance_valid(carregador):
		carregador.carregando_bandeira = false
	var pos_chao := Vector3(clampf(pos.x, -76.0, 76.0), 0, clampf(pos.z, -15.0, 15.0))
	pos_chao.y = Terreno.altura(pos_chao.x, pos_chao.z)
	bandeira["estado"] = "caida"
	bandeira["carregador"] = null
	bandeira["pos"] = pos_chao
	bandeiras[dono] = bandeira
	var no: Node3D = bandeira["no"]
	if no != null and is_instance_valid(no):
		no.global_position = pos_chao

## Chamado por nave.gd antes de liberar o carregador morto: a
## bandeira cai no chão onde ele morreu.
func bandeira_carregador_morreu(carregador: Nave) -> void:
	if carregador == null:
		return
	for dono in [0, 1]:
		if not bandeiras.has(dono):
			continue
		var bandeira: Dictionary = bandeiras[dono]
		if String(bandeira["estado"]) == "carregada" and bandeira.get("carregador", null) == carregador:
			_soltar_bandeira(dono, carregador.global_position)

func _devolver_bandeira(dono: int) -> void:
	if not bandeiras.has(dono):
		return
	var bandeira: Dictionary = bandeiras[dono]
	var carregador: Nave = bandeira.get("carregador", null)
	if carregador != null and is_instance_valid(carregador):
		carregador.carregando_bandeira = false
	bandeira["estado"] = "base"
	bandeira["carregador"] = null
	bandeira["pos"] = bandeira["pos_base"]
	bandeiras[dono] = bandeira
	var no: Node3D = bandeira["no"]
	if no != null and is_instance_valid(no):
		no.global_position = Vector3(bandeira["pos_base"])
	Sons.tocar("captura")

func _pontuar_bandeira(quem_pontuou: int, dono_bandeira: int) -> void:
	if quem_pontuou == 0:
		Jogo.bandeiras_jogador += 1
	else:
		Jogo.bandeiras_inimigo += 1
	_devolver_bandeira(dono_bandeira)
	Sons.tocar("bandeira")
	if Jogo.bandeiras_jogador >= Dados.BANDEIRA_PONTOS_VITORIA:
		_fim_agendado = true
		Jogo.terminar("vitoria")
		Sons.tocar("vitoria")
		_agendar_fim()
	elif Jogo.bandeiras_inimigo >= Dados.BANDEIRA_PONTOS_VITORIA:
		_fim_agendado = true
		Jogo.terminar("derrota")
		Sons.tocar("derrota")
		_agendar_fim()

## Posição atual da bandeira inimiga (HUD: seta + distância).
func posicao_bandeira_inimiga() -> Vector3:
	if bandeiras.has(1):
		var bandeira: Dictionary = bandeiras[1]
		var no: Node3D = bandeira["no"]
		if no != null and is_instance_valid(no):
			return no.global_position
		return Vector3(bandeira["pos"])
	return Vector3(60, 0, 0)

func estado_bandeira(dono: int) -> String:
	if bandeiras.has(dono):
		return String(Dictionary(bandeiras[dono])["estado"])
	return ""

## Objetivo da IA na Captura a Bandeira: entregar se carrega,
## devolver a própria caída, interceptar quem carrega a dela,
## defender se o jogador ameaça a bandeira dela e, senão, capturar
## a bandeira do jogador (mech para pegar, voo para voltar).
func objetivo_bandeira_ia(ia: Nave) -> Dictionary:
	if Jogo.modo != "bandeira" or ia == null or bandeiras.size() < 2:
		return {}
	var minha: Dictionary = bandeiras[1]
	var do_jogador: Dictionary = bandeiras[0]
	if ia.carregando_bandeira:
		var base_ia := base_principal(1)
		return {"pos": base_ia.global_position if base_ia != null else Vector3(60, 0, 0), "forma": "nave", "parar": 1.0, "acao": "entregar"}
	if String(minha["estado"]) == "caida":
		return {"pos": Vector3(minha["pos"]), "forma": "mech", "parar": 1.0, "acao": "devolver"}
	if String(minha["estado"]) == "carregada":
		var carregador: Nave = minha["carregador"]
		if carregador != null and is_instance_valid(carregador):
			return {"pos": carregador.global_position, "forma": "nave", "parar": 4.0, "acao": "interceptar"}
	if nave_jogador != null and is_instance_valid(nave_jogador):
		var ameaca := _pos_xz(nave_jogador.global_position, Vector3(minha["pos"]))
		var dist_ia := _pos_xz(ia.global_position, Vector3(minha["pos"]))
		if ameaca < 18.0 and dist_ia < 42.0:
			return {"pos": nave_jogador.global_position, "forma": "nave", "parar": 5.0, "acao": "defender"}
	return {"pos": Vector3(do_jogador["pos"]), "forma": "mech", "parar": 1.0, "acao": "capturar"}

## Renascimento (v16 na bandeira; v22 em TODOS os modos, a pedido
## do Edlu jogando): se uma nave comandante morre, ela volta após
## uma contagem visível de 5 s, na própria base e com vida cheia
## (e 2 s de escudo para não morrer de novo ao voltar). Vale para
## P1, P2 (cooperativo e versus) e para a nave da IA nos modos em
## que ela existe — matar o comandante inimigo dá 5 s de respiro,
## não o resto da partida. Chefes NÃO renascem por aqui (têm o
## fluxo próprio de cada modo). Com a partida já decidida
## (_fim_agendado), ninguém renasce: a tela de fim vem aí.
func _atualizar_renascimentos(delta: float) -> void:
	if _fim_agendado:
		return
	var bipe := -1
	# Jogador 1.
	if nave_jogador == null or not is_instance_valid(nave_jogador):
		if _renascimento_jogador < 0.0:
			_renascimento_jogador = TEMPO_RENASCIMENTO
		_renascimento_jogador -= delta
		bipe = maxi(bipe, int(ceil(maxf(0.0, _renascimento_jogador))))
		if _renascimento_jogador <= 0.0:
			_renascimento_jogador = -1.0
			nave_jogador = Nave.new()
			nave_jogador.dono = 0
			nave_jogador.e_jogador = true
			nave_jogador.velocidade = 20.0
			if Jogo.modo == "treino":
				nave_jogador.nave_id_forcado = nave_treino_id
				nave_jogador.invulneravel_treino = jogador_invulneravel_treino
			add_child(nave_jogador)
			nave_jogador.global_position = Vector3(-56, Terreno.altura(-56, 0) + 7.0, 0)
			nave_jogador.apontar_para_x(1.0)
			nave_jogador.ativar_escudo_temporario(2.0)
			naves.append(nave_jogador)
			Efeitos.anel_energia(self, nave_jogador.global_position, Color(0.35, 0.75, 1.0))
			Sons.tocar("renascer")
	# Jogador 2 (cooperativo à esquerda, versus à direita).
	if (Jogo.dois_jogadores or Jogo.versus) and (nave_jogador2 == null or not is_instance_valid(nave_jogador2)):
		if _renascimento_jogador2 < 0.0:
			_renascimento_jogador2 = TEMPO_RENASCIMENTO
		_renascimento_jogador2 -= delta
		bipe = maxi(bipe, int(ceil(maxf(0.0, _renascimento_jogador2))))
		if _renascimento_jogador2 <= 0.0:
			_renascimento_jogador2 = -1.0
			nave_jogador2 = Nave.new()
			nave_jogador2.dono = 1 if Jogo.versus else 0
			nave_jogador2.e_jogador = true
			nave_jogador2.jogador_num = 2
			nave_jogador2.velocidade = 20.0
			add_child(nave_jogador2)
			if Jogo.versus:
				nave_jogador2.global_position = Vector3(56, Terreno.altura(56, 0) + 7.0, 0)
				nave_jogador2.apontar_para_x(-1.0)
			else:
				nave_jogador2.global_position = Vector3(-48, Terreno.altura(-48, -8) + 7.0, -8)
				nave_jogador2.apontar_para_x(1.0)
			nave_jogador2.ativar_escudo_temporario(2.0)
			naves.append(nave_jogador2)
			Efeitos.anel_energia(self, nave_jogador2.global_position, Color(0.35, 0.95, 0.5) if not Jogo.versus else Color(1.0, 0.45, 0.35))
			Sons.tocar("renascer")
	# Nave da IA (só nos modos em que ela existe; no versus, quem
	# renasce à direita é o P2, tratado acima).
	if _tem_nave_inimiga and not Jogo.versus and (nave_inimiga == null or not is_instance_valid(nave_inimiga)):
		if _renascimento_inimigo < 0.0:
			_renascimento_inimigo = TEMPO_RENASCIMENTO
		_renascimento_inimigo -= delta
		if _renascimento_inimigo <= 0.0:
			_renascimento_inimigo = -1.0
			var mult_hp: float = Jogo.hp_mult_mapa() * Jogo.dif_hp_mult()
			nave_inimiga = Nave.new()
			nave_inimiga.dono = 1
			nave_inimiga.e_jogador = false
			nave_inimiga.velocidade = 16.0
			nave_inimiga.hp_max = 120.0 * mult_hp
			nave_inimiga.hp = nave_inimiga.hp_max
			nave_inimiga.dano_mult = Jogo.dif_dano_mult()
			add_child(nave_inimiga)
			nave_inimiga.global_position = Vector3(56, Terreno.altura(56, 0) + 7.0, 0)
			nave_inimiga.apontar_para_x(-1.0)
			nave_inimiga.definir_patrulha([Vector3(40, 0, 0), Vector3(20, 0, 6), Vector3(48, 0, -6)])
			naves.append(nave_inimiga)
			Efeitos.anel_energia(self, nave_inimiga.global_position, Color(1.0, 0.45, 0.35))
	# Bipe a cada segundo da contagem de um jogador (5, 4, 3, 2, 1).
	if bipe > 0 and bipe != _ultimo_bipe_renascimento:
		_ultimo_bipe_renascimento = bipe
		Sons.tocar("contagem")
	elif bipe <= 0:
		_ultimo_bipe_renascimento = -1

## Segundos restantes para o jogador renascer (-1 = vivo). O HUD
## usa para mostrar a contagem na tela (v22).
func renascimento_restante(jogador: int) -> float:
	if jogador == 2:
		return _renascimento_jogador2 if (nave_jogador2 == null or not is_instance_valid(nave_jogador2)) else -1.0
	return _renascimento_jogador if (nave_jogador == null or not is_instance_valid(nave_jogador)) else -1.0
