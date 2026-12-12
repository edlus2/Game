class_name Projetil
extends Node3D
## Projétil simples (artilharia e naves): voa até o alvo e aplica dano.
## Sem física: checagem manual de distância (confiável em headless).

var alvo: Node3D = null
var dano: float = 10.0
var velocidade: float = 28.0
var raio_area: float = 0.0 # > 0: dano em área ao atingir o alvo.
var cor: Color = Color(1.0, 0.8, 0.3)
var raio: float = 0.25
var rastro := false # Míssil teleguiado: deixa rastro por código.
var e_missil := false # Míssil do poder Q (v8): o Titã de Aço resiste (metade do dano).
var fonte: Node3D = null # Quem atirou (v7: para contar o dano causado).
var som_impacto: String = "" # Ex.: explosão da granada (v16).
var _tempo_rastro := 0.0

func _ready() -> void:
	# Núcleo alongado + halo (v13): lê como traçante, não bolinha.
	var esfera := MeshInstance3D.new()
	esfera.name = "NucleoProjetil"
	var malha := SphereMesh.new()
	malha.radius = raio
	malha.height = raio * 2.0
	esfera.mesh = malha
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.emission_enabled = true
	mat.emission = cor
	mat.emission_energy_multiplier = 2.0
	esfera.material_override = mat
	esfera.scale = Vector3(0.82, 0.82, 2.55)
	add_child(esfera)
	var halo := MeshInstance3D.new()
	halo.name = "HaloProjetil"
	var malha_halo := SphereMesh.new()
	malha_halo.radius = raio * 1.85
	malha_halo.height = raio * 3.7
	halo.mesh = malha_halo
	halo.scale = Vector3(1.0, 1.0, 1.9)
	var mat_halo := StandardMaterial3D.new()
	mat_halo.albedo_color = Color(cor.r, cor.g, cor.b, 0.20)
	mat_halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_halo.emission_enabled = true
	mat_halo.emission = cor
	mat_halo.emission_energy_multiplier = 1.4
	halo.material_override = mat_halo
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halo)

func _process(delta: float) -> void:
	if alvo == null or not is_instance_valid(alvo):
		queue_free()
		return
	if alvo.has_method("esta_morto") and alvo.esta_morto():
		queue_free()
		return
	var destino: Vector3 = alvo.global_position + Vector3(0, 1.2, 0)
	var dir := destino - global_position
	var dist := dir.length()
	# Atinge se já está perto OU se o passo deste frame alcança o alvo:
	# com delta grande (FPS baixo) o projétil andaria 10+ m por frame e
	# pularia por cima do alvo sem nunca ficar a 1,2 m dele.
	if dist < 1.2 or dist <= velocidade * delta:
		# A fonte pode ter morrido (e sido liberada) enquanto o
		# projétil voava: passar a referência liberada como Node3D
		# dá erro de tipo e o dano não entra. Passa null nesse caso
		# (registrar_dano aceita fonte nula).
		var f: Node3D = null
		if fonte != null and is_instance_valid(fonte):
			f = fonte
		if som_impacto != "":
			Sons.tocar(som_impacto)
		if raio_area > 0.0:
			# Explosão visível do dano em área (v15, granada inclusa).
			Efeitos.explosao(get_parent(), alvo.global_position + Vector3(0, 0.9, 0), cor, clampf(raio_area * 0.24, 0.65, 1.25))
			_dano_area(alvo.global_position, f)
		elif alvo.has_method("sofrer_dano"):
			alvo.sofrer_dano(_dano_para(alvo), f)
		queue_free()
		return
	if dist > 0.05:
		look_at(destino, Vector3.UP)
	global_position += dir.normalized() * velocidade * delta
	# Rastro: míssil sempre; projétil comum só na qualidade Alta
	# (Baixa/Média economizam nós temporários). v22: projétil
	# pesado (granada/canhão) deixa rastro em qualquer qualidade
	# acima da Baixa — o tiro pesado se lê de longe.
	var qualidade := Efeitos.qualidade_visual()
	if rastro or qualidade >= 2 or (raio >= 0.32 and qualidade >= 1):
		_tempo_rastro -= delta
		if _tempo_rastro <= 0.0:
			_tempo_rastro = 0.06 if rastro else 0.11
			_soltar_rastro()

## Rastro do míssil: bolinha que encolhe e some em 0,35 s.
func _soltar_rastro() -> void:
	var s := MeshInstance3D.new()
	var malha := SphereMesh.new()
	malha.radius = raio * 0.6
	malha.height = raio * 1.2
	s.mesh = malha
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.emission_enabled = true
	m.emission = cor
	m.emission_energy_multiplier = 1.5
	s.material_override = m
	get_parent().add_child(s)
	s.global_position = global_position
	# Tween preso ao nó (s.create_tween): morre junto com ele quando a
	# cena muda; com get_tree().create_tween() ele sobrevivia e tentava
	# mexer no scale de um nó já liberado (erro no log).
	var tw := s.create_tween()
	tw.tween_property(s, "scale", Vector3.ONE * 0.2, 0.35)
	tw.chain().tween_callback(s.queue_free)

## Dano neste alvo: o míssil do poder Q dá metade do dano no
## Titã de Aço (resistente_missil, v8). Outros projéteis não mudam.
func _dano_para(alvo_no: Node) -> float:
	if e_missil and alvo_no != null and is_instance_valid(alvo_no) and alvo_no.get("resistente_missil") == true:
		return dano * 0.5
	return dano

func _dano_area(centro: Vector3, fonte_valida: Node3D = null) -> void:
	var dono_alvo := int(alvo.get("dono")) if alvo != null and is_instance_valid(alvo) else -1
	for grupo in ["unidades", "bases"]:
		for n in get_tree().get_nodes_in_group(grupo):
			if n == null or not is_instance_valid(n):
				continue
			if not n.has_method("sofrer_dano"):
				continue
			if int(n.get("dono")) != dono_alvo:
				continue
			if (n as Node3D).global_position.distance_to(centro) <= raio_area:
				(n as Node3D).sofrer_dano(_dano_para(n), fonte_valida)
