class_name Torreta
extends StaticBody3D
## Torre defensiva (v6): construída ao lado de uma base do jogador
## (máx 2 por base), atira em inimigos próximos (alcance 18, dano
## 12, 1 tiro a cada 1,5 s). Some se a base trocar de dono. A IA
## também constrói torretas na base dela (Normal/Difícil).

var dono: int = 0
var hp: float = 60.0
var hp_max: float = 60.0
var base: Base = null
var tiros: int = 0 # Tiros disparados (o teste confere que atira).

var _morta := false
var _cooldown := 0.0
var _tempo_busca := 0.0
var _alvo: Node3D = null
var _inimigos_perto: Array[Node3D] = []
var _visual: Node3D
var _canhao: MeshInstance3D
var _barra: Dictionary = {}

func _ready() -> void:
	hp_max = Dados.TORRETA_HP
	hp = hp_max
	collision_layer = 1 << dono
	collision_mask = 0
	add_to_group("unidades")
	# Corpo físico (só para ser DETECTADA: mask 0, sem colisão).
	var forma := CollisionShape3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = 1.6
	cil.height = 3.0
	forma.shape = cil
	forma.position.y = 1.5
	add_child(forma)
	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 7
	area.monitoring = true
	area.monitorable = false
	var forma_area := CollisionShape3D.new()
	var esfera := SphereShape3D.new()
	esfera.radius = Dados.TORRETA_ALCANCE
	forma_area.shape = esfera
	area.add_child(forma_area)
	area.body_entered.connect(_ao_entrar)
	area.body_exited.connect(_ao_sair)
	add_child(area)
	_construir_visual()
	_barra = Efeitos.criar_barra_hp(self, 4.6, 2.6)
	global_position.y = Terreno.altura(global_position.x, global_position.z)

func esta_morto() -> bool:
	return _morta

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
	var cor: Color = Dados.CORES_DONO[dono]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.roughness = 0.7
	var mat_escuro := StandardMaterial3D.new()
	mat_escuro.albedo_color = Color(0.15, 0.15, 0.18)
	mat_escuro.roughness = 0.6
	# Base da torre + torre + canhão giratório.
	var base_mi := MeshInstance3D.new()
	var cil_base := CylinderMesh.new()
	cil_base.top_radius = 1.3
	cil_base.bottom_radius = 1.6
	cil_base.height = 1.2
	base_mi.mesh = cil_base
	base_mi.position.y = 0.6
	base_mi.material_override = mat_escuro
	_visual.add_child(base_mi)
	var torre_mi := MeshInstance3D.new()
	var cil_torre := CylinderMesh.new()
	cil_torre.top_radius = 0.8
	cil_torre.bottom_radius = 1.0
	cil_torre.height = 1.6
	torre_mi.mesh = cil_torre
	torre_mi.position.y = 1.8
	torre_mi.material_override = mat
	_visual.add_child(torre_mi)
	_canhao = MeshInstance3D.new()
	var cil_canhao := CylinderMesh.new()
	cil_canhao.top_radius = 0.22
	cil_canhao.bottom_radius = 0.28
	cil_canhao.height = 2.2
	_canhao.mesh = cil_canhao
	_canhao.rotation.x = PI * 0.5 - 0.3
	_canhao.position = Vector3(0, 2.8, -0.7)
	_canhao.material_override = mat_escuro
	_visual.add_child(_canhao)

func _process(delta: float) -> void:
	if _morta:
		return
	_cooldown = maxf(0.0, _cooldown - delta)
	_tempo_busca -= delta
	if _tempo_busca <= 0.0:
		_tempo_busca = 0.4
		_escolher_alvo()
	if _alvo == null or not is_instance_valid(_alvo):
		return
	if _alvo.has_method("esta_morto") and _alvo.esta_morto():
		_alvo = null
		return
	# O canhão aponta para o alvo.
	var dir := _alvo.global_position - global_position
	dir.y = 0.0
	if dir.length() > 0.1:
		_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(dir.x, dir.z), minf(1.0, delta * 8.0))
	if _cooldown <= 0.0:
		_cooldown = Dados.TORRETA_CD
		_atirar()

func _escolher_alvo() -> void:
	var melhor: Node3D = null
	var melhor_dist := Dados.TORRETA_ALCANCE
	for inimigo in _inimigos_perto:
		if inimigo == null or not is_instance_valid(inimigo):
			continue
		if inimigo.has_method("esta_morto") and inimigo.esta_morto():
			continue
		if int(inimigo.get("dono")) == dono:
			continue
		var d := global_position.distance_to(inimigo.global_position)
		if d < melhor_dist:
			melhor_dist = d
			melhor = inimigo
	_alvo = melhor

func _atirar() -> void:
	if _alvo == null or not is_instance_valid(_alvo):
		return
	tiros += 1
	var p := Projetil.new()
	p.alvo = _alvo
	p.dano = Dados.TORRETA_DANO
	p.velocidade = 34.0
	p.cor = Dados.CORES_DONO[dono]
	p.fonte = self
	get_parent().add_child(p)
	p.global_position = global_position + Vector3(0, 2.8, 0)
	Sons.tocar("tiro")

func sofrer_dano(qtd: float, fonte: Node3D = null, silencioso: bool = false) -> void:
	if _morta:
		return
	hp -= qtd
	Jogo.registrar_dano(fonte, qtd)
	Efeitos.atualizar_barra_hp(_barra, hp / hp_max)
	var pai := get_parent()
	if not silencioso and pai != null and is_instance_valid(pai):
		var cor_num := Color(1.0, 0.85, 0.3) if dono == 1 else (Color(1.0, 0.45, 0.35) if dono == 0 else Color.WHITE)
		Efeitos.numero_dano(pai, global_position + Vector3(0, 3, 0), qtd, cor_num)
		Efeitos.impacto(pai, global_position + Vector3(0, 2, 0), Dados.CORES_DONO[dono])
	if hp <= 0.0:
		_morta = true
		Efeitos.explosao(get_parent(), global_position + Vector3(0, 1.5, 0), Dados.CORES_DONO[dono])
		Sons.tocar("explosao")
		queue_free()
