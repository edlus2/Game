extends Node
const EstiloVisual := preload("res://estilo_visual.gd")
## Autoload Jogo: estado global, energia, deck, moedas, progresso
## (mapas, naves, tropas e skins comprados/equipados), configurações.
## A lógica da partida (spawn, IA, captura) fica em batalha.gd; aqui
## fica só o estado que sobrevive à troca de cenas.

signal energia_mudou(valor: float)
signal bases_mudaram(jogador: int, inimigo: int)
signal partida_terminou(resultado: String)
signal qualidade_mudou(nivel: int)
signal moedas_mudaram(valor: int)

enum Estado { MENU, JOGANDO, PAUSADO, VITORIA, DERROTA }

const ENERGIA_MAX := 100.0
const ENERGIA_INICIAL := 50.0
const REGEN_BASE := 1.5 # v19: era 1,2 (energia travava o deck).
const REGEN_POR_BASE := 0.5 # v19: era 0,6 por base extra.
const CONFIG_PATH := "user://airmech3d_config.cfg"
const BONUS_V2 := 150
const MOEDAS_VITORIA := 100
const MOEDAS_DERROTA := 25
const MOEDAS_POR_NEUTRA := 15

## Controles do Jogador 1 (v7, remapeáveis): tecla por ação.
const CONTROLES_PADRAO := {"cima": KEY_W, "baixo": KEY_S, "esquerda": KEY_A, "direita": KEY_D, "transformar": KEY_SPACE, "tropa1": KEY_1, "tropa2": KEY_2, "tropa3": KEY_3, "missil": KEY_Q, "escudo": KEY_E, "reparo": KEY_F}
const ORDEM_CONTROLES := ["cima", "baixo", "esquerda", "direita", "transformar", "tropa1", "tropa2", "tropa3", "missil", "escudo", "reparo"]
const ROTULOS_CONTROLES := {"cima": "Mover para cima", "baixo": "Mover para baixo", "esquerda": "Mover para a esquerda", "direita": "Mover para a direita", "transformar": "Transformar (nave/mech)", "tropa1": "Lançar tropa 1", "tropa2": "Lançar tropa 2", "tropa3": "Lançar tropa 3", "missil": "Poder: Míssil", "escudo": "Poder: Escudo", "reparo": "Poder: Reparo"}
## Teclas fixas do Jogador 2 (setas/ENTER/7/8/9/,/./) e de pausa:
## o P1 não pode remapear para nenhuma delas.
const TECLAS_RESERVADAS: Array = [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_ENTER, KEY_KP_ENTER, KEY_7, KEY_8, KEY_9, KEY_COMMA, KEY_PERIOD, KEY_SLASH, KEY_ESCAPE, KEY_P]

var estado: int = Estado.MENU
var energia: float = ENERGIA_INICIAL
var deck: Array[String] = ["soldado", "tanque", "artilharia"]
var cooldowns: Dictionary = {}
var modo: String = "livre" # v23: "livre" | "labirinto" | "onda" (código antigo dormente).
var mapa_id: String = "mapa1"
var mapa: String = "Planície"
var volume: float = 0.8
var qualidade: int = 1 # 0 baixa, 1 média, 2 alta
var ultimo_resultado: String = ""
var tempo_partida: float = 0.0
var tropas_invocadas: int = 0
var bases_jogador: int = 1
var bases_inimigo: int = 1

# Progresso persistente (v2).
var moedas: int = 0
var mapas_desbloqueados: Array[String] = ["mapa1"]
# Labirinto (v23): fases já vencidas. Saves antigos inferem as
# fases anteriores à maior desbloqueada (ver _carregar_config).
var fases_labirinto_vencidas: Array[String] = []
# Modo Onda (v23): recorde de ondas vencidas e maior onda já
# alcançada (a segunda alimenta "Defensor Lendário").
var onda_recorde: int = 0
var onda_maior_alcancada: int = 0
# Da partida atual (v23): chefes derrotados no Onda e se a fase
# do Labirinto foi vencida pela primeira vez (recompensa cheia).
var chefes_derrotados_partida: int = 0
var fase_labirinto_primeira_vitoria: bool = false
var naves_possuidas: Array[String] = ["falcao"]
var nave_equipada: String = "falcao"
var tropas_possuidas: Array[String] = ["soldado", "tanque", "artilharia"]
var skins_possuidas: Array[String] = ["padrao"]
var skin_equipada: String = "padrao"
var bonus_v2_recebido: bool = false
# Resultado da última partida (para a tela de fim).
var neutras_capturadas: int = 0
var moedas_ganhas: int = 0
# v19: de onde vieram as moedas/XP da partida (tela de fim mostra
# o detalhamento linha a linha, sem o jogador adivinhar a conta).
var detalhe_recompensa: Array[String] = []
var detalhe_xp: String = ""
# v19 (qualidade de vida): última aba da loja e último modo jogado,
# persistidos — a loja abre onde parou e os modos destacam o último.
var ultima_aba_loja: String = "nave"
var ultimo_modo_chave: String = ""
# v20 (tutorial): dicas contextuais nas primeiras batalhas,
# ligadas por padrão e desligáveis em OPÇÕES (persistido).
var dicas_batalha: bool = true
# Acessibilidade e conforto (v21): padrões = comportamento atual.
var acess_reduzir_tremida: bool = false
var acess_reduzir_claroes: bool = false
var acess_texto_grande: bool = false
var acess_alto_contraste: bool = false
# Salvamento seguro (v21): backups datados rotativos + exportar.
const PASTA_BACKUPS := "user://backups"
const MAX_BACKUPS := 5
const CAMINHO_EXPORTAR := "user://airmech3d_save.txt"
var ultimo_recuperado_de: String = "" # De onde o save foi recuperado.
var _ultimo_backup_msec: int = 0
var desbloqueou_mapa: String = ""
# Dificuldade da IA (v3): "facil" | "normal" | "dificil" (persistida).
var dificuldade: String = "normal"
# Sobrevivência (v3): ondas sobrevividas na partida atual; infinito
# continua após a onda 10 sem encerrar a partida.
var ondas_sobrevividas: int = 0
var sobrevivencia_infinita: bool = false
var onda_inicial_sobrevivencia: int = 1
# Missões diárias (v4): progresso do dia, o que já foi resgatado e
# o que foi cumprido na partida atual (para a tela de fim mostrar).
# A data é a chave: à meia-noite tudo reseta.
var missoes_data: String = ""
var missoes_progresso: Dictionary = {}
var missoes_resgatadas: Array[String] = []
var missoes_cumpridas_partida: Array[String] = []
# Teste: força a data de hoje ("" = data real do sistema).
var data_forcada: String = ""
# Estatísticas locais (v5): persistidas, nunca zeradas pela atualização.
# partidas, vitorias, derrotas, melhor_onda, moedas_totais,
# bases_capturadas, melhor_sequencia (vitórias seguidas), sequencia_atual.
var estatisticas: Dictionary = {"partidas": 0, "vitorias": 0, "derrotas": 0, "melhor_onda": 0, "moedas_totais": 0, "bases_capturadas": 0, "melhor_sequencia": 0, "sequencia_atual": 0, "vitorias_livre": 0}
# Conquistas e troféus (v6): ids desbloqueados (persistidos) e os
# desbloqueados nesta partida (a tela de fim mostra o aviso).
var conquistas_desbloqueadas: Array[String] = []
var conquistas_novas_partida: Array[String] = []
# Progresso das conquistas que não vive nas estatísticas.
var chefes_derrotados: int = 0
var rainha_derrotados: int = 0 # Rainha da Colmeia (v8).
var tita_derrotados: int = 0 # Titã de Aço (v8).
var leviata_derrotados: int = 0 # Leviatã do Pântano (v11).
var omega_derrotados: int = 0 # Núcleo Ômega (v11).
var serpente_derrotados: int = 0 # Serpente de Lava (v16).
var rainha_gelo_derrotados: int = 0 # Rainha do Gelo (v16).
# Tipos de chefe já derrotados (v11, persistido): a conquista
# "Exterminador de Chefes" pede os 7 tipos diferentes (v16).
var chefes_tipos: Array[String] = []
var vitorias_dificil: int = 0
# Patente e XP (v8): persistidos; xp_ganho_partida e
# patentes_subidas_partida são da partida atual (tela de fim).
var xp: int = 0
var xp_ganho_partida: int = 0
var patentes_subidas_partida: Array[String] = []
# Upgrades permanentes da nave (v6): nível 0-5 por melhoria.
var melhorias: Dictionary = {"blindagem": 0, "canhoes": 0, "reator": 0}
# Modo 2 jogadores (v6, cooperativo): os dois defendem a base da
# esquerda contra a IA. Capturas por jogador (tela de fim).
var dois_jogadores: bool = false
var capturas_p1: int = 0
var capturas_p2: int = 0
# Versus (v7): P1 (esquerda, dono 0) contra P2 (direita, dono 1),
# no mesmo PC. Cada um com sua energia; o vencedor leva as moedas.
var versus: bool = false
var energia_p2: float = ENERGIA_INICIAL
var versus_vencedor: int = 0 # 1 = Jogador 1, 2 = Jogador 2
var tropas_p1: int = 0
var tropas_p2: int = 0
var dano_p1: float = 0.0
var dano_p2: float = 0.0
# História da campanha (v7): "intro" (antes do mapa) ou "final"
# (ao vencer o Mapa 6); historia_mapa é o mapa da introdução.
var historia_modo: String = "intro"
var historia_mapa: String = "mapa1"
# Desafio semanal (v7): 1 por semana, rotação pela semana do ano.
var desafio_semana: String = ""
var desafio_id: String = ""
var desafio_progresso: int = 0
var desafio_resgatado: bool = false
# Teste: força a semana atual ("" = semana real do sistema).
var semana_forcada: String = ""
# Torneio / liga (v9): 5 rodadas contra a IA, numa sessão só.
# torneio_rodada é a rodada atual (1-5); torneios_vencidos conta
# os torneios completos (persistido, para a conquista).
var torneio_ativo: bool = false
var torneio_rodada: int = 1
var torneios_vencidos: int = 0
# Boss Rush (v10; 7 chefes na v16): só chefes, um atrás do outro,
# na arena da Planície. boss_rush_derrotados é da sessão (0-7);
# boss_rush_vencidos
# conta os Boss Rush completos (persistido, para a conquista).
var boss_rush_ativo: bool = false
var boss_rush_derrotados: int = 0
var boss_rush_vencidos: int = 0
# Sobrevivência 2P cooperativo (v10): os dois jogadores defendem a
# base da esquerda juntos (dois_jogadores = true, modo "sobrevivencia").
var sobrevivencia_2p: bool = false
# Vitórias na Sobrevivência 2P (v11, persistido): conquista "Guardião".
var sobrevivencia_2p_vencidas: int = 0
# Torneio versus 2P (v11): melhor de 3 partidas versus, numa sessão
# só. O placar vive aqui (sobrevive à troca de cenas entre partidas);
# torneios_versus_vencidos conta os torneios completos (persistido,
# para a conquista "Rei do Torneio 2P"). torneio_versus_empate marca
# que a última partida empatou (a tela de intervalo avisa);
# torneio_versus_campeao é 1 ou 2 quando alguém fecha o torneio.
var torneio_versus_ativo: bool = false
var torneio_versus_placar_p1: int = 0
var torneio_versus_placar_p2: int = 0
var torneio_versus_empate: bool = false
var torneio_versus_campeao: int = 0
var torneios_versus_vencidos: int = 0
# Defesa da Base (v12; 2P cooperativo na v15): recordes de ondas
# sobrevividas 1P e 2P separados (persistidos). As ondas da partida
# atual vivem em ondas_sobrevividas, como no Sobrevivência (+20
# moedas por onda no terminar()). defesa_2p marca a partida atual;
# defesa_maior_onda guarda a maior onda ALCANÇADA (1P ou 2P), para
# a conquista "Defensor Lendário" (chegar à onda 15).
var defesa_recorde: int = 0
var defesa_recorde_2p: int = 0
var defesa_2p: bool = false
var defesa_maior_onda: int = 0
# Vitórias no Mapa 8 (v15, persistido): conquista "Guardião da Cidade".
var mapa8_vencidos: int = 0
# Missões da História (v12; 10 capítulos na v15): capítulo atual,
# maior capítulo desbloqueado e capítulos já concluídos
# (persistidos). missao_motivo_falha explica a derrota na tela de
# fim; missao_primeira_vitoria marca se a recompensa cheia entrou.
var missao_capitulo: int = 1
var missao_desbloqueado: int = 1
var missoes_concluidas: Array[int] = []
var missao_motivo_falha: String = ""
var missao_primeira_vitoria: bool = false
# Tropas inimigas destruídas na partida (v12): objetivo do Cap. 2.
var tropas_inimigas_derrotadas: int = 0
# Dificuldade da partida atual (v9): quando não está vazia, vale
# para a batalha em curso (rodada do torneio ou mapa personalizado)
# sem mudar a dificuldade salva do jogador.
var dificuldade_override: String = ""
# Dificuldade da última partida terminada (v9): terminar() guarda
# aqui a dificuldade efetiva ANTES de encerrar o torneio (que limpa
# o override) — a tela de fim mostra a dificuldade real da partida,
# não a salva (a 5ª rodada do torneio é Difícil mesmo com Normal salvo).
var dificuldade_ultima: String = ""
# Mapa personalizado do editor (v9; decorações e 3 slots na v16):
# tema, neutras (0/2/4), dificuldade, colina e decoracoes.
# mapa_personalizado é o mapa ativo; slots_personalizados guarda
# os 3 slots. O save antigo de 1 slot vira o slot 1.
var mapa_personalizado: Dictionary = {"tema": "planicie", "neutras": 2, "dificuldade": "normal", "colina": false, "decoracoes": []}
var slots_personalizados: Array = []
# Captura a Bandeira (v16): placar da partida atual.
var bandeiras_jogador: int = 0
var bandeiras_inimigo: int = 0
# Formato da Captura a Bandeira (v17): 2P cooperativo ou versus.
# As flags atravessam a partida para a tela de fim reiniciar no
# mesmo formato; iniciar_partida limpa as duas.
var bandeira_2p: bool = false
var bandeira_versus: bool = false
# Vitória pela colina (v9): a tela de fim usa para o subtítulo
# ("segurou a colina por 60 s") em vez de "base destruída".
var fim_por_colina: bool = false
# Opções (v7): volumes separados e teclas do P1 (remapeáveis).
var volume_musica: float = 0.8
var volume_efeitos: float = 0.8
var controles_p1: Dictionary = CONTROLES_PADRAO.duplicate()
# Fila de avisos dourados (conquistas): um por vez, 4 s cada.
var _fila_avisos: Array[String] = []
var _aviso_no: CanvasLayer = null
var _aviso_painel: PanelContainer = null
var _aviso_tempo := 0.0
var _aviso_idade := 0.0
const AVISO_DURACAO := 4.0

func _ready() -> void:
	# O config vem antes das ações: os controles do P1 (remapeáveis)
	# já nascem com as teclas salvas, não com o padrão.
	_carregar_config()
	# Sistema de design v18: tema global (botões em degradê com
	# variantes, painéis arredondados, sliders e menus na mesma cara).
	get_tree().root.theme = EstiloVisual.criar_tema_global()
	_instalar_ui_pro()
	_definir_acoes()
	aplicar_volume()
	aplicar_qualidade()

# --- Interface profissional (v18) -----------------------------------
# Todo botão do jogo ganha hover animado (leve escala) + som discreto
# de passar o mouse, e toda troca de tela entra com um fade rápido.
# Fica aqui no autoload para valer em todas as telas sem remendo.
var _fade_retangulo: ColorRect = null
var _cena_anterior: Node = null
var _ultimo_hover_msec := 0

func _instalar_ui_pro() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var camada := CanvasLayer.new()
	camada.name = "TransicaoV18"
	camada.layer = 120
	camada.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(camada)
	_fade_retangulo = ColorRect.new()
	_fade_retangulo.name = "FadeTransicaoV18"
	_fade_retangulo.color = Color(0.01, 0.02, 0.05, 1.0)
	_fade_retangulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_retangulo.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada.add_child(_fade_retangulo)
	get_tree().node_added.connect(_ao_no_adicionado)
	# Abertura do jogo: entra do escuro.
	_apagar_fade.call_deferred(0.45)

func _apagar_fade(duracao: float) -> void:
	if _fade_retangulo == null:
		return
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(_fade_retangulo, "color:a", 0.0, duracao).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _verificar_transicao() -> void:
	var cena := get_tree().current_scene
	if cena != _cena_anterior:
		var primeira := _cena_anterior == null
		_cena_anterior = cena
		if not primeira and cena != null and _fade_retangulo != null:
			_fade_retangulo.color.a = 0.85
			_apagar_fade(0.28)

func _ao_no_adicionado(no: Node) -> void:
	if no is BaseButton and not no.has_meta("ui_pro"):
		no.set_meta("ui_pro", true)
		var botao := no as BaseButton
		botao.mouse_entered.connect(_ao_hover_botao.bind(botao))
		botao.mouse_exited.connect(_ao_sair_botao.bind(botao))
		botao.button_down.connect(_ao_apertar_botao.bind(botao))
		botao.button_up.connect(_ao_soltar_botao.bind(botao))

func _animar_escala(botao: BaseButton, escala: float) -> void:
	if botao == null or not is_instance_valid(botao):
		return
	botao.pivot_offset = botao.size * 0.5
	if botao.has_meta("tween_ui"):
		var antigo: Variant = botao.get_meta("tween_ui")
		if antigo is Tween and (antigo as Tween).is_valid():
			(antigo as Tween).kill()
	var tween := botao.create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(botao, "scale", Vector2(escala, escala), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	botao.set_meta("tween_ui", tween)

func _ao_hover_botao(botao: BaseButton) -> void:
	if botao.disabled:
		return
	_animar_escala(botao, 1.03)
	var agora := Time.get_ticks_msec()
	if agora - _ultimo_hover_msec >= 70:
		_ultimo_hover_msec = agora
		var sons := get_node_or_null("/root/Sons")
		if sons != null and sons.has_method("tocar"):
			sons.tocar("hover")

func _ao_sair_botao(botao: BaseButton) -> void:
	_animar_escala(botao, 1.0)

func _ao_apertar_botao(botao: BaseButton) -> void:
	if not botao.disabled:
		_animar_escala(botao, 0.96)

func _ao_soltar_botao(botao: BaseButton) -> void:
	_animar_escala(botao, 1.03 if botao.is_hovered() and not botao.disabled else 1.0)

## Ações de entrada. As do P1 vêm de controles_p1 (remapeáveis, v7);
## as do P2 são fixas (setas/ENTER/7/8/9/,/./). As ações "mover_*"
## do 1P mantêm as setas como segunda tecla (atalho no 1P).
func _definir_acoes() -> void:
	_adicionar_acao("pausar", [KEY_ESCAPE, KEY_P])
	# Controles do modo 2 jogadores (v6/v7): P1 usa WASD + ESPAÇO +
	# 1/2/3 + Q/E/F (remapeáveis); P2 usa setas + ENTER + 7/8/9 + , . /
	_adicionar_acao("p2_cima", [KEY_UP])
	_adicionar_acao("p2_baixo", [KEY_DOWN])
	_adicionar_acao("p2_esquerda", [KEY_LEFT])
	_adicionar_acao("p2_direita", [KEY_RIGHT])
	_adicionar_acao("p2_transformar", [KEY_ENTER])
	_adicionar_acao("p2_invocar_1", [KEY_7])
	_adicionar_acao("p2_invocar_2", [KEY_8])
	_adicionar_acao("p2_invocar_3", [KEY_9])
	_adicionar_acao("p2_poder_missil", [KEY_COMMA])
	_adicionar_acao("p2_poder_escudo", [KEY_PERIOD])
	_adicionar_acao("p2_poder_reparo", [KEY_SLASH])
	aplicar_controles()

## Reconstrói os eventos das ações do P1 a partir de controles_p1
## (chamado na inicialização e a cada remapeamento).
func aplicar_controles() -> void:
	var mapa := {
		"mover_cima": [int(controles_p1["cima"]), KEY_UP],
		"mover_baixo": [int(controles_p1["baixo"]), KEY_DOWN],
		"mover_esquerda": [int(controles_p1["esquerda"]), KEY_LEFT],
		"mover_direita": [int(controles_p1["direita"]), KEY_RIGHT],
		"transformar": [int(controles_p1["transformar"])],
		"invocar_1": [int(controles_p1["tropa1"])],
		"invocar_2": [int(controles_p1["tropa2"])],
		"invocar_3": [int(controles_p1["tropa3"])],
		"poder_missil": [int(controles_p1["missil"])],
		"poder_escudo": [int(controles_p1["escudo"])],
		"poder_reparo": [int(controles_p1["reparo"])],
		"p1_cima": [int(controles_p1["cima"])],
		"p1_baixo": [int(controles_p1["baixo"])],
		"p1_esquerda": [int(controles_p1["esquerda"])],
		"p1_direita": [int(controles_p1["direita"])],
		"p1_transformar": [int(controles_p1["transformar"])],
		"p1_invocar_1": [int(controles_p1["tropa1"])],
		"p1_invocar_2": [int(controles_p1["tropa2"])],
		"p1_invocar_3": [int(controles_p1["tropa3"])],
		"p1_poder_missil": [int(controles_p1["missil"])],
		"p1_poder_escudo": [int(controles_p1["escudo"])],
		"p1_poder_reparo": [int(controles_p1["reparo"])],
	}
	for nome in mapa.keys():
		if not InputMap.has_action(nome):
			InputMap.add_action(nome)
		InputMap.action_erase_events(nome)
		for tecla in mapa[nome]:
			var ev := InputEventKey.new()
			ev.physical_keycode = int(tecla)
			InputMap.action_add_event(nome, ev)

## Nome legível de uma tecla (para HUD, tutorial e opções).
func nome_tecla(codigo: int) -> String:
	match codigo:
		KEY_SPACE:
			return "ESPAÇO"
		KEY_ENTER, KEY_KP_ENTER:
			return "ENTER"
		KEY_UP:
			return "↑"
		KEY_DOWN:
			return "↓"
		KEY_LEFT:
			return "←"
		KEY_RIGHT:
			return "→"
		KEY_COMMA:
			return ","
		KEY_PERIOD:
			return "."
		KEY_SLASH:
			return "/"
		_:
			return OS.get_keycode_string(codigo)

## Nome da tecla atual de uma ação do P1 (ex.: "transformar" -> "ESPAÇO").
func tecla_nome_p1(chave: String) -> String:
	return nome_tecla(int(controles_p1.get(chave, KEY_W)))

## Remapeia uma tecla do P1. Recusa teclas reservadas (P2, pausa,
## ESC); se a tecla já é de outra ação do P1, as duas trocam.
## Devolve false quando recusou.
func definir_tecla_p1(chave: String, codigo: int) -> bool:
	if not CONTROLES_PADRAO.has(chave):
		return false
	if TECLAS_RESERVADAS.has(codigo):
		return false
	for outra in controles_p1.keys():
		if outra != chave and int(controles_p1[outra]) == codigo:
			controles_p1[outra] = int(controles_p1[chave])
	controles_p1[chave] = codigo
	aplicar_controles()
	salvar_config()
	return true

## Volta todas as teclas do P1 ao padrão.
func restaurar_controles() -> void:
	controles_p1 = CONTROLES_PADRAO.duplicate()
	aplicar_controles()
	salvar_config()

func _adicionar_acao(nome: String, teclas: Array) -> void:
	if not InputMap.has_action(nome):
		InputMap.add_action(nome)
	for tecla in teclas:
		var ev := InputEventKey.new()
		ev.physical_keycode = tecla
		InputMap.action_add_event(nome, ev)

func _carregar_config() -> void:
	var cfg := ConfigFile.new()
	# v19/v21: recuperação automática em cadeia — save principal,
	# cópia .bak da gravação anterior e, por fim, o backup datado
	# rotativo mais novo que ainda abrir. Só desiste (progresso
	# zerado) se nenhum dos três estiver legível.
	ultimo_recuperado_de = ""
	# Um arquivo corrompido pode "carregar" vazio (lixo sem "=" o
	# ConfigFile aceita com zero seções): só vale se tiver a seção
	# de progresso, que todo save de verdade tem.
	var carregou := cfg.load(CONFIG_PATH) == OK and cfg.has_section("progresso")
	if not carregou and FileAccess.file_exists(CONFIG_PATH + ".bak"):
		carregou = cfg.load(CONFIG_PATH + ".bak") == OK and cfg.has_section("progresso")
		if carregou:
			ultimo_recuperado_de = CONFIG_PATH + ".bak"
	if not carregou:
		for caminho_backup in _backups_existentes():
			if cfg.load(caminho_backup) == OK and cfg.has_section("progresso"):
				carregou = true
				ultimo_recuperado_de = caminho_backup
				break
	if carregou:
		volume = float(cfg.get_value("audio", "volume", 0.8))
		volume_musica = float(cfg.get_value("audio", "volume_musica", 0.8))
		volume_efeitos = float(cfg.get_value("audio", "volume_efeitos", 0.8))
		controles_p1 = Dictionary(cfg.get_value("controles", "p1", CONTROLES_PADRAO.duplicate()))
		for chave in CONTROLES_PADRAO.keys():
			if not controles_p1.has(chave):
				controles_p1[chave] = CONTROLES_PADRAO[chave]
			controles_p1[chave] = int(controles_p1[chave])
		qualidade = int(cfg.get_value("video", "qualidade", 1))
		ultima_aba_loja = String(cfg.get_value("interface", "ultima_aba_loja", "nave"))
		if ultima_aba_loja not in ["nave", "tropa", "skin", "melhoria"]:
			ultima_aba_loja = "nave"
		ultimo_modo_chave = String(cfg.get_value("interface", "ultimo_modo", ""))
		dicas_batalha = bool(cfg.get_value("interface", "dicas_batalha", true))
		acess_reduzir_tremida = bool(cfg.get_value("acessibilidade", "reduzir_tremida", false))
		acess_reduzir_claroes = bool(cfg.get_value("acessibilidade", "reduzir_claroes", false))
		acess_texto_grande = bool(cfg.get_value("acessibilidade", "texto_grande", false))
		acess_alto_contraste = bool(cfg.get_value("acessibilidade", "alto_contraste", false))
		moedas = int(cfg.get_value("progresso", "moedas", 0))
		mapas_desbloqueados = Array(cfg.get_value("progresso", "mapas", ["mapa1"]), TYPE_STRING, "", null)
		naves_possuidas = Array(cfg.get_value("progresso", "naves", ["falcao"]), TYPE_STRING, "", null)
		nave_equipada = String(cfg.get_value("progresso", "nave_equipada", "falcao"))
		tropas_possuidas = Array(cfg.get_value("progresso", "tropas", ["soldado", "tanque", "artilharia"]), TYPE_STRING, "", null)
		skins_possuidas = Array(cfg.get_value("progresso", "skins", ["padrao"]), TYPE_STRING, "", null)
		skin_equipada = String(cfg.get_value("progresso", "skin_equipada", "padrao"))
		bonus_v2_recebido = bool(cfg.get_value("progresso", "bonus_v2", false))
		deck = Array(cfg.get_value("progresso", "deck", ["soldado", "tanque", "artilharia"]), TYPE_STRING, "", null)
		dificuldade = String(cfg.get_value("progresso", "dificuldade", "normal"))
		if not Dados.DIFICULDADES.has(dificuldade):
			dificuldade = "normal"
		missoes_data = String(cfg.get_value("missoes", "data", ""))
		missoes_progresso = Dictionary(cfg.get_value("missoes", "progresso", {}))
		missoes_resgatadas = Array(cfg.get_value("missoes", "resgatadas", []), TYPE_STRING, "", null)
		estatisticas = Dictionary(cfg.get_value("estatisticas", "dados", {"partidas": 0, "vitorias": 0, "derrotas": 0, "melhor_onda": 0, "moedas_totais": 0, "bases_capturadas": 0, "melhor_sequencia": 0, "sequencia_atual": 0, "vitorias_livre": 0}))
		for chave in ["partidas", "vitorias", "derrotas", "melhor_onda", "moedas_totais", "bases_capturadas", "melhor_sequencia", "sequencia_atual", "vitorias_livre"]:
			if not estatisticas.has(chave):
				estatisticas[chave] = 0
		conquistas_desbloqueadas = Array(cfg.get_value("conquistas", "desbloqueadas", []), TYPE_STRING, "", null)
		chefes_derrotados = int(cfg.get_value("conquistas", "chefes_derrotados", 0))
		rainha_derrotados = int(cfg.get_value("conquistas", "rainha_derrotados", 0))
		tita_derrotados = int(cfg.get_value("conquistas", "tita_derrotados", 0))
		# Chefes novos e contadores da v11 (persistidos).
		leviata_derrotados = int(cfg.get_value("conquistas", "leviata_derrotados", 0))
		omega_derrotados = int(cfg.get_value("conquistas", "omega_derrotados", 0))
		serpente_derrotados = int(cfg.get_value("conquistas", "serpente_derrotados", 0))
		rainha_gelo_derrotados = int(cfg.get_value("conquistas", "rainha_gelo_derrotados", 0))
		chefes_tipos = Array(cfg.get_value("conquistas", "chefes_tipos", []), TYPE_STRING, "", null)
		# Retroativo (v11): quem derrotou Destruidor/Rainha/Titã antes
		# da v11 já tem esses tipos na conta do "Exterminador".
		for par in [["destruidor", chefes_derrotados], ["rainha", rainha_derrotados], ["tita", tita_derrotados], ["leviata", leviata_derrotados], ["omega", omega_derrotados], ["serpente", serpente_derrotados], ["rainha_gelo", rainha_gelo_derrotados]]:
			if int(par[1]) > 0 and not chefes_tipos.has(String(par[0])):
				chefes_tipos.append(String(par[0]))
		sobrevivencia_2p_vencidas = int(cfg.get_value("conquistas", "sobrevivencia_2p_vencidas", 0))
		torneios_versus_vencidos = int(cfg.get_value("conquistas", "torneios_versus_vencidos", 0))
		vitorias_dificil = int(cfg.get_value("conquistas", "vitorias_dificil", 0))
		xp = int(cfg.get_value("progresso", "xp", 0))
		melhorias = Dictionary(cfg.get_value("melhorias", "niveis", {"blindagem": 0, "canhoes": 0, "reator": 0}))
		for chave in ["blindagem", "canhoes", "reator"]:
			if not melhorias.has(chave):
				melhorias[chave] = 0
			melhorias[chave] = clampi(int(melhorias[chave]), 0, Dados.MELHORIA_NIVEIS)
		# Desafio semanal (v7): semana, id, progresso e resgate.
		desafio_semana = String(cfg.get_value("desafio", "semana", ""))
		desafio_id = String(cfg.get_value("desafio", "id", ""))
		desafio_progresso = int(cfg.get_value("desafio", "progresso", 0))
		desafio_resgatado = bool(cfg.get_value("desafio", "resgatado", false))
		# Torneio (v9): torneios completos (persistido, conquista).
		torneios_vencidos = int(cfg.get_value("conquistas", "torneios_vencidos", 0))
		# Boss Rush (v10): Boss Rush completos (persistido, conquista).
		boss_rush_vencidos = int(cfg.get_value("conquistas", "boss_rush_vencidos", 0))
		# Mapa personalizado do editor (v9; 3 slots na v16). Save
		# antigo: só "mapa" existia — ele vira o slot 1, sem perder
		# tema/neutras/dificuldade/colina já salvos.
		var mapa_antigo: Dictionary = Dictionary(cfg.get_value("personalizado", "mapa", {}))
		var slots_salvos: Array = Array(cfg.get_value("personalizado", "slots", []))
		slots_personalizados = []
		for i in range(Dados.EDITOR_SLOTS):
			var bruto: Dictionary = {}
			if i < slots_salvos.size() and slots_salvos[i] is Dictionary:
				bruto = Dictionary(slots_salvos[i])
			elif i == 0 and not mapa_antigo.is_empty():
				bruto = mapa_antigo
			slots_personalizados.append(_sanear_mapa_personalizado(bruto))
		mapa_personalizado = Dictionary(slots_personalizados[0]).duplicate(true)
		# Defesa da Base e Missões da História (v12, persistidos).
		defesa_recorde = maxi(0, int(cfg.get_value("progresso", "defesa_recorde", 0)))
		# Defesa 2P e contadores da v15 (persistidos). Um recorde 1P
		# antigo de 15+ ondas prova que a onda 15 já foi alcançada.
		defesa_recorde_2p = maxi(0, int(cfg.get_value("progresso", "defesa_recorde_2p", 0)))
		defesa_maior_onda = maxi(maxi(0, int(cfg.get_value("progresso", "defesa_maior_onda", 0))), defesa_recorde)
		mapa8_vencidos = maxi(0, int(cfg.get_value("conquistas", "mapa8_vencidos", 0)))
		missao_desbloqueado = clampi(int(cfg.get_value("progresso", "missao_desbloqueado", 1)), 1, Dados.MISSOES_HISTORIA.size())
		missoes_concluidas = Array(cfg.get_value("progresso", "missoes_concluidas", []), TYPE_INT, "", null)
		# Labirinto/Onda (v23) com migração do save antigo: fases
		# anteriores à maior desbloqueada contam como vencidas, e o
		# recorde do Onda nasce do melhor recorde de ondas antigo.
		fases_labirinto_vencidas = Array(cfg.get_value("progresso", "fases_labirinto_vencidas", []), TYPE_STRING, "", null)
		if fases_labirinto_vencidas.is_empty():
			var maior_idx := 0
			for i in range(Dados.ORDEM_MAPAS.size()):
				if mapas_desbloqueados.has(Dados.ORDEM_MAPAS[i]):
					maior_idx = i
			for i in range(maior_idx):
				fases_labirinto_vencidas.append(Dados.ORDEM_MAPAS[i])
			if mapa8_vencidos > 0 and not fases_labirinto_vencidas.has("mapa8"):
				fases_labirinto_vencidas.append("mapa8")
		var recorde_antigo := maxi(defesa_recorde, int(estatisticas.get("melhor_onda", 0)))
		onda_recorde = maxi(0, int(cfg.get_value("progresso", "onda_recorde", recorde_antigo)))
		onda_maior_alcancada = maxi(onda_recorde, maxi(0, int(cfg.get_value("progresso", "onda_maior_alcancada", defesa_maior_onda))))
		# "Sobrevivente" (onda 10) lê melhor_onda: sincroniza com o recorde migrado.
		estatisticas["melhor_onda"] = maxi(int(estatisticas.get("melhor_onda", 0)), onda_recorde)
	if slots_personalizados.size() != Dados.EDITOR_SLOTS:
		slots_personalizados = []
		for i in range(Dados.EDITOR_SLOTS):
			slots_personalizados.append(_sanear_mapa_personalizado(mapa_personalizado if i == 0 else {}))
		mapa_personalizado = Dictionary(slots_personalizados[0]).duplicate(true)
	_validar_progresso()
	verificar_missoes_dia()
	verificar_desafio_semana()
	# Patente (v8): o índice pago nasce do XP salvo, para um save
	# antigo não pagar de novo a patente que já tem.
	_patente_paga = indice_patente()
	# Conquistas retroativas: quem já jogou pode ter cumprido alguma
	# antes da v6 (ex.: 10 vitórias) — desbloqueia na primeira abertura.
	verificar_conquistas()
	# Bônus de lançamento da v2: 150 moedas uma única vez, na primeira
	# abertura após a atualização (não inventa moedas de partidas antigas).
	aplicar_acessibilidade()
	if not bonus_v2_recebido:
		moedas += BONUS_V2
		bonus_v2_recebido = true
		salvar_config()

func _validar_progresso() -> void:
	if mapas_desbloqueados.is_empty() or not mapas_desbloqueados.has("mapa1"):
		mapas_desbloqueados = ["mapa1"]
	# Fases do Labirinto válidas e sem repetição; vencer uma fase
	# também garante a próxima desbloqueada no save.
	var fases_ok: Array[String] = []
	for id in fases_labirinto_vencidas:
		if Dados.ORDEM_MAPAS.has(id) and not fases_ok.has(id):
			fases_ok.append(id)
	fases_labirinto_vencidas = fases_ok
	for id in fases_labirinto_vencidas:
		var prox := String(Dados.MAPAS[id]["proximo"])
		if prox != "" and not mapas_desbloqueados.has(prox):
			mapas_desbloqueados.append(prox)
	onda_recorde = maxi(0, onda_recorde)
	onda_maior_alcancada = maxi(onda_recorde, onda_maior_alcancada)
	if naves_possuidas.is_empty() or not naves_possuidas.has("falcao"):
		naves_possuidas = ["falcao"]
	if not Dados.NAVES.has(nave_equipada) or not naves_possuidas.has(nave_equipada):
		nave_equipada = "falcao"
	for id in ["soldado", "tanque", "artilharia"]:
		if not tropas_possuidas.has(id):
			tropas_possuidas.append(id)
	if skins_possuidas.is_empty() or not skins_possuidas.has("padrao"):
		skins_possuidas = ["padrao"]
	if not Dados.SKINS.has(skin_equipada) or not skins_possuidas.has(skin_equipada):
		skin_equipada = "padrao"
	var deck_valido: Array[String] = []
	for id in deck:
		if Dados.TROPAS.has(id) and tropas_possuidas.has(id) and not deck_valido.has(id):
			deck_valido.append(id)
	deck = deck_valido.slice(0, 3)
	if deck.is_empty():
		deck = ["soldado"]

## Mapa personalizado válido a partir de qualquer dicionário salvo:
## completa chaves faltantes, corrige valores inválidos e saneia as
## decorações (tipo conhecido, posição dentro do mapa, limite).
func _sanear_mapa_personalizado(bruto: Dictionary) -> Dictionary:
	var padrao := {"tema": "planicie", "neutras": 2, "dificuldade": "normal", "colina": false, "decoracoes": []}
	var mapa_ok: Dictionary = padrao.duplicate(true)
	for chave in padrao.keys():
		if bruto.has(chave):
			mapa_ok[chave] = bruto[chave]
	if not Terreno.TEMAS.has(String(mapa_ok["tema"])):
		mapa_ok["tema"] = "planicie"
	if int(mapa_ok["neutras"]) not in Dados.EDITOR_NEUTRAS_OPCOES:
		mapa_ok["neutras"] = 2
	if not Dados.DIFICULDADES.has(String(mapa_ok["dificuldade"])):
		mapa_ok["dificuldade"] = "normal"
	mapa_ok["colina"] = bool(mapa_ok["colina"])
	var decoracoes_ok: Array = []
	var decoracoes_brutas: Array = Array(mapa_ok.get("decoracoes", [])) if mapa_ok.get("decoracoes", []) is Array else []
	for item in decoracoes_brutas:
		if decoracoes_ok.size() >= Dados.EDITOR_MAX_DECORACOES:
			break
		if not (item is Dictionary):
			continue
		var d: Dictionary = item
		var tipo := String(d.get("tipo", ""))
		if not Dados.EDITOR_DECORACOES.has(tipo):
			continue
		decoracoes_ok.append({
			"tipo": tipo,
			"x": clampf(float(d.get("x", 0.0)), -76.0, 76.0),
			"z": clampf(float(d.get("z", 0.0)), -26.0, 26.0),
		})
	mapa_ok["decoracoes"] = decoracoes_ok
	return mapa_ok

## Salva o mapa no slot 1, 2 ou 3 do editor (v16). O slot 1 é
## também o mapa ativo/compatível com o save antigo.
func salvar_slot_personalizado(slot: int, mapa_slot: Dictionary) -> bool:
	if slot < 1 or slot > Dados.EDITOR_SLOTS:
		return false
	if slots_personalizados.size() != Dados.EDITOR_SLOTS:
		slots_personalizados = []
		for i in range(Dados.EDITOR_SLOTS):
			slots_personalizados.append(_sanear_mapa_personalizado(mapa_personalizado if i == 0 else {}))
	var limpo := _sanear_mapa_personalizado(mapa_slot)
	slots_personalizados[slot - 1] = limpo
	if slot == 1:
		mapa_personalizado = limpo.duplicate(true)
	salvar_config()
	return true

## Carrega um slot do editor e o torna o mapa ativo (v16).
func carregar_slot_personalizado(slot: int) -> Dictionary:
	if slot < 1 or slot > Dados.EDITOR_SLOTS:
		return {}
	if slots_personalizados.size() != Dados.EDITOR_SLOTS:
		slots_personalizados = []
		for i in range(Dados.EDITOR_SLOTS):
			slots_personalizados.append(_sanear_mapa_personalizado(mapa_personalizado if i == 0 else {}))
	mapa_personalizado = _sanear_mapa_personalizado(Dictionary(slots_personalizados[slot - 1]))
	salvar_config()
	return mapa_personalizado.duplicate(true)

func salvar_config() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "volume", volume)
	cfg.set_value("audio", "volume_musica", volume_musica)
	cfg.set_value("audio", "volume_efeitos", volume_efeitos)
	cfg.set_value("controles", "p1", controles_p1)
	cfg.set_value("video", "qualidade", qualidade)
	cfg.set_value("interface", "ultima_aba_loja", ultima_aba_loja)
	cfg.set_value("interface", "ultimo_modo", ultimo_modo_chave)
	cfg.set_value("interface", "dicas_batalha", dicas_batalha)
	cfg.set_value("acessibilidade", "reduzir_tremida", acess_reduzir_tremida)
	cfg.set_value("acessibilidade", "reduzir_claroes", acess_reduzir_claroes)
	cfg.set_value("acessibilidade", "texto_grande", acess_texto_grande)
	cfg.set_value("acessibilidade", "alto_contraste", acess_alto_contraste)
	cfg.set_value("progresso", "moedas", moedas)
	cfg.set_value("progresso", "mapas", mapas_desbloqueados)
	cfg.set_value("progresso", "fases_labirinto_vencidas", fases_labirinto_vencidas)
	cfg.set_value("progresso", "onda_recorde", onda_recorde)
	cfg.set_value("progresso", "onda_maior_alcancada", onda_maior_alcancada)
	cfg.set_value("progresso", "naves", naves_possuidas)
	cfg.set_value("progresso", "nave_equipada", nave_equipada)
	cfg.set_value("progresso", "tropas", tropas_possuidas)
	cfg.set_value("progresso", "skins", skins_possuidas)
	cfg.set_value("progresso", "skin_equipada", skin_equipada)
	cfg.set_value("progresso", "bonus_v2", bonus_v2_recebido)
	cfg.set_value("progresso", "deck", deck)
	cfg.set_value("progresso", "dificuldade", dificuldade)
	cfg.set_value("missoes", "data", missoes_data)
	cfg.set_value("missoes", "progresso", missoes_progresso)
	cfg.set_value("missoes", "resgatadas", missoes_resgatadas)
	cfg.set_value("estatisticas", "dados", estatisticas)
	cfg.set_value("conquistas", "desbloqueadas", conquistas_desbloqueadas)
	cfg.set_value("conquistas", "chefes_derrotados", chefes_derrotados)
	cfg.set_value("conquistas", "rainha_derrotados", rainha_derrotados)
	cfg.set_value("conquistas", "tita_derrotados", tita_derrotados)
	cfg.set_value("conquistas", "leviata_derrotados", leviata_derrotados)
	cfg.set_value("conquistas", "omega_derrotados", omega_derrotados)
	cfg.set_value("conquistas", "serpente_derrotados", serpente_derrotados)
	cfg.set_value("conquistas", "rainha_gelo_derrotados", rainha_gelo_derrotados)
	cfg.set_value("conquistas", "chefes_tipos", chefes_tipos)
	cfg.set_value("conquistas", "sobrevivencia_2p_vencidas", sobrevivencia_2p_vencidas)
	cfg.set_value("conquistas", "torneios_versus_vencidos", torneios_versus_vencidos)
	cfg.set_value("conquistas", "vitorias_dificil", vitorias_dificil)
	cfg.set_value("conquistas", "torneios_vencidos", torneios_vencidos)
	cfg.set_value("conquistas", "boss_rush_vencidos", boss_rush_vencidos)
	# Compatibilidade: "mapa" continua sendo o slot 1/ativo e
	# "slots" guarda os 3 slots do editor avançado (v16).
	cfg.set_value("personalizado", "mapa", mapa_personalizado)
	cfg.set_value("personalizado", "slots", slots_personalizados)
	cfg.set_value("progresso", "defesa_recorde", defesa_recorde)
	cfg.set_value("progresso", "defesa_recorde_2p", defesa_recorde_2p)
	cfg.set_value("progresso", "defesa_maior_onda", defesa_maior_onda)
	cfg.set_value("conquistas", "mapa8_vencidos", mapa8_vencidos)
	cfg.set_value("progresso", "missao_desbloqueado", missao_desbloqueado)
	cfg.set_value("progresso", "missoes_concluidas", missoes_concluidas)
	cfg.set_value("progresso", "xp", xp)
	cfg.set_value("melhorias", "niveis", melhorias)
	cfg.set_value("desafio", "semana", desafio_semana)
	cfg.set_value("desafio", "id", desafio_id)
	cfg.set_value("desafio", "progresso", desafio_progresso)
	cfg.set_value("desafio", "resgatado", desafio_resgatado)
	# v19: guarda cópia do save anterior antes de sobrescrever —
	# se algo interromper a gravação, o progresso não se perde.
	if FileAccess.file_exists(CONFIG_PATH):
		var antigo := FileAccess.get_file_as_bytes(CONFIG_PATH)
		if not antigo.is_empty():
			var bak := FileAccess.open(CONFIG_PATH + ".bak", FileAccess.WRITE)
			if bak != null:
				bak.store_buffer(antigo)
				bak.close()
	# v21: além do .bak, mantém cópias datadas rotativas (no
	# máximo 1 por minuto nas gravações comuns, para não encher
	# a pasta; forçado na exportação/importação).
	fazer_backup_rotativo()
	cfg.save(CONFIG_PATH)

## v19 (qualidade de vida): lembra o último modo escolhido na tela
## de modos (destaque com ★) e a última aba aberta na loja.
func registrar_ultimo_modo(chave: String) -> void:
	if chave == "" or chave == ultimo_modo_chave:
		return
	ultimo_modo_chave = chave
	salvar_config()

func registrar_aba_loja(aba: String) -> void:
	if aba not in ["nave", "tropa", "skin", "melhoria"] or aba == ultima_aba_loja:
		return
	ultima_aba_loja = aba
	salvar_config()

## --- Avisos dourados (conquistas) ---

## Fila de avisos: um por vez, 4 s cada, no topo da tela, em
## qualquer cena (menu, loja, batalha ou fim de partida).
func _process(delta: float) -> void:
	_verificar_transicao()
	if _aviso_no != null:
		_aviso_tempo -= delta
		_aviso_idade += delta
		if _aviso_painel != null and is_instance_valid(_aviso_painel):
			# Entrada deslizando da esquerda e saída deslizando/
			# apagando (v14). Posição final acima da fileira de
			# poderes: não cobre deck nem botões da batalha.
			var entrada := clampf(_aviso_idade / 0.45, 0.0, 1.0)
			entrada = 1.0 - pow(1.0 - entrada, 3.0)
			var saida := clampf(_aviso_tempo / 0.55, 0.0, 1.0)
			var visivel := minf(entrada, saida)
			var x := lerpf(-390.0, 12.0, visivel)
			_aviso_painel.offset_left = x
			_aviso_painel.offset_right = x + 360.0
			_aviso_painel.modulate.a = clampf(visivel * 1.35, 0.0, 1.0)
		if _aviso_tempo <= 0.0:
			_aviso_no.queue_free()
			_aviso_no = null
			_aviso_painel = null
		return
	if _fila_avisos.is_empty():
		return
	var texto: String = _fila_avisos.pop_front()
	var camada := CanvasLayer.new()
	camada.layer = 100
	var painel := PanelContainer.new()
	painel.name = "AvisoConquistaV14"
	painel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	painel.offset_left = -390
	painel.offset_top = -268
	painel.offset_right = -30
	painel.offset_bottom = -204
	painel.custom_minimum_size = Vector2(360, 60)
	painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.set_meta("animado", true)
	painel.set_meta("sem_cobrir_deck", true)
	EstiloVisual.aplicar_moldura(painel)
	camada.add_child(painel)
	var margem := MarginContainer.new()
	margem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margem.add_theme_constant_override("margin_left", 10)
	margem.add_theme_constant_override("margin_right", 10)
	margem.add_theme_constant_override("margin_top", 6)
	margem.add_theme_constant_override("margin_bottom", 6)
	painel.add_child(margem)
	var linha := HBoxContainer.new()
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_theme_constant_override("separation", 8)
	margem.add_child(linha)
	var icone := TextureRect.new()
	icone.name = "IconeAvisoV14"
	icone.custom_minimum_size = Vector2(30, 30)
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icone.texture = EstiloVisual.icone("trofeu", 36)
	icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(icone)
	var rot := Label.new()
	rot.text = texto
	rot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rot.add_theme_font_size_override("font_size", 16)
	rot.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	rot.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	rot.add_theme_constant_override("shadow_offset_x", 2)
	rot.add_theme_constant_override("shadow_offset_y", 2)
	linha.add_child(rot)
	get_tree().root.add_child(camada)
	_aviso_no = camada
	_aviso_painel = painel
	_aviso_tempo = AVISO_DURACAO
	_aviso_idade = 0.0

## --- Conquistas e troféus (v6) ---

## Checa as 22 condições e desbloqueia as cumpridas (repete até
## não sobrar nenhuma: a recompensa de uma pode cumprir outra,
## como o Magnata). Idempotente: nunca desbloqueia duas vezes.
func verificar_conquistas() -> void:
	var mudou := true
	var voltas := 0
	while mudou and voltas < 3:
		mudou = false
		voltas += 1
		for id in Dados.ORDEM_CONQUISTAS:
			if conquistas_desbloqueadas.has(id):
				continue
			# v23: conquista de modo removido não desbloqueia mais;
			# quem já tinha mantém (está em conquistas_desbloqueadas).
			if Dados.CONQUISTAS_LEGADAS_V23.has(id):
				continue
			var d: Dictionary = Dados.CONQUISTAS[id]
			if _valor_conquista(String(d["tipo"]), String(d["chave"])) >= int(d["meta"]):
				_desbloquear_conquista(id)
				mudou = true
	# Skins por conquista (v9): a conquista nova pode desbloquear
	# uma skin (ex.: derrotar o Destruidor libera a skin Caçador).
	verificar_skins_conquista()

func _valor_conquista(tipo: String, chave: String) -> int:
	if tipo == "estat":
		return int(estatisticas.get(chave, 0))
	match chave:
		"chefes_derrotados":
			return chefes_derrotados
		"rainha_derrotados":
			return rainha_derrotados
		"tita_derrotados":
			return tita_derrotados
		"chefes_tipos":
			return chefes_tipos.size()
		"sobrevivencia_2p_vencidas":
			return sobrevivencia_2p_vencidas
		"torneios_versus_vencidos":
			return torneios_versus_vencidos
		"vitorias_dificil":
			return vitorias_dificil
		"torneios_vencidos":
			return torneios_vencidos
		"boss_rush_vencidos":
			return boss_rush_vencidos
		"naves":
			return naves_possuidas.size()
		"moedas":
			return moedas
		"mapas":
			return mapas_desbloqueados.size()
		"defesa_maior_onda":
			# v23: "Defensor Lendário" agora é chegar à onda 15 no
			# modo Onda (o recorde antigo entra na migração).
			return maxi(onda_maior_alcancada, defesa_maior_onda)
		"capitulos_historia":
			return missoes_concluidas.size()
		"mapa8_vencidos":
			return mapa8_vencidos
	return 0

func _desbloquear_conquista(id: String) -> void:
	if conquistas_desbloqueadas.has(id):
		return
	conquistas_desbloqueadas.append(id)
	var d: Dictionary = Dados.CONQUISTAS[id]
	moedas += int(d["recompensa"])
	conquistas_novas_partida.append(id)
	_fila_avisos.append("🏆 Conquista: %s  +%d moedas" % [String(d["nome"]), int(d["recompensa"])])
	Sons.tocar("conquista")
	salvar_config()
	moedas_mudaram.emit(moedas)

## Chefe derrotado no Sobrevivência: conta por tipo (as
## conquistas novas da v8 são por chefe) e dá +150 XP. O desafio
## semanal "Derrote o Destruidor 2 vezes" só conta o Destruidor.
func registrar_chefe_derrotado(tipo: String = "destruidor") -> void:
	match tipo:
		"rainha":
			rainha_derrotados += 1
		"tita":
			tita_derrotados += 1
		"leviata":
			leviata_derrotados += 1
		"omega":
			omega_derrotados += 1
		"serpente":
			serpente_derrotados += 1
		"rainha_gelo":
			rainha_gelo_derrotados += 1
		_:
			chefes_derrotados += 1
			_progredir_desafio("derrotar_destruidor", 1)
	# Tipos diferentes já derrotados (v11): "Exterminador de Chefes".
	if Dados.CHEFES.has(tipo) and not chefes_tipos.has(tipo):
		chefes_tipos.append(tipo)
	ganhar_xp(Dados.XP_POR_CHEFE)
	salvar_config()
	verificar_conquistas()

## --- Patente e XP (v8) ---

## Índice da patente atual pelo XP total (0 = Recruta).
func indice_patente() -> int:
	var idx := 0
	for i in range(Dados.PATENTES.size()):
		if xp >= int(Dados.PATENTES[i]["xp"]):
			idx = i
	return idx

func nome_patente() -> String:
	return String(Dados.PATENTES[indice_patente()]["nome"])

## Progresso da patente: {nome, xp_atual, xp_proximo} — no topo
## (Lenda), xp_proximo é -1 e a fração é 1.0.
func progresso_patente() -> Dictionary:
	var idx := indice_patente()
	var atual: int = int(Dados.PATENTES[idx]["xp"])
	if idx + 1 >= Dados.PATENTES.size():
		return {"nome": String(Dados.PATENTES[idx]["nome"]), "xp_atual": xp, "xp_proximo": -1, "fracao": 1.0}
	var proximo: int = int(Dados.PATENTES[idx + 1]["xp"])
	var fracao := clampf(float(xp - atual) / float(maxi(1, proximo - atual)), 0.0, 1.0)
	return {"nome": String(Dados.PATENTES[idx]["nome"]), "xp_atual": xp, "xp_proximo": proximo, "fracao": fracao}

## Soma XP e sobe de patente quando bate o limite: +100 moedas
## por patente subida, aviso dourado e registro para a tela de fim.
## Idempotente por chamada: cada subida só paga uma vez.
func ganhar_xp(qtd: int) -> void:
	if qtd <= 0:
		return
	xp += qtd
	xp_ganho_partida += qtd
	while indice_patente() > _indice_patente_pago():
		var idx := _indice_patente_pago() + 1
		_patente_paga = idx
		var nome := String(Dados.PATENTES[idx]["nome"])
		moedas += Dados.MOEDAS_SUBIR_PATENTE
		patentes_subidas_partida.append(nome)
		_fila_avisos.append("⭐ Nova patente: %s!  +%d moedas" % [nome, Dados.MOEDAS_SUBIR_PATENTE])
		Sons.tocar("conquista")
		moedas_mudaram.emit(moedas)

## Última patente cuja recompensa já foi paga. Nasce do XP salvo
## ao carregar (a patente atual já está paga — sem pagar de novo
## na primeira partida); redefinir_progresso zera para 0.
var _patente_paga: int = 0

func _indice_patente_pago() -> int:
	return _patente_paga

## --- Desafio semanal (v7) ---

## Semana atual (número de semanas desde a época Unix; a semana
## troca na segunda-feira). O teste pode forçar outra semana.
func _semana_atual() -> String:
	return semana_forcada if semana_forcada != "" else str(int(Time.get_unix_time_from_system() / 604800.0))

func _semana_numero() -> int:
	return int(_semana_atual())

## Se virou a semana, troca o desafio e zera o progresso dele.
## A rotação é pela semana: o mesmo desafio para todo mundo.
func verificar_desafio_semana() -> void:
	var sem := _semana_atual()
	if desafio_semana == sem and desafio_id != "":
		return
	desafio_semana = sem
	desafio_id = String(Dados.ORDEM_DESAFIOS[_semana_numero() % Dados.ORDEM_DESAFIOS.size()])
	desafio_progresso = 0
	desafio_resgatado = false
	salvar_config()

## Definição do desafio da semana (ou {} se ainda não foi sorteado).
func desafio_info() -> Dictionary:
	verificar_desafio_semana()
	if not Dados.DESAFIOS_SEMANAIS.has(desafio_id):
		return {}
	return Dados.DESAFIOS_SEMANAIS[desafio_id]

## Progresso do desafio da semana (soma ou melhor valor). Ao bater a
## meta, a recompensa entra sozinha com o aviso dourado.
func _progredir_desafio(id: String, valor: int) -> void:
	verificar_desafio_semana()
	if desafio_id != id or desafio_resgatado:
		return
	if not Dados.DESAFIOS_SEMANAIS.has(id):
		return
	var def: Dictionary = Dados.DESAFIOS_SEMANAIS[id]
	if String(def["tipo"]) == "max":
		desafio_progresso = maxi(desafio_progresso, valor)
	else:
		desafio_progresso += valor
	if desafio_progresso >= int(def["meta"]):
		desafio_resgatado = true
		moedas += int(def["recompensa"])
		_fila_avisos.append("🏆 Desafio semanal: %s  +%d moedas" % [String(def["nome"]), int(def["recompensa"])])
		Sons.tocar("moeda")
		moedas_mudaram.emit(moedas)
	verificar_conquistas()
	salvar_config()

## --- Dano causado (v7, tela de fim do versus) ---

## Soma o dano que uma unidade causou: no versus, dono 0 é o P1 e
## dono 1 é o P2; no cooperativo e no Sobrevivência 2P (v10), os dois
## têm dono 0 e o dano é separado por jogador_num (nave e tropa);
## fora do 2P, só o dano do jogador conta.
func registrar_dano(fonte: Node3D, qtd: float) -> void:
	if estado != Estado.JOGANDO or fonte == null or not is_instance_valid(fonte):
		return
	var dono_f := int(fonte.get("dono"))
	# jogador_num só existe em Nave e Tropa (torreta/guarda/base
	# não têm): sem ele, o dano é do P1.
	var jnum := int(fonte.get("jogador_num")) if "jogador_num" in fonte else 1
	if versus:
		if dono_f == 0:
			dano_p1 += qtd
		elif dono_f == 1:
			dano_p2 += qtd
	elif dois_jogadores and jnum == 2:
		dano_p2 += qtd
	elif dono_f == 0:
		dano_p1 += qtd

## --- Upgrades permanentes da nave (v6) ---

func nivel_melhoria(id: String) -> int:
	return clampi(int(melhorias.get(id, 0)), 0, Dados.MELHORIA_NIVEIS)

## Preço do próximo nível (-1 quando já está no máximo).
func preco_melhoria(id: String) -> int:
	if not Dados.MELHORIAS.has(id):
		return -1
	var nivel := nivel_melhoria(id)
	if nivel >= Dados.MELHORIA_NIVEIS:
		return -1
	var precos: Array = Dados.MELHORIAS[id]["precos"]
	return int(precos[nivel])

func comprar_melhoria(id: String) -> bool:
	if not Dados.MELHORIAS.has(id):
		return false
	var preco := preco_melhoria(id)
	if preco < 0 or moedas < preco:
		return false
	moedas -= preco
	melhorias[id] = nivel_melhoria(id) + 1
	salvar_config()
	moedas_mudaram.emit(moedas)
	verificar_conquistas()
	return true

## Energia máxima com o Reator (+20 por nível).
func energia_max() -> float:
	return ENERGIA_MAX + 20.0 * float(nivel_melhoria("reator"))

## Multiplicador da regeneração de energia (Reator +10%/nível).
func regen_mult() -> float:
	return 1.0 + float(Dados.MELHORIAS["reator"]["bonus"]) * float(nivel_melhoria("reator"))

## Nave do jogador 2 no cooperativo: a segunda possuída, ou o Falcão.
func nave_p2_id() -> String:
	for id in naves_possuidas:
		if id != nave_equipada:
			return id
	return "falcao"

## --- Missões diárias (v4) ---

## Data de hoje (AAAA-MM-DD); o teste pode forçar outra data.
func _data_hoje() -> String:
	return data_forcada if data_forcada != "" else Time.get_date_string_from_system()

## Se virou o dia, reseta o progresso e as recompensas do dia.
func verificar_missoes_dia() -> void:
	var hoje := _data_hoje()
	if missoes_data == hoje:
		return
	missoes_data = hoje
	missoes_progresso = {"vencer_batalha": 0, "capturar_neutras": 0, "onda5": 0}
	missoes_resgatadas = []
	salvar_config()

func progresso_missao(id: String) -> int:
	return int(missoes_progresso.get(id, 0))

func missao_resgatada(id: String) -> bool:
	return missoes_resgatadas.has(id)

## Soma (vitórias) ou guarda o melhor (neutras numa partida, onda):
## ao bater a meta, a recompensa entra sozinha e a missão vai para
## missoes_cumpridas_partida (a tela de fim mostra o aviso).
func _progredir_missao(id: String, valor: int) -> void:
	verificar_missoes_dia()
	if not Dados.MISSOES.has(id) or missoes_resgatadas.has(id):
		return
	var def: Dictionary = Dados.MISSOES[id]
	var atual := int(missoes_progresso.get(id, 0))
	if String(def["tipo"]) == "max":
		atual = maxi(atual, valor)
	else:
		atual += valor
	missoes_progresso[id] = atual
	if atual >= int(def["meta"]):
		missoes_resgatadas.append(id)
		moedas += int(def["recompensa"])
		missoes_cumpridas_partida.append(id)
		moedas_mudaram.emit(moedas)
	verificar_conquistas()
	salvar_config()

## Dificuldade efetiva da partida (v9): o override da rodada do
## torneio ou do mapa personalizado vale para a batalha em curso
## sem mudar a dificuldade salva do jogador.
func dificuldade_efetiva() -> String:
	if dificuldade_override != "" and Dados.DIFICULDADES.has(dificuldade_override):
		return dificuldade_override
	return dificuldade

## Multiplicadores da dificuldade ativa (spawn, HP e dano da IA).
func dif_spawn_mult() -> float:
	return float(Dados.DIFICULDADES[dificuldade_efetiva()]["spawn_mult"])

func dif_hp_mult() -> float:
	return float(Dados.DIFICULDADES[dificuldade_efetiva()]["hp_mult"])

func dif_dano_mult() -> float:
	return float(Dados.DIFICULDADES[dificuldade_efetiva()]["dano_mult"])

func nome_dificuldade() -> String:
	return String(Dados.DIFICULDADES[dificuldade_efetiva()]["nome"])

## --- Dados da batalha atual (v9) ---

## Tema da batalha: o do mapa da campanha ou o do mapa personalizado.
func tema_batalha() -> String:
	if modo == "personalizado":
		return String(mapa_personalizado.get("tema", "planicie"))
	return String(Dados.MAPAS.get(mapa_id, Dados.MAPAS["mapa1"])["tema"])

## Posições das bases neutras da batalha (vazio no personalizado
## com 0 neutras; as do mapa da campanha, nos outros modos).
func neutras_batalha() -> Array:
	if modo == "missao":
		# Missão com neutras próprias (v15, Cap. 6): só aquela
		# missão muda; o mapa da campanha continua igual.
		var info := missao_info(missao_capitulo)
		if info.has("neutras"):
			return (info["neutras"] as Array).duplicate()
	if modo == "boss_rush":
		# Boss Rush (v10): arena da Planície sem bases neutras —
		# só as duas bases principais.
		return []
	if modo == "personalizado":
		match int(mapa_personalizado.get("neutras", 2)):
			0:
				return []
			4:
				return Dados.EDITOR_NEUTRAS_4.duplicate()
			_:
				return Dados.EDITOR_NEUTRAS_2.duplicate()
	var d: Dictionary = Dados.MAPAS.get(mapa_id, Dados.MAPAS["mapa1"])
	return (d["neutras"] as Array).duplicate()

## A batalha tem Rei da Colina? Modo "colina" ou personalizado com
## a colina ativada (no versus, o modo é "colina_versus" e vira
## "colina" com a flag versus — o colina_batalha() cobre).
func colina_batalha() -> bool:
	if modo == "colina":
		return true
	if modo == "personalizado":
		return bool(mapa_personalizado.get("colina", false))
	return false

## Multiplicador de HP das tropas inimigas do mapa (1.0 no
## personalizado; a dificuldade entra pelo override).
func hp_mult_mapa() -> float:
	if modo == "personalizado":
		return 1.0
	return float(Dados.MAPAS.get(mapa_id, Dados.MAPAS["mapa1"])["hp_mult_inimigo"])

## Intervalo base de spawn da IA (o da campanha, ou 6 s nos outros).
func intervalo_ia_mapa() -> float:
	if modo == "campanha" or modo == "missao" or modo == "labirinto":
		return float(Dados.MAPAS.get(mapa_id, Dados.MAPAS["mapa1"])["intervalo_ia"])
	return 6.0

## --- Torneio / liga (v9) ---

## Começa o torneio do zero: rodada 1, Fácil no Mapa 1.
func iniciar_torneio() -> void:
	torneio_ativo = true
	torneio_rodada = 1
	_iniciar_rodada_torneio()

## Configura a rodada atual (mapa + dificuldade da rodada) e abre
## a batalha no modo "torneio". O override é aplicado DEPOIS de
## iniciar_partida (que limpa o override da partida anterior).
func _iniciar_rodada_torneio() -> void:
	var idx := clampi(torneio_rodada - 1, 0, Dados.TORNEIO_RODADAS.size() - 1)
	var rodada: Dictionary = Dados.TORNEIO_RODADAS[idx]
	iniciar_partida("torneio", String(rodada["mapa"]))
	dificuldade_override = String(rodada["dificuldade"])

## Avança para a próxima rodada (chamado pela tela de intervalo).
func proxima_rodada_torneio() -> void:
	torneio_rodada += 1
	_iniciar_rodada_torneio()

## Encerra o torneio sem prêmio (desistir no intervalo ou fechar).
func encerrar_torneio() -> void:
	torneio_ativo = false
	dificuldade_override = ""

## Definição da rodada atual (ou {} fora do torneio).
func rodada_torneio_info() -> Dictionary:
	if not torneio_ativo:
		return {}
	var idx := clampi(torneio_rodada - 1, 0, Dados.TORNEIO_RODADAS.size() - 1)
	return Dados.TORNEIO_RODADAS[idx]

## --- Boss Rush (v10) ---

## Começa o Boss Rush do zero: chefe 1 (Destruidor), na Planície.
func iniciar_boss_rush() -> void:
	iniciar_partida("boss_rush", "mapa1")
	boss_rush_ativo = true
	boss_rush_derrotados = 0

## Chefe derrotado no Boss Rush: conta o chefe (conquistas e XP,
## como no Sobrevivência) e o progresso da sessão (0-7 na v16).
func chefe_boss_rush_derrotado(tipo: String) -> void:
	boss_rush_derrotados += 1
	registrar_chefe_derrotado(tipo)

## --- Sobrevivência 2P cooperativo (v10) ---

## Sobrevivência com 2 jogadores no mesmo PC: os dois defendem a
## base da esquerda juntos, com energia e moedas compartilhadas.
func iniciar_sobrevivencia_2p() -> void:
	iniciar_partida("sobrevivencia", "mapa1")
	dois_jogadores = true
	sobrevivencia_2p = true

## --- Torneio versus 2P (v11): melhor de 3 partidas versus ---

## Começa o torneio versus do zero: placar 0 × 0, primeira partida.
func iniciar_torneio_versus() -> void:
	torneio_versus_placar_p1 = 0
	torneio_versus_placar_p2 = 0
	_iniciar_partida_torneio_versus()

## Abre a próxima partida do torneio versus (o placar fica; a flag
## ativa é religada DEPOIS de iniciar_partida, que a limpa).
func _iniciar_partida_torneio_versus() -> void:
	iniciar_partida("torneio_versus", "mapa1")
	torneio_versus_ativo = true
	torneio_versus_empate = false

## Avança para a próxima partida (chamado pela tela de intervalo;
## após empate, a partida se repete com o mesmo placar).
func proxima_partida_torneio_versus() -> void:
	_iniciar_partida_torneio_versus()

## Encerra o torneio versus sem prêmio (desistir no intervalo).
func encerrar_torneio_versus() -> void:
	torneio_versus_ativo = false
	torneio_versus_empate = false

## Número da próxima partida ("partida 2 de até 3"): partidas já
## decididas + 1. Com placar 1 × 1, a próxima é a 3ª (decisiva).
func partida_torneio_versus() -> int:
	return torneio_versus_placar_p1 + torneio_versus_placar_p2 + 1

## --- Defesa da Base (v12; 2P na v15) ---

## Defesa da Base: ondas infinitas contra a base da esquerda, na
## Planície, com as bases neutras capturáveis para energia extra.
func iniciar_defesa() -> void:
	iniciar_partida("defesa", "mapa1")

## Defesa da Base 2P cooperativo (v15): P1 e P2 defendem juntos,
## com energia e moedas compartilhadas e recorde próprio. As flags
## são ligadas DEPOIS de iniciar_partida (que limpa as flags).
func iniciar_defesa_2p() -> void:
	iniciar_partida("defesa", "mapa1")
	dois_jogadores = true
	defesa_2p = true

## Recorde da Defesa no formato da partida atual (1P ou 2P).
func defesa_recorde_atual() -> int:
	return defesa_recorde_2p if defesa_2p else defesa_recorde

## Onda da Defesa alcançada (v15): guarda a maior onda já aberta
## (1P ou 2P) e checa a conquista "Defensor Lendário" na hora.
func registrar_onda_defesa(onda: int) -> void:
	if onda > defesa_maior_onda:
		defesa_maior_onda = onda
		verificar_conquistas()
		salvar_config()

## --- Captura a Bandeira (v16; 2P e versus na v17) ---

## Começa Captura a Bandeira na Planície: tropas e bases neutras
## como na batalha normal; vence quem entregar 3 bandeiras.
func iniciar_bandeira() -> void:
	iniciar_partida("bandeira", "mapa1")

## Captura a Bandeira 2P cooperativo (v17): P1+P2 defendem a
## base da esquerda juntos e capturam a bandeira da IA (mesmas
## regras: só o mech pega, 30% mais lento carregando). As flags
## são ligadas DEPOIS de iniciar_partida (que limpa as flags).
func iniciar_bandeira_2p() -> void:
	iniciar_partida("bandeira", "mapa1")
	dois_jogadores = true
	bandeira_2p = true

## Captura a Bandeira versus 2P (v17): P1 à esquerda × P2 à
## direita, cada um com sua bandeira; primeiro a 3 pontos vence.
## Sem IA: o P2 usa os controles de sempre (setas + ENTER).
func iniciar_bandeira_versus() -> void:
	iniciar_partida("bandeira", "mapa1")
	versus = true
	bandeira_versus = true

## --- Missões da História (v12; capítulos 6 a 10 na v15) ---

## Definição do capítulo (1-10) ou {} fora do intervalo.
func missao_info(capitulo: int) -> Dictionary:
	if capitulo < 1 or capitulo > Dados.MISSOES_HISTORIA.size():
		return {}
	return Dados.MISSOES_HISTORIA[capitulo - 1]

func missao_capitulo_desbloqueado(capitulo: int) -> bool:
	return capitulo >= 1 and capitulo <= missao_desbloqueado

func missao_capitulo_concluido(capitulo: int) -> bool:
	return missoes_concluidas.has(capitulo)

## Começa um capítulo: a batalha é no mapa do capítulo, no modo
## "missao" (o objetivo é checado na batalha). O diálogo de antes
## é mostrado pela tela de história (historia_modo missao_antes).
func iniciar_missao(capitulo: int) -> void:
	var info := missao_info(capitulo)
	if info.is_empty():
		return
	missao_capitulo = capitulo
	iniciar_partida("missao", String(info["mapa"]))
	missao_motivo_falha = ""
	missao_primeira_vitoria = false

## Progresso atual do objetivo do capítulo em curso (para o HUD):
## bases capturadas, tropas destruídas, segundos sobrevividos,
## chefe derrotado (0/1) ou neutras sob seu controle.
func missao_progresso_atual(neutras_do_jogador: int = 0) -> int:
	var info := missao_info(missao_capitulo)
	if info.is_empty():
		return 0
	match String(info["tipo"]):
		"capturar":
			return neutras_capturadas
		"derrotar_tropas":
			return tropas_inimigas_derrotadas
		"sobreviver":
			return int(tempo_partida)
		"capturar_todas":
			return neutras_do_jogador
	return 0

## Texto do objetivo com o progresso (HUD da missão).
func missao_objetivo_texto(neutras_do_jogador: int = 0) -> String:
	var info := missao_info(missao_capitulo)
	if info.is_empty():
		return ""
	var meta := int(info["meta"])
	if String(info["tipo"]) == "sobreviver":
		var falta := maxi(0, meta - int(tempo_partida))
		return "OBJETIVO: %s  •  faltam %d:%02d" % [String(info["objetivo"]), falta / 60, falta % 60]
	if String(info["tipo"]) == "derrotar_chefe":
		return "OBJETIVO: %s" % String(info["objetivo"])
	return "OBJETIVO: %s  •  %d / %d" % [String(info["objetivo"]), mini(missao_progresso_atual(neutras_do_jogador), meta), meta]

## --- Mapa personalizado (v9) ---

## Abre a batalha no mapa personalizado do editor (dificuldade do
## mapa vale só para a partida, via override aplicado depois de
## iniciar_partida, que limpa o override da partida anterior).
func iniciar_personalizado() -> void:
	iniciar_partida("personalizado", "mapa1")
	dificuldade_override = String(mapa_personalizado.get("dificuldade", "normal"))

## --- Skins por conquista (v9) ---

## Desbloqueia as skins por conquista/patente já cumpridas (quem
## cumpriu antes da v9 ganha a skin na hora). Idempotente: nunca
## desbloqueia duas vezes. Chamado ao carregar e ao abrir a loja.
func verificar_skins_conquista() -> void:
	for id in Dados.SKINS_CONQUISTA.keys():
		if skins_possuidas.has(id):
			continue
		var req: Dictionary = Dados.SKINS_CONQUISTA[id]
		var cumprido := false
		if String(req["tipo"]) == "conquista":
			cumprido = conquistas_desbloqueadas.has(String(req["id"]))
		elif String(req["tipo"]) == "patente":
			cumprido = indice_patente() >= _indice_patente_nome(String(req["id"]))
		if cumprido:
			skins_possuidas.append(id)
			var nome_skin := String(Dados.SKINS[id]["nome"])
			_fila_avisos.append("🎨 Nova skin desbloqueada: %s!" % nome_skin)
			Sons.tocar("desbloqueio")
			salvar_config()

## Índice de uma patente pelo nome (-1 se não existir).
func _indice_patente_nome(nome: String) -> int:
	for i in range(Dados.PATENTES.size()):
		if String(Dados.PATENTES[i]["nome"]) == nome:
			return i
	return -1

func aplicar_volume() -> void:
	if volume <= 0.01:
		AudioServer.set_bus_volume_db(0, -80.0)
	else:
		AudioServer.set_bus_volume_db(0, linear_to_db(volume))
	# Volumes separados (v7): o nó de sons pode ainda não existir
	# quando o Jogo inicia (ordem dos autoloads) — o Sons aplica
	# sozinho no próprio _ready.
	var sons := get_node_or_null("/root/Sons")
	if sons != null:
		sons.aplicar_volumes()

func aplicar_qualidade() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	match qualidade:
		0:
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
			vp.scaling_3d_scale = 0.75
		1:
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
			vp.scaling_3d_scale = 1.0
		2:
			vp.msaa_3d = Viewport.MSAA_4X
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
			vp.scaling_3d_scale = 1.0
	qualidade_mudou.emit(qualidade)

# --- Loja: compras e equipamentos (só com moedas do jogo) ---

## Zera o progresso para o estado inicial (usado pelo teste v2).
func redefinir_progresso() -> void:
	moedas = 0
	bonus_v2_recebido = false
	mapas_desbloqueados = ["mapa1"]
	fases_labirinto_vencidas = []
	onda_recorde = 0
	onda_maior_alcancada = 0
	chefes_derrotados_partida = 0
	fase_labirinto_primeira_vitoria = false
	naves_possuidas = ["falcao"]
	nave_equipada = "falcao"
	tropas_possuidas = ["soldado", "tanque", "artilharia"]
	skins_possuidas = ["padrao"]
	skin_equipada = "padrao"
	deck = ["soldado", "tanque", "artilharia"]
	dificuldade = "normal"
	ondas_sobrevividas = 0
	sobrevivencia_infinita = false
	onda_inicial_sobrevivencia = 1
	missoes_data = ""
	missoes_progresso = {}
	missoes_resgatadas = []
	missoes_cumpridas_partida = []
	estatisticas = {"partidas": 0, "vitorias": 0, "derrotas": 0, "melhor_onda": 0, "moedas_totais": 0, "bases_capturadas": 0, "melhor_sequencia": 0, "sequencia_atual": 0, "vitorias_livre": 0}
	conquistas_desbloqueadas = []
	conquistas_novas_partida = []
	chefes_derrotados = 0
	rainha_derrotados = 0
	tita_derrotados = 0
	leviata_derrotados = 0
	omega_derrotados = 0
	serpente_derrotados = 0
	rainha_gelo_derrotados = 0
	chefes_tipos = []
	vitorias_dificil = 0
	xp = 0
	xp_ganho_partida = 0
	patentes_subidas_partida = []
	_patente_paga = 0
	melhorias = {"blindagem": 0, "canhoes": 0, "reator": 0}
	dois_jogadores = false
	capturas_p1 = 0
	capturas_p2 = 0
	versus = false
	energia_p2 = ENERGIA_INICIAL
	versus_vencedor = 0
	tropas_p1 = 0
	tropas_p2 = 0
	dano_p1 = 0.0
	dano_p2 = 0.0
	desafio_semana = ""
	desafio_id = ""
	desafio_progresso = 0
	desafio_resgatado = false
	semana_forcada = ""
	torneio_ativo = false
	torneio_rodada = 1
	torneios_vencidos = 0
	boss_rush_ativo = false
	boss_rush_derrotados = 0
	boss_rush_vencidos = 0
	sobrevivencia_2p = false
	sobrevivencia_2p_vencidas = 0
	torneio_versus_ativo = false
	torneio_versus_placar_p1 = 0
	torneio_versus_placar_p2 = 0
	torneio_versus_empate = false
	torneio_versus_campeao = 0
	torneios_versus_vencidos = 0
	defesa_recorde = 0
	defesa_recorde_2p = 0
	defesa_2p = false
	# Bandeira 2P/versus (v17): ligadas pelos iniciadores próprios.
	bandeira_2p = false
	bandeira_versus = false
	defesa_maior_onda = 0
	mapa8_vencidos = 0
	missao_capitulo = 1
	missao_desbloqueado = 1
	missoes_concluidas = []
	missao_motivo_falha = ""
	missao_primeira_vitoria = false
	tropas_inimigas_derrotadas = 0
	dificuldade_override = ""
	mapa_personalizado = {"tema": "planicie", "neutras": 2, "dificuldade": "normal", "colina": false, "decoracoes": []}
	slots_personalizados = []
	for i in range(Dados.EDITOR_SLOTS):
		slots_personalizados.append(_sanear_mapa_personalizado({}))
	bandeiras_jogador = 0
	bandeiras_inimigo = 0
	fim_por_colina = false
	ultima_aba_loja = "nave"
	ultimo_modo_chave = ""
	acess_reduzir_tremida = false
	acess_reduzir_claroes = false
	acess_texto_grande = false
	acess_alto_contraste = false
	aplicar_acessibilidade()
	detalhe_recompensa = []
	detalhe_xp = ""
	_fila_avisos.clear()
	data_forcada = ""

func preco_de(tipo: String, id: String) -> int:
	match tipo:
		"nave":
			return int(Dados.NAVES[id]["preco"]) if Dados.NAVES.has(id) else 0
		"tropa":
			return int(Dados.TROPAS[id]["preco_moedas"]) if Dados.TROPAS.has(id) else 0
		"skin":
			return int(Dados.SKINS[id]["preco"]) if Dados.SKINS.has(id) else 0
	return 0

func possui(tipo: String, id: String) -> bool:
	match tipo:
		"nave":
			return naves_possuidas.has(id)
		"tropa":
			return tropas_possuidas.has(id)
		"skin":
			return skins_possuidas.has(id)
	return false

func comprar(tipo: String, id: String) -> bool:
	if possui(tipo, id):
		return false
	# Skin por conquista (v9): não é comprada — só equipa depois
	# de cumprir o requisito (verificar_skins_conquista desbloqueia).
	if tipo == "skin" and Dados.SKINS_CONQUISTA.has(id) and not skins_possuidas.has(id):
		return false
	var preco := preco_de(tipo, id)
	if preco <= 0 or moedas < preco:
		return false
	moedas -= preco
	match tipo:
		"nave":
			naves_possuidas.append(id)
		"tropa":
			tropas_possuidas.append(id)
		"skin":
			skins_possuidas.append(id)
	salvar_config()
	moedas_mudaram.emit(moedas)
	verificar_conquistas()
	return true

func equipar_nave(id: String) -> bool:
	if not naves_possuidas.has(id):
		return false
	nave_equipada = id
	salvar_config()
	return true

func equipar_skin(id: String) -> bool:
	if not skins_possuidas.has(id):
		return false
	skin_equipada = id
	salvar_config()
	return true

func mapa_desbloqueado(id: String) -> bool:
	return mapas_desbloqueados.has(id)

## --- Os 3 modos da v23: Livre, Labirinto e Onda ---

## Fase do Labirinto vencida (persistido).
func fase_labirinto_vencida(id: String) -> bool:
	return fases_labirinto_vencidas.has(id)

## Fase liberada: a primeira sempre; as outras, vencendo a
## anterior (ou pelo desbloqueio salvo da campanha antiga).
func fase_labirinto_desbloqueada(id: String) -> bool:
	var idx := Dados.ORDEM_MAPAS.find(id)
	if idx <= 0:
		return idx == 0
	return mapas_desbloqueados.has(id) or fases_labirinto_vencidas.has(Dados.ORDEM_MAPAS[idx - 1])

## Fase atual do Labirinto: primeira liberada ainda não vencida;
## com todas vencidas, a última (para rejogar o final).
func fase_labirinto_atual() -> String:
	for id in Dados.ORDEM_MAPAS:
		if fase_labirinto_desbloqueada(id) and not fase_labirinto_vencida(id):
			return id
	return Dados.ORDEM_MAPAS[Dados.ORDEM_MAPAS.size() - 1]

func fases_labirinto_vencidas_qtd() -> int:
	var qtd := 0
	for id in Dados.ORDEM_MAPAS:
		if fases_labirinto_vencidas.has(id):
			qtd += 1
	return qtd

## Onda alcançada no modo Onda: guarda a maior (conquista
## "Defensor Lendário" na onda 15) sem salvar a cada onda igual.
func registrar_onda_alcancada(onda: int) -> void:
	if onda > onda_maior_alcancada:
		onda_maior_alcancada = onda
		verificar_conquistas()
		salvar_config()

## Conquista visível na v23: alcançável nos 3 modos ou legada já
## desbloqueada. Legada trancada some da interface.
func conquista_visivel(id: String) -> bool:
	return conquistas_desbloqueadas.has(id) or not Dados.CONQUISTAS_LEGADAS_V23.has(id)

func conquistas_visiveis() -> Array[String]:
	var lista: Array[String] = []
	for id in Dados.ORDEM_CONQUISTAS:
		if conquista_visivel(id):
			lista.append(id)
	return lista

## Livre: batalha direta contra a IA em qualquer um dos 9 mapas
## (todos liberados aqui, sem mexer na progressão do Labirinto).
func iniciar_livre(novo_mapa_id: String) -> void:
	iniciar_partida("livre", novo_mapa_id if Dados.MAPAS.has(novo_mapa_id) else "mapa1")

## Labirinto: fase em sequência com a história antes da batalha
## (a tela de história é aberta por quem chama).
func iniciar_labirinto(novo_mapa_id: String) -> void:
	var fase := novo_mapa_id if fase_labirinto_desbloqueada(novo_mapa_id) else fase_labirinto_atual()
	iniciar_partida("labirinto", fase)
	historia_modo = "intro"
	historia_mapa = fase

## Onda: ondas infinitas no mapa escolhido, chefe a cada 5.
func iniciar_onda(novo_mapa_id: String) -> void:
	iniciar_partida("onda", novo_mapa_id if Dados.MAPAS.has(novo_mapa_id) else "mapa1")

# --- Partida ---

func iniciar_partida(novo_modo: String, novo_mapa_id: String, infinito: bool = false) -> void:
	# A dificuldade da partida começa limpa (v9): a rodada do
	# torneio e o mapa personalizado reaplicam o override delas
	# DEPOIS desta chamada — sem isso, o Difícil do mapa
	# personalizado vazava para a próxima batalha qualquer.
	dificuldade_override = ""
	modo = novo_modo
	# "colina_versus" (v8): Rei da Colina entre 2 jogadores — o modo
	# é "colina" e a flag versus liga os controles do P2.
	# "torneio_versus" (v11): partidas versus do torneio melhor de 3.
	versus = novo_modo == "versus" or novo_modo == "colina_versus" or novo_modo == "torneio_versus"
	if novo_modo == "colina_versus":
		modo = "colina"
	dois_jogadores = novo_modo == "cooperativo"
	# Boss Rush e Sobrevivência 2P (v10) são ligados pelos
	# iniciadores próprios DEPOIS desta chamada (que limpa as flags).
	boss_rush_ativo = false
	boss_rush_derrotados = 0
	sobrevivencia_2p = false
	# Defesa 2P (v15): ligada pelo iniciador próprio DEPOIS daqui.
	defesa_2p = false
	# Bandeira 2P/versus (v17): idem — sem limpar aqui, o formato
	# vazava para a próxima partida (ex.: Bandeira 1P com placar P1×P2).
	bandeira_2p = false
	bandeira_versus = false
	# Torneio versus (v11): a flag ativa e o campeão limpam aqui; o
	# placar NÃO (ele atravessa as partidas — só o iniciador zera).
	torneio_versus_ativo = false
	torneio_versus_campeao = 0
	torneio_versus_empate = false
	mapa_id = novo_mapa_id
	if novo_modo == "personalizado":
		# Mapa personalizado (v9): o nome é "Personalizado"; o tema
		# e as neutras vêm de mapa_personalizado (tema_batalha()).
		mapa = "Personalizado"
	else:
		mapa = String(Dados.MAPAS[mapa_id]["nome"]) if Dados.MAPAS.has(mapa_id) else "Planície"
	fim_por_colina = false
	energia = ENERGIA_INICIAL
	energia_p2 = ENERGIA_INICIAL
	versus_vencedor = 0
	tropas_p1 = 0
	tropas_p2 = 0
	dano_p1 = 0.0
	dano_p2 = 0.0
	cooldowns.clear()
	tempo_partida = 0.0
	tropas_invocadas = 0
	bases_jogador = 1
	bases_inimigo = 1
	ultimo_resultado = ""
	neutras_capturadas = 0
	chefes_derrotados_partida = 0
	fase_labirinto_primeira_vitoria = false
	bandeiras_jogador = 0
	bandeiras_inimigo = 0
	tropas_inimigas_derrotadas = 0
	moedas_ganhas = 0
	detalhe_recompensa = []
	detalhe_xp = ""
	desbloqueou_mapa = ""
	xp_ganho_partida = 0
	patentes_subidas_partida = []
	missoes_cumpridas_partida = []
	conquistas_novas_partida = []
	capturas_p1 = 0
	capturas_p2 = 0
	sobrevivencia_infinita = infinito
	onda_inicial_sobrevivencia = Dados.SOBREVIVENCIA_ONDAS_VITORIA + 1 if infinito else 1
	ondas_sobrevividas = Dados.SOBREVIVENCIA_ONDAS_VITORIA if infinito else 0
	estado = Estado.JOGANDO

func tick(delta: float) -> void:
	if estado != Estado.JOGANDO:
		return
	tempo_partida += delta
	var regen := (REGEN_BASE + REGEN_POR_BASE * float(maxi(0, bases_jogador - 1))) * regen_mult()
	adicionar_energia(regen * delta)
	# Versus (v7): a energia do P2 regenera com as bases dele.
	if versus:
		var regen2 := (REGEN_BASE + REGEN_POR_BASE * float(maxi(0, bases_inimigo - 1))) * regen_mult()
		energia_p2 = clampf(energia_p2 + regen2 * delta, 0.0, energia_max())
	for id in cooldowns.keys():
		cooldowns[id] = maxf(0.0, float(cooldowns[id]) - delta)

func adicionar_energia(qtd: float) -> void:
	energia = clampf(energia + qtd, 0.0, energia_max())
	energia_mudou.emit(energia)

func pode_invocar(id: String) -> bool:
	if estado != Estado.JOGANDO:
		return false
	if not Dados.TROPAS.has(id):
		return false
	# Treino (v8): energia infinita e sem cooldown.
	if modo == "treino":
		return true
	if float(cooldowns.get(id, 0.0)) > 0.0:
		return false
	return energia >= float(Dados.TROPAS[id]["custo"])

func invocar(id: String, jogador: int = 1) -> bool:
	if not pode_invocar(id):
		return false
	if modo == "treino":
		# Treino (v8): sem custo de energia nem cooldown.
		tropas_invocadas += 1
		if jogador == 2:
			tropas_p2 += 1
		else:
			tropas_p1 += 1
		return true
	energia = clampf(energia - float(Dados.TROPAS[id]["custo"]), 0.0, energia_max()) # v19: respeita o Reator.
	cooldowns[id] = float(Dados.TROPAS[id]["cooldown"])
	tropas_invocadas += 1
	# No 2P (v10), as tropas do P2 contam para ele (tela de fim).
	if jogador == 2:
		tropas_p2 += 1
	else:
		tropas_p1 += 1
	energia_mudou.emit(energia)
	return true

## Invocar do Jogador 2 no versus (v7): usa a energia do P2 e o
## mesmo cooldown compartilhado do deck.
func invocar_p2(id: String) -> bool:
	if estado != Estado.JOGANDO:
		return false
	if not Dados.TROPAS.has(id):
		return false
	if float(cooldowns.get(id, 0.0)) > 0.0:
		return false
	if energia_p2 < float(Dados.TROPAS[id]["custo"]):
		return false
	energia_p2 = clampf(energia_p2 - float(Dados.TROPAS[id]["custo"]), 0.0, energia_max())
	cooldowns[id] = float(Dados.TROPAS[id]["cooldown"])
	tropas_invocadas += 1
	tropas_p2 += 1
	return true

func registrar_bases(jogador: int, inimigo: int) -> void:
	if jogador == bases_jogador and inimigo == bases_inimigo:
		return
	bases_jogador = jogador
	bases_inimigo = inimigo
	bases_mudaram.emit(jogador, inimigo)

func terminar(resultado: String) -> void:
	if estado == Estado.VITORIA or estado == Estado.DERROTA:
		return
	ultimo_resultado = resultado
	var vitoria := resultado == "vitoria"
	detalhe_recompensa = [] # v19: conta detalhada para a tela de fim.
	# Guarda a dificuldade real da partida (v9): encerrar_torneio()
	# abaixo limpa o override, e a tela de fim lê daqui.
	dificuldade_ultima = dificuldade_efetiva()
	if modo == "onda":
		# Onda (v23): +20 por onda vencida e +50 por chefe
		# derrotado; recorde salvo. Termina quando a base cai
		# (resultado "derrota", sem quebrar sequência de vitórias).
		moedas_ganhas = Dados.ONDA_MOEDAS_POR_ONDA * ondas_sobrevividas + Dados.ONDA_MOEDAS_POR_CHEFE * chefes_derrotados_partida
		detalhe_recompensa.append("%d onda(s) × %d moedas = +%d" % [ondas_sobrevividas, Dados.ONDA_MOEDAS_POR_ONDA, Dados.ONDA_MOEDAS_POR_ONDA * ondas_sobrevividas])
		if chefes_derrotados_partida > 0:
			detalhe_recompensa.append("%d chefe(s) × %d moedas = +%d" % [chefes_derrotados_partida, Dados.ONDA_MOEDAS_POR_CHEFE, Dados.ONDA_MOEDAS_POR_CHEFE * chefes_derrotados_partida])
		onda_recorde = maxi(onda_recorde, ondas_sobrevividas)
		onda_maior_alcancada = maxi(onda_maior_alcancada, ondas_sobrevividas)
	elif modo == "sobrevivencia":
		# Sobrevivência: +20 por onda sobrevivida; +100 ao vencer a 10ª.
		moedas_ganhas = Dados.MOEDAS_POR_ONDA * ondas_sobrevividas
		detalhe_recompensa.append("%d ondas × %d moedas = +%d" % [ondas_sobrevividas, Dados.MOEDAS_POR_ONDA, moedas_ganhas])
		if vitoria and ondas_sobrevividas >= Dados.SOBREVIVENCIA_ONDAS_VITORIA:
			moedas_ganhas += Dados.MOEDAS_VITORIA_SOBREVIVENCIA
			detalhe_recompensa.append("Vitória na onda %d: +%d" % [Dados.SOBREVIVENCIA_ONDAS_VITORIA, Dados.MOEDAS_VITORIA_SOBREVIVENCIA])
	elif modo == "boss_rush":
		# Boss Rush (v10; 7 chefes na v16): +100 por chefe; vencer
		# os 7 paga +500 extras (total +1200, v19) e conta a conquista.
		moedas_ganhas = Dados.BOSS_RUSH_MOEDAS_POR_CHEFE * boss_rush_derrotados
		detalhe_recompensa.append("%d chefe(s) × %d moedas = +%d" % [boss_rush_derrotados, Dados.BOSS_RUSH_MOEDAS_POR_CHEFE, moedas_ganhas])
		if vitoria and boss_rush_derrotados >= Dados.ORDEM_CHEFES.size():
			moedas_ganhas += Dados.BOSS_RUSH_PREMIO
			detalhe_recompensa.append("Prêmio por vencer os 7 chefes: +%d" % Dados.BOSS_RUSH_PREMIO)
			boss_rush_vencidos += 1
	elif modo == "defesa":
		# Defesa da Base (v12; 2P na v15): +20 por onda sobrevivida
		# (moedas compartilhadas no 2P); cada formato tem seu recorde.
		moedas_ganhas = Dados.DEFESA_MOEDAS_POR_ONDA * ondas_sobrevividas
		detalhe_recompensa.append("%d ondas defendidas × %d moedas = +%d" % [ondas_sobrevividas, Dados.DEFESA_MOEDAS_POR_ONDA, moedas_ganhas])
		if defesa_2p:
			defesa_recorde_2p = maxi(defesa_recorde_2p, ondas_sobrevividas)
		else:
			defesa_recorde = maxi(defesa_recorde, ondas_sobrevividas)
	elif modo == "bandeira":
		# Captura a Bandeira (v16): vitória paga +150 moedas;
		# derrota paga o consolo padrão.
		moedas_ganhas = Dados.BANDEIRA_MOEDAS_VITORIA if vitoria else Dados.BANDEIRA_MOEDAS_DERROTA
		detalhe_recompensa.append("Captura a Bandeira (%s): +%d" % ["vitória" if vitoria else "derrota", moedas_ganhas])
	elif modo == "missao":
		# Missões da História (v12; recompensa por capítulo na
		# v22): primeira vitória paga mais que repetir, e capítulo
		# avançado paga mais que o inicial. Derrota paga o consolo
		# de sempre. Vencer desbloqueia o próximo capítulo.
		if vitoria:
			missao_primeira_vitoria = not missoes_concluidas.has(missao_capitulo)
			moedas_ganhas = Dados.recompensa_missao(missao_capitulo, missao_primeira_vitoria)
			detalhe_recompensa.append("Capítulo %s: +%d" % ["cumprido pela 1ª vez" if missao_primeira_vitoria else "repetido", moedas_ganhas])
			if missao_primeira_vitoria:
				missoes_concluidas.append(missao_capitulo)
			missao_desbloqueado = clampi(maxi(missao_desbloqueado, missao_capitulo + 1), 1, Dados.MISSOES_HISTORIA.size())
		else:
			moedas_ganhas = MOEDAS_DERROTA
			detalhe_recompensa.append("Consolo da derrota: +%d" % MOEDAS_DERROTA)
	else:
		# Recompensa em moedas: vitória 100 / derrota 25 + 15 por base
		# neutra capturada. No Labirinto (v23), repetir uma fase já
		# vencida paga 60 em vez de 100 (a primeira vitória é cheia).
		fase_labirinto_primeira_vitoria = modo == "labirinto" and vitoria and not fases_labirinto_vencidas.has(mapa_id)
		var base_moedas := MOEDAS_VITORIA if vitoria else MOEDAS_DERROTA
		if modo == "labirinto" and vitoria and not fase_labirinto_primeira_vitoria:
			base_moedas = 60
		moedas_ganhas = base_moedas + MOEDAS_POR_NEUTRA * neutras_capturadas
		var rotulo_base := "Vitória" if vitoria else "Derrota"
		if modo == "labirinto" and vitoria:
			rotulo_base = "Fase vencida pela 1ª vez" if fase_labirinto_primeira_vitoria else "Fase repetida"
		detalhe_recompensa.append("%s: +%d" % [rotulo_base, base_moedas])
		if neutras_capturadas > 0:
			detalhe_recompensa.append("%d base(s) neutra(s) × %d moedas = +%d" % [neutras_capturadas, MOEDAS_POR_NEUTRA, MOEDAS_POR_NEUTRA * neutras_capturadas])
		# v19 (equilíbrio): mapa mais avançado e dificuldade maior
		# pagam mais — antes o Mapa 9 no Difícil pagava igual ao
		# Mapa 1 no Fácil. Só contra a IA (versus entre humanos não).
		if vitoria and not versus and modo in ["livre", "labirinto", "campanha", "rapida", "cooperativo", "colina", "torneio"]:
			var bonus_mapa := maxi(0, Dados.ORDEM_MAPAS.find(mapa_id)) * 10
			if bonus_mapa > 0:
				moedas_ganhas += bonus_mapa
				detalhe_recompensa.append("Bônus do mapa %s: +%d" % [mapa, bonus_mapa])
			match dificuldade_efetiva():
				"dificil":
					moedas_ganhas += 40
					detalhe_recompensa.append("Bônus do Difícil: +%d" % 40)
				"facil":
					moedas_ganhas = maxi(25, moedas_ganhas - 20)
					detalhe_recompensa.append("Desconto do Fácil: -%d" % 20)
	# Torneio (v9): vencer a 5ª rodada paga +500 moedas e conta o
	# torneio completo (conquista "Campeão do Torneio").
	if modo == "torneio" and vitoria and torneio_rodada >= Dados.TORNEIO_RODADAS.size():
		moedas_ganhas += Dados.TORNEIO_PREMIO
		detalhe_recompensa.append("Prêmio do Torneio: +%d" % Dados.TORNEIO_PREMIO)
		torneios_vencidos += 1
	# Sobrevivência 2P vencida (v11): conta para a conquista
	# "Guardião" (a vitória do Sobrevivência é fechar a onda 10).
	if modo == "sobrevivencia" and dois_jogadores and vitoria:
		sobrevivencia_2p_vencidas += 1
	# Torneio versus 2P (v11): o vencedor da partida marca ponto no
	# placar; quem chega a 2 vitórias é campeão — +200 moedas para
	# a conta e a conquista "Rei do Torneio 2P". O empate não passa
	# por aqui (a batalha detecta e repete a partida sem terminar).
	if modo == "torneio_versus" and torneio_versus_ativo:
		if vitoria:
			torneio_versus_placar_p1 += 1
		else:
			torneio_versus_placar_p2 += 1
		if torneio_versus_placar_p1 >= Dados.TORNEIO_VERSUS_VITORIAS or torneio_versus_placar_p2 >= Dados.TORNEIO_VERSUS_VITORIAS:
			torneio_versus_campeao = 1 if torneio_versus_placar_p1 >= Dados.TORNEIO_VERSUS_VITORIAS else 2
			moedas_ganhas += Dados.TORNEIO_VERSUS_PREMIO
			detalhe_recompensa.append("Prêmio do campeão do Torneio Versus: +%d" % Dados.TORNEIO_VERSUS_PREMIO)
			torneios_versus_vencidos += 1
			torneio_versus_ativo = false
	moedas += moedas_ganhas
	# XP da partida (v8): vitória +100 / derrota +30, +10 por onda
	# sobrevivida, +15 por base neutra capturada. O chefe dá +150
	# na hora em registrar_chefe_derrotado(). Treino não termina
	# partida, então nunca soma XP.
	var xp_partida := (Dados.XP_VITORIA if vitoria else Dados.XP_DERROTA) + Dados.XP_POR_ONDA * ondas_sobrevividas + Dados.XP_POR_NEUTRA * neutras_capturadas
	# v19: vencer no Difícil contra a IA rende XP extra.
	var xp_bonus_dificil := 30 if (vitoria and not versus and dificuldade_efetiva() == "dificil") else 0
	xp_partida += xp_bonus_dificil
	detalhe_xp = "%s +%d" % ["vitória" if vitoria else "derrota", Dados.XP_VITORIA if vitoria else Dados.XP_DERROTA]
	if ondas_sobrevividas > 0:
		detalhe_xp += " • ondas +%d" % (Dados.XP_POR_ONDA * ondas_sobrevividas)
	if neutras_capturadas > 0:
		detalhe_xp += " • neutras +%d" % (Dados.XP_POR_NEUTRA * neutras_capturadas)
	if xp_bonus_dificil > 0:
		detalhe_xp += " • Difícil +%d" % xp_bonus_dificil
	ganhar_xp(xp_partida)
	# Estatísticas locais (v5): contam toda partida terminada.
	estatisticas["partidas"] = int(estatisticas.get("partidas", 0)) + 1
	# v23: vitória/derrota e sequência são do Livre/Labirinto. O
	# Onda conta partida e recorde, sem vitória nem derrota (ele
	# sempre termina com a base caindo — não quebra sequência).
	if modo != "onda":
		if vitoria:
			estatisticas["vitorias"] = int(estatisticas.get("vitorias", 0)) + 1
			estatisticas["sequencia_atual"] = int(estatisticas.get("sequencia_atual", 0)) + 1
			estatisticas["melhor_sequencia"] = maxi(int(estatisticas.get("melhor_sequencia", 0)), int(estatisticas.get("sequencia_atual", 0)))
			if modo == "livre":
				estatisticas["vitorias_livre"] = int(estatisticas.get("vitorias_livre", 0)) + 1
		else:
			estatisticas["derrotas"] = int(estatisticas.get("derrotas", 0)) + 1
			estatisticas["sequencia_atual"] = 0
	# melhor_onda é o recorde de ondas (conquista "Sobrevivente"),
	# agora alimentado pelo modo Onda.
	if modo == "sobrevivencia" or modo == "onda":
		estatisticas["melhor_onda"] = maxi(int(estatisticas.get("melhor_onda", 0)), ondas_sobrevividas)
	estatisticas["moedas_totais"] = int(estatisticas.get("moedas_totais", 0)) + moedas_ganhas
	estatisticas["bases_capturadas"] = int(estatisticas.get("bases_capturadas", 0)) + neutras_capturadas
	# Missões diárias: vitória conta em qualquer modo; neutras contam
	# o melhor de uma só partida; onda conta a maior onda da partida.
	if vitoria and modo in ["livre", "labirinto"]:
		_progredir_missao("vencer_batalha", 1)
	_progredir_missao("capturar_neutras", neutras_capturadas)
	if modo == "onda":
		_progredir_missao("onda5", ondas_sobrevividas)
	# Desbloqueio sequencial: só o Labirinto libera a próxima fase
	# (vencer no Livre não pula a progressão).
	desbloqueou_mapa = ""
	if vitoria and modo == "labirinto" and Dados.MAPAS.has(mapa_id):
		if not fases_labirinto_vencidas.has(mapa_id):
			fases_labirinto_vencidas.append(mapa_id)
		var proximo: String = String(Dados.MAPAS[mapa_id]["proximo"])
		if proximo != "" and not mapas_desbloqueados.has(proximo):
			mapas_desbloqueados.append(proximo)
			desbloqueou_mapa = proximo
	# Conquista "Guardião da Cidade" (v15): vencer o Mapa 8 em
	# qualquer modo que jogue nele (campanha, rápida ou missão).
	if vitoria and mapa_id == "mapa8" and modo in ["livre", "labirinto", "campanha", "rapida", "missao", "cooperativo"]:
		mapa8_vencidos += 1
	# Conquista "Difícil é Fácil": vencer qualquer modo no Difícil
	# (vale a dificuldade efetiva: a rodada do torneio ou o mapa
	# personalizado podem ser Difícil sem mudar a salva).
	if vitoria and modo in ["livre", "labirinto"] and dificuldade_efetiva() == "dificil":
		vitorias_dificil += 1
		_progredir_desafio("vencer_dificil", 1)
	# Desafio semanal (v7): neutras da partida e melhor sequência.
	_progredir_desafio("capturar_neutras_total", neutras_capturadas)
	_progredir_desafio("vencer_seguidas", int(estatisticas.get("sequencia_atual", 0)))
	# Versus (v7): o vencedor é quem destruiu a base do outro.
	if versus:
		versus_vencedor = 1 if vitoria else 2
	# Fim do torneio (v9): a 5ª rodada vencida ou qualquer derrota
	# encerra a sessão — o intervalo só aparece entre rodadas.
	if modo == "torneio" and (not vitoria or torneio_rodada >= Dados.TORNEIO_RODADAS.size()):
		encerrar_torneio()
	verificar_conquistas()
	salvar_config()
	moedas_mudaram.emit(moedas)
	estado = Estado.VITORIA if vitoria else Estado.DERROTA
	partida_terminou.emit(resultado)


## --- Acessibilidade e conforto (v21) ---

## Fator da tremida de câmera: reduzida vira um tremor leve.
func fator_tremida() -> float:
	return 0.25 if acess_reduzir_tremida else 1.0

## Fator dos clarões (explosão, impacto, relâmpago): reduzidos
## ficam suaves, sem apagar o efeito.
func fator_clarao() -> float:
	return 0.3 if acess_reduzir_claroes else 1.0

## Aplica a escala de texto da interface (tema global + títulos).
## Quem não liga a opção não percebe mudança nenhuma.
func aplicar_acessibilidade() -> void:
	EstiloVisual.escala_texto = 1.18 if acess_texto_grande else 1.0
	if is_inside_tree() and get_tree() != null and get_tree().root != null:
		get_tree().root.theme = EstiloVisual.criar_tema_global()

## --- Progresso e recordes (v21) ---

## Progresso de uma conquista: {atual, meta, fracao, desbloqueada}.
func progresso_conquista(id: String) -> Dictionary:
	if not Dados.CONQUISTAS.has(id):
		return {"atual": 0, "meta": 1, "fracao": 0.0, "desbloqueada": false}
	var d: Dictionary = Dados.CONQUISTAS[id]
	var meta := maxi(1, int(d["meta"]))
	var atual := _valor_conquista(String(d["tipo"]), String(d["chave"]))
	return {"atual": atual, "meta": meta,
		"fracao": clampf(float(atual) / float(meta), 0.0, 1.0),
		"desbloqueada": conquistas_desbloqueadas.has(id)}

## As conquistas trancadas mais perto de completar (maior fração
## primeiro; empate fica com a de menor meta, que é a mais rápida).
func conquistas_quase_prontas(quantas: int = 5) -> Array:
	var lista: Array = []
	for id in Dados.ORDEM_CONQUISTAS:
		if conquistas_desbloqueadas.has(id):
			continue
		# v23: meta de modo removido nunca aparece como alcançável.
		if Dados.CONQUISTAS_LEGADAS_V23.has(id):
			continue
		var p := progresso_conquista(id)
		lista.append({"id": id, "atual": int(p["atual"]), "meta": int(p["meta"]), "fracao": float(p["fracao"])})
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if not is_equal_approx(float(a["fracao"]), float(b["fracao"])):
			return float(a["fracao"]) > float(b["fracao"])
		return int(a["meta"]) < int(b["meta"]))
	return lista.slice(0, maxi(0, quantas))

## --- Salvamento seguro (v21) ---

## Caminhos dos backups datados existentes, do mais novo ao mais
## velho (o nome carrega data/hora, então ordenar basta).
func _backups_existentes() -> Array[String]:
	var lista: Array[String] = []
	var dir := DirAccess.open(PASTA_BACKUPS)
	if dir == null:
		return lista
	for nome in dir.get_files():
		if nome.begins_with("airmech3d_config_") and nome.ends_with(".cfg"):
			lista.append(PASTA_BACKUPS + "/" + nome)
	lista.sort()
	lista.reverse()
	return lista

## Cópia datada do save atual em user://backups/, mantendo só as
## MAX_BACKUPS mais novas. Nas gravações comuns roda no máximo
## 1x/minuto; com forcar=true grava na hora (exportar/importar).
func fazer_backup_rotativo(forcar: bool = false) -> String:
	if not FileAccess.file_exists(CONFIG_PATH):
		return ""
	var agora := Time.get_ticks_msec()
	if not forcar and _ultimo_backup_msec > 0 and agora - _ultimo_backup_msec < 60000:
		return ""
	_ultimo_backup_msec = agora
	DirAccess.make_dir_recursive_absolute(PASTA_BACKUPS)
	var dt := Time.get_datetime_dict_from_system()
	var nome := "airmech3d_config_%04d%02d%02d_%02d%02d%02d.cfg" % [int(dt["year"]), int(dt["month"]), int(dt["day"]), int(dt["hour"]), int(dt["minute"]), int(dt["second"])]
	var destino := PASTA_BACKUPS + "/" + nome
	var bytes := FileAccess.get_file_as_bytes(CONFIG_PATH)
	if bytes.is_empty():
		return ""
	var arq := FileAccess.open(destino, FileAccess.WRITE)
	if arq == null:
		return ""
	arq.store_buffer(bytes)
	arq.close()
	# Rotação: apaga os mais velhos além do limite.
	var existentes := _backups_existentes()
	for i in range(MAX_BACKUPS, existentes.size()):
		DirAccess.remove_absolute(existentes[i])
	return destino

## Exporta o progresso para um arquivo de texto que dá para
## guardar ou levar para outro PC: cabeçalho + soma de verificação
## (MD5) + o conteúdo do save. Devolve o caminho ou "" em erro.
func exportar_save(caminho: String = CAMINHO_EXPORTAR) -> String:
	salvar_config()
	fazer_backup_rotativo(true)
	if not FileAccess.file_exists(CONFIG_PATH):
		return ""
	var conteudo := FileAccess.get_file_as_string(CONFIG_PATH)
	if conteudo.is_empty():
		return ""
	var texto := "AIRMECH3D_SAVE_V1\nchecksum=%s\n\n%s" % [conteudo.md5_text(), conteudo]
	var arq := FileAccess.open(caminho, FileAccess.WRITE)
	if arq == null:
		return ""
	arq.store_string(texto)
	arq.close()
	return caminho

## Valida o texto de um save exportado sem tocar no progresso:
## cabeçalho certo, soma de verificação batendo e conteúdo que o
## ConfigFile consegue ler com as seções esperadas.
func validar_save_texto(texto: String) -> Dictionary:
	var linhas := texto.split("\n")
	if linhas.size() < 4 or linhas[0].strip_edges() != "AIRMECH3D_SAVE_V1":
		return {"ok": false, "erro": "não é um save do AirMech 3D"}
	var checksum := ""
	var inicio := -1
	for i in range(1, mini(linhas.size(), 6)):
		var linha := linhas[i].strip_edges()
		if linha.begins_with("checksum="):
			checksum = linha.trim_prefix("checksum=").strip_edges()
		elif linha == "":
			inicio = i + 1
			break
	if checksum == "" or inicio < 0:
		return {"ok": false, "erro": "save incompleto (sem soma de verificação)"}
	var conteudo := "\n".join(linhas.slice(inicio))
	if conteudo.md5_text() != checksum:
		return {"ok": false, "erro": "save corrompido (a soma de verificação não bate)"}
	var cfg := ConfigFile.new()
	if cfg.parse(conteudo) != OK or not cfg.has_section("progresso"):
		return {"ok": false, "erro": "conteúdo do save ilegível"}
	return {"ok": true, "erro": "", "conteudo": conteudo}

## Importa um save exportado: valida antes, guarda backup do
## progresso atual e só então sobrescreve e recarrega tudo.
## Arquivo inválido não muda nada. {ok, erro}
func importar_save(caminho: String = CAMINHO_EXPORTAR) -> Dictionary:
	if not FileAccess.file_exists(caminho):
		return {"ok": false, "erro": "arquivo não encontrado: " + caminho}
	var validacao := validar_save_texto(FileAccess.get_file_as_string(caminho))
	if not bool(validacao.get("ok", false)):
		return {"ok": false, "erro": String(validacao.get("erro", "save inválido"))}
	# Rede de segurança: o progresso atual vira backup datado e .bak.
	fazer_backup_rotativo(true)
	if FileAccess.file_exists(CONFIG_PATH):
		var atual := FileAccess.get_file_as_bytes(CONFIG_PATH)
		if not atual.is_empty():
			var bak := FileAccess.open(CONFIG_PATH + ".bak", FileAccess.WRITE)
			if bak != null:
				bak.store_buffer(atual)
				bak.close()
	var arq := FileAccess.open(CONFIG_PATH, FileAccess.WRITE)
	if arq == null:
		return {"ok": false, "erro": "não foi possível gravar o save"}
	arq.store_string(String(validacao["conteudo"]))
	arq.close()
	_carregar_config()
	aplicar_controles()
	aplicar_volume()
	aplicar_qualidade()
	return {"ok": true, "erro": ""}
