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
var cor_principal: Color = Color(0.25, 0.55, 1.0) # Cor visível da nave (skin, se jogador).
var modo: String = "nave" # "nave" | "mech"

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
var _transformando := 0.0 # > 0: animação de transformação em curso.
var _modo_alvo := ""
var _y_inicio_transformacao := 0.0
var _regen := 0.0 # HP/s da nave equipada (Fênix regenera devagar).
# IA de transformação: voa até a base neutra e vira mech para capturar.
var _tempo_decisao := 2.0
var _alvo_captura: Base = null
var _tempo_mech := 0.0

func _ready() -> void:
	# A nave do jogador usa os atributos da nave equipada na loja.
	if e_jogador and Dados.NAVES.has(Jogo.nave_equipada):
		var nd: Dictionary = Dados.NAVES[Jogo.nave_equipada]
		velocidade = 20.0 * float(nd["vel_mult"])
		hp_max = 120.0 * float(nd["hp_mult"])
		hp = hp_max
		dano = 10.0 * float(nd["dano_mult"])
		intervalo_ataque = 0.8 * float(nd["int_mult"])
		_regen = float(nd.get("regen", 0.0))
	collision_layer = 1 << dono
	collision_mask = 0
	floor_snap_length = 0.0
	add_to_group("unidades")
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
	_barra = Efeitos.criar_barra_hp(self, 3.2, 2.6)
	global_position.y = Terreno.altura(global_position.x, global_position.z) + hover

func esta_morto() -> bool:
	return _morto

func e_mech() -> bool:
	return modo == "mech"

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
	# Nave do jogador: cor da skin equipada; inimigo: vermelho.
	if dono == 0 and Dados.SKINS.has(Jogo.skin_equipada):
		cor_principal = Color(Dados.SKINS[Jogo.skin_equipada]["cor"])
	else:
		cor_principal = Dados.CORES_DONO[dono]
	var cor: Color = cor_principal
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.roughness = 0.5
	var mat_escuro := StandardMaterial3D.new()
	mat_escuro.albedo_color = Color(0.15, 0.15, 0.18)
	mat_escuro.roughness = 0.6
	var mat_brilho := StandardMaterial3D.new()
	mat_brilho.albedo_color = Color(1.0, 0.8, 0.3)
	mat_brilho.emission_enabled = true
	mat_brilho.emission = Color(1.0, 0.6, 0.15)
	mat_brilho.emission_energy_multiplier = 2.0
	# Formato varia um pouco com a nave equipada (jogador).
	var corpo := Vector3(1.2, 0.5, 3.4)
	var asa := Vector3(4.4, 0.16, 1.3)
	if dono == 0:
		match Jogo.nave_equipada:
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
	# Fênix: pontas das asas com brasa laranja (tons de fogo).
	if dono == 0 and Jogo.nave_equipada == "fenix":
		var mat_fogo := StandardMaterial3D.new()
		mat_fogo.albedo_color = Color(1.0, 0.45, 0.1)
		mat_fogo.emission_enabled = true
		mat_fogo.emission = Color(1.0, 0.4, 0.08)
		mat_fogo.emission_energy_multiplier = 1.8
		for lado in [-2.3, 2.3]:
			_adicionar_caixa(_visual, Vector3(0.3, 0.2, 1.0), Vector3(lado, 0, 0.2), mat_fogo)
	# Visual do mech (mesma cor/skin): pernas, torso, braços e cabeça.
	_visual_mech = Node3D.new()
	_visual_mech.visible = false
	add_child(_visual_mech)
	_adicionar_caixa(_visual_mech, Vector3(0.55, 1.3, 0.55), Vector3(-0.5, 0.65, 0), mat_escuro)
	_adicionar_caixa(_visual_mech, Vector3(0.55, 1.3, 0.55), Vector3(0.5, 0.65, 0), mat_escuro)
	_adicionar_caixa(_visual_mech, Vector3(1.7, 1.4, 1.1), Vector3(0, 2.0, 0), mat)
	_adicionar_caixa(_visual_mech, Vector3(0.7, 0.6, 0.7), Vector3(0, 3.0, 0), mat_escuro)
	_adicionar_caixa(_visual_mech, Vector3(0.35, 1.2, 0.35), Vector3(-1.05, 2.0, 0), mat)
	_adicionar_caixa(_visual_mech, Vector3(0.35, 1.2, 0.35), Vector3(1.05, 2.0, 0), mat)
	# Canhão no braço direito do mech.
	_adicionar_caixa(_visual_mech, Vector3(0.25, 0.25, 1.4), Vector3(1.05, 1.9, -0.6), mat_escuro)

func _adicionar_caixa(pai: Node3D, tamanho: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = tamanho
	mi.mesh = caixa
	mi.position = pos
	mi.material_override = mat
	pai.add_child(mi)

func _physics_process(delta: float) -> void:
	if _morto:
		return
	_cooldown_ataque = maxf(0.0, _cooldown_ataque - delta)
	_tempo_busca -= delta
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
		if _transformando <= 0.0:
			modo = _modo_alvo
			_visual.visible = modo == "nave"
			_visual_mech.visible = modo == "mech"
			if modo == "mech":
				_tempo_mech = 0.0
		velocity = Vector3.ZERO
		move_and_slide()
		return
	var dir := Vector3.ZERO
	if e_jogador:
		var entrada := Input.get_vector("mover_esquerda", "mover_direita", "mover_cima", "mover_baixo")
		if modo == "nave":
			# Vista de lado: A/D movem em X; W/S ajustam a altitude.
			_altura_extra = clampf(_altura_extra - entrada.y * 8.0 * delta, ALTURA_MIN - hover, ALTURA_MAX - hover)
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
	if dir.length() > 0.05:
		var vel := velocidade * (0.6 if modo == "mech" else 1.0)
		velocity = dir * vel
		var alvo_yaw := atan2(dir.x, dir.z)
		var alvo_vis := _visual_mech if modo == "mech" else _visual
		alvo_vis.rotation.y = lerp_angle(alvo_vis.rotation.y, alvo_yaw, minf(1.0, delta * 6.0))
	else:
		velocity = Vector3.ZERO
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

func _direcao_ia(_delta: float) -> Vector3:
	# HP baixo: recua para a base própria e defende lá (vira nave p/ voar).
	if hp < hp_max * 0.3:
		if modo == "mech":
			alternar_modo()
		var base_propria := _base_propria()
		if base_propria != null:
			var d := base_propria.global_position - global_position
			d.y = 0.0
			if d.length() > 6.0:
				return d.normalized()
			return Vector3.ZERO
	# Decisão de transformação (a cada 2 s): voa até a base neutra
	# sem guardas e vira mech para capturar; depois volta a voar.
	_tempo_decisao -= _delta
	if _tempo_decisao <= 0.0:
		_tempo_decisao = 2.0
		_decidir_modo_ia()
	if modo == "mech":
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
		var d := _alvo_captura.global_position - global_position
		d.y = 0.0
		if d.length() < 9.0:
			alternar_modo()
			return Vector3.ZERO
		return d.normalized()
	if _waypoints.is_empty():
		return Vector3.ZERO
	var wp: Vector3 = _waypoints[_wp_idx]
	var d := wp - global_position
	d.y = 0.0
	if d.length() < 4.0:
		_wp_idx = (_wp_idx + 1) % _waypoints.size()
		return Vector3.ZERO
	return d.normalized()

func _decidir_modo_ia() -> void:
	if modo == "mech":
		return
	var pai := get_parent()
	if pai == null or not ("bases" in pai):
		return
	var melhor: Base = null
	var melhor_dist := 1e9
	for b in pai.bases:
		if b == null or not is_instance_valid(b):
			continue
		if b.e_principal or b.esta_morto() or b.dono == dono or b.guardas_vivos > 0:
			continue
		var d := global_position.distance_to(b.global_position)
		if d < melhor_dist:
			melhor_dist = d
			melhor = b
	if melhor != null and melhor_dist < 45.0:
		_alvo_captura = melhor

func _base_propria() -> Node3D:
	var pai := get_parent()
	if pai != null and pai.has_method("base_principal"):
		return pai.base_principal(dono)
	return null

func _escolher_alvo() -> void:
	var melhor: Node3D = null
	var melhor_dist := 1e9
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
		if d < melhor_dist:
			melhor_dist = d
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
	get_parent().add_child(p)
	p.global_position = global_position + Vector3(0, -0.5, 0)
	Sons.tocar("tiro")

func sofrer_dano(qtd: float) -> void:
	if _morto:
		return
	hp -= qtd
	Efeitos.atualizar_barra_hp(_barra, hp / hp_max)
	# Feedback de acerto (v5): número de dano + faísca no impacto.
	var pai := get_parent()
	if pai != null and is_instance_valid(pai):
		var cor_num := Color(1.0, 0.85, 0.3) if dono == 1 else (Color(1.0, 0.45, 0.35) if dono == 0 else Color.WHITE)
		Efeitos.numero_dano(pai, global_position + Vector3(0, 2, 0), qtd, cor_num)
		Efeitos.impacto(pai, global_position + Vector3(0, 1, 0), Dados.CORES_DONO[dono])
	if hp <= 0.0:
		_morto = true
		Efeitos.explosao(get_parent(), global_position, Dados.CORES_DONO[dono])
		Sons.tocar("explosao")
		queue_free()
