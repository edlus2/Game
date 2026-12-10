class_name Terreno
## Terreno com relevo analítico COMPARTILHADO: a malha, a colisão, a
## amostragem de altura das unidades e o teste usam a MESMA função
## altura(x, z). Por isso nada afunda nem flutua, mesmo sem RayCast.
## altura_por_raio() existe para conferência (teste) via intersect_ray.

const TAMANHO := 120.0
const SEGMENTOS := 64
const CAMADA_MUNDO := 8

const POS_BASE_JOGADOR := Vector2(0, -42)
const POS_BASE_INIMIGO := Vector2(0, 42)
const POS_NEUTRA_ESQ := Vector2(-32, 0)
const POS_NEUTRA_DIR := Vector2(32, 0)
const POS_BASES := [POS_BASE_JOGADOR, POS_BASE_INIMIGO, POS_NEUTRA_ESQ, POS_NEUTRA_DIR]

# Caminhos/estradas entre as bases (para pintar o chão).
const ESTRADAS := [
	[POS_BASE_JOGADOR, POS_NEUTRA_ESQ],
	[POS_BASE_JOGADOR, POS_NEUTRA_DIR],
	[POS_NEUTRA_ESQ, POS_BASE_INIMIGO],
	[POS_NEUTRA_DIR, POS_BASE_INIMIGO],
	[POS_NEUTRA_ESQ, POS_NEUTRA_DIR],
]

static func altura_bruta(x: float, z: float) -> float:
	var h := 0.0
	h += 2.2 * sin(x * 0.045) * cos(z * 0.05)
	h += 1.4 * sin(x * 0.11 + 1.7) * sin(z * 0.09 + 0.6)
	h += 0.6 * sin(x * 0.23 + 4.0) * cos(z * 0.19 + 2.0)
	# As bordas sobem, formando um vale.
	var d := Vector2(x, z).length()
	h += smoothstep(45.0, 60.0, d) * 6.0
	return h

static func altura(x: float, z: float) -> float:
	var h := altura_bruta(x, z)
	# Achata o relevo ao redor de cada base (o chão da base é plano).
	for b in POS_BASES:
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
	var grama := Color(0.24, 0.42, 0.2)
	var grama_clara := Color(0.32, 0.52, 0.24)
	var terra := Color(0.45, 0.33, 0.2)
	# Variação suave da grama.
	var variacao := 0.5 + 0.5 * sin(x * 0.35 + z * 0.21) * sin(z * 0.31 - x * 0.13)
	var cor := grama.lerp(grama_clara, variacao * 0.6)
	# Clareia com a altitude.
	cor = cor.lerp(Color(0.55, 0.58, 0.45), clampf(h / 8.0, 0.0, 0.5))
	# Estrada de terra perto dos caminhos entre bases.
	for e in ESTRADAS:
		if _dist_ponto_segmento(p, e[0], e[1]) < 2.4:
			return terra
	return cor

## Constrói a malha do terreno (com cores de vértice), o corpo de
## colisão e devolve {"malha": MeshInstance3D, "corpo": StaticBody3D}.
static func construir() -> Dictionary:
	var meio := TAMANHO * 0.5
	var passo := TAMANHO / float(SEGMENTOS)
	var verts: Array[Vector3] = []
	var cores: Array[Color] = []
	for zi in range(SEGMENTOS + 1):
		for xi in range(SEGMENTOS + 1):
			var x := -meio + float(xi) * passo
			var z := -meio + float(zi) * passo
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
	mat_chao.albedo_color = Color(0.35, 0.55, 0.32)
	mat_chao.roughness = 1.0
	plano.material = mat_chao
	chao.mesh = plano
	chao.position.y = -3.5
	return {"malha": mi, "corpo": corpo, "chao": chao}
