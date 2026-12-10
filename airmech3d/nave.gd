class_name Nave
extends CharacterBody3D
## Nave comandante: voa a altura fixa (hover) acima do terreno, ataca
## automaticamente inimigos próximos. Jogador: WASD/setas.
## IA: patrulha waypoints, ataca, recua para a base com HP baixo.

var dono: int = 0
var hp: float = 120.0
var hp_max: float = 120.0
var velocidade: float = 20.0
var hover: float = 7.0
var alcance: float = 16.0
var dano: float = 10.0
var intervalo_ataque: float = 0.8
var e_jogador: bool = false
var cor_principal: Color = Color(0.25, 0.55, 1.0) # Cor visível da nave (skin, se jogador).

var _morto := false
var _cooldown_ataque := 0.0
var _tempo_busca := 0.0
var _alvo: Node3D = null
var _inimigos_perto: Array[Node3D] = []
var _waypoints: Array[Vector3] = []
var _wp_idx := 0
var _visual: Node3D
var _barra: Dictionary = {}

func _ready() -> void:
	# A nave do jogador usa os atributos da nave equipada na loja.
	if e_jogador and Dados.NAVES.has(Jogo.nave_equipada):
		var nd: Dictionary = Dados.NAVES[Jogo.nave_equipada]
		velocidade = 20.0 * float(nd["vel_mult"])
		hp_max = 120.0 * float(nd["hp_mult"])
		hp = hp_max
		dano = 10.0 * float(nd["dano_mult"])
		intervalo_ataque = 0.8 * float(nd["int_mult"])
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

func definir_patrulha(pontos: Array[Vector3]) -> void:
	_waypoints = pontos
	_wp_idx = 0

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
	if dono == 0 and Jogo.nave_equipada == "trovao":
		corpo = Vector3(1.0, 0.4, 4.0)
		asa = Vector3(3.6, 0.14, 1.0)
	elif dono == 0 and Jogo.nave_equipada == "tita":
		corpo = Vector3(1.8, 0.6, 3.2)
		asa = Vector3(5.2, 0.2, 1.5)
	_adicionar_caixa(corpo, Vector3(0, 0, 0), mat)
	_adicionar_caixa(asa, Vector3(0, 0, 0.2), mat)
	_adicionar_caixa(Vector3(1.8, 0.16, 0.9), Vector3(0, 0.1, 1.5), mat_escuro)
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

func _adicionar_caixa(tamanho: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = tamanho
	mi.mesh = caixa
	mi.position = pos
	mi.material_override = mat
	_visual.add_child(mi)

func _physics_process(delta: float) -> void:
	if _morto:
		return
	_cooldown_ataque = maxf(0.0, _cooldown_ataque - delta)
	_tempo_busca -= delta
	if _tempo_busca <= 0.0:
		_tempo_busca = 0.4
		_escolher_alvo()
	var dir := Vector3.ZERO
	if e_jogador:
		var entrada := Input.get_vector("mover_esquerda", "mover_direita", "mover_cima", "mover_baixo")
		dir = Vector3(entrada.x, 0, entrada.y)
		if dir.length() > 1.0:
			dir = dir.normalized()
		# Limita ao mapa.
		var nx := clampf(global_position.x + dir.x * velocidade * delta, -55.0, 55.0)
		var nz := clampf(global_position.z + dir.z * velocidade * delta, -55.0, 55.0)
		dir = Vector3(nx - global_position.x, 0, nz - global_position.z)
		if delta > 0.0:
			dir = dir / delta / velocidade
			if dir.length() > 1.0:
				dir = dir.normalized()
	else:
		dir = _direcao_ia(delta)
	if dir.length() > 0.05:
		velocity = dir * velocidade
		var alvo_yaw := atan2(dir.x, dir.z)
		_visual.rotation.y = lerp_angle(_visual.rotation.y, alvo_yaw, minf(1.0, delta * 6.0))
	else:
		velocity = Vector3.ZERO
	move_and_slide()
	# Altura fixa de voo acima do relevo.
	var alvo_y := Terreno.altura(global_position.x, global_position.z) + hover
	global_position.y = lerpf(global_position.y, alvo_y, minf(1.0, delta * 5.0))
	# Ataque automático.
	if _alvo != null:
		if _cooldown_ataque <= 0.0:
			_atirar()
	Efeitos.atualizar_barra_hp(_barra, hp / hp_max)

func _direcao_ia(_delta: float) -> Vector3:
	# HP baixo: recua para a base própria e defende lá.
	if hp < hp_max * 0.3:
		var base_propria := _base_propria()
		if base_propria != null:
			var d := base_propria.global_position - global_position
			d.y = 0.0
			if d.length() > 6.0:
				return d.normalized()
			return Vector3.ZERO
	if _waypoints.is_empty():
		return Vector3.ZERO
	var wp: Vector3 = _waypoints[_wp_idx]
	var d := wp - global_position
	d.y = 0.0
	if d.length() < 4.0:
		_wp_idx = (_wp_idx + 1) % _waypoints.size()
		return Vector3.ZERO
	return d.normalized()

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
	p.dano = dano
	get_parent().add_child(p)
	p.global_position = global_position + Vector3(0, -0.5, 0)
	Sons.tocar("tiro")

func sofrer_dano(qtd: float) -> void:
	if _morto:
		return
	hp -= qtd
	Efeitos.atualizar_barra_hp(_barra, hp / hp_max)
	if hp <= 0.0:
		_morto = true
		Efeitos.explosao(get_parent(), global_position, Dados.CORES_DONO[dono])
		Sons.tocar("explosao")
		queue_free()
