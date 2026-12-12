class_name Nave
extends CharacterBody3D
## Nave comandante (v3, vista de lado): voa a altura ajustável acima
## do terreno (A/D movem em X; W/S sobem/descem), ataca
## automaticamente inimigos próximos. ESPAÇO transforma em MECH:
## anda no chão (mais lento), atira e CAPTURA bases ficando parado
## 5 s no raio (a nave NÃO captura). IA: patrulha, ataca, recua com
## HP baixo e transforma para capturar bases neutras.

var dono: int = 0
var hp: float = 120.0
var hp_max: float = 120.0
var velocidade: float = 20.0
var hover: float = 7.0
var alcance: float = 16.0
var dano: float = 10.0
var dano_mult: float = 1.0 # Multiplicador de dano (dificuldade, IA).
var intervalo_ataque: float = 0.8
var e_jogador: bool = false
var jogador_num: int = 1 # 1P ou 2P no cooperativo (v6).
var cor_principal: Color = Color(0.25, 0.55, 1.0) # Cor visível da nave (skin, se jogador).
var modo: String = "nave" # "nave" | "mech"
var area_ataque: float = 0.0 # Arraia (v16): raio do tiro em área.
var congelado_tempo: float = 0.0 # Rainha do Gelo (v16).
var carregando_bandeira: bool = false # Captura a Bandeira (v16).
# Vitrine 3D da loja (v15): modelo só visual girando no painel.
# Sem colisão, sem barra de HP, sem física e sem tomar dano.
var vitrine := false
var vitrine_nave_id := ""
var vitrine_skin_id := ""

const ALTURA_MIN := 2.0
const ALTURA_MAX := 13.0
const TEMPO_TRANSFORMAR := 0.5

var _morto := false
var _cooldown_ataque := 0.0
var _tempo_busca := 0.0
var _alvo: Node3D = null
var _inimigos_perto: Array[Node3D] = []
var _waypoints: Array[Vector3] = []
var _wp_idx := 0
var _visual: Node3D
var _visual_mech: Node3D
var _barra: Dictionary = {}
var _altura_extra := 0.0 # W/S ajustam a altitude de voo (hover + extra).
var _vel_altitude := 0.0 # v20: altitude com aceleração suave.
var _transformando := 0.0 # > 0: animação de transformação em curso.
var _modo_alvo := ""
var _y_inicio_transformacao := 0.0
var _regen := 0.0 # HP/s da nave equipada (Fênix regenera devagar).
var _escudo_passivo := 0.0 # Redução de dano passiva (Sentinela: -10%).
# Poderes especiais (v5): cooldowns por poder e escudo ativo.
var _cd_poderes: Dictionary = {"missil": 0.0, "escudo": 0.0, "reparo": 0.0}
var _escudo_ativo := 0.0 # > 0: invulnerável (bolha visível).
var _escudo_bolha: MeshInstance3D = null
var _tempo_poder := 0.0 # IA: intervalo entre tentativas de usar poder.
# IA de transformação: voa até a base neutra e vira mech para capturar.
var _tempo_decisao := 2.0
var _alvo_captura: Base = null
# IA v19: estado atual (para depuração/teste), recuo com histerese
# (recua com HP baixo, repara na base e só volta recuperada) e
# relógio do último dano (critério do escudo).
var estado_ia: String = "patrulha"
var _recuo_ia := false
var _tempo_desde_dano := 99.0
var _tempo_baque := 0.0 # v22: respiro entre baques de dano (jogador).
var invulneravel_treino := false # Treino (v22): chave do painel.
var nave_id_forcado := "" # Treino (v22): nave testada no painel.
var _quadro_visual := 0
var _tempo_mech := 0.0
# Chefe do Sobrevivência (v5): nave grande que invoca tropas.
# Na v8 há 3 tipos (Destruidor, Rainha da Colmeia, Titã de Aço):
# o tipo define nome, cor, escala, invocação e resistência a míssil.
var e_chefe := false
var chefe_tipo := "destruidor"
var chefe_nome := "Destruidor"
var chefe_cor := Color(0.5, 0.12, 0.65)
var chefe_escala := 2.2
var resistente_missil := false # Titã: o míssil dá metade do dano.
var invocar_intervalo := 20.0
var invocar_qtd := 2
var invocar_tipos: Array[String] = ["soldado", "tanque"]
var _tempo_invocar := 20.0
# Habilidades dos chefes novos (v11): Leviatã solta nuvem de veneno
# (dano contínuo em quem estiver no raio); Núcleo Ômega tem escudo
# regenerativo (absorve dano e volta após X s sem tomar dano).
# Os valores vêm de Dados.CHEFES via batalha._criar_chefe.
var veneno_intervalo := 0.0 # 0 = sem veneno.
var veneno_dps := 5.0
var veneno_duracao := 4.0
var veneno_raio := 10.0
var _tempo_veneno := 6.0
var _nuvens_veneno: Array = [] # [{no: MeshInstance3D, tempo: float}]
var escudo_chefe_max := 0.0 # 0 = sem escudo regenerativo.
var escudo_chefe_atual := 0.0
var escudo_regen_tempo := 8.0
var _tempo_sem_dano := 0.0
var _escudo_chefe_bolha: MeshInstance3D = null
var _tentaculos: Array = [] # Leviatã: raízes dos tentáculos (balanço).
# Chefes novos (v16): rastro de fogo da Serpente e onda de gelo
# da Rainha do Gelo. Valores vêm de Dados.CHEFES.
var fogo_duracao := 0.0
var fogo_dps := 8.0
var fogo_raio := 2.4
var _tempo_fogo := 0.0
var _rastros_fogo: Array = [] # [{no, tempo}]
var _ultima_pos_fogo := Vector3(9999, 0, 9999)
var gelo_intervalo := 0.0
var gelo_duracao := 2.0
var gelo_raio := 12.0
var _tempo_gelo := 3.0
var _segmentos_serpente: Array = []
var _cristais_gelo: Array = []
# Skin animada (v11): Neon pulsa ciano/magenta, Camuflagem alterna
# verdes devagar, Galáxia é roxo escuro com estrelas cintilantes.
var _skin_efeito := ""
var _mat_skin: StandardMaterial3D = null
var _tempo_skin := 0.0
var _estrelas: Array = [] # Galáxia: [{no, fase}]
var _cristais_skin: Array = [] # Gelo (v17): [{mat, fase}]
var _chamas_skin: GPUParticles3D = null # Fogo (v17).
# Detalhes visuais v13: luzes de navegação, chamas do motor, rastro,
# fumaça de HP baixo e recuo visual do tiro (sem mudar regra nenhuma).
var _mat_luz_esq: StandardMaterial3D = null
var _mat_luz_dir: StandardMaterial3D = null
var _mat_luz_cauda: StandardMaterial3D = null
var _chamas_motor: Array[MeshInstance3D] = []
var _rastro_motor: GPUParticles3D = null
var _fumaca_hp: GPUParticles3D = null
var _cano_mech: MeshInstance3D = null
var _tempo_visual := 0.0
var _recuo_visual := 0.0
# Animações v14: inclinação da nave, passo do mech, pulso do chefe,
# painéis da transformação e faróis para a noite (só visual).
var _pernas_mech: Array[Node3D] = []
var _bracos_mech: Array[Node3D] = []
var _paineis_transformacao: Node3D = null
var _pivos_paineis: Array[Node3D] = []
var _farol_nave: SpotLight3D = null
var _farol_mech: SpotLight3D = null
var _cones_farol: Array[MeshInstance3D] = []
var _mat_cone_farol: StandardMaterial3D = null
var _fator_noite := 0.0
var _vel_anterior := Vector3.ZERO
var _y_anterior := 0.0
var _yaw_anterior := 0.0
var _roll_visual := 0.0
var _pitch_visual := 0.0
var _fase_passo := 0.0
var _escala_visual_base := Vector3.ONE
var _escala_mech_base := Vector3.ONE

func _ready() -> void:
	if vitrine:
		# Vitrine da loja (v15): só o visual da nave/skin escolhida.
		e_jogador = true
		_construir_visual()
		if _rastro_motor != null:
			_rastro_motor.emitting = false
		if _fumaca_hp != null:
			_fumaca_hp.emitting = false
		set_meta("vitrine", true)
		set_meta("vitrine_nave_id", _nave_id())
		set_meta("vitrine_skin_id", _skin_id())
		return
	# A nave do jogador usa os atributos da nave equipada na loja.
	# No cooperativo (v6), o jogador 2 usa a segunda nave possuída.
	if e_jogador and Dados.NAVES.has(_nave_id()):
		var nd: Dictionary = Dados.NAVES[_nave_id()]
		velocidade = 20.0 * float(nd["vel_mult"])
		hp_max = 120.0 * float(nd["hp_mult"])
		dano = 10.0 * float(nd["dano_mult"])
		intervalo_ataque = 0.8 * float(nd["int_mult"])
		_regen = float(nd.get("regen", 0.0))
		_escudo_passivo = float(nd.get("escudo_passivo", 0.0))
		area_ataque = float(nd.get("area_ataque", 0.0))
		# Melhorias permanentes (v6): Blindagem +15% HP/nível,
		# Canhões +12% dano/nível (valem para as duas naves).
		hp_max *= 1.0 + float(Dados.MELHORIAS["blindagem"]["bonus"]) * float(Jogo.nivel_melhoria("blindagem"))
		dano *= 1.0 + float(Dados.MELHORIAS["canhoes"]["bonus"]) * float(Jogo.nivel_melhoria("canhoes"))
		hp = hp_max
	collision_layer = 1 << dono
	collision_mask = 0
	floor_snap_length = 0.0
	add_to_group("unidades")
	# Corpo físico da nave (só para ser DETECTADA: mask 0, então não
	# colide com nada e o movimento não muda). Sem forma, o corpo não
	# existe para a física e nenhuma Area3D de visão o enxergava — a
	# nave nunca era alvo de tropas nem de poderes (bug desde a v1).
	var corpo := CollisionShape3D.new()
	var esf_corpo := SphereShape3D.new()
	esf_corpo.radius = 1.6 * chefe_escala if e_chefe else 1.6
	corpo.shape = esf_corpo
	add_child(corpo)
	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 7
	area.monitoring = true
	area.monitorable = false
	var forma := CollisionShape3D.new()
	var esfera := SphereShape3D.new()
	esfera.radius = alcance
	forma.shape = esfera
	area.add_child(forma)
	area.body_entered.connect(_ao_entrar)
	area.body_exited.connect(_ao_sair)
	add_child(area)
	_construir_visual()
	# Chefe: barra de HP maior e mais alta (o topo da tela também
	# mostra a barra grande do Destruidor, via HUD).
	_barra = Efeitos.criar_barra_hp(self, 5.5 if e_chefe else 3.2, 6.0 if e_chefe else 2.6)
	global_position.y = Terreno.altura(global_position.x, global_position.z) + hover

func esta_morto() -> bool:
	return _morto

## Nave que esta unidade usa: a equipada (P1) ou a segunda
## possuída (P2 no cooperativo, v6).
func _nave_id() -> String:
	if vitrine and Dados.NAVES.has(vitrine_nave_id):
		return vitrine_nave_id
	if nave_id_forcado != "" and Dados.NAVES.has(nave_id_forcado):
		return nave_id_forcado
	if jogador_num == 2:
		return Jogo.nave_p2_id()
	return Jogo.nave_equipada

## Skin visível: a da vitrine (v15) ou a equipada do jogador.
func _skin_id() -> String:
	if vitrine and Dados.SKINS.has(vitrine_skin_id):
		return vitrine_skin_id
	return Jogo.skin_equipada

## Animação da vitrine (v15): luzes, chamas e skin animada, sem
## física nem movimento — quem gira é o pivô da loja.
func atualizar_vitrine(delta: float) -> void:
	if not vitrine:
		return
	_atualizar_visual(delta)
	_atualizar_skin(delta)

func e_mech() -> bool:
	return modo == "mech"

## Aponta o visual (nave e mech) para +X (sinal > 0) ou -X
## (sinal < 0) na hora, sem girar devagar (v22): usado ao nascer
## e ao renascer, para já entrar olhando para o inimigo.
func apontar_para_x(sinal: float) -> void:
	var yaw := -PI * 0.5 if sinal >= 0.0 else PI * 0.5
	if _visual != null:
		_visual.rotation.y = yaw
	if _visual_mech != null:
		_visual_mech.rotation.y = yaw
	_yaw_anterior = yaw

## Congelamento da Rainha do Gelo (v16): para movimento e ataque
## pelo tempo dado e mostra um bloco de gelo translúcido.
func congelar(tempo: float) -> void:
	if _morto or vitrine:
		return
	congelado_tempo = maxf(congelado_tempo, tempo)
	if get_node_or_null("BlocoGeloV16") == null:
		var bloco := MeshInstance3D.new()
		bloco.name = "BlocoGeloV16"
		var caixa := BoxMesh.new()
		caixa.size = Vector3(2.6, 3.2, 2.6)
		bloco.mesh = caixa
		bloco.position.y = 1.45
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.55, 0.85, 1.0, 0.42)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.emission_enabled = true
		mat.emission = Color(0.35, 0.7, 1.0)
		mat.emission_energy_multiplier = 0.9
		bloco.material_override = mat
		bloco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bloco)

func definir_patrulha(pontos: Array[Vector3]) -> void:
	_waypoints = pontos
	_wp_idx = 0

## Inicia a transformação nave <-> mech (0,5 s). Ignora se já está
## transformando ou se a unidade morreu.
func alternar_modo() -> void:
	if _morto or _transformando > 0.0:
		return
	_modo_alvo = "mech" if modo == "nave" else "nave"
	_transformando = TEMPO_TRANSFORMAR
	_y_inicio_transformacao = global_position.y
	Sons.tocar("transformar")
	# v20: anel de energia expandindo marca a transformação.
	if get_parent() != null:
		Efeitos.anel_energia(get_parent(), global_position + Vector3(0, 1.2, 0), cor_principal)

## --- Poderes especiais (v5) ---

func cd_poder(id: String) -> float:
	return float(_cd_poderes.get(id, 0.0))

func poder_pronto(id: String) -> bool:
	return cd_poder(id) <= 0.0

## Usa um poder (Q/E/F). O jogador paga energia; a IA não paga,
## só respeita o cooldown. Devolve false se não deu para usar
## (cooldown, sem energia ou sem alvo para o míssil).
func usar_poder(id: String, e_do_jogador: bool) -> bool:
	if _morto or not Dados.PODERES.has(id):
		return false
	if cd_poder(id) > 0.0:
		return false
	if id == "missil" and _alvo_mais_proximo(40.0) == null:
		return false
	# Treino (v8): poderes sem custo de energia nem cooldown.
	var treino := Jogo.modo == "treino"
	if e_do_jogador and not treino:
		var custo := float(Dados.PODERES[id]["energia"])
		# Versus (v7): o P2 paga com a própria energia.
		if Jogo.versus and jogador_num == 2:
			if Jogo.energia_p2 < custo:
				return false
			Jogo.energia_p2 = clampf(Jogo.energia_p2 - custo, 0.0, Jogo.energia_max())
		else:
			if Jogo.energia < custo:
				return false
			Jogo.adicionar_energia(-custo)
	if not treino:
		_cd_poderes[id] = float(Dados.PODERES[id]["cd"])
	match id:
		"missil":
			_poder_missil()
		"escudo":
			_poder_escudo()
		"reparo":
			_poder_reparo()
	return true

## Inimigo mais próximo num raio (para o míssil teleguiado).
func _alvo_mais_proximo(raio: float) -> Node3D:
	# v19: o míssil prefere alvo valioso (médico, artilharia,
	# cerco...) e quem está quase morrendo, não só o mais perto.
	var melhor: Node3D = null
	var melhor_pontos := raio
	for inimigo in _inimigos_perto:
		if inimigo == null or not is_instance_valid(inimigo):
			continue
		if inimigo.has_method("esta_morto") and inimigo.esta_morto():
			continue
		if int(inimigo.get("dono")) == dono:
			continue
		var d := global_position.distance_to(inimigo.global_position)
		if d > raio:
			continue
		var pontos := d - _valor_alvo(inimigo)
		if pontos < melhor_pontos:
			melhor_pontos = pontos
			melhor = inimigo
	return melhor

## Quanto vale focar este alvo (v19): suporte e artilharia valem
## mais; alvo quase morto vale o golpe de misericórdia.
func _valor_alvo(inimigo: Node3D) -> float:
	var valor := 0.0
	if inimigo is Tropa:
		match (inimigo as Tropa).tipo:
			"medico":
				valor = 16.0
			"engenheiro", "artilharia", "cerco", "lanca_misseis", "bombardeiro":
				valor = 12.0
			"atirador", "atirador_elite", "fogueteiro", "lanca_granadas":
				valor = 8.0
	elif inimigo is Nave and (inimigo as Nave).e_chefe:
		valor = 6.0
	if "hp" in inimigo and "hp_max" in inimigo and float(inimigo.get("hp_max")) > 0.0:
		valor += (1.0 - clampf(float(inimigo.get("hp")) / float(inimigo.get("hp_max")), 0.0, 1.0)) * 10.0
	return valor

func _poder_missil() -> void:
	var alvo := _alvo_mais_proximo(40.0)
	if alvo == null:
		return
	var p := Projetil.new()
	p.alvo = alvo
	p.dano = float(Dados.PODERES["missil"]["dano"])
	p.velocidade = 42.0
	p.cor = Color(1.0, 0.4, 0.1)
	p.raio = 0.5
	p.rastro = true
	p.e_missil = true # Titã de Aço resiste ao míssil (v8).
	p.fonte = self
	get_parent().add_child(p)
	p.global_position = global_position + Vector3(0, 0.5, 0)
	Efeitos.impacto(get_parent(), global_position, Color(1.0, 0.5, 0.1))
	Sons.tocar("missil")

func _poder_escudo() -> void:
	_escudo_ativo = float(Dados.PODERES["escudo"]["duracao"])
	_mostrar_bolha_escudo()
	Sons.tocar("escudo")

## Escudo temporário sem custo (v22): proteção ao renascer, para
## não morrer de novo no mesmo segundo em que volta à base.
func ativar_escudo_temporario(tempo: float) -> void:
	_escudo_ativo = maxf(_escudo_ativo, tempo)
	_mostrar_bolha_escudo()

func _mostrar_bolha_escudo() -> void:
	if _escudo_bolha == null or not is_instance_valid(_escudo_bolha):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.4, 0.8, 1.0, 0.28)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.emission_enabled = true
		mat.emission = Color(0.3, 0.7, 1.0)
		mat.emission_energy_multiplier = 1.0
		_escudo_bolha = MeshInstance3D.new()
		var esf := SphereMesh.new()
		esf.radius = 3.4
		esf.height = 6.8
		_escudo_bolha.mesh = esf
		_escudo_bolha.material_override = mat
		add_child(_escudo_bolha)
	_escudo_bolha.visible = true

func _poder_reparo() -> void:
	hp = minf(hp_max, hp + float(Dados.PODERES["reparo"]["cura"]))
	Efeitos.atualizar_barra_hp(_barra, hp / hp_max)
	Efeitos.explosao(get_parent(), global_position + Vector3(0, 1.5, 0), Color(0.2, 0.9, 0.35))
	Sons.tocar("reparo")

## IA usa poderes (v19, com critério; nunca no Fácil — vale a
## dificuldade EFETIVA, então a rodada Fácil do torneio não usa):
## reparo com HP baixo ou em recuo, escudo sob fogo de verdade
## (dano recente ou 2+ inimigos perto) e míssil em alvo valioso.
func _usar_poder_ia() -> void:
	if Jogo.dificuldade_efetiva() == "facil":
		return
	var fracao := hp / maxf(1.0, hp_max)
	if poder_pronto("reparo") and (fracao < 0.45 or (_recuo_ia and fracao < 0.72)):
		usar_poder("reparo", false)
		return
	if poder_pronto("escudo") and fracao < 0.78 and (_tempo_desde_dano < 1.2 or _inimigos_perto.size() >= 2):
		usar_poder("escudo", false)
		return
	if poder_pronto("missil"):
		var alvo_missil := _alvo_mais_proximo(40.0)
		if alvo_missil != null and (_valor_alvo(alvo_missil) >= 8.0 or fracao > 0.55):
			usar_poder("missil", false)

func _ao_entrar(corpo: Node3D) -> void:
	if corpo == self:
		return
	if not corpo.has_method("sofrer_dano"):
		return
	if int(corpo.get("dono")) == dono:
		return
	if not _inimigos_perto.has(corpo):
		_inimigos_perto.append(corpo)

func _ao_sair(corpo: Node3D) -> void:
	_inimigos_perto.erase(corpo)

func _construir_visual() -> void:
	_visual = Node3D.new()
	add_child(_visual)
	# Nave do jogador: cor da skin equipada; jogador 2 (v6): verde,
	# para distinguir do P1. Inimigo: vermelho. Chefe: cor do tipo.
	if dono == 0 and jogador_num == 2 and not vitrine:
		cor_principal = Color(0.2, 0.85, 0.4)
	elif (vitrine or dono == 0) and Dados.SKINS.has(_skin_id()):
		cor_principal = Color(Dados.SKINS[_skin_id()]["cor"])
	elif e_chefe:
		cor_principal = chefe_cor
	else:
		cor_principal = Dados.CORES_DONO[dono]
	var cor: Color = cor_principal
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.roughness = 0.5
	# Skin animada (v11): só a nave do Jogador 1 anima (o P2 é verde
	# fixo e o inimigo é vermelho). O material fica guardado para o
	# _physics_process pulsar a cor/emissão.
	if (vitrine or (dono == 0 and jogador_num == 1)) and Dados.SKINS.has(_skin_id()):
		_skin_efeito = String(Dados.SKINS[_skin_id()].get("efeito", ""))
		if _skin_efeito != "":
			_mat_skin = mat
			if _skin_efeito in ["neon", "galaxia", "fogo", "gelo", "arco_iris"]:
				mat.emission_enabled = true
				mat.emission = cor
				mat.emission_energy_multiplier = 0.8
	var mat_escuro := StandardMaterial3D.new()
	mat_escuro.albedo_color = Color(0.15, 0.15, 0.18)
	mat_escuro.roughness = 0.6
	var mat_brilho := StandardMaterial3D.new()
	mat_brilho.albedo_color = Color(1.0, 0.8, 0.3)
	mat_brilho.emission_enabled = true
	mat_brilho.emission = Color(1.0, 0.6, 0.15)
	mat_brilho.emission_energy_multiplier = 2.0
	# Formato varia um pouco com a nave equipada (jogador). No versus
	# (v7), o P2 também usa a forma da nave dele (dono 1, mas jogador).
	var corpo := Vector3(1.2, 0.5, 3.4)
	var asa := Vector3(4.4, 0.16, 1.3)
	if e_jogador:
		match _nave_id():
			"trovao":
				corpo = Vector3(1.0, 0.4, 4.0)
				asa = Vector3(3.6, 0.14, 1.0)
			"tita":
				corpo = Vector3(1.8, 0.6, 3.2)
				asa = Vector3(5.2, 0.2, 1.5)
			"vespa":
				corpo = Vector3(0.9, 0.4, 2.6)
				asa = Vector3(3.2, 0.12, 0.9)
			"colosso":
				corpo = Vector3(2.4, 0.8, 3.6)
				asa = Vector3(6.0, 0.24, 1.8)
			"fenix":
				corpo = Vector3(1.3, 0.5, 3.6)
				asa = Vector3(4.8, 0.16, 1.2)
			"sentinela":
				corpo = Vector3(1.7, 0.7, 3.4)
				asa = Vector3(5.4, 0.22, 1.6)
			"relampago", "libelula":
				corpo = Vector3(0.85, 0.38, 3.9)
				asa = Vector3(3.5, 0.12, 0.95)
			"fortaleza", "mamute":
				corpo = Vector3(2.25, 0.82, 3.7)
				asa = Vector3(6.1, 0.26, 1.85)
			"condor":
				corpo = Vector3(1.45, 0.58, 3.8)
				asa = Vector3(6.8, 0.18, 1.45)
			"arraia":
				corpo = Vector3(2.0, 0.34, 3.1)
				asa = Vector3(7.4, 0.14, 2.25)
	_adicionar_caixa(_visual, corpo, Vector3(0, 0, 0), mat)
	_adicionar_caixa(_visual, asa, Vector3(0, 0, 0.2), mat)
	_adicionar_caixa(_visual, Vector3(1.8, 0.16, 0.9), Vector3(0, 0.1, 1.5), mat_escuro)
	var cabine := MeshInstance3D.new()
	var esf := SphereMesh.new()
	esf.radius = 0.5
	esf.height = 1.0
	cabine.mesh = esf
	cabine.scale = Vector3(0.9, 0.6, 1.4)
	cabine.position = Vector3(0, 0.35, -0.4)
	cabine.material_override = mat_escuro
	_visual.add_child(cabine)
	for lado in [-0.8, 0.8]:
		var motor := MeshInstance3D.new()
		var esf2 := SphereMesh.new()
		esf2.radius = 0.28
		esf2.height = 0.56
		motor.mesh = esf2
		motor.position = Vector3(lado, 0, 1.7)
		motor.material_override = mat_brilho
		_visual.add_child(motor)
	_adicionar_detalhes_nave(mat, mat_escuro, mat_brilho, corpo, asa)
	# Sentinela: anel de escudo passivo ao redor da nave.
	if e_jogador and _nave_id() == "sentinela":
		var mat_anel := StandardMaterial3D.new()
		mat_anel.albedo_color = Color(0.4, 0.8, 1.0, 0.6)
		mat_anel.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat_anel.emission_enabled = true
		mat_anel.emission = Color(0.3, 0.7, 1.0)
		mat_anel.emission_energy_multiplier = 0.8
		var anel := MeshInstance3D.new()
		var toro := TorusMesh.new()
		toro.inner_radius = 2.4
		toro.outer_radius = 2.7
		anel.mesh = toro
		anel.rotation.x = PI * 0.5
		anel.material_override = mat_anel
		_visual.add_child(anel)
	# Chefe: nave maior (escala do tipo), com detalhes laranja emissivos.
	if e_chefe:
		var mat_laranja := StandardMaterial3D.new()
		mat_laranja.albedo_color = Color(1.0, 0.45, 0.1)
		mat_laranja.emission_enabled = true
		mat_laranja.emission = Color(1.0, 0.4, 0.08)
		mat_laranja.emission_energy_multiplier = 1.8
		for lado in [-1.9, 1.9]:
			_adicionar_caixa(_visual, Vector3(0.35, 0.25, 1.2), Vector3(lado, 0, 0.2), mat_laranja)
		_visual.scale = Vector3(chefe_escala, chefe_escala, chefe_escala)
		# (O mech do chefe é escalado junto quando for construído abaixo;
		# aqui _visual_mech ainda não existe — escalar agora daria Nil.)
	# Fênix: pontas das asas com brasa laranja (tons de fogo).
	if e_jogador and _nave_id() == "fenix":
		var mat_fogo := StandardMaterial3D.new()
		mat_fogo.albedo_color = Color(1.0, 0.45, 0.1)
		mat_fogo.emission_enabled = true
		mat_fogo.emission = Color(1.0, 0.4, 0.08)
		mat_fogo.emission_energy_multiplier = 1.8
		for lado in [-2.3, 2.3]:
			_adicionar_caixa(_visual, Vector3(0.3, 0.2, 1.0), Vector3(lado, 0, 0.2), mat_fogo)
	# Condor e Arraia (v16): silhuetas próprias na loja/vitrine e
	# na batalha — Condor com pontas de asa levantadas e cauda em
	# leque; Arraia achatada, com cauda longa e olhos no topo.
	if e_jogador and _nave_id() == "condor":
		for lado in [-1.0, 1.0]:
			var ponta := _adicionar_caixa(_visual, Vector3(1.25, 0.14, 0.95), Vector3(lado * 3.65, 0.28, 0.28), mat, "PontaAsaCondorV16", Vector3(0, 0, -lado * 0.38))
			ponta.set_meta("nave_v16", "condor")
		for i in range(5):
			var pena := _adicionar_caixa(_visual, Vector3(0.34, 0.10, 1.05), Vector3(-0.72 + 0.36 * float(i), 0.08, 2.05), mat_escuro, "CaudaCondorV16", Vector3(0, -0.45 + 0.225 * float(i), 0))
			pena.set_meta("nave_v16", "condor")
	if e_jogador and _nave_id() == "arraia":
		for lado in [-1.0, 1.0]:
			var barbatana := _adicionar_caixa(_visual, Vector3(2.2, 0.12, 1.65), Vector3(lado * 3.35, -0.02, 0.48), mat, "BarbatanaArraiaV16", Vector3(0, lado * 0.22, -lado * 0.10))
			barbatana.set_meta("nave_v16", "arraia")
			_esfera_visual(_visual, "OlhoArraiaV16", 0.17, Vector3(lado * 0.52, 0.34, -1.05), mat_brilho)
		var cauda := _cilindro_visual(_visual, "CaudaArraiaV16", 0.035, 0.11, 3.4, Vector3(0, -0.02, 3.05), mat_escuro, Vector3(PI * 0.5, 0, 0))
		cauda.set_meta("nave_v16", "arraia")
	# Leviatã do Pântano (v11): tentáculos verde-pântano pendurados
	# dos lados (cadeias de esferas que balançam) + barbatana dorsal.
	if e_chefe and chefe_tipo == "leviata":
		var mat_tent := StandardMaterial3D.new()
		mat_tent.albedo_color = Color(0.1, 0.42, 0.2)
		mat_tent.roughness = 0.7
		var mat_tent_claro := StandardMaterial3D.new()
		mat_tent_claro.albedo_color = Color(0.35, 0.75, 0.35)
		mat_tent_claro.emission_enabled = true
		mat_tent_claro.emission = Color(0.2, 0.55, 0.2)
		mat_tent_claro.emission_energy_multiplier = 0.7
		for lado in [-1.0, 1.0]:
			for t in range(3):
				var raiz := Node3D.new()
				raiz.position = Vector3(lado * (1.6 + 0.35 * float(t)), -0.1, -0.9 + 0.9 * float(t))
				_visual.add_child(raiz)
				_tentaculos.append(raiz)
				for s in range(4):
					var seg := MeshInstance3D.new()
					var esf_t := SphereMesh.new()
					var r := 0.34 - 0.06 * float(s)
					esf_t.radius = r
					esf_t.height = r * 2.0
					seg.mesh = esf_t
					seg.position = Vector3(lado * 0.22 * float(s), -0.42 * float(s + 1), 0)
					seg.material_override = mat_tent_claro if s == 3 else mat_tent
					raiz.add_child(seg)
		_adicionar_caixa(_visual, Vector3(0.18, 0.9, 1.6), Vector3(0, 0.65, 0.3), mat_tent)
	# Serpente de Lava (v16): corpo segmentado laranja/vermelho
	# atrás da cabeça, com espinhos de brasa; ondula no _physics.
	if e_chefe and chefe_tipo == "serpente":
		var mat_lava := StandardMaterial3D.new()
		mat_lava.albedo_color = Color(1.0, 0.38, 0.05)
		mat_lava.emission_enabled = true
		mat_lava.emission = Color(1.0, 0.30, 0.03)
		mat_lava.emission_energy_multiplier = 1.9
		var mat_rocha := StandardMaterial3D.new()
		mat_rocha.albedo_color = Color(0.28, 0.10, 0.08)
		mat_rocha.roughness = 0.85
		for i in range(9):
			var seg := Node3D.new()
			seg.name = "SegmentoSerpenteV16_%d" % i
			seg.position = Vector3(0, -0.05 * float(i), 1.15 + 0.78 * float(i))
			_visual.add_child(seg)
			_segmentos_serpente.append(seg)
			var raio_seg := 0.92 - 0.065 * float(i)
			var corpo_seg := MeshInstance3D.new()
			var esf_seg := SphereMesh.new()
			esf_seg.radius = raio_seg
			esf_seg.height = raio_seg * 2.0
			corpo_seg.mesh = esf_seg
			corpo_seg.scale = Vector3(1.0, 0.82, 1.12)
			corpo_seg.material_override = mat_lava if i % 2 == 0 else mat_rocha
			seg.add_child(corpo_seg)
			var espinho := MeshInstance3D.new()
			var cone_esp := CylinderMesh.new()
			cone_esp.top_radius = 0.02
			cone_esp.bottom_radius = 0.20
			cone_esp.height = 0.72
			espinho.mesh = cone_esp
			espinho.position.y = raio_seg * 0.82
			espinho.material_override = mat_lava
			seg.add_child(espinho)
		for lado in [-1.0, 1.0]:
			_esfera_visual(_visual, "OlhoSerpenteV16", 0.20, Vector3(lado * 0.55, 0.38, -1.55), mat_lava)
		_adicionar_caixa(_visual, Vector3(0.16, 0.08, 0.95), Vector3(0, -0.08, -2.05), mat_lava, "LinguaSerpenteV16")
	# Rainha do Gelo (v16): coroa de cristais, asas de gelo e núcleo
	# azul cristalino; os cristais pulsam devagar.
	if e_chefe and chefe_tipo == "rainha_gelo":
		var mat_gelo := StandardMaterial3D.new()
		mat_gelo.albedo_color = Color(0.55, 0.86, 1.0, 0.82)
		mat_gelo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat_gelo.emission_enabled = true
		mat_gelo.emission = Color(0.30, 0.68, 1.0)
		mat_gelo.emission_energy_multiplier = 1.35
		var mat_gelo_escuro := StandardMaterial3D.new()
		mat_gelo_escuro.albedo_color = Color(0.12, 0.38, 0.78)
		mat_gelo_escuro.emission_enabled = true
		mat_gelo_escuro.emission = Color(0.10, 0.42, 0.95)
		mat_gelo_escuro.emission_energy_multiplier = 1.0
		for i in range(7):
			var ang := -1.05 + 0.35 * float(i)
			var cristal := MeshInstance3D.new()
			cristal.name = "CoroaGeloV16_%d" % i
			var prisma := PrismMesh.new()
			prisma.size = Vector3(0.34, 1.15 + 0.42 * (1.0 - absf(float(i) - 3.0) / 3.0), 0.34)
			cristal.mesh = prisma
			cristal.position = Vector3(sin(ang) * 1.05, 1.05 + 0.18 * cos(ang), -0.35 + cos(ang) * 0.22)
			cristal.rotation.z = -ang * 0.55
			cristal.material_override = mat_gelo
			_visual.add_child(cristal)
			_cristais_gelo.append(cristal)
		for lado in [-1.0, 1.0]:
			for i in range(3):
				var asa_gelo := _adicionar_caixa(_visual, Vector3(1.65 - 0.28 * float(i), 0.10, 0.72), Vector3(lado * (2.15 + 0.42 * float(i)), 0.42 + 0.24 * float(i), 0.35 + 0.34 * float(i)), mat_gelo, "AsaGeloV16", Vector3(0, lado * 0.28, -lado * (0.22 + 0.10 * float(i))))
				_cristais_gelo.append(asa_gelo)
		_esfera_visual(_visual, "NucleoGeloV16", 0.72, Vector3(0, 0.42, -0.25), mat_gelo_escuro, Vector3(1.0, 1.15, 1.0))
	# Núcleo Ômega (v11): esfera de energia roxa emissiva no centro,
	# anel ao redor e a bolha do escudo regenerativo (some quando o
	# escudo quebra, volta quando regenera).
	if e_chefe and chefe_tipo == "omega":
		var mat_nucleo := StandardMaterial3D.new()
		mat_nucleo.albedo_color = Color(0.65, 0.3, 1.0)
		mat_nucleo.emission_enabled = true
		mat_nucleo.emission = Color(0.55, 0.2, 0.95)
		mat_nucleo.emission_energy_multiplier = 2.2
		var nucleo := MeshInstance3D.new()
		var esf_n := SphereMesh.new()
		esf_n.radius = 1.05
		esf_n.height = 2.1
		nucleo.mesh = esf_n
		nucleo.position = Vector3(0, 0.35, -0.2)
		nucleo.material_override = mat_nucleo
		_visual.add_child(nucleo)
		var mat_anel_o := StandardMaterial3D.new()
		mat_anel_o.albedo_color = Color(0.8, 0.5, 1.0, 0.85)
		mat_anel_o.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat_anel_o.emission_enabled = true
		mat_anel_o.emission = Color(0.6, 0.3, 1.0)
		mat_anel_o.emission_energy_multiplier = 1.2
		var anel_o := MeshInstance3D.new()
		var toro_o := TorusMesh.new()
		toro_o.inner_radius = 2.5
		toro_o.outer_radius = 2.75
		anel_o.mesh = toro_o
		anel_o.rotation.x = PI * 0.5
		anel_o.material_override = mat_anel_o
		_visual.add_child(anel_o)
		var mat_bolha := StandardMaterial3D.new()
		mat_bolha.albedo_color = Color(0.65, 0.35, 1.0, 0.22)
		mat_bolha.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat_bolha.emission_enabled = true
		mat_bolha.emission = Color(0.55, 0.25, 0.95)
		mat_bolha.emission_energy_multiplier = 0.6
		_escudo_chefe_bolha = MeshInstance3D.new()
		var esf_bolha := SphereMesh.new()
		esf_bolha.radius = 3.1
		esf_bolha.height = 6.2
		_escudo_chefe_bolha.mesh = esf_bolha
		_escudo_chefe_bolha.material_override = mat_bolha
		_visual.add_child(_escudo_chefe_bolha)
	# Skin Galáxia (v11): pontinhos cintilantes (estrelas) nas asas
	# e no corpo — cada um pulsa com a própria fase.
	if _skin_efeito == "galaxia":
		var rng := RandomNumberGenerator.new()
		rng.seed = 11011
		for i in range(16):
			var mat_estrela := StandardMaterial3D.new()
			mat_estrela.albedo_color = Color(1.0, 0.95, 0.8)
			mat_estrela.emission_enabled = true
			mat_estrela.emission = Color(1.0, 0.9, 0.7)
			mat_estrela.emission_energy_multiplier = 1.5
			var estrela := MeshInstance3D.new()
			var esf_e := SphereMesh.new()
			esf_e.radius = 0.09
			esf_e.height = 0.18
			estrela.mesh = esf_e
			estrela.position = Vector3(rng.randf_range(-2.1, 2.1), 0.32, rng.randf_range(-1.4, 1.6))
			estrela.material_override = mat_estrela
			_visual.add_child(estrela)
			_estrelas.append({"mat": mat_estrela, "fase": rng.randf_range(0.0, TAU)})
	# Skin Fogo (v17): chamas subindo pela nave (partículas por
	# código, laranja/vermelho) + brilho quente pulsante.
	if _skin_efeito == "fogo":
		_chamas_skin = GPUParticles3D.new()
		_chamas_skin.name = "ChamasSkinFogoV17"
		_chamas_skin.amount = 42
		_chamas_skin.lifetime = 0.75
		_chamas_skin.preprocess = 0.75
		_chamas_skin.local_coords = false
		var mat_p := ParticleProcessMaterial.new()
		mat_p.direction = Vector3(0, 1, 0.25)
		mat_p.spread = 24.0
		mat_p.initial_velocity_min = 1.6
		mat_p.initial_velocity_max = 3.2
		mat_p.gravity = Vector3(0, 2.2, 0)
		mat_p.scale_min = 0.22
		mat_p.scale_max = 0.5
		mat_p.color = Color(1.0, 0.45, 0.08, 0.85)
		mat_p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		mat_p.emission_box_extents = Vector3(1.9, 0.25, 1.5)
		_chamas_skin.process_material = mat_p
		var mat_chama := StandardMaterial3D.new()
		mat_chama.albedo_color = Color(1.0, 0.45, 0.08, 0.85)
		mat_chama.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat_chama.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat_chama.emission_enabled = true
		mat_chama.emission = Color(1.0, 0.38, 0.05)
		mat_chama.emission_energy_multiplier = 2.2
		var esf_chama := SphereMesh.new()
		esf_chama.radius = 0.5
		esf_chama.height = 1.0
		esf_chama.radial_segments = 8
		esf_chama.rings = 4
		esf_chama.material = mat_chama
		_chamas_skin.draw_pass_1 = esf_chama
		_chamas_skin.position = Vector3(0, 0.35, 0)
		_chamas_skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_visual.add_child(_chamas_skin)
	# Skin Gelo (v17): cristais azul-claros brilhando nas asas e
	# no corpo, cada um pulsando com a própria fase.
	if _skin_efeito == "gelo":
		var rng_g := RandomNumberGenerator.new()
		rng_g.seed = 17017
		for i in range(12):
			var mat_cristal := StandardMaterial3D.new()
			mat_cristal.albedo_color = Color(0.65, 0.90, 1.0, 0.92)
			mat_cristal.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat_cristal.emission_enabled = true
			mat_cristal.emission = Color(0.45, 0.80, 1.0)
			mat_cristal.emission_energy_multiplier = 1.4
			var cristal := MeshInstance3D.new()
			cristal.name = "CristalSkinGeloV17_%d" % i
			var cone_c := CylinderMesh.new()
			cone_c.top_radius = 0.02
			cone_c.bottom_radius = rng_g.randf_range(0.13, 0.24)
			cone_c.height = rng_g.randf_range(0.55, 1.05)
			cristal.mesh = cone_c
			cristal.position = Vector3(rng_g.randf_range(-2.0, 2.0), 0.55, rng_g.randf_range(-1.3, 1.5))
			cristal.rotation = Vector3(rng_g.randf_range(-0.35, 0.35), 0, rng_g.randf_range(-0.35, 0.35))
			cristal.material_override = mat_cristal
			_visual.add_child(cristal)
			_cristais_skin.append({"mat": mat_cristal, "fase": rng_g.randf_range(0.0, TAU)})
	# Visual do mech (mesma cor/skin): pernas, torso, braços e cabeça.
	_visual_mech = Node3D.new()
	_visual_mech.visible = false
	if e_chefe:
		_visual_mech.scale = Vector3(chefe_escala, chefe_escala, chefe_escala)
	add_child(_visual_mech)
	_escala_visual_base = _visual.scale
	_escala_mech_base = _visual_mech.scale
	# Pernas e braços em pivôs (v14): o passo balança os pivôs,
	# sem mexer na posição/velocidade real do mech.
	for lado in [-1.0, 1.0]:
		var perna := Node3D.new()
		perna.name = "PivoPernaMechV14_%d" % _pernas_mech.size()
		perna.position = Vector3(lado * 0.5, 1.3, 0)
		_visual_mech.add_child(perna)
		_pernas_mech.append(perna)
		_adicionar_caixa(perna, Vector3(0.55, 1.3, 0.55), Vector3(0, -0.65, 0), mat_escuro, "PernaMech")
		var braco := Node3D.new()
		braco.name = "PivoBracoMechV14_%d" % _bracos_mech.size()
		braco.position = Vector3(lado * 1.05, 2.42, 0)
		_visual_mech.add_child(braco)
		_bracos_mech.append(braco)
		_adicionar_caixa(braco, Vector3(0.35, 1.2, 0.35), Vector3(0, -0.42, 0), mat, "BracoMech")
	_adicionar_caixa(_visual_mech, Vector3(1.7, 1.4, 1.1), Vector3(0, 2.0, 0), mat)
	_adicionar_caixa(_visual_mech, Vector3(0.7, 0.6, 0.7), Vector3(0, 3.0, 0), mat_escuro)
	# Canhão no braço direito do mech (acompanha o balanço do braço).
	_cano_mech = _adicionar_caixa(_bracos_mech[1], Vector3(0.25, 0.25, 1.4), Vector3(0, -0.52, -0.6), mat_escuro, "CanhaoMech")
	_adicionar_detalhes_mech(mat, mat_escuro, mat_brilho)
	_criar_farois_e_paineis(mat, mat_escuro, mat_brilho)

func _adicionar_caixa(pai: Node3D, tamanho: Vector3, pos: Vector3, mat: Material, nome: String = "PecaNave", rotacao: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome if pai.get_node_or_null(nome) == null else nome + str(pai.get_child_count())
	var caixa := BoxMesh.new()
	caixa.size = tamanho
	mi.mesh = caixa
	mi.position = pos
	mi.rotation = rotacao
	mi.material_override = mat
	pai.add_child(mi)
	return mi

func _mat_visual(cor: Color, rugosidade: float = 0.55, emissao: float = 0.0, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(cor.r, cor.g, cor.b, alpha)
	m.roughness = rugosidade
	m.metallic = 0.18
	if alpha < 0.999:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emissao > 0.0:
		m.emission_enabled = true
		m.emission = Color(cor.r, cor.g, cor.b)
		m.emission_energy_multiplier = emissao
	return m

func _cilindro_visual(pai: Node3D, nome: String, raio_topo: float, raio_base: float, altura: float, pos: Vector3, mat: Material, rotacao: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome if pai.get_node_or_null(nome) == null else nome + str(pai.get_child_count())
	var cil := CylinderMesh.new()
	cil.top_radius = raio_topo
	cil.bottom_radius = raio_base
	cil.height = altura
	cil.radial_segments = 16
	mi.mesh = cil
	mi.position = pos
	mi.rotation = rotacao
	mi.material_override = mat
	pai.add_child(mi)
	return mi

func _esfera_visual(pai: Node3D, nome: String, raio: float, pos: Vector3, mat: Material, escala: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome if pai.get_node_or_null(nome) == null else nome + str(pai.get_child_count())
	var esf := SphereMesh.new()
	esf.radius = raio
	esf.height = raio * 2.0
	esf.radial_segments = 16
	esf.rings = 8
	mi.mesh = esf
	mi.position = pos
	mi.scale = escala
	mi.material_override = mat
	pai.add_child(mi)
	return mi

## Detalhes da nave (v13): nariz, cockpit de vidro, pontas de asa,
## leme, canhões laterais, luzes de navegação, carcaças dos motores
## com chama, antena e placas extras nos chefes.
func _adicionar_detalhes_nave(mat: Material, mat_escuro: Material, mat_brilho: Material, corpo: Vector3, asa: Vector3) -> void:
	var mat_vidro := _mat_visual(Color(0.35, 0.85, 1.0), 0.12, 0.85, 0.58)
	var mat_metal := _mat_visual(Color(0.58, 0.64, 0.72), 0.38)
	# Nariz afunilado e faixa do time na fuselagem.
	_cilindro_visual(_visual, "NarizNave", 0.06, corpo.x * 0.42, 1.05, Vector3(0, 0.02, -corpo.z * 0.5 - 0.42), mat, Vector3(-PI * 0.5, 0, 0))
	_adicionar_caixa(_visual, Vector3(corpo.x * 1.04, 0.13, corpo.z * 0.72), Vector3(0, corpo.y * 0.58, 0.12), mat_escuro, "FaixaFuselagem")
	# Cockpit de vidro sobre a cabine escura + moldura.
	_esfera_visual(_visual, "CockpitVidro", 0.52, Vector3(0, 0.43, -0.42), mat_vidro, Vector3(0.88, 0.58, 1.42))
	_adicionar_caixa(_visual, Vector3(0.10, 0.10, 1.05), Vector3(0, 0.72, -0.42), mat_escuro, "MolduraCockpit")
	# Pontas de asa levantadas, ailerons e faixas nas asas.
	for lado in [-1.0, 1.0]:
		var ponta := _adicionar_caixa(_visual, Vector3(0.85, 0.14, asa.z * 0.92), Vector3(lado * (asa.x * 0.5 + 0.28), 0.16, 0.24), mat, "PontaAsa", Vector3(0, 0, -lado * 0.30))
		ponta.set_meta("visual_v13", true)
		_adicionar_caixa(_visual, Vector3(asa.x * 0.34, 0.07, 0.28), Vector3(lado * asa.x * 0.30, 0.13, 0.72), mat_escuro, "Aileron")
		_adicionar_caixa(_visual, Vector3(0.20, 0.19, asa.z * 1.02), Vector3(lado * asa.x * 0.34, 0.02, 0.20), mat_brilho, "FaixaAsa")
		# Canhão lateral com anel na boca.
		_cilindro_visual(_visual, "CanhaoLateral", 0.10, 0.14, 1.55, Vector3(lado * (corpo.x * 0.5 + 0.30), -0.08, -0.78), mat_escuro, Vector3(PI * 0.5, 0, 0))
		_cilindro_visual(_visual, "BocaCanhao", 0.17, 0.17, 0.22, Vector3(lado * (corpo.x * 0.5 + 0.30), -0.08, -1.58), mat_metal, Vector3(PI * 0.5, 0, 0))
		# Carcaça do motor + chama translúcida atrás.
		_cilindro_visual(_visual, "CarcacaMotor", 0.34, 0.42, 0.95, Vector3(lado * 0.8, 0, 1.48), mat_escuro, Vector3(PI * 0.5, 0, 0))
		var chama := _cilindro_visual(_visual, "ChamaMotor", 0.30, 0.05, 1.15, Vector3(lado * 0.8, 0, 2.35), _mat_visual(Color(1.0, 0.52, 0.12), 0.2, 2.4, 0.72), Vector3(PI * 0.5, 0, 0))
		chama.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_chamas_motor.append(chama)
	# Leme vertical, estabilizadores e antena.
	_adicionar_caixa(_visual, Vector3(0.14, 0.95, 0.95), Vector3(0, 0.58, 1.42), mat, "LemeVertical", Vector3(-0.18, 0, 0))
	_adicionar_caixa(_visual, Vector3(2.25, 0.13, 0.72), Vector3(0, 0.18, 1.62), mat, "Estabilizador")
	_cilindro_visual(_visual, "AntenaNave", 0.025, 0.045, 0.85, Vector3(0.28, 0.72, 0.72), mat_metal, Vector3(0.35, 0, -0.18))
	# Luzes de navegação: vermelha à esquerda, verde à direita,
	# branca piscando na cauda (padrão de avião de verdade).
	_mat_luz_esq = _mat_visual(Color(1.0, 0.12, 0.10), 0.25, 2.4)
	_mat_luz_dir = _mat_visual(Color(0.15, 1.0, 0.35), 0.25, 2.4)
	_mat_luz_cauda = _mat_visual(Color.WHITE, 0.25, 2.8)
	_esfera_visual(_visual, "LuzNavegacaoEsquerda", 0.17, Vector3(-asa.x * 0.5 - 0.62, 0.34, 0.24), _mat_luz_esq)
	_esfera_visual(_visual, "LuzNavegacaoDireita", 0.17, Vector3(asa.x * 0.5 + 0.62, 0.34, 0.24), _mat_luz_dir)
	_esfera_visual(_visual, "LuzCauda", 0.15, Vector3(0, 0.30, 1.98), _mat_luz_cauda)
	# Chefes: placas de blindagem, pods laterais, coroa de antenas e
	# luzes extras — mesmo tamanho/HP, só mais presença visual.
	if e_chefe:
		for lado in [-1.0, 1.0]:
			_adicionar_caixa(_visual, Vector3(0.28, 0.72, 2.25), Vector3(lado * (corpo.x * 0.5 + 0.48), 0.18, 0.15), mat_escuro, "PlacaChefe", Vector3(0, 0, lado * 0.10))
			_cilindro_visual(_visual, "PodChefe", 0.34, 0.46, 1.75, Vector3(lado * (asa.x * 0.34), -0.28, 0.45), mat, Vector3(PI * 0.5, 0, 0))
			_esfera_visual(_visual, "LuzChefe", 0.20, Vector3(lado * (asa.x * 0.34), 0.28, -0.55), mat_brilho)
		for i in range(5):
			var x := -0.72 + 0.36 * float(i)
			_cilindro_visual(_visual, "AntenaChefe", 0.035, 0.07, 0.85, Vector3(x, 0.82, 0.95), mat_metal, Vector3(0.28, 0, -x * 0.22))
			_esfera_visual(_visual, "PontaAntenaChefe", 0.10, Vector3(x, 1.28, 1.08), mat_brilho)
	# Rastro do motor + fumaça de HP baixo.
	_rastro_motor = Efeitos.criar_rastro_motor(_visual, Vector3(0, 0, 2.15), Color(1.0, 0.55, 0.16), 1.0)
	_fumaca_hp = Efeitos.criar_fumaca_hp_baixo(self, Vector3(0, 1.15, 0), chefe_escala if e_chefe else 1.0)

## Detalhes do mech (v13): ombreiras, mochila propulsora com chamas,
## visor brilhante, núcleo no peito, joelheiras, pés e antena.
func _adicionar_detalhes_mech(mat: Material, mat_escuro: Material, mat_brilho: Material) -> void:
	var mat_visor := _mat_visual(Color(0.35, 0.92, 1.0), 0.18, 2.2)
	for indice in range(2):
		var lado := -1.0 if indice == 0 else 1.0
		_esfera_visual(_bracos_mech[indice], "OmbreiraMech", 0.52, Vector3(lado * 0.03, 0.20, 0), mat, Vector3(1.0, 0.72, 1.0))
		_adicionar_caixa(_pernas_mech[indice], Vector3(0.62, 0.55, 0.18), Vector3(0, -0.48, -0.34), mat, "JoelheiraMech")
		_adicionar_caixa(_pernas_mech[indice], Vector3(0.72, 0.28, 1.05), Vector3(0, -1.16, -0.18), mat_escuro, "PeMech")
		_cilindro_visual(_visual_mech, "PropulsorMech", 0.24, 0.34, 1.05, Vector3(lado * 0.48, 2.25, 0.78), mat_escuro)
		var chama := _cilindro_visual(_visual_mech, "ChamaPropulsorMech", 0.25, 0.04, 0.85, Vector3(lado * 0.48, 1.38, 0.78), _mat_visual(Color(0.35, 0.80, 1.0), 0.2, 2.2, 0.72))
		chama.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_chamas_motor.append(chama)
	_adicionar_caixa(_visual_mech, Vector3(1.25, 1.25, 0.55), Vector3(0, 2.15, 0.72), mat_escuro, "MochilaPropulsora")
	_adicionar_caixa(_visual_mech, Vector3(0.58, 0.16, 0.08), Vector3(0, 3.08, -0.38), mat_visor, "VisorMech")
	_esfera_visual(_visual_mech, "NucleoPeitoMech", 0.30, Vector3(0, 2.18, -0.62), mat_brilho, Vector3(1.0, 1.0, 0.45))
	_adicionar_caixa(_visual_mech, Vector3(1.78, 0.18, 1.16), Vector3(0, 1.38, 0), mat_escuro, "CinturaMech")
	_cilindro_visual(_visual_mech, "AntenaMech", 0.025, 0.045, 0.80, Vector3(0.34, 3.68, 0.10), mat_escuro, Vector3(0.2, 0, -0.25))
	_esfera_visual(_visual_mech, "LuzAntenaMech", 0.11, Vector3(0.44, 4.08, 0.18), mat_brilho)
	if _cano_mech != null:
		_cilindro_visual(_bracos_mech[1], "BocaCanhaoMech", 0.20, 0.20, 0.28, Vector3(0, -0.52, -1.38), mat_brilho, Vector3(PI * 0.5, 0, 0))

## Faróis (cone translúcido + luz real) e painéis que se abrem na
## transformação (v14). Tudo preso ao visual: sem colisão nem regra.
func _criar_farois_e_paineis(mat: Material, mat_escuro: Material, mat_brilho: Material) -> void:
	_mat_cone_farol = _mat_visual(Color(1.0, 0.88, 0.55), 0.2, 1.6, 0.0)
	_mat_cone_farol.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for dados in [[_visual, Vector3(0, -0.15, -3.35), 1.65, 5.2], [_visual_mech, Vector3(0, 2.15, -2.75), 1.25, 4.4]]:
		var pai: Node3D = dados[0]
		var cone := _cilindro_visual(pai, "ConeFarolV14", float(dados[2]), 0.16, float(dados[3]), dados[1], _mat_cone_farol, Vector3(-PI * 0.5, 0, 0))
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_cones_farol.append(cone)
	_farol_nave = SpotLight3D.new()
	_farol_nave.name = "FarolNaveV14"
	_farol_nave.position = Vector3(0, -0.15, -1.65)
	_farol_nave.rotation_degrees = Vector3(-14, 0, 0)
	_farol_nave.light_color = Color(1.0, 0.88, 0.58)
	_farol_nave.light_energy = 0.0
	_farol_nave.spot_range = 26.0
	_farol_nave.spot_angle = 27.0
	_farol_nave.shadow_enabled = false
	_visual.add_child(_farol_nave)
	_farol_mech = SpotLight3D.new()
	_farol_mech.name = "FarolMechV14"
	_farol_mech.position = Vector3(0, 2.45, -0.75)
	_farol_mech.rotation_degrees = Vector3(-10, 0, 0)
	_farol_mech.light_color = Color(1.0, 0.88, 0.58)
	_farol_mech.light_energy = 0.0
	_farol_mech.spot_range = 22.0
	_farol_mech.spot_angle = 30.0
	_farol_mech.shadow_enabled = false
	_visual_mech.add_child(_farol_mech)
	_paineis_transformacao = Node3D.new()
	_paineis_transformacao.name = "PaineisTransformacaoV14"
	_paineis_transformacao.visible = false
	add_child(_paineis_transformacao)
	for i in range(4):
		var ang := TAU * float(i) / 4.0 + PI * 0.25
		var pivo := Node3D.new()
		pivo.name = "PivoPainelTransformacaoV14_%d" % i
		pivo.position = Vector3(cos(ang) * 1.15, 1.15, sin(ang) * 1.15)
		pivo.rotation.y = -ang + PI * 0.5
		_paineis_transformacao.add_child(pivo)
		_pivos_paineis.append(pivo)
		_adicionar_caixa(pivo, Vector3(1.65, 1.15, 0.14), Vector3(0, 0.55, 0.42), mat if i % 2 == 0 else mat_escuro, "PainelTransformacaoV14")
		_adicionar_caixa(pivo, Vector3(1.68, 0.14, 0.16), Vector3(0, 1.08, 0.42), mat_brilho, "BordaPainelTransformacaoV14")
	definir_noite(_fator_noite)

## Faróis conforme o ciclo dia/noite (v14).
func definir_noite(fator: float, _emergencia: float = 0.0) -> void:
	_fator_noite = clampf(fator, 0.0, 1.0)
	if _mat_cone_farol != null:
		_mat_cone_farol.albedo_color.a = _fator_noite * 0.16
		_mat_cone_farol.emission_energy_multiplier = 0.4 + _fator_noite * 1.9
	var energia := _fator_noite * (3.0 if e_chefe else 2.25)
	if _farol_nave != null:
		_farol_nave.light_energy = energia if modo == "nave" else 0.0
	if _farol_mech != null:
		_farol_mech.light_energy = energia * 0.85 if modo == "mech" else 0.0

## Animação da transformação (v14): os dois visuais aparecem, as
## peças/painéis se abrem e fecham em 0,5 s. O modo lógico só troca
## no fim, como antes — controle e captura não mudam.
func _animar_transformacao(t: float) -> void:
	if _visual == null or _visual_mech == null:
		return
	_visual.visible = true
	_visual_mech.visible = true
	var abertura := sin(clampf(t, 0.0, 1.0) * PI)
	var para_mech := _modo_alvo == "mech"
	var escala_nave := lerpf(1.0, 0.52, t) if para_mech else lerpf(0.52, 1.0, t)
	var escala_mech := lerpf(0.52, 1.0, t) if para_mech else lerpf(1.0, 0.52, t)
	_visual.scale = _escala_visual_base * escala_nave
	_visual_mech.scale = _escala_mech_base * escala_mech
	_visual.rotation.x = abertura * (0.42 if para_mech else -0.30)
	_visual.rotation.z = abertura * 0.22
	_visual.position.y = abertura * 0.55
	_visual_mech.rotation.x = -abertura * 0.30
	_visual_mech.rotation.z = -abertura * 0.16
	_visual_mech.position.y = abertura * 0.35
	if _paineis_transformacao != null:
		_paineis_transformacao.visible = true
		_paineis_transformacao.rotation.y = _visual.rotation.y
		_paineis_transformacao.position.y = abertura * 0.45
		for i in range(_pivos_paineis.size()):
			var pivo := _pivos_paineis[i]
			pivo.rotation.x = -abertura * (0.85 + 0.12 * float(i % 2))
			pivo.rotation.z = abertura * (0.28 if i % 2 == 0 else -0.28)

func _encerrar_animacao_transformacao() -> void:
	if _visual != null:
		_visual.scale = _escala_visual_base
		_visual.rotation.x = 0.0
		_visual.rotation.z = 0.0
		_visual.position.y = 0.0
		_visual.visible = modo == "nave"
	if _visual_mech != null:
		_visual_mech.scale = _escala_mech_base
		_visual_mech.rotation.x = 0.0
		_visual_mech.rotation.z = 0.0
		_visual_mech.position.y = 0.0
		_visual_mech.visible = modo == "mech"
	if _paineis_transformacao != null:
		_paineis_transformacao.visible = false
		_paineis_transformacao.position.y = 0.0
	definir_noite(_fator_noite)

## Animação visual contínua: luzes piscando, chamas/rastro conforme
## a velocidade, fumaça com HP baixo e recuo do tiro.
func _atualizar_visual(delta: float) -> void:
	_tempo_visual += delta
	var pulso := 0.5 + 0.5 * sin(_tempo_visual * 6.0)
	if _mat_luz_esq != null:
		_mat_luz_esq.emission_energy_multiplier = 0.7 + 2.4 * pulso
	if _mat_luz_dir != null:
		_mat_luz_dir.emission_energy_multiplier = 0.7 + 2.4 * (1.0 - pulso)
	if _mat_luz_cauda != null:
		_mat_luz_cauda.emission_energy_multiplier = 3.2 if fmod(_tempo_visual, 1.15) < 0.12 else 0.45
	var fracao_vel := clampf(velocity.length() / maxf(1.0, velocidade), 0.0, 1.0)
	var chama_escala := 0.72 + fracao_vel * 0.85 + 0.10 * sin(_tempo_visual * 18.0)
	for chama in _chamas_motor:
		if is_instance_valid(chama):
			chama.scale = Vector3(1.0, chama_escala, 1.0)
	if _rastro_motor != null and is_instance_valid(_rastro_motor):
		_rastro_motor.emitting = modo == "nave" and _transformando <= 0.0
		_rastro_motor.amount_ratio = clampf(0.22 + fracao_vel * 0.95, 0.18, 1.0)
	if _fumaca_hp != null and is_instance_valid(_fumaca_hp):
		_fumaca_hp.emitting = hp_max > 0.0 and hp / hp_max <= 0.32
	_recuo_visual = move_toward(_recuo_visual, 0.0, delta * 1.8)
	if _transformando > 0.0:
		_vel_anterior = velocity
		_y_anterior = global_position.y
		return
	# Aceleração e giro reais viram inclinação (roll/pitch) suave.
	var aceleracao := (velocity - _vel_anterior) / maxf(delta, 0.001)
	var vel_vertical := (global_position.y - _y_anterior) / maxf(delta, 0.001)
	var visual_ativo := _visual_mech if modo == "mech" else _visual
	var yaw_atual := visual_ativo.rotation.y if visual_ativo != null else 0.0
	var vel_angular := angle_difference(_yaw_anterior, yaw_atual) / maxf(delta, 0.001)
	_vel_anterior = velocity
	_y_anterior = global_position.y
	_yaw_anterior = yaw_atual
	var pulso_chefe := 1.0
	if e_chefe:
		pulso_chefe = 1.0 + 0.028 * sin(_tempo_visual * 2.6)
	if modo == "nave" and _visual != null:
		var frente := -_visual.global_transform.basis.z
		frente.y = 0.0
		if frente.length() > 0.01:
			frente = frente.normalized()
		var acel_frente := aceleracao.dot(frente)
		var alvo_pitch := clampf(-acel_frente * 0.010 - vel_vertical * 0.018 + fracao_vel * 0.07, -0.40, 0.40)
		var alvo_roll := clampf(-vel_angular * 0.30 + sin(_tempo_visual * 1.35) * 0.035, -0.58, 0.58)
		_pitch_visual = lerpf(_pitch_visual, alvo_pitch, minf(1.0, delta * 7.0))
		_roll_visual = lerpf(_roll_visual, alvo_roll, minf(1.0, delta * 7.0))
		_visual.rotation.x = _pitch_visual
		_visual.rotation.z = _roll_visual
		_visual.position = Vector3(0.0, sin(_tempo_visual * 2.1) * 0.13, _recuo_visual)
		_visual.scale = _escala_visual_base * pulso_chefe
		if _visual_mech != null:
			_visual_mech.rotation.x = 0.0
			_visual_mech.rotation.z = 0.0
			_visual_mech.position.y = 0.0
			_visual_mech.scale = _escala_mech_base * pulso_chefe
	else:
		# Mech andando: pernas/braços alternando, quique e balanço.
		var velocidade_xz := Vector2(velocity.x, velocity.z).length()
		if velocidade_xz > 0.35:
			_fase_passo += delta * (4.2 + velocidade_xz * 0.48)
		var amplitude := clampf(velocidade_xz / maxf(1.0, velocidade * 0.6), 0.0, 1.0)
		for i in range(_pernas_mech.size()):
			var sinal := 1.0 if i == 0 else -1.0
			_pernas_mech[i].rotation.x = sin(_fase_passo) * 0.58 * amplitude * sinal
		for i in range(_bracos_mech.size()):
			var sinal_braco := -1.0 if i == 0 else 1.0
			var forca := 0.42 if i == 0 else 0.24 # Braço do canhão balança menos.
			_bracos_mech[i].rotation.x = sin(_fase_passo) * forca * amplitude * sinal_braco
		if _visual_mech != null:
			_visual_mech.position.y = absf(sin(_fase_passo)) * 0.11 * amplitude
			_visual_mech.rotation.x = lerpf(_visual_mech.rotation.x, -0.07 * amplitude, minf(1.0, delta * 7.0))
			_visual_mech.rotation.z = sin(_fase_passo) * 0.045 * amplitude
			_visual_mech.scale = _escala_mech_base * pulso_chefe
		if _visual != null:
			_visual.rotation.x = 0.0
			_visual.rotation.z = 0.0
			_visual.position.y = 0.0
			_visual.scale = _escala_visual_base * pulso_chefe
	if _cano_mech != null and is_instance_valid(_cano_mech):
		_cano_mech.position.z = -0.6 + _recuo_visual * 0.75

func _physics_process(delta: float) -> void:
	if vitrine or _morto:
		return
	if congelado_tempo > 0.0:
		congelado_tempo = maxf(0.0, congelado_tempo - delta)
		velocity = Vector3.ZERO
		move_and_slide()
		if congelado_tempo <= 0.0:
			var bloco := get_node_or_null("BlocoGeloV16")
			if bloco != null:
				bloco.queue_free()
		Efeitos.atualizar_barra_hp(_barra, hp / hp_max)
		return
	_cooldown_ataque = maxf(0.0, _cooldown_ataque - delta)
	# v19 (desempenho): na qualidade Baixa, o visual das unidades
	# que não são do jogador atualiza a cada 2 quadros (delta
	# dobrado mantém a animação no mesmo ritmo).
	_quadro_visual += 1
	if Jogo.qualidade > 0 or e_jogador or _quadro_visual % 2 == 0:
		_atualizar_visual(delta * (2.0 if Jogo.qualidade <= 0 and not e_jogador else 1.0))
	_tempo_busca -= delta
	# Poderes: cooldowns e duração do escudo.
	for id in _cd_poderes.keys():
		_cd_poderes[id] = maxf(0.0, float(_cd_poderes[id]) - delta)
	if _escudo_ativo > 0.0:
		_escudo_ativo -= delta
		if _escudo_ativo <= 0.0 and _escudo_bolha != null and is_instance_valid(_escudo_bolha):
			_escudo_bolha.visible = false
	# Chefe: invoca tropas no intervalo do tipo (v5/v8).
	if e_chefe:
		_tempo_invocar -= delta
		if _tempo_invocar <= 0.0:
			_tempo_invocar = invocar_intervalo
			var pai := get_parent()
			if pai != null and pai.has_method("_invocar_tropas_chefe"):
				pai._invocar_tropas_chefe(self)
	# Habilidades dos chefes novos (v11) + skin animada.
	_atualizar_habilidades_chefe(delta)
	_atualizar_skin(delta)
	# IA usa poderes de vez em quando (Normal e Difícil).
	_tempo_desde_dano += delta
	_tempo_baque = maxf(0.0, _tempo_baque - delta)
	if not e_jogador and not e_chefe:
		_tempo_poder -= delta
		if _tempo_poder <= 0.0:
			# v19: Difícil reage mais rápido; Fácil nem tenta.
			_tempo_poder = 1.6 if Jogo.dificuldade_efetiva() == "dificil" else 2.5
			_usar_poder_ia()
	if _tempo_busca <= 0.0:
		_tempo_busca = 0.4
		_escolher_alvo()
	# Animação de transformação (0,5 s): desce/sobe e troca o visual.
	if _transformando > 0.0:
		_transformando -= delta
		var t := clampf(1.0 - _transformando / TEMPO_TRANSFORMAR, 0.0, 1.0)
		var chao_y := Terreno.altura(global_position.x, global_position.z)
		var alvo_y := chao_y if _modo_alvo == "mech" else chao_y + hover + _altura_extra
		global_position.y = lerpf(_y_inicio_transformacao, alvo_y, t)
		_animar_transformacao(t)
		if _transformando <= 0.0:
			modo = _modo_alvo
			_encerrar_animacao_transformacao()
			if modo == "mech":
				_tempo_mech = 0.0
		velocity = Vector3.ZERO
		move_and_slide()
		return
	var dir := Vector3.ZERO
	if e_jogador:
		# No cooperativo e no versus (v6/v7), P1 usa WASD e P2 usa as
		# setas; no 1P, as ações antigas aceitam WASD e setas juntas.
		var entrada: Vector2
		if Jogo.dois_jogadores or Jogo.versus:
			if jogador_num == 2:
				entrada = Input.get_vector("p2_esquerda", "p2_direita", "p2_cima", "p2_baixo")
			else:
				entrada = Input.get_vector("p1_esquerda", "p1_direita", "p1_cima", "p1_baixo")
		else:
			entrada = Input.get_vector("mover_esquerda", "mover_direita", "mover_cima", "mover_baixo")
		if modo == "nave":
			# Vista de lado: A/D movem em X; W/S ajustam a altitude.
			# v20: altitude com aceleração/freio suaves (sem tranco
			# ao apertar ou soltar W/S).
			var vel_alvo_alt := -entrada.y * 8.0
			var taxa_alt := 42.0 if absf(vel_alvo_alt) > 0.01 else 60.0
			_vel_altitude = move_toward(_vel_altitude, vel_alvo_alt, taxa_alt * delta)
			_altura_extra = clampf(_altura_extra + _vel_altitude * delta, ALTURA_MIN - hover, ALTURA_MAX - hover)
			if _altura_extra <= ALTURA_MIN - hover + 0.001 or _altura_extra >= ALTURA_MAX - hover - 0.001:
				_vel_altitude = 0.0
			dir = Vector3(entrada.x, 0, 0)
		else:
			dir = Vector3(entrada.x, 0, 0)
		if dir.length() > 1.0:
			dir = dir.normalized()
		# Limita ao mapa (mais largo que fundo na vista de lado).
		var nx := clampf(global_position.x + dir.x * velocidade * delta, -76.0, 76.0)
		dir = Vector3(nx - global_position.x, 0, 0)
		if delta > 0.0:
			dir = dir / delta / velocidade
			if dir.length() > 1.0:
				dir = dir.normalized()
	else:
		dir = _direcao_ia(delta)
	# v20 (controles): aceleração e freio suaves em vez de velocidade
	# instantânea — a nave "pega embalo" e para sem tranco, e a
	# virada de direção fica gostosa. A velocidade máxima não muda
	# (equilíbrio igual); o mech responde mais rápido que a nave.
	var vel_max := velocidade * (0.6 if modo == "mech" else 1.0)
	if carregando_bandeira:
		vel_max *= Dados.BANDEIRA_LENTIDAO
	var alvo_vel := Vector3.ZERO
	if dir.length() > 0.05:
		alvo_vel = Vector3(dir.x, 0, dir.z) * vel_max
		# v22 (correção relatada jogando: "a nave está andando de
		# costa"): o modelo tem o nariz para -Z (cabine em z=-0,4,
		# motores/cauda em z=+1,5), então o yaw certo é
		# atan2(-x, -z). A fórmula antiga atan2(x, z) é para nariz
		# em +Z e fazia a nave/mech andar de costas nos dois
		# sentidos (P1, P2 e IA).
		var alvo_yaw := atan2(-dir.x, -dir.z)
		var alvo_vis := _visual_mech if modo == "mech" else _visual
		alvo_vis.rotation.y = lerp_angle(alvo_vis.rotation.y, alvo_yaw, minf(1.0, delta * 7.5))
	var aceleracao := velocidade * (6.5 if modo == "mech" else 4.2)
	if alvo_vel.length() < 0.01:
		aceleracao *= 1.5 # Freio um pouco mais firme que a arrancada.
	elif signf(alvo_vel.x) != signf(velocity.x) and absf(velocity.x) > 1.0:
		aceleracao *= 1.35 # Virada: ajuda a inverter sem patinar.
	velocity = velocity.move_toward(alvo_vel, aceleracao * delta)
	move_and_slide()
	# Mantém a nave perto do centro do mapa em Z (vista de lado).
	global_position.z = clampf(global_position.z, -15.0, 15.0)
	# Altura: nave voa (hover + extra); mech anda no chão.
	if modo == "nave":
		var alvo_y := Terreno.altura(global_position.x, global_position.z) + hover + _altura_extra
		global_position.y = lerpf(global_position.y, alvo_y, minf(1.0, delta * 5.0))
	else:
		global_position.y = Terreno.altura(global_position.x, global_position.z)
		_tempo_mech += delta
	# Regeneração (Fênix): recupera HP devagar enquanto vive.
	if e_jogador and _regen > 0.0 and hp < hp_max:
		hp = minf(hp_max, hp + _regen * delta)
	# Ataque automático.
	if _alvo != null:
		if _cooldown_ataque <= 0.0:
			_atirar()
	Efeitos.atualizar_barra_hp(_barra, hp / hp_max)

## Habilidades dos chefes novos (v11): nuvem de veneno do Leviatã
## e escudo regenerativo do Núcleo Ômega (+ balanço dos tentáculos).
func _atualizar_habilidades_chefe(delta: float) -> void:
	if not e_chefe:
		return
	# Tentáculos do Leviatã balançando.
	for i in range(_tentaculos.size()):
		var raiz: Node3D = _tentaculos[i]
		if is_instance_valid(raiz):
			raiz.rotation.z = sin(_tempo_visual * 2.2 + float(i) * 1.1) * 0.42
			raiz.rotation.x = cos(_tempo_visual * 1.7 + float(i) * 0.9) * 0.28
	# Serpente de Lava (v16): segmentos ondulando atrás da cabeça.
	for i in range(_segmentos_serpente.size()):
		var seg: Node3D = _segmentos_serpente[i]
		if is_instance_valid(seg):
			seg.position.x = sin(_tempo_visual * 4.2 - float(i) * 0.72) * (0.18 + 0.09 * float(i))
			seg.position.y = -0.05 * float(i) + cos(_tempo_visual * 3.6 - float(i) * 0.62) * 0.10
			seg.rotation.y = cos(_tempo_visual * 4.2 - float(i) * 0.72) * 0.28
	# Rainha do Gelo (v16): cristais pulsando.
	for i in range(_cristais_gelo.size()):
		var cristal: Node3D = _cristais_gelo[i]
		if is_instance_valid(cristal):
			var pulso_gelo := 1.0 + 0.07 * sin(_tempo_visual * 2.8 + float(i) * 0.65)
			cristal.scale = Vector3(pulso_gelo, pulso_gelo, pulso_gelo)
	# Rastro de fogo da Serpente: solta uma poça de lava no chão a
	# cada 0,35 s enquanto se move; dura 5 s e queima 8 HP/s quem
	# estiver pisando nela (só unidades terrestres do jogador).
	if fogo_duracao > 0.0:
		_tempo_fogo -= delta
		var dist_fogo := Vector2(global_position.x - _ultima_pos_fogo.x, global_position.z - _ultima_pos_fogo.z).length()
		if _tempo_fogo <= 0.0 and dist_fogo >= 1.2:
			_tempo_fogo = 0.35
			_ultima_pos_fogo = global_position
			_soltar_rastro_fogo()
	for i in range(_rastros_fogo.size() - 1, -1, -1):
		var rastro: Dictionary = _rastros_fogo[i]
		rastro["tempo"] = float(rastro["tempo"]) - delta
		var no_fogo: Node3D = rastro["no"]
		if float(rastro["tempo"]) <= 0.0 or no_fogo == null or not is_instance_valid(no_fogo):
			if no_fogo != null and is_instance_valid(no_fogo):
				no_fogo.queue_free()
			_rastros_fogo.remove_at(i)
			continue
		_rastros_fogo[i] = rastro
		var centro_fogo: Vector3 = no_fogo.global_position
		for u in get_tree().get_nodes_in_group("unidades"):
			if u == null or not is_instance_valid(u) or u == self:
				continue
			if int(u.get("dono")) != 0:
				continue
			if u.has_method("esta_morto") and u.esta_morto():
				continue
			if u is Nave and not (u as Nave).e_mech():
				continue
			if u is Tropa and (u as Tropa).voa():
				continue
			var pos_u: Vector3 = (u as Node3D).global_position
			if Vector2(pos_u.x - centro_fogo.x, pos_u.z - centro_fogo.z).length() <= fogo_raio and u.has_method("sofrer_dano"):
				u.sofrer_dano(fogo_dps * delta, self, true)
	# Onda de gelo da Rainha: a cada 8 s congela por 2 s as unidades
	# do jogador num raio de 12 m (não andam nem atiram).
	if gelo_intervalo > 0.0:
		_tempo_gelo -= delta
		if _tempo_gelo <= 0.0:
			_tempo_gelo = gelo_intervalo
			_soltar_onda_gelo()
	# Escudo regenerativo (Ômega): volta inteiro após X s sem dano.
	if escudo_chefe_max > 0.0:
		_tempo_sem_dano += delta
		if escudo_chefe_atual < escudo_chefe_max and _tempo_sem_dano >= escudo_regen_tempo:
			escudo_chefe_atual = escudo_chefe_max
			Sons.tocar("escudo")
		if _escudo_chefe_bolha != null and is_instance_valid(_escudo_chefe_bolha):
			_escudo_chefe_bolha.visible = escudo_chefe_atual > 0.0
	# Nuvem de veneno (Leviatã): solta a cada intervalo; a nuvem
	# fica no lugar e causa dano contínuo em quem estiver no raio.
	if veneno_intervalo > 0.0:
		_tempo_veneno -= delta
		if _tempo_veneno <= 0.0:
			_tempo_veneno = veneno_intervalo
			_soltar_veneno()
	for i in range(_nuvens_veneno.size() - 1, -1, -1):
		var nuvem: Dictionary = _nuvens_veneno[i]
		nuvem["tempo"] = float(nuvem["tempo"]) - delta
		var no: MeshInstance3D = nuvem["no"]
		if float(nuvem["tempo"]) <= 0.0 or no == null or not is_instance_valid(no):
			if no != null and is_instance_valid(no):
				no.queue_free()
			_nuvens_veneno.remove_at(i)
			continue
		_nuvens_veneno[i] = nuvem
		var centro: Vector3 = no.global_position
		for u in get_tree().get_nodes_in_group("unidades"):
			if u == null or not is_instance_valid(u) or u == self:
				continue
			if int(u.get("dono")) == dono:
				continue
			if u.has_method("esta_morto") and u.esta_morto():
				continue
			var pos: Vector3 = (u as Node3D).global_position
			var dist_xz := Vector2(pos.x - centro.x, pos.z - centro.z).length()
			if dist_xz <= veneno_raio and u.has_method("sofrer_dano"):
				u.sofrer_dano(veneno_dps * delta, self, true)

## Poça de lava do rastro da Serpente (v16): disco emissivo com
## chamas cônicas no chão, por fogo_duracao segundos.
func _soltar_rastro_fogo() -> void:
	var pai := get_parent()
	if pai == null:
		return
	var raiz := Node3D.new()
	raiz.name = "RastroFogoSerpenteV16"
	pai.add_child(raiz)
	raiz.global_position = Vector3(global_position.x, Terreno.altura(global_position.x, global_position.z) + 0.14, global_position.z)
	var mat_lava := StandardMaterial3D.new()
	mat_lava.albedo_color = Color(1.0, 0.34, 0.04, 0.88)
	mat_lava.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_lava.emission_enabled = true
	mat_lava.emission = Color(1.0, 0.28, 0.02)
	mat_lava.emission_energy_multiplier = 2.0
	var disco := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = fogo_raio
	cil.bottom_radius = fogo_raio * 1.08
	cil.height = 0.16
	disco.mesh = cil
	disco.material_override = mat_lava
	disco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(disco)
	for i in range(5):
		var chama := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.03
		cone.bottom_radius = 0.34
		cone.height = 1.05 + 0.16 * float(i % 3)
		chama.mesh = cone
		var ang := TAU * float(i) / 5.0
		chama.position = Vector3(cos(ang) * fogo_raio * 0.48, 0.55, sin(ang) * fogo_raio * 0.48)
		chama.material_override = mat_lava
		chama.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(chama)
	_rastros_fogo.append({"no": raiz, "tempo": fogo_duracao})
	# v20 (bug): tween preso ao nó em vez de timer com lambda — a
	# lambda capturava o nó e, se a cena mudava antes, o motor
	# logava "Lambda capture was freed" a cada rastro.
	var tw_fogo := raiz.create_tween()
	tw_fogo.tween_interval(fogo_duracao)
	tw_fogo.tween_callback(raiz.queue_free)
	Sons.tocar("fogo_serpente")

## Onda de gelo da Rainha (v16): anel azul expandindo + congelamento
## real das unidades do jogador dentro do raio.
func _soltar_onda_gelo() -> void:
	var pai := get_parent()
	if pai == null:
		return
	var anel := MeshInstance3D.new()
	anel.name = "OndaGeloRainhaV16"
	var toro := TorusMesh.new()
	toro.inner_radius = 0.92
	toro.outer_radius = 1.0
	anel.mesh = toro
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.88, 1.0, 0.78)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(0.35, 0.75, 1.0)
	mat.emission_energy_multiplier = 1.8
	anel.material_override = mat
	anel.rotation.x = PI * 0.5
	anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(anel)
	anel.global_position = Vector3(global_position.x, Terreno.altura(global_position.x, global_position.z) + 1.0, global_position.z)
	var tw := anel.create_tween()
	tw.tween_property(anel, "scale", Vector3(gelo_raio, gelo_raio, gelo_raio), 0.65)
	tw.chain().tween_callback(anel.queue_free)
	for u in get_tree().get_nodes_in_group("unidades"):
		if u == null or not is_instance_valid(u) or u == self:
			continue
		if int(u.get("dono")) != 0:
			continue
		if u.has_method("esta_morto") and u.esta_morto():
			continue
		var pos_u: Vector3 = (u as Node3D).global_position
		if Vector2(pos_u.x - global_position.x, pos_u.z - global_position.z).length() <= gelo_raio and u.has_method("congelar"):
			u.congelar(gelo_duracao)
	Sons.tocar("congelar")

## Solta a nuvem de veneno na posição atual do Leviatã (fica no
## chão, achatada e translúcida, pelo tempo de duração).
func _soltar_veneno() -> void:
	var pai := get_parent()
	if pai == null:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.25, 0.85, 0.3, 0.2)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(0.15, 0.6, 0.2)
	mat.emission_energy_multiplier = 0.7
	var no := MeshInstance3D.new()
	var esf := SphereMesh.new()
	esf.radius = veneno_raio
	esf.height = veneno_raio * 2.0
	no.mesh = esf
	no.scale = Vector3(1.0, 0.32, 1.0)
	no.material_override = mat
	pai.add_child(no)
	no.global_position = Vector3(global_position.x, Terreno.altura(global_position.x, global_position.z) + 2.2, global_position.z)
	_nuvens_veneno.append({"no": no, "tempo": veneno_duracao})
	# Se o chefe morrer com a nuvem ativa, o visual some no fim da
	# duração mesmo sem o tick dele (o dano para com a morte).
	# v20 (bug): idem — tween preso ao nó, sem lambda capturando.
	var tw_veneno := no.create_tween()
	tw_veneno.tween_interval(veneno_duracao)
	tw_veneno.tween_callback(no.queue_free)
	Sons.tocar("onda")

## Skin animada (v11; Fogo/Gelo/Arco-Íris na v17): Neon pulsa
## ciano ↔ magenta, Camuflagem alterna verdes, Galáxia cintila
## estrelas, Fogo pulsa laranja/vermelho com chamas subindo,
## Gelo cintila cristais e Arco-Íris gira pelo espectro.
func _atualizar_skin(delta: float) -> void:
	if _skin_efeito == "" or _mat_skin == null:
		return
	_tempo_skin += delta
	match _skin_efeito:
		"neon":
			var t := 0.5 + 0.5 * sin(_tempo_skin * 3.0)
			var c := Color(0.0, 0.9, 1.0).lerp(Color(1.0, 0.1, 0.8), t)
			_mat_skin.albedo_color = c
			_mat_skin.emission = c
			_mat_skin.emission_energy_multiplier = 1.0 + 0.9 * sin(_tempo_skin * 6.0)
			cor_principal = c
		"camuflagem":
			var t2 := 0.5 + 0.5 * sin(_tempo_skin * 0.7)
			var c2 := Color(0.16, 0.34, 0.14).lerp(Color(0.42, 0.58, 0.26), t2)
			_mat_skin.albedo_color = c2
			cor_principal = c2
		"galaxia":
			_mat_skin.emission_energy_multiplier = 0.6 + 0.4 * sin(_tempo_skin * 2.0)
			for e in _estrelas:
				var mat_e: StandardMaterial3D = e["mat"]
				mat_e.emission_energy_multiplier = 0.6 + 1.6 * (0.5 + 0.5 * sin(_tempo_skin * 4.0 + float(e["fase"])))
		"fogo":
			var tf := 0.5 + 0.5 * sin(_tempo_skin * 5.0) * sin(_tempo_skin * 2.3)
			var cf := Color(0.85, 0.16, 0.04).lerp(Color(1.0, 0.55, 0.10), tf)
			_mat_skin.albedo_color = cf
			_mat_skin.emission = cf
			_mat_skin.emission_energy_multiplier = 0.9 + 0.7 * tf
			cor_principal = cf
		"gelo":
			var tg := 0.5 + 0.5 * sin(_tempo_skin * 1.8)
			var cg := Color(0.45, 0.78, 1.0).lerp(Color(0.78, 0.94, 1.0), tg)
			_mat_skin.albedo_color = cg
			_mat_skin.emission = cg
			_mat_skin.emission_energy_multiplier = 0.55 + 0.45 * tg
			cor_principal = cg
			for c in _cristais_skin:
				var mat_c: StandardMaterial3D = c["mat"]
				mat_c.emission_energy_multiplier = 0.7 + 1.9 * (0.5 + 0.5 * sin(_tempo_skin * 3.6 + float(c["fase"])))
		"arco_iris":
			var ca := Color.from_hsv(fposmod(_tempo_skin * 0.14, 1.0), 0.88, 1.0)
			_mat_skin.albedo_color = ca
			_mat_skin.emission = ca
			_mat_skin.emission_energy_multiplier = 0.95
			cor_principal = ca

func _direcao_ia(_delta: float) -> Vector3:
	# Captura a Bandeira (v16): a batalha diz o objetivo da IA
	# (pegar, entregar, devolver ou defender) e a forma desejada.
	if Jogo.modo == "bandeira" and not _recuo_ia:
		estado_ia = "bandeira"
		var pai_bandeira := get_parent()
		if pai_bandeira != null and pai_bandeira.has_method("objetivo_bandeira_ia"):
			var objetivo: Dictionary = pai_bandeira.objetivo_bandeira_ia(self)
			if not objetivo.is_empty():
				var destino: Vector3 = objetivo.get("pos", global_position)
				var forma := String(objetivo.get("forma", "nave"))
				var parar := float(objetivo.get("parar", 2.0))
				var d_b := destino - global_position
				d_b.y = 0.0
				if forma == "mech" and modo == "nave" and d_b.length() < 10.0:
					alternar_modo()
					return Vector3.ZERO
				if forma == "mech" and modo == "mech" and d_b.length() > 16.0:
					alternar_modo() # Longe: voa até perto e pousa de novo.
					return Vector3.ZERO
				if forma == "nave" and modo == "mech":
					alternar_modo()
					return Vector3.ZERO
				if d_b.length() > parar:
					return d_b.normalized()
				return Vector3.ZERO
	# v19: recuo com histerese — recua com HP baixo, REPARA perto
	# da base própria e só volta quando recuperada (antes ficava
	# parada na base para sempre se o HP não subisse). Limiares por
	# dificuldade: Fácil desiste cedo e volta fraca; Difícil aguenta
	# mais e volta quase cheia. Carregando a bandeira, não recua.
	var dif_ia := Jogo.dificuldade_efetiva()
	var limiar_recuo := 0.25 if dif_ia == "facil" else (0.38 if dif_ia == "dificil" else 0.32)
	var limiar_volta := 0.55 if dif_ia == "facil" else (0.75 if dif_ia == "dificil" else 0.68)
	var fracao_hp := hp / maxf(1.0, hp_max)
	if not _recuo_ia and fracao_hp < limiar_recuo and not carregando_bandeira:
		_recuo_ia = true
		_alvo_captura = null
	if _recuo_ia and fracao_hp >= limiar_volta:
		_recuo_ia = false
	if _recuo_ia:
		estado_ia = "recuo"
		if modo == "mech":
			alternar_modo()
		var base_propria := _base_propria()
		if base_propria != null:
			var d := base_propria.global_position - global_position
			d.y = 0.0
			if d.length() > 7.0:
				return d.normalized()
			# Perto da base: repara devagar (a base é o porto seguro).
			var taxa_reparo := 2.0 if dif_ia == "facil" else (4.0 if dif_ia == "dificil" else 3.0)
			hp = minf(hp_max, hp + taxa_reparo * _delta)
			Efeitos.atualizar_barra_hp(_barra, hp / hp_max)
			return Vector3.ZERO
	# (b) Defesa: se a própria base está sob ataque, volta para
	# defendê-la (a decisão de quem está sob ataque fica na batalha).
	var pai_def := get_parent()
	if pai_def != null and pai_def.has_method("base_sob_ataque") and pai_def.base_sob_ataque(dono):
		estado_ia = "defesa"
		_alvo_captura = null # v19: defender vem antes de capturar.
		var base_def := _base_propria()
		if base_def != null:
			var dd := base_def.global_position - global_position
			dd.y = 0.0
			if dd.length() > 8.0:
				if modo == "mech":
					alternar_modo()
				return dd.normalized()
			return Vector3.ZERO # Já está lá: fica e luta.
	# Decisão de transformação (intervalo pela dificuldade: Fácil
	# reage devagar, Difícil reage rápido).
	_tempo_decisao -= _delta
	if _tempo_decisao <= 0.0:
		_tempo_decisao = _intervalo_decisao()
		_decidir_modo_ia()
	if modo == "mech":
		estado_ia = "captura" if _alvo_captura != null else "mech"
		if _alvo_captura != null and is_instance_valid(_alvo_captura):
			if _alvo_captura.dono == dono:
				_alvo_captura = null
				alternar_modo()
				return Vector3.ZERO
			var d := _alvo_captura.global_position - global_position
			d.y = 0.0
			if d.length() > 5.0:
				return d.normalized()
			return Vector3.ZERO # Parado na base: capturando.
		if _tempo_mech > 10.0:
			alternar_modo()
			return Vector3.ZERO
		return Vector3.ZERO
	if _alvo_captura != null and is_instance_valid(_alvo_captura):
		estado_ia = "captura"
		var d := _alvo_captura.global_position - global_position
		d.y = 0.0
		if d.length() < 9.0:
			alternar_modo()
			return Vector3.ZERO
		return d.normalized()
	estado_ia = "ataque"
	if _waypoints.is_empty():
		return Vector3.ZERO
	var wp: Vector3 = _waypoints[_wp_idx]
	var d := wp - global_position
	d.y = 0.0
	if d.length() < 4.0:
		_wp_idx = (_wp_idx + 1) % _waypoints.size()
		return Vector3.ZERO
	return d.normalized()

func _intervalo_decisao() -> float:
	match Jogo.dificuldade_efetiva():
		"facil":
			return 3.0
		"dificil":
			return 1.0
	return 2.0

func _decidir_modo_ia() -> void:
	if modo == "mech":
		return
	var pai := get_parent()
	if pai == null or not ("bases" in pai):
		return
	# v19: não sai para capturar machucada nem com a base sob ataque.
	if hp < hp_max * 0.5:
		_alvo_captura = null
		return
	if pai.has_method("base_sob_ataque") and pai.base_sob_ataque(dono):
		_alvo_captura = null
		return
	# Alcance de busca por dificuldade; se o jogador tem mais bases,
	# a IA corre atrás do prejuízo (raio maior).
	var dif_ia := Jogo.dificuldade_efetiva()
	var alcance_captura := 35.0 if dif_ia == "facil" else (65.0 if dif_ia == "dificil" else 50.0)
	var atras := pai.has_method("bases_de") and int(pai.bases_de(0)) > int(pai.bases_de(1))
	if atras:
		alcance_captura += 20.0
	# Pontuação: perto vale mais; base neutra vale bônus (não tem
	# dono para revidar) e base fraca do jogador também.
	var melhor: Base = null
	var melhor_pontos := 1e9
	for b in pai.bases:
		if b == null or not is_instance_valid(b):
			continue
		if b.e_principal or b.esta_morto() or b.dono == dono or b.guardas_vivos > 0:
			continue
		var d := global_position.distance_to(b.global_position)
		if d > alcance_captura:
			continue
		var pontos := d
		if b.dono == 2:
			pontos -= 18.0
		else:
			pontos -= (1.0 - clampf(b.hp / maxf(1.0, b.hp_max), 0.0, 1.0)) * 14.0
		if atras:
			pontos -= 8.0
		if pontos < melhor_pontos:
			melhor_pontos = pontos
			melhor = b
	if melhor != null:
		_alvo_captura = melhor
		return
	_alvo_captura = null
	# Sem captura à vista: patrulha perto da base mais fraca do
	# jogador para concentrar o ataque.
	var fraca := _base_mais_fraca_inimiga()
	if fraca != null:
		var p := fraca.global_position
		_waypoints = [Vector3(p.x + 10, 0, p.z + 6), Vector3(p.x - 8, 0, p.z - 5)]
		_wp_idx = 0

## Base inimiga com menor fração de HP (para concentrar o ataque).
## No Fácil, metade das vezes volta a base mais próxima (erro).
func _base_mais_fraca_inimiga() -> Base:
	var pai := get_parent()
	if pai == null or not ("bases" in pai):
		return null
	var melhor: Base = null
	var melhor_fracao := 2.0
	var mais_perto: Base = null
	var melhor_dist := 1e9
	for b in pai.bases:
		if b == null or not is_instance_valid(b):
			continue
		if b.dono == dono or b.esta_morto():
			continue
		var fracao: float = float(b.hp) / float(b.hp_max)
		if fracao < melhor_fracao:
			melhor_fracao = fracao
			melhor = b
		var d := global_position.distance_to(b.global_position)
		if d < melhor_dist:
			melhor_dist = d
			mais_perto = b
	if Jogo.dificuldade_efetiva() == "facil" and randf() < 0.5:
		return mais_perto
	return melhor

func _base_propria() -> Node3D:
	var pai := get_parent()
	if pai != null and pai.has_method("base_principal"):
		return pai.base_principal(dono)
	return null

func _escolher_alvo() -> void:
	# v19: a IA pontua os alvos ao alcance — suporte/artilharia e
	# quem está quase morto primeiro; base fraca também pesa. No
	# Fácil (e para o jogador) continua o mais próximo, como antes.
	var esperta := not e_jogador and Jogo.dificuldade_efetiva() != "facil"
	var melhor: Node3D = null
	var melhor_pontos := 1e9
	for inimigo in _inimigos_perto:
		if inimigo == null or not is_instance_valid(inimigo):
			continue
		if inimigo.has_method("esta_morto") and inimigo.esta_morto():
			continue
		if int(inimigo.get("dono")) == dono:
			continue
		if inimigo is Base and (inimigo as Base).dono == 2:
			continue
		var d := global_position.distance_to(inimigo.global_position)
		var pontos := d
		if esperta:
			pontos -= _valor_alvo(inimigo)
			if inimigo is Base:
				pontos -= (1.0 - clampf(float(inimigo.get("hp")) / maxf(1.0, float(inimigo.get("hp_max"))), 0.0, 1.0)) * 12.0
		if pontos < melhor_pontos:
			melhor_pontos = pontos
			melhor = inimigo
	_alvo = melhor

func _atirar() -> void:
	if _alvo == null or not is_instance_valid(_alvo):
		return
	if _alvo.has_method("esta_morto") and _alvo.esta_morto():
		_alvo = null
		return
	if int(_alvo.get("dono")) == dono:
		_alvo = null
		return
	_cooldown_ataque = intervalo_ataque
	var p := Projetil.new()
	p.alvo = _alvo
	p.dano = dano * dano_mult
	p.raio_area = area_ataque
	if area_ataque > 0.0:
		p.cor = Color(0.35, 0.95, 0.85)
	p.fonte = self
	get_parent().add_child(p)
	p.global_position = global_position + Vector3(0, -0.5, 0)
	# Clarão + recuo visual (v13); projétil e dano iguais.
	var frente := -_visual.global_transform.basis.z if modo == "nave" else -_visual_mech.global_transform.basis.z
	Efeitos.clarao_cano(get_parent(), global_position + frente * 1.9 + Vector3(0, -0.15 if modo == "nave" else 1.9, 0), Color(1.0, 0.72, 0.22), chefe_escala if e_chefe else 1.0)
	_recuo_visual = clampf(0.14 + dano * 0.006, 0.14, 0.34) * (1.5 if e_chefe else 1.0) # v22: recuo pelo peso do tiro.
	Sons.tocar("tiro")

## Dano recebido. "silencioso" (veneno do Leviatã, v11): sem número
## de dano nem faísca a cada tick — só a barra de HP mostra.
func sofrer_dano(qtd: float, fonte: Node3D = null, silencioso: bool = false) -> void:
	if vitrine or _morto or invulneravel_treino:
		return
	# Escudo ativo (poder E): bloqueia o dano por inteiro.
	if _escudo_ativo > 0.0:
		Efeitos.impacto(get_parent(), global_position + Vector3(0, 1, 0), Color(0.4, 0.8, 1.0))
		return
	# Escudo passivo (Sentinela): reduz 10% do dano.
	if _escudo_passivo > 0.0:
		qtd *= 1.0 - _escudo_passivo
	# Escudo regenerativo do Núcleo Ômega (v11): absorve o dano até
	# quebrar; o resto passa para o HP. Tomar dano zera o relógio
	# da regeneração (8 s sem dano para o escudo voltar inteiro).
	_tempo_sem_dano = 0.0
	_tempo_desde_dano = 0.0
	var dano_hp := qtd
	if escudo_chefe_atual > 0.0:
		var absorvido := minf(qtd, escudo_chefe_atual)
		escudo_chefe_atual -= absorvido
		dano_hp = qtd - absorvido
		if not silencioso:
			Efeitos.impacto(get_parent(), global_position + Vector3(0, 1, 0), Color(0.7, 0.4, 1.0))
	hp -= dano_hp
	Jogo.registrar_dano(fonte, qtd)
	# Sensação de impacto (v22): tomar dano na nave do jogador
	# pisca a tela e dá um baque grave (com respiro entre baques
	# para não virar metralhadora de som em batalha cheia).
	if e_jogador and not silencioso and dano_hp > 0.0:
		var pai_hud := get_parent()
		if pai_hud != null and "hud" in pai_hud and pai_hud.hud != null:
			pai_hud.hud.piscar_dano()
		if _tempo_baque <= 0.0:
			_tempo_baque = 0.4
			Sons.tocar("baque")
			if pai_hud != null and pai_hud.has_method("tremer_camera"):
				pai_hud.tremer_camera(0.10, 0.16)
	Efeitos.atualizar_barra_hp(_barra, hp / hp_max)
	# Feedback de acerto (v5): número de dano + faísca no impacto.
	# v22: o impacto cresce com o dano (acerto pesado pesa mais).
	var pai := get_parent()
	if not silencioso and pai != null and is_instance_valid(pai):
		var cor_num := Color(1.0, 0.85, 0.3) if dono == 1 else (Color(1.0, 0.45, 0.35) if dono == 0 else Color.WHITE)
		Efeitos.numero_dano(pai, global_position + Vector3(0, 2, 0), qtd, cor_num)
		Efeitos.impacto(pai, global_position + Vector3(0, 1, 0), Dados.CORES_DONO[dono], clampf(0.75 + qtd * 0.03, 0.75, 1.9))
	if hp <= 0.0:
		_morto = true
		Efeitos.explosao(get_parent(), global_position, Dados.CORES_DONO[dono], 2.05 if e_chefe else 1.15)
		Sons.tocar("explosao_grande" if e_chefe else "explosao") # v22.
		if e_chefe:
			var pai_chefe := get_parent()
			if pai_chefe != null and pai_chefe.has_method("tremer_camera"):
				pai_chefe.tremer_camera(0.62, 0.58)
			# Zoom dramático ao cair o chefe (v15), antes de liberar.
			if pai_chefe != null and pai_chefe.has_method("chefe_caiu"):
				pai_chefe.chefe_caiu(global_position)
		if carregando_bandeira:
			var pai_bandeira := get_parent()
			if pai_bandeira != null and pai_bandeira.has_method("bandeira_carregador_morreu"):
				pai_bandeira.bandeira_carregador_morreu(self)
		queue_free()
