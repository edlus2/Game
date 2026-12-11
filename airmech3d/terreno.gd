class_name Terreno
## Terreno com relevo analítico COMPARTILHADO: a malha, a colisão, a
## amostragem de altura das unidades e o teste usam a MESMA função
## altura(x, z). Por isso nada afunda nem flutua, mesmo sem RayCast.
## altura_por_raio() existe para conferência (teste) via intersect_ray.
## Temas (v2): o tema ativo fica em tema_atual e muda as cores, a
## amplitude do relevo e as decorações. bases_pos permite variar o
## layout das bases por mapa (o achatamento acompanha).

const LARGURA := 160.0
const PROFUNDIDADE := 60.0
# Compatibilidade: o minimapa e o menu usam LARGURA/PROFUNDIDADE.
const TAMANHO := 160.0
const SEGMENTOS := 64
const CAMADA_MUNDO := 8

const POS_BASE_JOGADOR := Vector2(-60, 0)
const POS_BASE_INIMIGO := Vector2(60, 0)
const POS_NEUTRA_ESQ := Vector2(-20, 0)
const POS_NEUTRA_DIR := Vector2(20, 0)
const POS_BASES := [POS_BASE_JOGADOR, POS_BASE_INIMIGO, POS_NEUTRA_ESQ, POS_NEUTRA_DIR]

# Caminhos/estradas entre as bases (para pintar o chão).
const ESTRADAS := [
	[POS_BASE_JOGADOR, POS_NEUTRA_ESQ],
	[POS_BASE_JOGADOR, POS_NEUTRA_DIR],
	[POS_NEUTRA_ESQ, POS_BASE_INIMIGO],
	[POS_NEUTRA_DIR, POS_BASE_INIMIGO],
	[POS_NEUTRA_ESQ, POS_NEUTRA_DIR],
]

const TEMAS := {
	"planicie": {
		"grama": Color(0.24, 0.42, 0.2), "grama_clara": Color(0.32, 0.52, 0.24),
		"terra": Color(0.45, 0.33, 0.2), "chao": Color(0.35, 0.55, 0.32),
		"claro_altura": Color(0.55, 0.58, 0.45), "amp": 1.0,
	},
	"deserto": {
		"grama": Color(0.72, 0.58, 0.3), "grama_clara": Color(0.82, 0.68, 0.38),
		"terra": Color(0.9, 0.78, 0.5), "chao": Color(0.8, 0.66, 0.4),
		"claro_altura": Color(0.95, 0.85, 0.6), "amp": 1.35,
	},
	"neve": {
		"grama": Color(0.82, 0.86, 0.92), "grama_clara": Color(0.92, 0.94, 0.98),
		"terra": Color(0.55, 0.5, 0.42), "chao": Color(0.85, 0.88, 0.94),
		"claro_altura": Color(0.65, 0.75, 0.9), "amp": 1.5,
	},
	"vulcao": {
		"grama": Color(0.22, 0.18, 0.18), "grama_clara": Color(0.35, 0.28, 0.24),
		"terra": Color(0.5, 0.3, 0.15), "chao": Color(0.2, 0.15, 0.14),
		"claro_altura": Color(0.6, 0.35, 0.2), "amp": 1.8,
	},
	"selva": {
		"grama": Color(0.1, 0.35, 0.14), "grama_clara": Color(0.16, 0.45, 0.2),
		"terra": Color(0.4, 0.3, 0.18), "chao": Color(0.12, 0.3, 0.16),
		"claro_altura": Color(0.3, 0.5, 0.25), "amp": 1.2,
	},
	# Pântano (v10): verde escuro, quase preto nas baixadas, com
	# névoa baixa (a névoa é do ambiente, em efeitos.gd).
	"pantano": {
		"grama": Color(0.07, 0.22, 0.11), "grama_clara": Color(0.12, 0.32, 0.16),
		"terra": Color(0.28, 0.24, 0.15), "chao": Color(0.09, 0.2, 0.12),
		"claro_altura": Color(0.22, 0.38, 0.2), "amp": 1.1,
	},
	# Estação Orbital (v12): chão de metal escuro com estradas
	# claras (pistas com luzes nas decorações), relevo quase plano
	# (é o piso da estação) e céu espacial (efeitos.gd).
	"orbital": {
		"grama": Color(0.16, 0.18, 0.24), "grama_clara": Color(0.24, 0.27, 0.35),
		"terra": Color(0.45, 0.5, 0.6), "chao": Color(0.05, 0.06, 0.1),
		"claro_altura": Color(0.4, 0.45, 0.55), "amp": 0.35,
	},
}

static var tema_atual: String = "planicie"
static var bases_pos: Array[Vector2] = [POS_BASE_JOGADOR, POS_BASE_INIMIGO, POS_NEUTRA_ESQ, POS_NEUTRA_DIR]

static func definir_tema(novo_tema: String) -> void:
	tema_atual = novo_tema if TEMAS.has(novo_tema) else "planicie"

static func definir_bases(novas: Array) -> void:
	var arr: Array[Vector2] = []
	for v in novas:
		arr.append(v)
	bases_pos = arr

static func altura_bruta(x: float, z: float) -> float:
	var amp: float = float(TEMAS[tema_atual]["amp"])
	var h := 0.0
	h += 2.2 * sin(x * 0.045) * cos(z * 0.05)
	h += 1.4 * sin(x * 0.11 + 1.7) * sin(z * 0.09 + 0.6)
	h += 0.6 * sin(x * 0.23 + 4.0) * cos(z * 0.19 + 2.0)
	# As bordas sobem, formando um vale (elipse: mapa mais largo que fundo).
	var d := Vector2(x / (LARGURA * 0.5), z / (PROFUNDIDADE * 0.5)).length()
	h += smoothstep(0.72, 1.0, d) * 6.0
	return h * amp

static func altura(x: float, z: float) -> float:
	var h := altura_bruta(x, z)
	# Achata o relevo ao redor de cada base (o chão da base é plano).
	for b in bases_pos:
		var d := Vector2(x, z).distance_to(b)
		var hb := altura_bruta(b.x, b.y)
		var t := smoothstep(6.0, 13.0, d)
		h = lerpf(hb, h, t)
	return h

static func altura_por_raio(espaco: PhysicsDirectSpaceState3D, x: float, z: float) -> float:
	var de := Vector3(x, 60.0, z)
	var para := Vector3(x, -10.0, z)
	var consulta := PhysicsRayQueryParameters3D.create(de, para, CAMADA_MUNDO)
	var hit := espaco.intersect_ray(consulta)
	if hit.is_empty():
		return -9999.0
	return (hit["position"] as Vector3).y

static func _dist_ponto_segmento(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)

static func _cor_vertice(x: float, z: float, h: float) -> Color:
	var p := Vector2(x, z)
	var tema: Dictionary = TEMAS[tema_atual]
	var grama: Color = tema["grama"]
	var grama_clara: Color = tema["grama_clara"]
	var terra: Color = tema["terra"]
	# Variação suave da grama.
	var variacao := 0.5 + 0.5 * sin(x * 0.35 + z * 0.21) * sin(z * 0.31 - x * 0.13)
	var cor := grama.lerp(grama_clara, variacao * 0.6)
	# Clareia com a altitude.
	cor = cor.lerp(tema["claro_altura"], clampf(h / 8.0, 0.0, 0.5))
	# Estrada de terra perto dos caminhos entre bases.
	for e in ESTRADAS:
		if _dist_ponto_segmento(p, e[0], e[1]) < 2.4:
			return terra
	return cor

## Constrói a malha do terreno (com cores de vértice), o corpo de
## colisão e devolve {"malha": MeshInstance3D, "corpo": StaticBody3D}.
static func construir() -> Dictionary:
	var meio_x := LARGURA * 0.5
	var meio_z := PROFUNDIDADE * 0.5
	var passo_x := LARGURA / float(SEGMENTOS)
	var passo_z := PROFUNDIDADE / float(SEGMENTOS)
	var verts: Array[Vector3] = []
	var cores: Array[Color] = []
	for zi in range(SEGMENTOS + 1):
		for xi in range(SEGMENTOS + 1):
			var x := -meio_x + float(xi) * passo_x
			var z := -meio_z + float(zi) * passo_z
			var y := altura(x, z)
			verts.append(Vector3(x, y, z))
			cores.append(_cor_vertice(x, z, y))
	var faces := PackedVector3Array()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for zi in range(SEGMENTOS):
		for xi in range(SEGMENTOS):
			var a := zi * (SEGMENTOS + 1) + xi
			var b := a + 1
			var c := a + SEGMENTOS + 1
			var d := c + 1
			for tri in [[a, b, c], [b, d, c]]:
				for idx in tri:
					st.set_color(cores[idx])
					st.add_vertex(verts[idx])
					faces.append(verts[idx])
	st.generate_normals()
	var malha := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	malha.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.name = "TerrenoMalha"
	mi.mesh = malha
	var corpo := StaticBody3D.new()
	corpo.name = "TerrenoCorpo"
	corpo.collision_layer = CAMADA_MUNDO
	corpo.collision_mask = 0
	var forma := CollisionShape3D.new()
	var concava := ConcavePolygonShape3D.new()
	concava.set_faces(faces)
	forma.shape = concava
	corpo.add_child(forma)
	# Chão plano gigante abaixo do relevo: preenche o vazio além da
	# borda do mapa (a câmera vê o horizonte, não o céu escuro).
	var chao := MeshInstance3D.new()
	chao.name = "ChaoDistante"
	var plano := PlaneMesh.new()
	plano.size = Vector2(500, 500)
	var mat_chao := StandardMaterial3D.new()
	mat_chao.albedo_color = Color(TEMAS[tema_atual]["chao"])
	mat_chao.roughness = 1.0
	plano.material = mat_chao
	chao.mesh = plano
	chao.position.y = -3.5
	return {"malha": mi, "corpo": corpo, "chao": chao}

## Decorações do tema (cactos e pedras no deserto, pinheiros com neve
## e cristais na neve, árvores na planície). Posições determinísticas
## (mesma semente por tema), longe das bases e das estradas.
## Na qualidade Baixa (v7), a batalha pede menos decorações.
static func decoracoes(quantidade: int = 26) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Decoracoes"
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234 + tema_atual.hash()
	var colocadas := 0
	var tentativas := 0
	while colocadas < quantidade and tentativas < 300:
		tentativas += 1
		var x := rng.randf_range(-76.0, 76.0)
		var z := rng.randf_range(-26.0, 26.0)
		var p := Vector2(x, z)
		var perto := false
		for b in bases_pos:
			if p.distance_to(b) < 12.0:
				perto = true
				break
		if perto:
			continue
		for e in ESTRADAS:
			if _dist_ponto_segmento(p, e[0], e[1]) < 4.0:
				perto = true
				break
		if perto:
			continue
		var y := altura(x, z)
		match tema_atual:
			# Estação Orbital (v12): torres de antena, painéis
			# solares e luzes de pista no piso de metal.
			"orbital":
				if colocadas % 3 == 0:
					raiz.add_child(_antena_orbital(Vector3(x, y, z), rng.randf_range(1.0, 1.6)))
				elif colocadas % 3 == 1:
					raiz.add_child(_painel_solar(Vector3(x, y, z), rng.randf_range(0.9, 1.4)))
				else:
					raiz.add_child(_luz_pista(Vector3(x, y, z), rng.randf_range(0.9, 1.3)))
			# Pântano (v10): poças com brilho, árvores retorcidas e
			# ruínas afundadas (meio enterradas no lodo).
			"pantano":
				if colocadas % 3 == 0:
					raiz.add_child(_poca_brilho(Vector3(x, y, z), rng.randf_range(1.2, 2.2)))
				elif colocadas % 3 == 1:
					raiz.add_child(_arvore_retorcida(Vector3(x, y, z), rng.randf_range(1.0, 1.7)))
				else:
					raiz.add_child(_ruina_pantano(Vector3(x, y, z), rng.randf_range(0.9, 1.4)))
			"selva":
				if colocadas % 3 == 2:
					raiz.add_child(_ruina(Vector3(x, y, z), rng.randf_range(0.9, 1.5)))
				else:
					raiz.add_child(_pinheiro(Vector3(x, y, z), rng.randf_range(1.5, 2.4), false))
			"vulcao":
				if colocadas % 3 == 0:
					raiz.add_child(_lava(Vector3(x, y, z), rng.randf_range(1.2, 2.4)))
				elif colocadas % 3 == 1:
					raiz.add_child(_pedra_vulcanica(Vector3(x, y, z), rng.randf_range(0.8, 1.8)))
				else:
					raiz.add_child(_brasa(Vector3(x, y, z), rng.randf_range(0.8, 1.5)))
			"deserto":
				if colocadas % 2 == 0:
					raiz.add_child(_cacto(Vector3(x, y, z), rng.randf_range(0.8, 1.4)))
				else:
					raiz.add_child(_pedra(Vector3(x, y, z), rng.randf_range(0.8, 2.0)))
			"neve":
				if colocadas % 3 == 2:
					raiz.add_child(_cristal(Vector3(x, y, z), rng.randf_range(0.8, 1.6)))
				else:
					raiz.add_child(_pinheiro(Vector3(x, y, z), rng.randf_range(0.9, 1.5), true))
			_:
				raiz.add_child(_pinheiro(Vector3(x, y, z), rng.randf_range(0.9, 1.5), false))
		colocadas += 1
	return raiz

static func _mat(cor: Color, rugosidade: float = 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = rugosidade
	return m

static func _caixa_no(pai: Node3D, tamanho: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = tamanho
	mi.mesh = caixa
	mi.position = pos
	mi.material_override = mat
	pai.add_child(mi)

static func _cilindro_no(pai: Node3D, raio_top: float, raio_base: float, h: float, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = raio_top
	cil.bottom_radius = raio_base
	cil.height = h
	mi.mesh = cil
	mi.position = pos
	mi.material_override = mat
	pai.add_child(mi)

static func _cone_no(pai: Node3D, raio: float, h: float, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = raio
	cone.height = h
	mi.mesh = cone
	mi.position = pos
	mi.material_override = mat
	pai.add_child(mi)

static func _cacto(pos: Vector3, escala: float) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.scale = Vector3.ONE * escala
	var verde := _mat(Color(0.25, 0.55, 0.3))
	_cilindro_no(n, 0.35, 0.35, 3.0, Vector3(0, 1.5, 0), verde)
	_cilindro_no(n, 0.22, 0.22, 1.2, Vector3(0.6, 1.6, 0), verde)
	_caixa_no(n, Vector3(0.9, 0.4, 0.4), Vector3(0.3, 1.1, 0), verde)
	_cilindro_no(n, 0.22, 0.22, 0.9, Vector3(-0.6, 1.4, 0), verde)
	return n

static func _pedra(pos: Vector3, escala: float) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.scale = Vector3.ONE * escala
	var cinza := _mat(Color(0.5, 0.48, 0.44))
	var mi := MeshInstance3D.new()
	var esf := SphereMesh.new()
	esf.radius = 1.0
	esf.height = 2.0
	mi.mesh = esf
	mi.scale = Vector3(1.3, 0.7, 1.0)
	mi.position.y = 0.3
	mi.material_override = cinza
	n.add_child(mi)
	return n

static func _pinheiro(pos: Vector3, escala: float, com_neve: bool) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.scale = Vector3.ONE * escala
	var verde := _mat(Color(0.12, 0.3, 0.16))
	var tronco := _mat(Color(0.35, 0.25, 0.15))
	_cilindro_no(n, 0.25, 0.3, 1.0, Vector3(0, 0.5, 0), tronco)
	_cone_no(n, 1.4, 2.2, Vector3(0, 2.0, 0), verde)
	_cone_no(n, 1.0, 1.8, Vector3(0, 3.2, 0), verde)
	if com_neve:
		var neve := _mat(Color(0.95, 0.97, 1.0))
		_cone_no(n, 0.55, 1.0, Vector3(0, 4.2, 0), neve)
	return n

static func _cristal(pos: Vector3, escala: float) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.scale = Vector3.ONE * escala
	var gelo := _mat(Color(0.55, 0.85, 1.0), 0.3)
	(gelo as StandardMaterial3D).emission_enabled = true
	(gelo as StandardMaterial3D).emission = Color(0.3, 0.6, 1.0)
	(gelo as StandardMaterial3D).emission_energy_multiplier = 0.6
	var mi := MeshInstance3D.new()
	var prisma := PrismMesh.new()
	prisma.size = Vector3(0.9, 2.4, 0.9)
	mi.mesh = prisma
	mi.position.y = 1.2
	mi.rotation.z = 0.25
	mi.material_override = gelo
	n.add_child(mi)
	return n

## Pântano (v10): poça d'água com brilho esverdeado (emissivo).
static func _poca_brilho(pos: Vector3, escala: float) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.scale = Vector3.ONE * escala
	var agua := _mat(Color(0.25, 0.65, 0.5), 0.25)
	(agua as StandardMaterial3D).emission_enabled = true
	(agua as StandardMaterial3D).emission = Color(0.2, 0.6, 0.45)
	(agua as StandardMaterial3D).emission_energy_multiplier = 0.9
	var mi := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 1.8
	cil.bottom_radius = 1.8
	cil.height = 0.12
	mi.mesh = cil
	mi.position.y = 0.08
	mi.material_override = agua
	n.add_child(mi)
	return n

## Pântano (v10): árvore retorcida — tronco torto e galhos curvados.
static func _arvore_retorcida(pos: Vector3, escala: float) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.scale = Vector3.ONE * escala
	var tronco := _mat(Color(0.2, 0.16, 0.1))
	var folha := _mat(Color(0.08, 0.25, 0.12))
	_cilindro_no(n, 0.22, 0.35, 2.6, Vector3(0, 1.3, 0), tronco)
	var galho := MeshInstance3D.new()
	var gc := CylinderMesh.new()
	gc.top_radius = 0.12
	gc.bottom_radius = 0.18
	gc.height = 1.8
	galho.mesh = gc
	galho.position = Vector3(0.7, 2.6, 0)
	galho.rotation.z = -0.9
	galho.material_override = tronco
	n.add_child(galho)
	var galho2 := MeshInstance3D.new()
	galho2.mesh = gc
	galho2.position = Vector3(-0.6, 2.3, 0.3)
	galho2.rotation.z = 1.0
	galho2.rotation.x = 0.4
	galho2.material_override = tronco
	n.add_child(galho2)
	_cone_no(n, 1.1, 1.6, Vector3(0.9, 3.6, 0), folha)
	_cone_no(n, 0.9, 1.4, Vector3(-0.7, 3.2, 0.2), folha)
	return n

## Pântano (v10): ruína afundada — blocos escuros meio enterrados,
## com musgo por cima (posição mais baixa que a ruína da Selva).
static func _ruina_pantano(pos: Vector3, escala: float) -> Node3D:
	var n := Node3D.new()
	n.position = pos + Vector3(0, -0.35, 0)
	n.scale = Vector3.ONE * escala
	var pedra := _mat(Color(0.28, 0.3, 0.27))
	var musgo := _mat(Color(0.12, 0.3, 0.14))
	_caixa_no(n, Vector3(2.4, 1.0, 0.9), Vector3(0, 0.5, 0), pedra)
	_caixa_no(n, Vector3(0.7, 1.6, 0.7), Vector3(-1.0, 0.8, 0.2), pedra)
	_caixa_no(n, Vector3(0.9, 0.4, 0.6), Vector3(0.7, 1.1, -0.1), pedra)
	_caixa_no(n, Vector3(2.5, 0.2, 1.0), Vector3(0, 1.05, 0), musgo)
	return n

## Selva (v5): ruína de pedra antiga (blocos cinza-esverdeados).
static func _ruina(pos: Vector3, escala: float) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.scale = Vector3.ONE * escala
	var pedra := _mat(Color(0.45, 0.48, 0.42))
	var musgo := _mat(Color(0.2, 0.4, 0.18))
	_caixa_no(n, Vector3(2.2, 1.2, 0.8), Vector3(0, 0.6, 0), pedra)
	_caixa_no(n, Vector3(0.8, 2.0, 0.8), Vector3(-0.9, 1.0, 0.2), pedra)
	_caixa_no(n, Vector3(1.0, 0.5, 0.7), Vector3(0.6, 1.4, 0.1), pedra)
	_caixa_no(n, Vector3(2.3, 0.25, 0.9), Vector3(0, 1.3, 0), musgo)
	return n

## Vulcão (v4): poça de lava com brilho, pedra vulcânica escura e
## brasa (cristal laranja emissivo).
static func _lava(pos: Vector3, escala: float) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.scale = Vector3.ONE * escala
	var lava := _mat(Color(1.0, 0.35, 0.05), 0.4)
	(lava as StandardMaterial3D).emission_enabled = true
	(lava as StandardMaterial3D).emission = Color(1.0, 0.35, 0.05)
	(lava as StandardMaterial3D).emission_energy_multiplier = 1.6
	var mi := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 1.6
	cil.bottom_radius = 1.6
	cil.height = 0.15
	mi.mesh = cil
	mi.position.y = 0.1
	mi.material_override = lava
	n.add_child(mi)
	return n

static func _pedra_vulcanica(pos: Vector3, escala: float) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.scale = Vector3.ONE * escala
	var escuro := _mat(Color(0.1, 0.09, 0.1))
	var mi := MeshInstance3D.new()
	var esf := SphereMesh.new()
	esf.radius = 1.0
	esf.height = 2.0
	mi.mesh = esf
	mi.scale = Vector3(1.4, 0.8, 1.1)
	mi.position.y = 0.35
	mi.material_override = escuro
	n.add_child(mi)
	return n

static func _brasa(pos: Vector3, escala: float) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.scale = Vector3.ONE * escala
	var fogo := _mat(Color(1.0, 0.45, 0.1), 0.3)
	(fogo as StandardMaterial3D).emission_enabled = true
	(fogo as StandardMaterial3D).emission = Color(1.0, 0.4, 0.08)
	(fogo as StandardMaterial3D).emission_energy_multiplier = 1.4
	var mi := MeshInstance3D.new()
	var prisma := PrismMesh.new()
	prisma.size = Vector3(0.8, 2.0, 0.8)
	mi.mesh = prisma
	mi.position.y = 1.0
	mi.rotation.z = -0.2
	mi.material_override = fogo
	n.add_child(mi)
	return n

## Estação Orbital (v12): torre de antena — mastro de metal com
## prato (cone invertido) e luz vermelha piscante no topo (emissiva).
static func _antena_orbital(pos: Vector3, escala: float) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.scale = Vector3.ONE * escala
	var metal := _mat(Color(0.55, 0.6, 0.7), 0.5)
	var escuro := _mat(Color(0.25, 0.28, 0.35), 0.6)
	_caixa_no(n, Vector3(1.6, 0.5, 1.6), Vector3(0, 0.25, 0), escuro)
	_cilindro_no(n, 0.12, 0.2, 4.2, Vector3(0, 2.4, 0), metal)
	# Prato da antena: cone aberto virado para o céu, inclinado.
	var prato := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 1.1
	cone.bottom_radius = 0.15
	cone.height = 0.7
	prato.mesh = cone
	prato.position = Vector3(0.5, 4.2, 0)
	prato.rotation.z = -0.6
	prato.material_override = metal
	n.add_child(prato)
	var luz_mat := _mat(Color(1.0, 0.2, 0.15), 0.3)
	(luz_mat as StandardMaterial3D).emission_enabled = true
	(luz_mat as StandardMaterial3D).emission = Color(1.0, 0.2, 0.15)
	(luz_mat as StandardMaterial3D).emission_energy_multiplier = 2.0
	var luz := MeshInstance3D.new()
	var esf := SphereMesh.new()
	esf.radius = 0.18
	esf.height = 0.36
	luz.mesh = esf
	luz.position = Vector3(0, 4.65, 0)
	luz.material_override = luz_mat
	n.add_child(luz)
	return n

## Estação Orbital (v12): painel solar azul inclinado num suporte.
static func _painel_solar(pos: Vector3, escala: float) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.scale = Vector3.ONE * escala
	var metal := _mat(Color(0.5, 0.55, 0.65), 0.5)
	var painel := _mat(Color(0.1, 0.25, 0.7), 0.25)
	(painel as StandardMaterial3D).emission_enabled = true
	(painel as StandardMaterial3D).emission = Color(0.1, 0.3, 0.9)
	(painel as StandardMaterial3D).emission_energy_multiplier = 0.5
	_cilindro_no(n, 0.15, 0.2, 1.6, Vector3(0, 0.8, 0), metal)
	var placa := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = Vector3(3.2, 0.12, 1.8)
	placa.mesh = caixa
	placa.position = Vector3(0, 1.9, 0)
	placa.rotation.x = -0.5
	placa.material_override = painel
	n.add_child(placa)
	return n

## Estação Orbital (v12): luz de pista — poste curto com lâmpada
## ciano emissiva, marcando o piso de metal da estação.
static func _luz_pista(pos: Vector3, escala: float) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.scale = Vector3.ONE * escala
	var metal := _mat(Color(0.4, 0.45, 0.55), 0.5)
	_cilindro_no(n, 0.09, 0.12, 1.4, Vector3(0, 0.7, 0), metal)
	var lamp_mat := _mat(Color(0.2, 0.9, 1.0), 0.3)
	(lamp_mat as StandardMaterial3D).emission_enabled = true
	(lamp_mat as StandardMaterial3D).emission = Color(0.2, 0.9, 1.0)
	(lamp_mat as StandardMaterial3D).emission_energy_multiplier = 2.2
	var lamp := MeshInstance3D.new()
	var esf := SphereMesh.new()
	esf.radius = 0.22
	esf.height = 0.44
	lamp.mesh = esf
	lamp.position = Vector3(0, 1.55, 0)
	lamp.material_override = lamp_mat
	n.add_child(lamp)
	return n
