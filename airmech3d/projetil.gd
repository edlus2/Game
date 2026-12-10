class_name Projetil
extends Node3D
## Projétil simples (artilharia e naves): voa até o alvo e aplica dano.
## Sem física: checagem manual de distância (confiável em headless).

var alvo: Node3D = null
var dano: float = 10.0
var velocidade: float = 28.0

func _ready() -> void:
	var esfera := MeshInstance3D.new()
	var malha := SphereMesh.new()
	malha.radius = 0.25
	malha.height = 0.5
	esfera.mesh = malha
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.8, 0.3)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.6, 0.15)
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
	if dist < 1.2:
		if alvo.has_method("sofrer_dano"):
			alvo.sofrer_dano(dano)
		queue_free()
		return
	global_position += dir.normalized() * velocidade * delta
