extends Node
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
const REGEN_BASE := 1.2
const REGEN_POR_BASE := 0.6
const CONFIG_PATH := "user://airmech3d_config.cfg"
const BONUS_V2 := 150
const MOEDAS_VITORIA := 100
const MOEDAS_DERROTA := 25
const MOEDAS_POR_NEUTRA := 15

var estado: int = Estado.MENU
var energia: float = ENERGIA_INICIAL
var deck: Array[String] = ["soldado", "tanque", "artilharia"]
var cooldowns: Dictionary = {}
var modo: String = "rapida" # "campanha" | "rapida"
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
var naves_possuidas: Array[String] = ["falcao"]
var nave_equipada: String = "falcao"
var tropas_possuidas: Array[String] = ["soldado", "tanque", "artilharia"]
var skins_possuidas: Array[String] = ["padrao"]
var skin_equipada: String = "padrao"
var bonus_v2_recebido: bool = false
# Resultado da última partida (para a tela de fim).
var neutras_capturadas: int = 0
var moedas_ganhas: int = 0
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
var estatisticas: Dictionary = {"partidas": 0, "vitorias": 0, "derrotas": 0, "melhor_onda": 0, "moedas_totais": 0, "bases_capturadas": 0, "melhor_sequencia": 0, "sequencia_atual": 0}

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
	_adicionar_acao("transformar", [KEY_SPACE])
	_adicionar_acao("poder_missil", [KEY_Q])
	_adicionar_acao("poder_escudo", [KEY_E])
	_adicionar_acao("poder_reparo", [KEY_F])

func _adicionar_acao(nome: String, teclas: Array) -> void:
	if not InputMap.has_action(nome):
		InputMap.add_action(nome)
	for tecla in teclas:
		var ev := InputEventKey.new()
		ev.physical_keycode = tecla
		InputMap.action_add_event(nome, ev)

func _carregar_config() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_PATH) == OK:
		volume = float(cfg.get_value("audio", "volume", 0.8))
		qualidade = int(cfg.get_value("video", "qualidade", 1))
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
		estatisticas = Dictionary(cfg.get_value("estatisticas", "dados", {"partidas": 0, "vitorias": 0, "derrotas": 0, "melhor_onda": 0, "moedas_totais": 0, "bases_capturadas": 0, "melhor_sequencia": 0, "sequencia_atual": 0}))
		for chave in ["partidas", "vitorias", "derrotas", "melhor_onda", "moedas_totais", "bases_capturadas", "melhor_sequencia", "sequencia_atual"]:
			if not estatisticas.has(chave):
				estatisticas[chave] = 0
	_validar_progresso()
	verificar_missoes_dia()
	# Bônus de lançamento da v2: 150 moedas uma única vez, na primeira
	# abertura após a atualização (não inventa moedas de partidas antigas).
	if not bonus_v2_recebido:
		moedas += BONUS_V2
		bonus_v2_recebido = true
		salvar_config()

func _validar_progresso() -> void:
	if mapas_desbloqueados.is_empty() or not mapas_desbloqueados.has("mapa1"):
		mapas_desbloqueados = ["mapa1"]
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

func salvar_config() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "volume", volume)
	cfg.set_value("video", "qualidade", qualidade)
	cfg.set_value("progresso", "moedas", moedas)
	cfg.set_value("progresso", "mapas", mapas_desbloqueados)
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
	cfg.save(CONFIG_PATH)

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
	salvar_config()

## Multiplicadores da dificuldade ativa (spawn, HP e dano da IA).
func dif_spawn_mult() -> float:
	return float(Dados.DIFICULDADES[dificuldade]["spawn_mult"])

func dif_hp_mult() -> float:
	return float(Dados.DIFICULDADES[dificuldade]["hp_mult"])

func dif_dano_mult() -> float:
	return float(Dados.DIFICULDADES[dificuldade]["dano_mult"])

func nome_dificuldade() -> String:
	return String(Dados.DIFICULDADES[dificuldade]["nome"])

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

# --- Loja: compras e equipamentos (só com moedas do jogo) ---

## Zera o progresso para o estado inicial (usado pelo teste v2).
func redefinir_progresso() -> void:
	moedas = 0
	bonus_v2_recebido = false
	mapas_desbloqueados = ["mapa1"]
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
	estatisticas = {"partidas": 0, "vitorias": 0, "derrotas": 0, "melhor_onda": 0, "moedas_totais": 0, "bases_capturadas": 0, "melhor_sequencia": 0, "sequencia_atual": 0}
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

# --- Partida ---

func iniciar_partida(novo_modo: String, novo_mapa_id: String, infinito: bool = false) -> void:
	modo = novo_modo
	mapa_id = novo_mapa_id
	mapa = String(Dados.MAPAS[mapa_id]["nome"]) if Dados.MAPAS.has(mapa_id) else "Planície"
	energia = ENERGIA_INICIAL
	cooldowns.clear()
	tempo_partida = 0.0
	tropas_invocadas = 0
	bases_jogador = 1
	bases_inimigo = 1
	ultimo_resultado = ""
	neutras_capturadas = 0
	moedas_ganhas = 0
	desbloqueou_mapa = ""
	missoes_cumpridas_partida = []
	sobrevivencia_infinita = infinito
	onda_inicial_sobrevivencia = Dados.SOBREVIVENCIA_ONDAS_VITORIA + 1 if infinito else 1
	ondas_sobrevividas = Dados.SOBREVIVENCIA_ONDAS_VITORIA if infinito else 0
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
	var vitoria := resultado == "vitoria"
	if modo == "sobrevivencia":
		# Sobrevivência: +20 por onda sobrevivida; +100 ao vencer a 10ª.
		moedas_ganhas = Dados.MOEDAS_POR_ONDA * ondas_sobrevividas
		if vitoria and ondas_sobrevividas >= Dados.SOBREVIVENCIA_ONDAS_VITORIA:
			moedas_ganhas += Dados.MOEDAS_VITORIA_SOBREVIVENCIA
	else:
		# Recompensa em moedas: vitória 100 / derrota 25 + 15 por base
		# neutra capturada na partida.
		moedas_ganhas = (MOEDAS_VITORIA if vitoria else MOEDAS_DERROTA) + MOEDAS_POR_NEUTRA * neutras_capturadas
	moedas += moedas_ganhas
	# Estatísticas locais (v5): contam toda partida terminada.
	estatisticas["partidas"] = int(estatisticas.get("partidas", 0)) + 1
	if vitoria:
		estatisticas["vitorias"] = int(estatisticas.get("vitorias", 0)) + 1
		estatisticas["sequencia_atual"] = int(estatisticas.get("sequencia_atual", 0)) + 1
		estatisticas["melhor_sequencia"] = maxi(int(estatisticas.get("melhor_sequencia", 0)), int(estatisticas.get("sequencia_atual", 0)))
	else:
		estatisticas["derrotas"] = int(estatisticas.get("derrotas", 0)) + 1
		estatisticas["sequencia_atual"] = 0
	estatisticas["melhor_onda"] = maxi(int(estatisticas.get("melhor_onda", 0)), ondas_sobrevividas)
	estatisticas["moedas_totais"] = int(estatisticas.get("moedas_totais", 0)) + moedas_ganhas
	estatisticas["bases_capturadas"] = int(estatisticas.get("bases_capturadas", 0)) + neutras_capturadas
	# Missões diárias: vitória conta em qualquer modo; neutras contam
	# o melhor de uma só partida; onda conta a maior onda da partida.
	if vitoria:
		_progredir_missao("vencer_batalha", 1)
	_progredir_missao("capturar_neutras", neutras_capturadas)
	if modo == "sobrevivencia":
		_progredir_missao("onda5", ondas_sobrevividas)
	# Desbloqueio sequencial da campanha.
	desbloqueou_mapa = ""
	if vitoria and modo == "campanha" and Dados.MAPAS.has(mapa_id):
		var proximo: String = String(Dados.MAPAS[mapa_id]["proximo"])
		if proximo != "" and not mapas_desbloqueados.has(proximo):
			mapas_desbloqueados.append(proximo)
			desbloqueou_mapa = proximo
	salvar_config()
	moedas_mudaram.emit(moedas)
	estado = Estado.VITORIA if vitoria else Estado.DERROTA
	partida_terminou.emit(resultado)
