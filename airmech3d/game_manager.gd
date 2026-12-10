extends Node
## Autoload Jogo: estado global, energia, deck, configurações e modos.
## A lógica da partida (spawn, IA, captura) fica em batalha.gd; aqui
## fica só o estado que sobrevive à troca de cenas.

signal energia_mudou(valor: float)
signal bases_mudaram(jogador: int, inimigo: int)
signal partida_terminou(resultado: String)
signal qualidade_mudou(nivel: int)

enum Estado { MENU, JOGANDO, PAUSADO, VITORIA, DERROTA }

const ENERGIA_MAX := 100.0
const ENERGIA_INICIAL := 50.0
const REGEN_BASE := 1.2
const REGEN_POR_BASE := 0.6
const CONFIG_PATH := "user://airmech3d_config.cfg"

var estado: int = Estado.MENU
var energia: float = ENERGIA_INICIAL
var deck: Array[String] = ["soldado", "tanque", "artilharia"]
var cooldowns: Dictionary = {}
var modo: String = "rapida" # "campanha_mapa1" | "rapida"
var mapa: String = "Planície"
var volume: float = 0.8
var qualidade: int = 1 # 0 baixa, 1 média, 2 alta
var ultimo_resultado: String = ""
var tempo_partida: float = 0.0
var tropas_invocadas: int = 0
var bases_jogador: int = 1
var bases_inimigo: int = 1

func _ready() -> void:
	_definir_acoes()
	_carregar_config()
	aplicar_volume()
	aplicar_qualidade()

func _definir_acoes() -> void:
	_adicionar_acao("mover_cima", [KEY_W, KEY_UP])
	_adicionar_acao("mover_baixo", [KEY_S, KEY_DOWN])
	_adicionar_acao("mover_esquerda", [KEY_A, KEY_LEFT])
	_adicionar_acao("mover_direita", [KEY_D, KEY_RIGHT])
	_adicionar_acao("invocar_1", [KEY_1])
	_adicionar_acao("invocar_2", [KEY_2])
	_adicionar_acao("invocar_3", [KEY_3])
	_adicionar_acao("pausar", [KEY_ESCAPE, KEY_P])

func _adicionar_acao(nome: String, teclas: Array) -> void:
	if not InputMap.has_action(nome):
		InputMap.add_action(nome)
	for tecla in teclas:
		var ev := InputEventKey.new()
		ev.physical_keycode = tecla
		InputMap.action_add_event(nome, ev)

func _carregar_config() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_PATH) != OK:
		return
	volume = float(cfg.get_value("audio", "volume", 0.8))
	qualidade = int(cfg.get_value("video", "qualidade", 1))

func salvar_config() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "volume", volume)
	cfg.set_value("video", "qualidade", qualidade)
	cfg.save(CONFIG_PATH)

func aplicar_volume() -> void:
	if volume <= 0.01:
		AudioServer.set_bus_volume_db(0, -80.0)
	else:
		AudioServer.set_bus_volume_db(0, linear_to_db(volume))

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

func iniciar_partida(novo_modo: String, novo_mapa: String) -> void:
	modo = novo_modo
	mapa = novo_mapa
	energia = ENERGIA_INICIAL
	cooldowns.clear()
	tempo_partida = 0.0
	tropas_invocadas = 0
	bases_jogador = 1
	bases_inimigo = 1
	ultimo_resultado = ""
	estado = Estado.JOGANDO

func tick(delta: float) -> void:
	if estado != Estado.JOGANDO:
		return
	tempo_partida += delta
	var regen := REGEN_BASE + REGEN_POR_BASE * float(maxi(0, bases_jogador - 1))
	adicionar_energia(regen * delta)
	for id in cooldowns.keys():
		cooldowns[id] = maxf(0.0, float(cooldowns[id]) - delta)

func adicionar_energia(qtd: float) -> void:
	energia = clampf(energia + qtd, 0.0, ENERGIA_MAX)
	energia_mudou.emit(energia)

func pode_invocar(id: String) -> bool:
	if estado != Estado.JOGANDO:
		return false
	if not Dados.TROPAS.has(id):
		return false
	if float(cooldowns.get(id, 0.0)) > 0.0:
		return false
	return energia >= float(Dados.TROPAS[id]["custo"])

func invocar(id: String) -> bool:
	if not pode_invocar(id):
		return false
	energia = clampf(energia - float(Dados.TROPAS[id]["custo"]), 0.0, ENERGIA_MAX)
	cooldowns[id] = float(Dados.TROPAS[id]["cooldown"])
	tropas_invocadas += 1
	energia_mudou.emit(energia)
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
	estado = Estado.VITORIA if resultado == "vitoria" else Estado.DERROTA
	partida_terminou.emit(resultado)
