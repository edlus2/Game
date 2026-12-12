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
var congelado_tempo: float = 0.0 # Rainha do Gelo (v16).

var _morta := false
var _cooldown := 0.0
var _tempo_busca := 0.0
var _alvo: Node3D = null
var _inimigos_perto: Array[Node3D] = []
var _visual: Node3D
var _canhao: MeshInstance3D
var _barra: Dictionary = {}
var _mat_luz: StandardMaterial3D = null
var _fumaca_hp: GPUParticles3D = null
var _tempo_visual := 0.0
var _recuo_visual := 0.0
var _mat_cone_farol: StandardMaterial3D = null
var _luz_farol: SpotLight3D = null
var _fator_noite := 0.0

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
	# v22: canhão já apontado para o lado do inimigo ao construir.
	_visual.rotation.y = -PI * 0.5 if dono == 0 else PI * 0.5
	_barra = Efeitos.criar_barra_hp(self, 4.6, 2.6)
	global_position.y = Terreno.altura(global_position.x, global_position.z)

func esta_morto() -> bool:
	return _morta
## Congelamento da Rainha do Gelo (v16): não anda nem atira.
func congelar(tempo: float) -> void:
	if esta_morto():
		return
	congelado_tempo = maxf(congelado_tempo, tempo)
	if get_node_or_null("BlocoGeloV16") == null:
		var bloco := MeshInstance3D.new()
		bloco.name = "BlocoGeloV16"
		var caixa := BoxMesh.new()
		caixa.size = Vector3(2.2, 2.8, 2.2)
		bloco.mesh = caixa
		bloco.position.y = 1.25
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.55, 0.85, 1.0, 0.42)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.emission_enabled = true
		mat.emission = Color(0.35, 0.7, 1.0)
		mat.emission_energy_multiplier = 0.9
		bloco.material_override = mat
		bloco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bloco)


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
	_canhao.name = "CanhaoTorreta"
	_canhao.material_override = mat_escuro
	_visual.add_child(_canhao)
	# Detalhes v13: anel do time, placas, cúpula, boca do canhão,
	# antena com luz piscando e luzes laterais.
	_mat_luz = StandardMaterial3D.new()
	_mat_luz.albedo_color = cor
	_mat_luz.emission_enabled = true
	_mat_luz.emission = cor
	_mat_luz.emission_energy_multiplier = 1.9
	var anel := MeshInstance3D.new()
	anel.name = "AnelLuzTorreta"
	var toro := TorusMesh.new()
	toro.inner_radius = 1.42
	toro.outer_radius = 1.66
	anel.mesh = toro
	anel.position.y = 1.22
	anel.material_override = _mat_luz
	_visual.add_child(anel)
	var cupula := MeshInstance3D.new()
	cupula.name = "CupulaTorreta"
	var esf_cup := SphereMesh.new()
	esf_cup.radius = 0.82
	esf_cup.height = 1.64
	cupula.mesh = esf_cup
	cupula.scale = Vector3(1.0, 0.58, 1.0)
	cupula.position.y = 2.68
	cupula.material_override = mat
	_visual.add_child(cupula)
	for i in range(6):
		var ang := TAU * float(i) / 6.0
		var placa := MeshInstance3D.new()
		placa.name = "PlacaTorreta"
		var caixa_placa := BoxMesh.new()
		caixa_placa.size = Vector3(0.72, 0.95, 0.14)
		placa.mesh = caixa_placa
		placa.position = Vector3(cos(ang) * 1.28, 1.55, sin(ang) * 1.28)
		placa.rotation.y = -ang + PI * 0.5
		placa.rotation.x = -0.12
		placa.material_override = mat
		_visual.add_child(placa)
		var luz := MeshInstance3D.new()
		luz.name = "LuzLateralTorreta"
		var esf_luz := SphereMesh.new()
		esf_luz.radius = 0.13
		esf_luz.height = 0.26
		luz.mesh = esf_luz
		luz.position = Vector3(cos(ang) * 1.48, 2.22, sin(ang) * 1.48)
		luz.material_override = _mat_luz
		_visual.add_child(luz)
	var boca := MeshInstance3D.new()
	boca.name = "BocaCanhaoTorreta"
	var cil_boca := CylinderMesh.new()
	cil_boca.top_radius = 0.34
	cil_boca.bottom_radius = 0.34
	cil_boca.height = 0.34
	boca.mesh = cil_boca
	boca.rotation.x = PI * 0.5 - 0.3
	boca.position = Vector3(0, 3.08, -1.72)
	boca.material_override = _mat_luz
	_visual.add_child(boca)
	var antena := MeshInstance3D.new()
	antena.name = "AntenaTorreta"
	var cil_ant := CylinderMesh.new()
	cil_ant.top_radius = 0.03
	cil_ant.bottom_radius = 0.05
	cil_ant.height = 1.05
	antena.mesh = cil_ant
	antena.position = Vector3(0.55, 3.55, 0.45)
	antena.rotation.z = -0.16
	antena.material_override = mat_escuro
	_visual.add_child(antena)
	var luz_topo := MeshInstance3D.new()
	luz_topo.name = "LuzTopoTorreta"
	var esf_topo := SphereMesh.new()
	esf_topo.radius = 0.16
	esf_topo.height = 0.32
	luz_topo.mesh = esf_topo
	luz_topo.position = Vector3(0.64, 4.10, 0.45)
	luz_topo.material_override = _mat_luz
	_visual.add_child(luz_topo)
	_mat_cone_farol = StandardMaterial3D.new()
	_mat_cone_farol.albedo_color = Color(1.0, 0.88, 0.55, 0.0)
	_mat_cone_farol.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_cone_farol.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_cone_farol.emission_enabled = true
	_mat_cone_farol.emission = Color(1.0, 0.88, 0.55)
	var cone := MeshInstance3D.new()
	cone.name = "ConeFarolTorretaV14"
	var cone_malha := CylinderMesh.new()
	cone_malha.top_radius = 0.85
	cone_malha.bottom_radius = 0.12
	cone_malha.height = 3.8
	cone_malha.radial_segments = 16
	cone.mesh = cone_malha
	cone.material_override = _mat_cone_farol
	cone.position = Vector3(0, 2.72, -3.55)
	cone.rotation.x = -PI * 0.5
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual.add_child(cone)
	_luz_farol = SpotLight3D.new()
	_luz_farol.name = "FarolTorretaV14"
	_luz_farol.position = Vector3(0, 2.85, -1.55)
	_luz_farol.rotation_degrees = Vector3(-9, 0, 0)
	_luz_farol.light_color = Color(1.0, 0.88, 0.58)
	_luz_farol.light_energy = 0.0
	_luz_farol.spot_range = 20.0
	_luz_farol.spot_angle = 27.0
	_luz_farol.shadow_enabled = false
	_visual.add_child(_luz_farol)
	_fumaca_hp = Efeitos.criar_fumaca_hp_baixo(self, Vector3(0, 3.2, 0), 0.9)

func definir_noite(fator: float, _emergencia: float = 0.0) -> void:
	_fator_noite = clampf(fator, 0.0, 1.0)
	if _mat_cone_farol != null:
		_mat_cone_farol.albedo_color.a = _fator_noite * 0.15
		_mat_cone_farol.emission_energy_multiplier = 0.4 + _fator_noite * 1.8
	if _luz_farol != null:
		_luz_farol.light_energy = _fator_noite * 1.9

func _process(delta: float) -> void:
	if _morta:
		return
	if congelado_tempo > 0.0:
		congelado_tempo = maxf(0.0, congelado_tempo - delta)
		if congelado_tempo <= 0.0:
			var bloco := get_node_or_null("BlocoGeloV16")
			if bloco != null:
				bloco.queue_free()
		return
	_cooldown = maxf(0.0, _cooldown - delta)
	_tempo_visual += delta
	if _mat_luz != null:
		_mat_luz.emission_energy_multiplier = (1.25 + 1.15 * (0.5 + 0.5 * sin(_tempo_visual * 5.0))) * lerpf(1.0, 1.9, _fator_noite)
	if _fumaca_hp != null and is_instance_valid(_fumaca_hp):
		_fumaca_hp.emitting = hp_max > 0.0 and hp / hp_max <= 0.32
	_recuo_visual = move_toward(_recuo_visual, 0.0, delta * 1.5)
	if _canhao != null and is_instance_valid(_canhao):
		_canhao.position = Vector3(0, 2.8, -0.7 + _recuo_visual)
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
		# v22 (correção): o canhão aponta para -Z (boca em z=-0,7),
		# então o yaw certo é atan2(-x, -z).
		_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(-dir.x, -dir.z), minf(1.0, delta * 8.0))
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
	var frente := -_visual.global_transform.basis.z
	Efeitos.clarao_cano(get_parent(), global_position + frente * 1.95 + Vector3(0, 3.05, 0), Color(1.0, 0.78, 0.28), 1.05)
	_recuo_visual = 0.20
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
		Efeitos.impacto(pai, global_position + Vector3(0, 2, 0), Dados.CORES_DONO[dono], clampf(0.75 + qtd * 0.03, 0.75, 1.9))
	if hp <= 0.0:
		_morta = true
		Efeitos.explosao(get_parent(), global_position + Vector3(0, 1.5, 0), Dados.CORES_DONO[dono], 1.2)
		Sons.tocar("explosao")
		queue_free()
