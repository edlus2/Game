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
var fonte: Node3D = null # Quem atirou (v7: para contar o dano causado).
var _tempo_rastro := 0.0

func _ready() -> void:
	var esfera := MeshInstance3D.new()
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
	add_child(esfera)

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
		if raio_area > 0.0:
			_dano_area(alvo.global_position)
		elif alvo.has_method("sofrer_dano"):
			alvo.sofrer_dano(dano, fonte)
		queue_free()
		return
	global_position += dir.normalized() * velocidade * delta
	if rastro:
		_tempo_rastro -= delta
		if _tempo_rastro <= 0.0:
			_tempo_rastro = 0.06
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

func _dano_area(centro: Vector3) -> void:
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
				(n as Node3D).sofrer_dano(dano, fonte)
