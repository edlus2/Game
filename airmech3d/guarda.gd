class_name Guarda
extends CharacterBody3D
## Guarda Neutro: patrulha em círculo ao redor da base neutra, ataca
## qualquer unidade (jogador ou IA) que entrar no perímetro, mas não
## abandona a área de defesa (não persegue além do raio de perseguição).

var dono: int = 2
var base: Base = null
var hp: float = 45.0
var hp_max: float = 45.0
var dano: float = 7.0
var alcance: float = 3.5
var raio_patrulha: float = 6.0
var raio_perseguicao: float = 12.0
var raio_visao: float = 12.0
var congelado_tempo: float = 0.0 # Rainha do Gelo (v16).

var _morto := false
var _cooldown_ataque := 0.0
var _tempo_busca := 0.0
var _angulo := 0.0
var _alvo: Node3D = null
var _inimigos_perto: Array[Node3D] = []
var _visual: Node3D
var _barra: Dictionary = {}
var _fumaca_hp: GPUParticles3D = null
var _recuo_visual := 0.0
var _pernas: Array[Node3D] = []
var _fase_passo := 0.0
var _tempo_visual := 0.0
var _mat_cone_farol: StandardMaterial3D = null
var _fator_noite := 0.0

func _ready() -> void:
	collision_layer = 1 << dono
	collision_mask = 0
	floor_snap_length = 0.0
	add_to_group("unidades")
	_angulo = randf() * TAU
	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 7
	area.monitoring = true
	area.monitorable = false
	var forma := CollisionShape3D.new()
	var esfera := SphereShape3D.new()
	esfera.radius = raio_visao
	forma.shape = esfera
	area.add_child(forma)
	area.body_entered.connect(_ao_entrar)
	area.body_exited.connect(_ao_sair)
	add_child(area)
	_construir_visual()
	_barra = Efeitos.criar_barra_hp(self, 2.6, 2.0)
	global_position.y = Terreno.altura(global_position.x, global_position.z)

func esta_morto() -> bool:
	return _morto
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
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.45, 0.5)
	mat.roughness = 0.8
	var mat_escuro := StandardMaterial3D.new()
	mat_escuro.albedo_color = Color(0.15, 0.15, 0.17)
	mat_escuro.roughness = 0.9
	_adicionar_caixa(Vector3(0.8, 1.0, 0.5), Vector3(0, 1.0, 0), mat)
	_adicionar_caixa(Vector3(0.45, 0.45, 0.45), Vector3(0, 1.75, 0), mat_escuro)
	# Lança.
	_adicionar_caixa(Vector3(0.12, 2.2, 0.12), Vector3(0.5, 1.2, -0.3), mat_escuro, "LancaGuarda")
	# Detalhes v13: capacete com pluma branca, visor, escudo neutro,
	# ombreiras, mochila, pernas/botas e ponta de lança brilhante.
	var mat_branco := StandardMaterial3D.new()
	mat_branco.albedo_color = Color(0.94, 0.96, 1.0)
	mat_branco.emission_enabled = true
	mat_branco.emission = Color(0.75, 0.82, 0.95)
	mat_branco.emission_energy_multiplier = 0.55
	var capacete := MeshInstance3D.new()
	capacete.name = "CapaceteGuarda"
	var esf_cap := SphereMesh.new()
	esf_cap.radius = 0.35
	esf_cap.height = 0.7
	capacete.mesh = esf_cap
	capacete.scale = Vector3(1.0, 0.74, 1.0)
	capacete.position.y = 1.94
	capacete.material_override = mat
	_visual.add_child(capacete)
	_adicionar_caixa(Vector3(0.16, 0.42, 0.72), Vector3(0, 2.28, 0.05), mat_branco, "PlumaGuarda")
	_adicionar_caixa(Vector3(0.44, 0.12, 0.06), Vector3(0, 1.79, -0.26), mat_branco, "VisorGuarda")
	_adicionar_caixa(Vector3(0.72, 1.05, 0.14), Vector3(-0.58, 1.05, -0.34), mat, "EscudoGuarda")
	_adicionar_caixa(Vector3(0.46, 0.14, 0.06), Vector3(-0.58, 1.08, -0.44), mat_branco, "FaixaEscudoGuarda")
	_adicionar_caixa(Vector3(0.14, 0.72, 0.06), Vector3(-0.58, 1.08, -0.44), mat_branco, "CruzEscudoGuarda")
	for lado in [-1.0, 1.0]:
		_adicionar_caixa(Vector3(0.42, 0.28, 0.52), Vector3(lado * 0.52, 1.45, 0), mat, "OmbreiraGuarda")
		var perna := Node3D.new()
		perna.name = "PivoPernaGuardaV14_%d" % _pernas.size()
		perna.position = Vector3(lado * 0.22, 0.67, 0)
		_visual.add_child(perna)
		_pernas.append(perna)
		_adicionar_caixa(Vector3(0.28, 0.62, 0.34), Vector3(0, -0.31, 0), mat_escuro, "PernaGuarda", perna)
		_adicionar_caixa(Vector3(0.34, 0.16, 0.58), Vector3(0, -0.59, -0.10), mat_escuro, "BotaGuarda", perna)
	_adicionar_caixa(Vector3(0.58, 0.72, 0.28), Vector3(0, 1.08, 0.42), mat, "MochilaGuarda")
	var ponta := MeshInstance3D.new()
	ponta.name = "PontaLancaGuarda"
	var cone := CylinderMesh.new()
	cone.top_radius = 0.02
	cone.bottom_radius = 0.16
	cone.height = 0.55
	ponta.mesh = cone
	ponta.position = Vector3(0.5, 2.55, -0.3)
	ponta.material_override = mat_branco
	_visual.add_child(ponta)
	_mat_cone_farol = StandardMaterial3D.new()
	_mat_cone_farol.albedo_color = Color(1.0, 0.88, 0.55, 0.0)
	_mat_cone_farol.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_cone_farol.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_cone_farol.emission_enabled = true
	_mat_cone_farol.emission = Color(1.0, 0.88, 0.55)
	var cone_farol := MeshInstance3D.new()
	cone_farol.name = "ConeFarolGuardaV14"
	var cone_malha := CylinderMesh.new()
	cone_malha.top_radius = 0.52
	cone_malha.bottom_radius = 0.09
	cone_malha.height = 2.4
	cone_malha.radial_segments = 14
	cone_farol.mesh = cone_malha
	cone_farol.material_override = _mat_cone_farol
	cone_farol.position = Vector3(0, 1.05, -1.65)
	cone_farol.rotation.x = -PI * 0.5
	cone_farol.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual.add_child(cone_farol)
	_fumaca_hp = Efeitos.criar_fumaca_hp_baixo(self, Vector3(0, 1.9, 0), 0.8)

func _adicionar_caixa(tamanho: Vector3, pos: Vector3, mat: Material, nome: String = "PecaGuarda", pai: Node3D = null) -> MeshInstance3D:
	var destino: Node3D = pai if pai != null else _visual
	var mi := MeshInstance3D.new()
	mi.name = nome if destino.get_node_or_null(nome) == null else nome + str(destino.get_child_count())
	var caixa := BoxMesh.new()
	caixa.size = tamanho
	mi.mesh = caixa
	mi.position = pos
	mi.material_override = mat
	destino.add_child(mi)
	return mi

func definir_noite(fator: float, _emergencia: float = 0.0) -> void:
	_fator_noite = clampf(fator, 0.0, 1.0)
	if _mat_cone_farol != null:
		_mat_cone_farol.albedo_color.a = _fator_noite * 0.15
		_mat_cone_farol.emission_energy_multiplier = 0.4 + _fator_noite * 1.8

func _physics_process(delta: float) -> void:
	if _morto or base == null:
		return
	if congelado_tempo > 0.0:
		congelado_tempo = maxf(0.0, congelado_tempo - delta)
		velocity = Vector3.ZERO
		move_and_slide()
		global_position.y = Terreno.altura(global_position.x, global_position.z)
		if congelado_tempo <= 0.0:
			var bloco := get_node_or_null("BlocoGeloV16")
			if bloco != null:
				bloco.queue_free()
		return
	_cooldown_ataque = maxf(0.0, _cooldown_ataque - delta)
	_tempo_visual += delta
	_recuo_visual = move_toward(_recuo_visual, 0.0, delta * 1.7)
	if _fumaca_hp != null and is_instance_valid(_fumaca_hp):
		_fumaca_hp.emitting = hp_max > 0.0 and hp / hp_max <= 0.32
	_tempo_busca -= delta
	if _tempo_busca <= 0.0:
		_tempo_busca = 0.4
		_escolher_alvo()
	var alvo_valido := false
	if _alvo != null and is_instance_valid(_alvo):
		if not (_alvo.has_method("esta_morto") and _alvo.esta_morto()):
			if int(_alvo.get("dono")) != dono:
				if _alvo.global_position.distance_to(base.global_position) <= raio_perseguicao:
					alvo_valido = true
	if alvo_valido:
		var d := _alvo.global_position - global_position
		d.y = 0.0
		if d.length() <= alcance:
			_olhar_para(_alvo.global_position, delta)
			if _cooldown_ataque <= 0.0:
				_cooldown_ataque = 1.0
				_alvo.sofrer_dano(dano, self)
				_recuo_visual = -0.18 # avanço visual da lançada (v13)
				Sons.tocar("tiro")
			velocity = Vector3.ZERO
		else:
			velocity = d.normalized() * 5.0
			_olhar_para(global_position + d, delta)
	else:
		_alvo = null
		# Patrulha em círculo ao redor da base.
		_angulo += delta * 0.35
		var destino := base.global_position + Vector3(cos(_angulo) * raio_patrulha, 0, sin(_angulo) * raio_patrulha)
		var d := destino - global_position
		d.y = 0.0
		if d.length() > 0.5:
			velocity = d.normalized() * 3.0
			_olhar_para(global_position + d, delta)
		else:
			velocity = Vector3.ZERO
	move_and_slide()
	global_position.y = Terreno.altura(global_position.x, global_position.z)
	# Passo da patrulha/perseguição (v14, só visual).
	if _visual != null:
		var velocidade_xz := Vector2(velocity.x, velocity.z).length()
		var amplitude := clampf(velocidade_xz / 5.0, 0.0, 1.0)
		if velocidade_xz > 0.25:
			_fase_passo += delta * (4.6 + velocidade_xz * 0.75)
		for i in range(_pernas.size()):
			_pernas[i].rotation.x = sin(_fase_passo) * 0.58 * amplitude * (1.0 if i == 0 else -1.0)
		_visual.position.y = absf(sin(_fase_passo)) * 0.05 * amplitude
		_visual.rotation.x = -0.05 * amplitude
		_visual.rotation.z = sin(_fase_passo) * 0.032 * amplitude
		_visual.position.z = _recuo_visual
	Efeitos.atualizar_barra_hp(_barra, hp / hp_max)

func _olhar_para(ponto: Vector3, delta: float) -> void:
	var dir := ponto - global_position
	dir.y = 0.0
	if dir.length() < 0.1:
		return
	# v22 (correção): frente do modelo é -Z (visor em z=-0,26,
	# mochila em z=+0,42) — yaw certo é atan2(-x, -z).
	var alvo_yaw := atan2(-dir.x, -dir.z)
	_visual.rotation.y = lerp_angle(_visual.rotation.y, alvo_yaw, minf(1.0, delta * 8.0))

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
		if base != null and inimigo.global_position.distance_to(base.global_position) > raio_perseguicao:
			continue
		var d := global_position.distance_to(inimigo.global_position)
		if d < melhor_dist:
			melhor_dist = d
			melhor = inimigo
	_alvo = melhor

func sofrer_dano(qtd: float, fonte: Node3D = null, silencioso: bool = false) -> void:
	if _morto:
		return
	hp -= qtd
	Jogo.registrar_dano(fonte, qtd)
	Efeitos.atualizar_barra_hp(_barra, hp / hp_max)
	# Feedback de acerto (v5): número de dano + faísca no impacto.
	var pai := get_parent()
	if not silencioso and pai != null and is_instance_valid(pai):
		var cor_num := Color(1.0, 0.85, 0.3) if dono == 1 else (Color(1.0, 0.45, 0.35) if dono == 0 else Color.WHITE)
		Efeitos.numero_dano(pai, global_position + Vector3(0, 2, 0), qtd, cor_num)
		Efeitos.impacto(pai, global_position + Vector3(0, 1, 0), Dados.CORES_DONO[dono], clampf(0.75 + qtd * 0.03, 0.75, 1.9))
	if hp <= 0.0:
		_morto = true
		Efeitos.explosao(get_parent(), global_position + Vector3(0, 1, 0), Color(0.6, 0.6, 0.65), 0.92)
		Sons.tocar("explosao")
		queue_free()
