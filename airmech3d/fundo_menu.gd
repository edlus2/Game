extends Node3D
## Fundo animado do menu (v13): nuvens baixas se movendo devagar,
## estrelas/pontos de luz e silhueta de montanhas ao fundo, tudo por
## código. Fica atrás do campo de batalha decorativo do menu e não
## interfere em nada (sem colisão, sem sombra).

var tema: String = "planicie"
var _nuvens: Array[Node3D] = []
var _estrelas: Array[MeshInstance3D] = []
var _tempo := 0.0

func _ready() -> void:
	name = "FundoAnimadoMenu"
	_construir_silhueta()
	_construir_nuvens()
	_construir_estrelas()
	set_meta("nuvens", _nuvens.size())
	set_meta("estrelas", _estrelas.size())
	set_meta("tema", tema)

func _process(delta: float) -> void:
	_tempo += delta
	for i in range(_nuvens.size()):
		var nuvem := _nuvens[i]
		if not is_instance_valid(nuvem):
			continue
		nuvem.position.x += delta * (0.55 + 0.12 * float(i % 4))
		nuvem.position.y += sin(_tempo * 0.35 + float(i) * 1.7) * delta * 0.08
		if nuvem.position.x > 105.0:
			nuvem.position.x = -105.0
	for i in range(_estrelas.size()):
		var estrela := _estrelas[i]
		if not is_instance_valid(estrela):
			continue
		var pulso := 0.82 + 0.28 * sin(_tempo * 1.6 + float(i) * 0.73)
		estrela.scale = Vector3.ONE * pulso

func _mat(cor: Color, emissao: float = 0.0, transparente: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = 0.9
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if transparente:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emissao > 0.0:
		m.emission_enabled = true
		m.emission = Color(cor.r, cor.g, cor.b)
		m.emission_energy_multiplier = emissao
	return m

func _construir_silhueta() -> void:
	var cor := Color(0.13, 0.26, 0.32, 0.45)
	match tema:
		"deserto":
			cor = Color(0.38, 0.25, 0.14, 0.82)
		"neve":
			cor = Color(0.38, 0.48, 0.62, 0.82)
		"vulcao":
			cor = Color(0.10, 0.05, 0.06, 0.92)
		"selva", "pantano":
			cor = Color(0.03, 0.12, 0.07, 0.90)
		"orbital":
			cor = Color(0.03, 0.05, 0.12, 0.92)
		"cidade":
			cor = Color(0.10, 0.10, 0.13, 0.92)
	var mat := _mat(cor, 0.0, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 13013 + tema.hash()
	for i in range(15):
		var montanha := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = rng.randf_range(8.0, 14.0)
		cone.height = rng.randf_range(6.0, 12.0)
		cone.radial_segments = 7
		montanha.mesh = cone
		montanha.position = Vector3(-105.0 + float(i) * 15.0 + rng.randf_range(-3.0, 3.0), cone.height * 0.30, -82.0 - rng.randf_range(0.0, 16.0))
		montanha.rotation.y = rng.randf_range(0.0, TAU)
		montanha.material_override = mat
		montanha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(montanha)

func _construir_nuvens() -> void:
	var cor := Color(1.0, 1.0, 1.0, 0.42)
	match tema:
		"deserto":
			cor = Color(1.0, 0.82, 0.62, 0.36)
		"vulcao":
			cor = Color(0.35, 0.22, 0.20, 0.48)
		"selva", "pantano":
			cor = Color(0.75, 0.92, 0.78, 0.38)
		"orbital":
			cor = Color(0.55, 0.75, 1.0, 0.20)
		"cidade":
			cor = Color(0.72, 0.62, 0.52, 0.34)
	var mat := _mat(cor, 0.12, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2713 + tema.hash()
	for i in range(13):
		var nuvem := Node3D.new()
		nuvem.name = "NuvemMenu"
		nuvem.position = Vector3(rng.randf_range(-100.0, 100.0), rng.randf_range(15.0, 26.0), rng.randf_range(-48.0, -34.0))
		add_child(nuvem)
		_nuvens.append(nuvem)
		var partes := rng.randi_range(3, 5)
		for j in range(partes):
			var bolha := MeshInstance3D.new()
			var esf := SphereMesh.new()
			var r := rng.randf_range(2.2, 4.6)
			esf.radius = r
			esf.height = r * 2.0
			esf.radial_segments = 12
			esf.rings = 6
			bolha.mesh = esf
			bolha.scale = Vector3(rng.randf_range(1.5, 2.3), 0.42, 0.8)
			bolha.position = Vector3((float(j) - float(partes - 1) * 0.5) * rng.randf_range(2.4, 3.6), rng.randf_range(-0.5, 0.7), rng.randf_range(-0.8, 0.8))
			bolha.material_override = mat
			bolha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			nuvem.add_child(bolha)

func _construir_estrelas() -> void:
	# Em temas claros são pontos de luz suaves; no orbital/vulcão/
	# pântano aparecem como estrelas de verdade.
	var quantidade := 46
	var alpha := 0.42
	if tema == "orbital" or tema == "vulcao" or tema == "pantano":
		quantidade = 110
		alpha = 0.95
	var mat := _mat(Color(1.0, 0.95, 0.82, alpha), 1.5, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9913 + tema.hash()
	for i in range(quantidade):
		var estrela := MeshInstance3D.new()
		estrela.name = "EstrelaMenu"
		var esf := SphereMesh.new()
		var r := rng.randf_range(0.12, 0.34)
		esf.radius = r
		esf.height = r * 2.0
		esf.radial_segments = 6
		esf.rings = 3
		estrela.mesh = esf
		estrela.position = Vector3(rng.randf_range(-115.0, 115.0), rng.randf_range(17.0, 58.0), rng.randf_range(-78.0, -58.0))
		estrela.material_override = mat
		estrela.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(estrela)
		_estrelas.append(estrela)
