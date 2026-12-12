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

# Grade de ruas da Cidade em Ruínas (v15): avenidas horizontais e
# ruas verticais pintadas no chão, com faixas por código.
const RUAS_CIDADE_Z := [-14.0, 0.0, 14.0]
const RUAS_CIDADE_X := [-60.0, -30.0, 0.0, 30.0, 60.0]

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
	# Cidade em Ruínas (v15): concreto e asfalto, relevo baixo para
	# as ruas e os prédios quebrados dominarem a paisagem.
	"cidade": {
		"grama": Color(0.34, 0.35, 0.37), "grama_clara": Color(0.45, 0.46, 0.47),
		"terra": Color(0.15, 0.15, 0.17), "chao": Color(0.20, 0.20, 0.22),
		"claro_altura": Color(0.58, 0.56, 0.52), "amp": 0.45,
	},
	# Ilha Tropical (v17): areia clara com manchas de grama no
	# centro e o mar azul como chão distante ao redor.
	"ilha": {
		"grama": Color(0.92, 0.82, 0.58), "grama_clara": Color(0.97, 0.89, 0.68),
		"terra": Color(0.80, 0.66, 0.42), "chao": Color(0.08, 0.42, 0.72),
		"claro_altura": Color(0.98, 0.92, 0.74), "amp": 0.55,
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
	if tema_atual == "ilha":
		# Ilha (v17): as bordas DESCEM para a praia e o mar, em vez
		# de subir — a areia encontra a água ao redor do mapa.
		return h * amp - smoothstep(0.80, 1.08, d) * 5.2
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

static func _ruido_terreno(x: float, z: float, escala: float) -> float:
	# Ruído determinístico por código (sem textura em arquivo): duas
	# ondas cruzadas + um hash suave dos vértices para manchas.
	var a := 0.5 + 0.5 * sin(x * escala + sin(z * escala * 0.73) * 1.7)
	var b := 0.5 + 0.5 * cos(z * escala * 1.13 + sin(x * escala * 0.61) * 1.3)
	var hash_v := fposmod(sin(x * 12.9898 + z * 78.233) * 43758.5453, 1.0)
	return clampf(a * 0.42 + b * 0.38 + hash_v * 0.20, 0.0, 1.0)

static func _cor_vertice(x: float, z: float, h: float) -> Color:
	var p := Vector2(x, z)
	var tema: Dictionary = TEMAS[tema_atual]
	var grama: Color = tema["grama"]
	var grama_clara: Color = tema["grama_clara"]
	var terra: Color = tema["terra"]
	# Textura desenhada no chão (v14): manchas grandes + grão fino
	# por vértice; o shader do terreno acrescenta detalhe por pixel.
	var manchas := _ruido_terreno(x, z, 0.16)
	var grao := _ruido_terreno(x + 37.0, z - 19.0, 0.85)
	var cor := grama.lerp(grama_clara, clampf(manchas * 0.72 + grao * 0.22, 0.0, 1.0))
	if grao > 0.82:
		cor = cor.lerp(terra, 0.20)
	elif grao < 0.16:
		cor = cor.darkened(0.16)
	# Clareia com a altitude.
	cor = cor.lerp(tema["claro_altura"], clampf(h / 8.0, 0.0, 0.5))
	if tema_atual == "ilha":
		# Ilha (v17): areia clara, manchas de grama tropical no
		# centro, areia molhada escura perto do mar e caminho de
		# terra batida entre as bases.
		var d_ilha := Vector2(x / (LARGURA * 0.5), z / (PROFUNDIDADE * 0.5)).length()
		var cor_ilha := grama.lerp(grama_clara, clampf(manchas * 0.7 + grao * 0.25, 0.0, 1.0))
		var centro := 1.0 - smoothstep(0.45, 0.85, d_ilha)
		if manchas > 0.52:
			cor_ilha = cor_ilha.lerp(Color(0.22, 0.58, 0.28), centro * clampf((manchas - 0.52) * 1.8, 0.0, 0.75))
		cor_ilha = cor_ilha.lerp(Color(0.72, 0.58, 0.38), smoothstep(0.82, 1.0, d_ilha) * 0.65)
		var dist_estrada_ilha := 999.0
		for e in ESTRADAS:
			dist_estrada_ilha = minf(dist_estrada_ilha, _dist_ponto_segmento(p, e[0], e[1]))
		if dist_estrada_ilha < 2.4:
			return terra.lerp(terra.lightened(0.18), grao * 0.55)
		if dist_estrada_ilha < 3.15:
			cor_ilha = cor_ilha.lerp(terra, 1.0 - smoothstep(2.4, 3.15, dist_estrada_ilha))
		return cor_ilha
	if tema_atual == "cidade":
		# Ruas de asfalto da Cidade (v15): grade de avenidas com
		# calçada clara nas bordas; fora delas, concreto manchado.
		var dist_rua := 999.0
		for rz in RUAS_CIDADE_Z:
			dist_rua = minf(dist_rua, absf(z - float(rz)))
		for rx in RUAS_CIDADE_X:
			dist_rua = minf(dist_rua, absf(x - float(rx)))
		if dist_rua < 3.1:
			return terra.lerp(Color(0.24, 0.24, 0.27), grao * 0.65)
		if dist_rua < 3.85:
			return Color(0.62, 0.61, 0.58).lerp(Color(0.48, 0.47, 0.45), grao * 0.5)
		return cor
	# Estrada de terra perto dos caminhos entre bases, com borda
	# suave para não parecer um corte reto no chão.
	var dist_estrada := 999.0
	for e in ESTRADAS:
		dist_estrada = minf(dist_estrada, _dist_ponto_segmento(p, e[0], e[1]))
	if dist_estrada < 2.4:
		var terra_textura := terra.lerp(terra.lightened(0.16), grao * 0.55)
		return terra_textura
	if dist_estrada < 3.15:
		cor = cor.lerp(terra, 1.0 - smoothstep(2.4, 3.15, dist_estrada))
	return cor

## Zonas de água do tema (v14): só visual, sem colisão e sem mudar
## caminho/altura das unidades. `centro`/`raio` são elipses em XZ.
static func zonas_agua() -> Array:
	match tema_atual:
		"planicie":
			return [
				{"centro": Vector2(-38, 15), "raio": Vector2(13, 6), "tipo": "lago"},
				{"centro": Vector2(40, -16), "raio": Vector2(11, 5), "tipo": "lago"},
			]
		"selva":
			return [
				{"centro": Vector2(-42, -15), "raio": Vector2(12, 6), "tipo": "lago"},
				{"centro": Vector2(38, 15), "raio": Vector2(10, 5), "tipo": "lago"},
			]
		"pantano":
			return [
				{"centro": Vector2(-38, 14), "raio": Vector2(15, 7), "tipo": "poca"},
				{"centro": Vector2(2, -16), "raio": Vector2(14, 6), "tipo": "poca"},
				{"centro": Vector2(43, 14), "raio": Vector2(13, 6), "tipo": "poca"},
			]
		"neve":
			return [
				{"centro": Vector2(-38, 14), "raio": Vector2(13, 6), "tipo": "congelado"},
				{"centro": Vector2(40, -15), "raio": Vector2(11, 5), "tipo": "congelado"},
			]
		_:
			return []

static func _rio_visual() -> Dictionary:
	match tema_atual:
		"planicie":
			return {"z": -18.0, "largura": 4.6, "amplitude": 2.2, "tipo": "rio"}
		"selva":
			return {"z": 17.0, "largura": 5.2, "amplitude": 2.8, "tipo": "rio"}
		"pantano":
			return {"z": -19.0, "largura": 4.2, "amplitude": 2.0, "tipo": "rio"}
		_:
			return {}

static func _ponto_em_agua(p: Vector2) -> bool:
	for zona in zonas_agua():
		var centro: Vector2 = zona["centro"]
		var raio: Vector2 = zona["raio"]
		var q := Vector2((p.x - centro.x) / raio.x, (p.y - centro.y) / raio.y)
		if q.length() < 1.18:
			return true
	var rio := _rio_visual()
	if not rio.is_empty():
		var z_rio := float(rio["z"]) + sin(p.x * 0.055) * float(rio["amplitude"])
		if absf(p.y - z_rio) < float(rio["largura"]) * 0.72:
			return true
	return false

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
	# Textura procedural do chão (v14): shader por código sobre a
	# cor de vértice — manchas e grão por pixel, sem imagem externa.
	var shader_chao := Shader.new()
	shader_chao.code = """
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx, cull_disabled;
uniform float rugosidade : hint_range(0.0, 1.0) = 0.95;
uniform float metalico : hint_range(0.0, 1.0) = 0.0;
uniform float intensidade_detalhe : hint_range(0.0, 0.5) = 0.18;
uniform float brilho_cintilante : hint_range(0.0, 0.6) = 0.0;
varying vec3 pos_mundo;
float hash_chao(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido_chao(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash_chao(i), hash_chao(i + vec2(1.0, 0.0)), f.x),
		mix(hash_chao(i + vec2(0.0, 1.0)), hash_chao(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() { pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float manchas = ruido_chao(pos_mundo.xz * 0.16);
	float grao = ruido_chao(pos_mundo.xz * 0.92);
	float fino = ruido_chao(pos_mundo.xz * 3.4);
	float detalhe = 1.0 - intensidade_detalhe + manchas * intensidade_detalhe * 1.18 + (grao - 0.5) * intensidade_detalhe * 0.58 + (fino - 0.5) * intensidade_detalhe * 0.30;
	vec3 cor = COLOR.rgb * detalhe;
	// v20: encosta íngreme ganha tom de pedra/terra exposta
	// (pela inclinação da normal), sem mudar altura nem caminho.
	float inclinacao = clamp(1.0 - NORMAL.y, 0.0, 1.0);
	float pedra = smoothstep(0.10, 0.42, inclinacao);
	cor = mix(cor, cor * vec3(0.72, 0.66, 0.60) + vec3(0.05, 0.04, 0.03), pedra * 0.65);
	ALBEDO = cor;
	ROUGHNESS = mix(rugosidade, 1.0, pedra * 0.5);
	METALLIC = metalico;
	SPECULAR = 0.36;
	// Cintilância fina (neve/orbital): pontinhos que acendem
	// conforme o ângulo, como cristal/gelo no sol.
	float cintila = step(0.985, fino) * brilho_cintilante;
	EMISSION = vec3(0.85, 0.92, 1.0) * cintila;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader_chao
	var rugosidade := 0.95
	var metalico := 0.0
	var detalhe := 0.12
	match tema_atual:
		"orbital":
			rugosidade = 0.42
			metalico = 0.38
			detalhe = 0.10
		"neve":
			rugosidade = 0.62
		"pantano":
			rugosidade = 0.55
			detalhe = 0.22
		"deserto":
			rugosidade = 1.0
			detalhe = 0.24
		"cidade":
			rugosidade = 0.82
			detalhe = 0.20
	mat.set_shader_parameter("rugosidade", rugosidade)
	mat.set_shader_parameter("metalico", metalico)
	mat.set_shader_parameter("intensidade_detalhe", detalhe)
	# v20: neve e orbital cintilam de leve; os outros temas, não.
	mat.set_shader_parameter("brilho_cintilante", 0.5 if tema_atual == "neve" else (0.3 if tema_atual == "orbital" else 0.0))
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
	return {"malha": mi, "corpo": corpo, "chao": chao,
		"agua": _construir_agua(), "marcacoes": _construir_marcacoes_estrada()}

static func _material_agua(congelado: bool) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode blend_mix, depth_prepass_alpha, diffuse_lambert, specular_schlick_ggx, cull_disabled;
uniform vec4 cor_profunda : source_color = vec4(0.03, 0.28, 0.48, 0.78);
uniform vec4 cor_clara : source_color = vec4(0.35, 0.78, 0.95, 0.88);
uniform float congelado : hint_range(0.0, 1.0) = 0.0;
uniform float velocidade = 1.0;
varying vec3 pos_mundo;
float hash_agua(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido_agua(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash_agua(i), hash_agua(i + vec2(1.0, 0.0)), f.x),
		mix(hash_agua(i + vec2(0.0, 1.0)), hash_agua(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float onda = sin(TIME * 1.7 * velocidade + pos_mundo.x * 0.55 + pos_mundo.z * 0.8);
	VERTEX.y += onda * 0.035 * (1.0 - congelado);
}
void fragment() {
	vec2 p = pos_mundo.xz;
	float ondulacao = ruido_agua(p * 0.42 + vec2(TIME * 0.16 * velocidade, -TIME * 0.11 * velocidade));
	// v20: segunda camada fina cruzando a primeira — a água
	// parece se mexer de verdade, não só deslizar uma textura.
	float ondulacao2 = ruido_agua(p * 1.35 + vec2(-TIME * 0.23 * velocidade, TIME * 0.19 * velocidade));
	ondulacao = clamp(ondulacao * 0.72 + ondulacao2 * 0.42, 0.0, 1.0);
	float brilho = pow(ondulacao, 3.0) * (1.0 - congelado);
	// Espuma cintilante nas cristas das ondinhas.
	float espuma = smoothstep(0.86, 0.98, ondulacao2) * (1.0 - congelado) * 0.35;
	vec3 cor = mix(cor_profunda.rgb, cor_clara.rgb, clamp(ondulacao * 0.72 + brilho * 0.55, 0.0, 1.0));
	float fissura = smoothstep(0.035, 0.0, abs(ruido_agua(p * 0.30) - 0.5));
	cor = mix(cor, vec3(0.96, 0.99, 1.0), fissura * congelado * 0.72);
	ALBEDO = cor;
	ALPHA = mix(cor_profunda.a, cor_clara.a, ondulacao);
	ROUGHNESS = mix(0.07, 0.20, congelado);
	METALLIC = 0.04;
	SPECULAR = 0.92;
	NORMAL_MAP = vec3(0.5 + sin(p.x * 1.7 + TIME * velocidade) * 0.10 * (1.0 - congelado),
		0.5 + cos(p.y * 1.9 - TIME * 0.8 * velocidade) * 0.10 * (1.0 - congelado), 1.0);
	NORMAL_MAP_DEPTH = 0.42;
	EMISSION = cor_clara.rgb * brilho * 0.16 + vec3(0.9, 0.97, 1.0) * espuma;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var profunda := Color(0.03, 0.28, 0.48, 0.78)
	var clara := Color(0.35, 0.78, 0.95, 0.88)
	match tema_atual:
		"selva":
			profunda = Color(0.02, 0.30, 0.28, 0.80)
			clara = Color(0.28, 0.82, 0.62, 0.88)
		"pantano":
			profunda = Color(0.02, 0.20, 0.13, 0.86)
			clara = Color(0.20, 0.58, 0.34, 0.90)
		"neve":
			profunda = Color(0.28, 0.56, 0.88, 0.95)
			clara = Color(0.72, 0.88, 1.0, 0.97)
	mat.set_shader_parameter("cor_profunda", profunda)
	mat.set_shader_parameter("cor_clara", clara)
	mat.set_shader_parameter("congelado", 1.0 if congelado else 0.0)
	mat.set_shader_parameter("velocidade", 0.75 if tema_atual == "pantano" else 1.0)
	return mat

static func _malha_de_triangulos(vertices: Array[Vector3], indices: Array[int], mat: Material, nome: String) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for idx in indices:
		st.add_vertex(vertices[idx])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func _elipse_terreno(centro: Vector2, raio: Vector2, desloc_y: float, mat: Material, nome: String) -> MeshInstance3D:
	var vertices: Array[Vector3] = [Vector3(centro.x, altura(centro.x, centro.y) + desloc_y, centro.y)]
	var indices: Array[int] = []
	var aneis := 5
	var setores := 40
	for anel in range(1, aneis + 1):
		var fracao := float(anel) / float(aneis)
		for setor in range(setores):
			var ang := TAU * float(setor) / float(setores)
			var x := centro.x + cos(ang) * raio.x * fracao
			var z := centro.y + sin(ang) * raio.y * fracao
			vertices.append(Vector3(x, altura(x, z) + desloc_y, z))
	for setor in range(setores):
		var prox := (setor + 1) % setores
		indices.append_array([0, 1 + setor, 1 + prox])
	for anel in range(1, aneis):
		var inicio := 1 + (anel - 1) * setores
		var inicio_fora := 1 + anel * setores
		for setor in range(setores):
			var prox := (setor + 1) % setores
			indices.append_array([inicio + setor, inicio_fora + setor, inicio + prox])
			indices.append_array([inicio + prox, inicio_fora + setor, inicio_fora + prox])
	return _malha_de_triangulos(vertices, indices, mat, nome)

static func _fita_terreno(pontos: Array[Vector2], largura: float, desloc_y: float, mat: Material, nome: String) -> MeshInstance3D:
	var vertices: Array[Vector3] = []
	var indices: Array[int] = []
	for i in range(pontos.size()):
		var anterior: Vector2 = pontos[maxi(0, i - 1)]
		var proximo: Vector2 = pontos[mini(pontos.size() - 1, i + 1)]
		var direcao := (proximo - anterior).normalized()
		var perp := Vector2(-direcao.y, direcao.x) * largura * 0.5
		for lado in [-1.0, 1.0]:
			var p: Vector2 = pontos[i] + perp * lado
			vertices.append(Vector3(p.x, altura(p.x, p.y) + desloc_y, p.y))
		if i > 0:
			var a := (i - 1) * 2
			indices.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3])
	return _malha_de_triangulos(vertices, indices, mat, nome)

static func _construir_agua() -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "AguaVisualV14"
	raiz.set_meta("tema", tema_atual)
	var zonas := zonas_agua()
	var rio := _rio_visual()
	raiz.set_meta("lagos", zonas.size())
	raiz.set_meta("rios", 0 if rio.is_empty() else 1)
	raiz.set_meta("congelado", tema_atual == "neve" and not zonas.is_empty())
	if tema_atual == "ilha":
		# Mar da Ilha Tropical (v17): plano de água animada (shader
		# com TIME) ao redor da areia + faixas de espuma branca que
		# acompanham o relevo nas praias norte/sul. Só visual.
		raiz.set_meta("mar", true)
		var mar := MeshInstance3D.new()
		mar.name = "MarIlhaV17"
		var plano_mar := PlaneMesh.new()
		plano_mar.size = Vector2(560, 560)
		plano_mar.material = _material_agua(false)
		mar.mesh = plano_mar
		mar.position.y = -1.15
		mar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(mar)
		var mat_espuma := _material_agua(false)
		mat_espuma.set_shader_parameter("cor_profunda", Color(0.75, 0.92, 1.0, 0.55))
		mat_espuma.set_shader_parameter("cor_clara", Color(1.0, 1.0, 1.0, 0.92))
		mat_espuma.set_shader_parameter("velocidade", 1.6)
		for lado_z in [-1.0, 1.0]:
			for faixa in range(3):
				var pontos_espuma: Array[Vector2] = []
				for i in range(41):
					var x_e := -80.0 + 160.0 * float(i) / 40.0
					var z_e: float = lado_z * (21.5 + 2.6 * float(faixa)) + sin(x_e * 0.09 + float(faixa) * 1.7) * 1.1
					pontos_espuma.append(Vector2(x_e, z_e))
				raiz.add_child(_fita_terreno(pontos_espuma, 1.5 - 0.3 * float(faixa), 0.16, mat_espuma, "EspumaOndaV17_%d_%d" % [int(lado_z), faixa]))
		return raiz
	if zonas.is_empty() and rio.is_empty():
		return raiz
	var cor_margem := Color(0.72, 0.62, 0.42)
	match tema_atual:
		"selva":
			cor_margem = Color(0.36, 0.30, 0.18)
		"pantano":
			cor_margem = Color(0.24, 0.22, 0.14)
		"neve":
			cor_margem = Color(0.52, 0.66, 0.84)
	var mat_margem := _mat(cor_margem, 0.92)
	var mat_agua := _material_agua(tema_atual == "neve")
	var indice_zona := 0
	for zona in zonas:
		var centro: Vector2 = zona["centro"]
		var raio: Vector2 = zona["raio"]
		raiz.add_child(_elipse_terreno(centro, raio * 1.14, 0.045, mat_margem, "MargemAguaV14_%d" % indice_zona))
		var nome_lago := "LagoCongeladoV14" if String(zona["tipo"]) == "congelado" else "LagoV14"
		raiz.add_child(_elipse_terreno(centro, raio, 0.105, mat_agua, "%s_%d" % [nome_lago, indice_zona]))
		indice_zona += 1
	if not rio.is_empty():
		var pontos: Array[Vector2] = []
		for i in range(41):
			var x := -78.0 + 156.0 * float(i) / 40.0
			var z := float(rio["z"]) + sin(x * 0.055) * float(rio["amplitude"])
			pontos.append(Vector2(x, z))
		raiz.add_child(_fita_terreno(pontos, float(rio["largura"]) * 1.28, 0.04, mat_margem, "MargemRioV14_0"))
		raiz.add_child(_fita_terreno(pontos, float(rio["largura"]), 0.10, mat_agua, "RioV14_0"))
	return raiz

static func _construir_marcacoes_estrada() -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "MarcacoesEstradaV14"
	raiz.set_meta("tema", tema_atual)
	var cor_lateral := Color(0.94, 0.92, 0.82)
	var cor_central := Color(1.0, 0.78, 0.22)
	if tema_atual == "orbital":
		cor_lateral = Color(0.25, 0.90, 1.0)
		cor_central = Color(1.0, 0.72, 0.20)
	elif tema_atual == "vulcao":
		cor_lateral = Color(1.0, 0.55, 0.25)
	var mat_lateral := _mat(cor_lateral, 0.55)
	var mat_central := _mat(cor_central, 0.55)
	if tema_atual == "orbital" or tema_atual == "vulcao":
		for mat in [mat_lateral, mat_central]:
			mat.emission_enabled = true
			mat.emission = mat.albedo_color
			mat.emission_energy_multiplier = 1.15
	if tema_atual == "cidade":
		return _marcacoes_cidade(raiz, mat_lateral, mat_central)
	var total_faixas := 0
	var total_tracejadas := 0
	for estrada in ESTRADAS:
		var a: Vector2 = estrada[0]
		var b: Vector2 = estrada[1]
		var direcao := (b - a).normalized()
		var perp := Vector2(-direcao.y, direcao.x)
		var comprimento := a.distance_to(b)
		var inicio := 5.0
		var fim := comprimento - 5.0
		if fim <= inicio:
			continue
		for lado in [-1.85, 1.85]:
			var pontos: Array[Vector2] = []
			var passos := maxi(2, int((fim - inicio) / 3.0))
			for i in range(passos + 1):
				var d := lerpf(inicio, fim, float(i) / float(passos))
				pontos.append(a + direcao * d + perp * lado)
			raiz.add_child(_fita_terreno(pontos, 0.20, 0.065, mat_lateral, "FaixaLateralEstradaV14_%d" % total_faixas))
			total_faixas += 1
		var d_tracejada := inicio + 1.0
		while d_tracejada + 1.7 <= fim:
			var pontos_traco: Array[Vector2] = [
				a + direcao * d_tracejada,
				a + direcao * (d_tracejada + 0.85),
				a + direcao * (d_tracejada + 1.7),
			]
			raiz.add_child(_fita_terreno(pontos_traco, 0.24, 0.075, mat_central, "LinhaCentralTracejadaV14_%d" % total_tracejadas))
			total_tracejadas += 1
			d_tracejada += 3.4
	raiz.set_meta("faixas_laterais", total_faixas)
	raiz.set_meta("linhas_tracejadas", total_tracejadas)
	return raiz

## Faixas das ruas da Cidade (v15): linhas laterais contínuas e
## tracejado central amarelo nas avenidas e nas ruas verticais.
static func _marcacoes_cidade(raiz: Node3D, mat_lateral: Material, mat_central: Material) -> Node3D:
	var total := 0
	for rz in RUAS_CIDADE_Z:
		for lado in [-2.85, 2.85]:
			var pontos: Array[Vector2] = []
			for i in range(17):
				pontos.append(Vector2(-80.0 + float(i) * 10.0, float(rz) + lado))
			raiz.add_child(_fita_terreno(pontos, 0.18, 0.065, mat_lateral, "FaixaLateralCidadeV15_%d" % total))
			total += 1
		var x := -78.0
		while x + 2.6 <= 78.0:
			var traco: Array[Vector2] = [Vector2(x, float(rz)), Vector2(x + 1.3, float(rz)), Vector2(x + 2.6, float(rz))]
			raiz.add_child(_fita_terreno(traco, 0.28, 0.075, mat_central, "FaixaCentralCidadeV15_%d" % total))
			total += 1
			x += 6.0
	for rx in RUAS_CIDADE_X:
		for lado in [-2.85, 2.85]:
			var pontos_v: Array[Vector2] = []
			for i in range(13):
				pontos_v.append(Vector2(float(rx) + lado, -30.0 + float(i) * 5.0))
			raiz.add_child(_fita_terreno(pontos_v, 0.18, 0.065, mat_lateral, "FaixaLateralCidadeV15_%d" % total))
			total += 1
		var z := -28.0
		while z + 2.2 <= 28.0:
			var traco_v: Array[Vector2] = [Vector2(float(rx), z), Vector2(float(rx), z + 1.1), Vector2(float(rx), z + 2.2)]
			raiz.add_child(_fita_terreno(traco_v, 0.28, 0.075, mat_central, "FaixaCentralCidadeV15_%d" % total))
			total += 1
			z += 5.0
	raiz.set_meta("ruas_cidade", RUAS_CIDADE_Z.size() + RUAS_CIDADE_X.size())
	raiz.set_meta("faixas_cidade", total)
	raiz.set_meta("faixas_laterais", total)
	raiz.set_meta("linhas_tracejadas", total)
	return raiz

## Decorações do tema (v13: o dobro na qualidade alta, com rotação
## e escala variadas). Posições determinísticas (mesma semente por
## tema), longe das bases e das estradas. Na qualidade Baixa a
## batalha pede menos; na Alta são 52 objetos + postes das estradas.
static func decoracoes(quantidade: int = 52) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Decoracoes"
	raiz.set_meta("quantidade_pedida", quantidade)
	raiz.set_meta("tema", tema_atual)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234 + tema_atual.hash()
	var colocadas := 0
	var tentativas := 0
	while colocadas < quantidade and tentativas < quantidade * 22:
		tentativas += 1
		var x := rng.randf_range(-76.0, 76.0)
		var z := rng.randf_range(-26.0, 26.0)
		if tema_atual == "cidade" and colocadas % 5 in [0, 1]:
			# Prédios quebrados ficam ao fundo (v15): não tampam a luta.
			z = rng.randf_range(-26.0, -10.0)
		var p := Vector2(x, z)
		var perto := false
		for b in bases_pos:
			if p.distance_to(b) < 11.0:
				perto = true
				break
		if perto or _ponto_em_agua(p):
			continue
		for e in ESTRADAS:
			if _dist_ponto_segmento(p, e[0], e[1]) < 3.6:
				perto = true
				break
		if tema_atual == "cidade":
			# Nada nasce no meio das ruas da grade (v15).
			for rz in RUAS_CIDADE_Z:
				if absf(z - float(rz)) < 5.4:
					perto = true
			for rx in RUAS_CIDADE_X:
				if absf(x - float(rx)) < 5.4:
					perto = true
		if perto:
			continue
		var y := altura(x, z)
		var objeto: Node3D = null
		match tema_atual:
			"ilha":
				# Ilha Tropical (v17): palmeiras, conchas e arbustos
				# floridos espalhados pela areia.
				match colocadas % 5:
					0, 1:
						objeto = _palmeira(Vector3(x, y, z), rng.randf_range(1.0, 1.5))
					2:
						objeto = _conchas(Vector3(x, y, z), rng.randf_range(0.9, 1.5))
					3:
						objeto = _arbusto(Vector3(x, y, z), rng.randf_range(0.9, 1.4), Color(0.16, 0.55, 0.26))
					_:
						objeto = _flores(Vector3(x, y, z), rng.randf_range(0.9, 1.4))
			"cidade":
				match colocadas % 5:
					0, 1:
						objeto = _predio_quebrado(Vector3(x, y, z), rng.randf_range(0.9, 1.35))
					2:
						objeto = _poste_cidade(Vector3(x, y, z), rng.randf_range(0.9, 1.25))
					3:
						objeto = _escombros(Vector3(x, y, z), rng.randf_range(0.9, 1.6))
					_:
						objeto = _carro_queimado(Vector3(x, y, z), rng.randf_range(0.9, 1.3)) if colocadas % 10 == 4 else _escombros(Vector3(x, y, z), rng.randf_range(0.8, 1.4))
			"orbital":
				match colocadas % 4:
					0:
						objeto = _antena_orbital(Vector3(x, y, z), rng.randf_range(1.0, 1.6))
					1:
						objeto = _painel_solar(Vector3(x, y, z), rng.randf_range(0.9, 1.4))
					2:
						objeto = _luz_pista(Vector3(x, y, z), rng.randf_range(0.9, 1.3))
					_:
						objeto = _caixa_orbital(Vector3(x, y, z), rng.randf_range(0.9, 1.5))
			"pantano":
				match colocadas % 4:
					0:
						objeto = _poca_brilho(Vector3(x, y, z), rng.randf_range(1.2, 2.2))
					1:
						objeto = _arvore_retorcida(Vector3(x, y, z), rng.randf_range(1.0, 1.7))
					2:
						objeto = _ruina_pantano(Vector3(x, y, z), rng.randf_range(0.9, 1.4))
					_:
						objeto = _cogumelo(Vector3(x, y, z), rng.randf_range(0.8, 1.5))
			"selva":
				match colocadas % 4:
					0, 1:
						objeto = _pinheiro(Vector3(x, y, z), rng.randf_range(1.5, 2.4), false)
					2:
						objeto = _ruina(Vector3(x, y, z), rng.randf_range(0.9, 1.5))
					_:
						objeto = _arbusto(Vector3(x, y, z), rng.randf_range(1.0, 1.8), Color(0.08, 0.38, 0.14))
			"vulcao":
				match colocadas % 3:
					0:
						objeto = _lava(Vector3(x, y, z), rng.randf_range(1.2, 2.4))
					1:
						objeto = _pedra_vulcanica(Vector3(x, y, z), rng.randf_range(0.8, 1.8))
					_:
						objeto = _brasa(Vector3(x, y, z), rng.randf_range(0.8, 1.5))
			"deserto":
				match colocadas % 4:
					0:
						objeto = _cacto(Vector3(x, y, z), rng.randf_range(0.8, 1.4))
					1, 2:
						objeto = _pedra(Vector3(x, y, z), rng.randf_range(0.8, 2.0))
					_:
						objeto = _arbusto(Vector3(x, y, z), rng.randf_range(0.7, 1.2), Color(0.48, 0.42, 0.20))
			"neve":
				match colocadas % 4:
					0, 1:
						objeto = _pinheiro(Vector3(x, y, z), rng.randf_range(0.9, 1.5), true)
					2:
						objeto = _cristal(Vector3(x, y, z), rng.randf_range(0.8, 1.6))
					_:
						objeto = _pedra(Vector3(x, y, z), rng.randf_range(0.7, 1.4), true)
			_: # Planície: pinheiros, pedras, arbustos e flores.
				match colocadas % 4:
					0, 1:
						objeto = _pinheiro(Vector3(x, y, z), rng.randf_range(0.9, 1.6), false)
					2:
						objeto = _arbusto(Vector3(x, y, z), rng.randf_range(0.9, 1.5), Color(0.16, 0.45, 0.18))
					_:
						objeto = _flores(Vector3(x, y, z), rng.randf_range(0.9, 1.5)) if colocadas % 8 == 3 else _pedra(Vector3(x, y, z), rng.randf_range(0.7, 1.5))
		if objeto == null:
			continue
		objeto.name = "Decoracao_%d" % colocadas
		_sem_sombra(objeto)
		objeto.rotation.y = rng.randf_range(0.0, TAU)
		# Variação leve de proporção: nenhum objeto é clone exato.
		objeto.scale = objeto.scale * Vector3(rng.randf_range(0.88, 1.16), rng.randf_range(0.92, 1.18), rng.randf_range(0.88, 1.16))
		raiz.add_child(objeto)
		colocadas += 1
	if tema_atual == "ilha":
		# Farol com luz girando ao fundo + barcos encalhados nas
		# praias (v17): posições fixas, longe das bases e da luta.
		var farol := _farol_ilha(Vector3(38, altura(38, -21), -21))
		raiz.add_child(farol)
		for pos_barco in [Vector2(-44, 19), Vector2(52, 20), Vector2(-8, -22)]:
			var barco := _barco_encalhado(Vector3(pos_barco.x, altura(pos_barco.x, pos_barco.y), pos_barco.y), 1.15)
			barco.rotation.y = rng.randf_range(0.0, TAU)
			raiz.add_child(barco)
		raiz.set_meta("farol", true)
		raiz.set_meta("barcos", 3)
	raiz.set_meta("quantidade_colocada", colocadas)
	_adicionar_postes_estrada(raiz)
	return raiz

## Decorações colocadas pelo jogador no editor avançado (v16):
## árvore, pedra, prédio, lago e poste nas posições salvas.
## Só visual: fora da navegação, sem colisão e sem mudar regras.
static func decoracoes_personalizadas(lista: Array) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "DecoracoesPersonalizadasV16"
	var colocadas := 0
	for item in lista:
		if not (item is Dictionary):
			continue
		var d: Dictionary = item
		var tipo := String(d.get("tipo", ""))
		var x := clampf(float(d.get("x", 0.0)), -76.0, 76.0)
		var z := clampf(float(d.get("z", 0.0)), -26.0, 26.0)
		var pos := Vector3(x, altura(x, z), z)
		var objeto: Node3D = null
		match tipo:
			"arvore":
				objeto = _pinheiro(pos, 1.45, tema_atual == "neve")
			"pedra":
				objeto = _pedra(pos, 1.55, tema_atual == "neve")
			"predio":
				objeto = _predio_quebrado(pos, 0.82)
			"poste":
				objeto = _poste_cidade(pos, 1.0)
			"lago":
				objeto = Node3D.new()
				objeto.position = pos
				var margem := _elipse_terreno(Vector2(x, z), Vector2(5.4, 3.4), 0.075, _mat(Color(0.55, 0.46, 0.30), 0.95), "MargemLagoEditorV16")
				margem.position = Vector3(-x, -pos.y, -z)
				objeto.add_child(margem)
				var agua := _elipse_terreno(Vector2(x, z), Vector2(4.8, 2.9), 0.13, _material_agua(tema_atual == "neve"), "LagoEditorV16")
				agua.position = Vector3(-x, -pos.y, -z)
				objeto.add_child(agua)
		if objeto == null:
			continue
		objeto.name = "DecoracaoEditor_" + tipo
		objeto.set_meta("tipo_decoracao_editor", tipo)
		objeto.set_meta("posicao_editor", Vector2(x, z))
		_sem_sombra(objeto)
		raiz.add_child(objeto)
		colocadas += 1
	raiz.set_meta("quantidade_colocada", colocadas)
	return raiz

## Postes/luzes ao longo das estradas entre bases (v13): marcam o
## caminho e dão escala ao mapa. Cor e brilho seguem o tema.
static func _adicionar_postes_estrada(raiz: Node3D) -> void:
	var cor := Color(1.0, 0.82, 0.38)
	match tema_atual:
		"orbital":
			cor = Color(0.25, 0.90, 1.0)
		"vulcao":
			cor = Color(1.0, 0.42, 0.12)
		"pantano", "selva":
			cor = Color(0.55, 1.0, 0.55)
		"neve":
			cor = Color(0.75, 0.90, 1.0)
		"cidade":
			cor = Color(1.0, 0.72, 0.34)
	var mat_poste := _mat(Color(0.18, 0.20, 0.24), 0.65)
	var mat_luz := _mat(cor, 0.35)
	(mat_luz as StandardMaterial3D).emission_enabled = true
	(mat_luz as StandardMaterial3D).emission = cor
	(mat_luz as StandardMaterial3D).emission_energy_multiplier = 1.7
	raiz.set_meta("material_luz_postes", mat_luz)
	raiz.set_meta("cor_luz_postes", cor)
	var total := 0
	for e in ESTRADAS:
		var a: Vector2 = e[0]
		var b: Vector2 = e[1]
		var direcao := (b - a).normalized()
		var perpendicular := Vector2(-direcao.y, direcao.x)
		for i in range(1, 5):
			var t := float(i) / 5.0
			var lado := 1.0 if i % 2 == 0 else -1.0
			var p := a.lerp(b, t) + perpendicular * 3.1 * lado
			var poste := Node3D.new()
			poste.name = "PosteEstrada"
			poste.position = Vector3(p.x, altura(p.x, p.y), p.y)
			_cilindro_no(poste, 0.07, 0.10, 1.5, Vector3(0, 0.75, 0), mat_poste)
			var lampada := MeshInstance3D.new()
			lampada.name = "LampadaPosteEstradaV14"
			var esf := SphereMesh.new()
			esf.radius = 0.20
			esf.height = 0.40
			lampada.mesh = esf
			lampada.position.y = 1.62
			lampada.material_override = mat_luz
			poste.add_child(lampada)
			if tema_atual == "neve":
				_acumulo_neve(poste, Vector3(0, 1.84, 0), Vector3(0.30, 0.10, 0.30))
			_sem_sombra(poste)
			raiz.add_child(poste)
			total += 1
	raiz.set_meta("postes_estrada", total)

static func _sem_sombra(no: Node) -> void:
	if no is MeshInstance3D:
		(no as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for filho in no.get_children():
		_sem_sombra(filho)

static func _mat(cor: Color, rugosidade: float = 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = rugosidade
	return m

static func _caixa_no(pai: Node3D, tamanho: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = tamanho
	mi.mesh = caixa
	mi.position = pos
	mi.material_override = mat
	pai.add_child(mi)
	return mi

static func _cilindro_no(pai: Node3D, raio_top: float, raio_base: float, h: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = raio_top
	cil.bottom_radius = raio_base
	cil.height = h
	mi.mesh = cil
	mi.position = pos
	mi.material_override = mat
	pai.add_child(mi)
	return mi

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

## Cidade em Ruínas (v15): prédio quebrado ao fundo — corpo de
## concreto, janelas escuras (algumas acesas), topo desabado,
## rachaduras e lajes expostas. Tudo por código, sem colisão.
static func _predio_quebrado(pos: Vector3, escala: float) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.scale = Vector3.ONE * escala
	n.set_meta("tipo_decoracao", "predio_quebrado_v15")
	var semente := fposmod(sin(pos.x * 12.9898 + pos.z * 78.233) * 43758.5453, 1.0)
	var largura := 5.2 + semente * 2.8
	var altura_predio := 7.5 + fposmod(semente * 7.31, 1.0) * 7.5
	var profundidade := 4.2 + fposmod(semente * 3.17, 1.0) * 1.8
	var tons := [Color(0.42, 0.40, 0.38), Color(0.48, 0.42, 0.36), Color(0.38, 0.40, 0.44), Color(0.52, 0.46, 0.40)]
	var concreto := _mat(tons[int(semente * 4.0) % 4], 0.92)
	var concreto_escuro := _mat(Color(0.24, 0.23, 0.22), 0.95)
	var janela := _mat(Color(0.08, 0.11, 0.16), 0.35)
	var janela_acesa := _mat(Color(1.0, 0.72, 0.30), 0.4)
	(janela_acesa as StandardMaterial3D).emission_enabled = true
	(janela_acesa as StandardMaterial3D).emission = Color(1.0, 0.62, 0.22)
	(janela_acesa as StandardMaterial3D).emission_energy_multiplier = 1.5
	var corpo := _caixa_no(n, Vector3(largura, altura_predio, profundidade), Vector3(0, altura_predio * 0.5, 0), concreto)
	corpo.name = "PredioQuebradoV15"
	# Fachada: faixas de janelas por andar + montantes verticais.
	var andares := clampi(int(altura_predio / 2.1), 3, 7)
	for andar in range(andares):
		var y := 1.5 + float(andar) * 2.0
		if y > altura_predio - 0.9:
			break
		_caixa_no(n, Vector3(largura * 0.82, 0.92, 0.10), Vector3(0, y, profundidade * 0.5 + 0.04), janela)
		if (andar + int(semente * 10.0)) % 3 == 0:
			_caixa_no(n, Vector3(0.72, 0.80, 0.12), Vector3(-largura * 0.24 + fposmod(semente * float(andar + 2), 1.0) * largura * 0.42, y, profundidade * 0.5 + 0.06), janela_acesa)
	for coluna in range(4):
		var x := -largura * 0.36 + float(coluna) * largura * 0.24
		_caixa_no(n, Vector3(0.20, altura_predio * 0.92, 0.12), Vector3(x, altura_predio * 0.48, profundidade * 0.5 + 0.05), concreto_escuro)
	# Topo desabado: lajes tortas e um canto faltando (bloco escuro).
	var laje := _caixa_no(n, Vector3(largura * 0.72, 0.42, profundidade * 0.9), Vector3(-largura * 0.10, altura_predio + 0.22, 0), concreto_escuro)
	laje.rotation.z = 0.16 + semente * 0.14
	var laje2 := _caixa_no(n, Vector3(largura * 0.42, 0.36, profundidade * 0.7), Vector3(largura * 0.30, altura_predio - 0.55, 0.2), concreto)
	laje2.rotation.z = -0.28
	_caixa_no(n, Vector3(largura * 0.30, altura_predio * 0.34, 0.14), Vector3(largura * 0.34, altura_predio * 0.78, profundidade * 0.5 + 0.03), concreto_escuro)
	# Rachaduras na fachada e lajes expostas na lateral.
	for i in range(3):
		var rachadura := _caixa_no(n, Vector3(0.10, altura_predio * (0.28 + 0.10 * float(i)), 0.08), Vector3(-largura * 0.30 + float(i) * largura * 0.28, altura_predio * (0.42 + 0.13 * float(i)), profundidade * 0.5 + 0.08), concreto_escuro)
		rachadura.rotation.z = 0.35 - 0.28 * float(i)
	for i in range(3):
		_caixa_no(n, Vector3(0.28, 0.24, profundidade * 0.86), Vector3(largura * 0.5 + 0.10, 2.2 + float(i) * 2.4, 0), concreto_escuro)
	return n

## Poste da cidade (v15): poste alto com travessa, transformador,
## braço de luminária acesa e fios caídos.
static func _poste_cidade(pos: Vector3, escala: float) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.scale = Vector3.ONE * escala
	n.set_meta("tipo_decoracao", "poste_cidade_v15")
	var metal := _mat(Color(0.20, 0.21, 0.24), 0.65)
	var escuro := _mat(Color(0.12, 0.12, 0.14), 0.8)
	var lampada_mat := _mat(Color(1.0, 0.72, 0.34), 0.4)
	(lampada_mat as StandardMaterial3D).emission_enabled = true
	(lampada_mat as StandardMaterial3D).emission = Color(1.0, 0.62, 0.24)
	(lampada_mat as StandardMaterial3D).emission_energy_multiplier = 1.8
	var poste := _cilindro_no(n, 0.09, 0.14, 5.4, Vector3(0, 2.7, 0), metal)
	poste.name = "PosteCidadeV15"
	_caixa_no(n, Vector3(1.7, 0.14, 0.14), Vector3(0, 5.05, 0), metal)
	_caixa_no(n, Vector3(0.62, 0.85, 0.45), Vector3(0.42, 4.35, 0), escuro)
	var braco := _caixa_no(n, Vector3(1.45, 0.12, 0.12), Vector3(0.72, 5.32, 0), metal)
	braco.rotation.z = 0.10
	var lampada := MeshInstance3D.new()
	lampada.name = "LampadaPosteCidadeV15"
	var esf := SphereMesh.new()
	esf.radius = 0.24
	esf.height = 0.48
	lampada.mesh = esf
	lampada.position = Vector3(1.42, 5.28, 0)
	lampada.material_override = lampada_mat
	n.add_child(lampada)
	for lado in [-1.0, 1.0]:
		var fio := _caixa_no(n, Vector3(2.6, 0.045, 0.045), Vector3(lado * 1.55, 4.82, 0), escuro)
		fio.rotation.z = lado * 0.22
	return n

## Escombros (v15): lajes de concreto tortas, tijolos e vergalhões.
static func _escombros(pos: Vector3, escala: float) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.scale = Vector3.ONE * escala
	n.set_meta("tipo_decoracao", "escombros_v15")
	var concreto := _mat(Color(0.46, 0.44, 0.41), 0.95)
	var concreto_escuro := _mat(Color(0.30, 0.29, 0.27), 0.95)
	var tijolo := _mat(Color(0.55, 0.28, 0.18), 0.9)
	var ferro := _mat(Color(0.32, 0.20, 0.14), 0.7)
	var monte := MeshInstance3D.new()
	monte.name = "EscombrosV15"
	var esf := SphereMesh.new()
	esf.radius = 1.0
	esf.height = 2.0
	monte.mesh = esf
	monte.scale = Vector3(1.7, 0.55, 1.25)
	monte.position.y = 0.12
	monte.material_override = concreto_escuro
	n.add_child(monte)
	for i in range(5):
		var laje := _caixa_no(n, Vector3(1.5 - 0.16 * float(i), 0.22, 0.95), Vector3(-0.9 + 0.45 * float(i), 0.38 + 0.13 * float(i % 3), 0.28 * sin(float(i) * 2.2)), concreto if i % 2 == 0 else concreto_escuro)
		laje.rotation = Vector3(0.12 * sin(float(i) * 1.7), float(i) * 0.55, 0.18 * cos(float(i) * 1.3))
	for i in range(6):
		var tij := _caixa_no(n, Vector3(0.42, 0.20, 0.22), Vector3(-1.15 + 0.42 * float(i), 0.22 + 0.10 * float(i % 2), 0.75 - 0.22 * float(i % 3)), tijolo)
		tij.rotation.y = float(i) * 0.7
	for i in range(3):
		var vergalhao := _cilindro_no(n, 0.035, 0.035, 1.7, Vector3(-0.5 + 0.5 * float(i), 0.85, -0.25 + 0.22 * float(i)), ferro)
		vergalhao.rotation.z = 0.65 - 0.30 * float(i)
	return n

## Carro queimado (v15): carcaca escura com cabine amassada e rodas.
static func _carro_queimado(pos: Vector3, escala: float) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.scale = Vector3.ONE * escala
	n.set_meta("tipo_decoracao", "carro_queimado_v15")
	var carcaca := _mat(Color(0.16, 0.15, 0.16), 0.85)
	var ferrugem := _mat(Color(0.42, 0.24, 0.14), 0.9)
	var vidro := _mat(Color(0.08, 0.11, 0.15), 0.35)
	var corpo := _caixa_no(n, Vector3(2.9, 0.62, 1.35), Vector3(0, 0.55, 0), carcaca)
	corpo.name = "CarroQueimadoV15"
	var cabine := _caixa_no(n, Vector3(1.45, 0.58, 1.18), Vector3(-0.12, 1.08, 0), vidro)
	cabine.rotation.z = 0.06
	_caixa_no(n, Vector3(0.85, 0.18, 1.20), Vector3(1.02, 0.92, 0), ferrugem)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var roda := _cilindro_no(n, 0.34, 0.34, 0.24, Vector3(sx * 1.02, 0.34, sz * 0.68), carcaca)
			roda.rotation.x = PI * 0.5
	return n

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

## Acúmulo de neve (v15): camada branca achatada sobre a decoração.
static func _acumulo_neve(pai: Node3D, pos: Vector3, escala: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "AcumuloNeveV15"
	var esf := SphereMesh.new()
	esf.radius = 0.5
	esf.height = 1.0
	esf.radial_segments = 12
	esf.rings = 6
	mi.mesh = esf
	mi.position = pos
	mi.scale = escala * 2.0
	mi.material_override = _mat(Color(0.96, 0.98, 1.0), 0.72)
	pai.add_child(mi)
	return mi

static func _pedra(pos: Vector3, escala: float, com_neve: bool = false) -> Node3D:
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
	if com_neve:
		_acumulo_neve(n, Vector3(0, 0.86, 0), Vector3(1.05, 0.20, 0.82))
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
		# Neve acumulada nos galhos (v15), não só no topo.
		_acumulo_neve(n, Vector3(0, 2.78, 0), Vector3(1.08, 0.16, 1.08))
		_acumulo_neve(n, Vector3(0, 3.88, 0), Vector3(0.78, 0.14, 0.78))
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
	_acumulo_neve(n, Vector3(-0.28, 2.42, 0), Vector3(0.42, 0.12, 0.42))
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

static func _arbusto(pos: Vector3, escala: float, cor: Color) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.scale = Vector3.ONE * escala
	var folha := _mat(cor)
	var folha_clara := _mat(cor.lightened(0.22))
	for i in range(4):
		var mi := MeshInstance3D.new()
		var esf := SphereMesh.new()
		var r := 0.55 + 0.10 * float(i % 2)
		esf.radius = r
		esf.height = r * 2.0
		mi.mesh = esf
		mi.scale = Vector3(1.25, 0.72, 1.0)
		mi.position = Vector3(-0.55 + 0.36 * float(i), 0.42 + 0.10 * float(i % 2), 0.18 * sin(float(i) * 2.1))
		mi.material_override = folha_clara if i % 2 == 0 else folha
		n.add_child(mi)
	return n

static func _flores(pos: Vector3, escala: float) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.scale = Vector3.ONE * escala
	var verde := _mat(Color(0.16, 0.45, 0.18))
	var cores := [Color(1.0, 0.45, 0.65), Color(1.0, 0.85, 0.25), Color(0.65, 0.45, 1.0), Color(1.0, 1.0, 1.0)]
	for i in range(7):
		var x := -0.8 + 0.27 * float(i)
		var z := 0.35 * sin(float(i) * 1.9)
		_cilindro_no(n, 0.025, 0.035, 0.55, Vector3(x, 0.28, z), verde)
		var flor := MeshInstance3D.new()
		var esf := SphereMesh.new()
		esf.radius = 0.16
		esf.height = 0.32
		flor.mesh = esf
		flor.position = Vector3(x, 0.62, z)
		var mat_flor := _mat(cores[i % cores.size()], 0.5)
		(mat_flor as StandardMaterial3D).emission_enabled = true
		(mat_flor as StandardMaterial3D).emission = cores[i % cores.size()]
		(mat_flor as StandardMaterial3D).emission_energy_multiplier = 0.35
		flor.material_override = mat_flor
		n.add_child(flor)
	return n

static func _cogumelo(pos: Vector3, escala: float) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.scale = Vector3.ONE * escala
	var caule := _mat(Color(0.78, 0.72, 0.58))
	var chapeu := _mat(Color(0.25, 0.75, 0.55), 0.45)
	(chapeu as StandardMaterial3D).emission_enabled = true
	(chapeu as StandardMaterial3D).emission = Color(0.12, 0.55, 0.35)
	(chapeu as StandardMaterial3D).emission_energy_multiplier = 0.8
	for i in range(3):
		var x := -0.55 + 0.55 * float(i)
		var h := 0.75 + 0.28 * float(i % 2)
		_cilindro_no(n, 0.16, 0.24, h, Vector3(x, h * 0.5, 0.18 * sin(float(i) * 2.0)), caule)
		_cone_no(n, 0.58, 0.48, Vector3(x, h + 0.22, 0.18 * sin(float(i) * 2.0)), chapeu)
	return n

static func _caixa_orbital(pos: Vector3, escala: float) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.scale = Vector3.ONE * escala
	var metal := _mat(Color(0.42, 0.48, 0.58), 0.45)
	var escuro := _mat(Color(0.18, 0.22, 0.30), 0.55)
	var luz := _mat(Color(0.25, 0.90, 1.0), 0.3)
	(luz as StandardMaterial3D).emission_enabled = true
	(luz as StandardMaterial3D).emission = Color(0.15, 0.75, 1.0)
	(luz as StandardMaterial3D).emission_energy_multiplier = 1.8
	_caixa_no(n, Vector3(1.7, 1.1, 1.3), Vector3(0, 0.55, 0), metal)
	_caixa_no(n, Vector3(1.25, 0.75, 1.0), Vector3(0.15, 1.45, 0), escuro)
	_caixa_no(n, Vector3(1.74, 0.12, 0.18), Vector3(0, 0.92, -0.58), luz)
	_cilindro_no(n, 0.32, 0.32, 1.5, Vector3(-1.05, 0.75, 0.25), escuro)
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

## --- Ilha Tropical (v17): palmeira, conchas, barco e farol ---

## Palmeira por código: tronco curvo em segmentos inclinados,
## folhas longas caindo ao redor do topo e cocos.
static func _palmeira(pos: Vector3, escala: float) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.scale = Vector3.ONE * escala
	n.set_meta("tipo_decoracao", "palmeira_v17")
	var mat_tronco := _mat(Color(0.55, 0.42, 0.28), 0.95)
	var mat_folha := _mat(Color(0.14, 0.62, 0.26), 0.85)
	var topo := Vector3.ZERO
	for i in range(4):
		var seg := _cilindro_no(n, 0.16 - 0.02 * float(i), 0.20 - 0.02 * float(i), 1.15, topo + Vector3(0.22 * float(i), 0.55, 0), mat_tronco)
		seg.rotation.z = -0.20
		topo += Vector3(0.24, 1.05, 0)
	for i in range(7):
		var ang := TAU * float(i) / 7.0
		var folha := _caixa_no(n, Vector3(2.6, 0.07, 0.42), topo + Vector3(cos(ang) * 1.15, 0.28, sin(ang) * 1.15), mat_folha)
		folha.rotation.y = -ang
		folha.rotation.z = 0.42 if cos(ang) >= 0.0 else -0.42
	for i in range(3):
		var coco := MeshInstance3D.new()
		var esf := SphereMesh.new()
		esf.radius = 0.22
		esf.height = 0.44
		coco.mesh = esf
		coco.position = topo + Vector3(cos(float(i) * 2.1) * 0.34, -0.18, sin(float(i) * 2.1) * 0.34)
		coco.material_override = _mat(Color(0.42, 0.30, 0.16), 0.9)
		n.add_child(coco)
	return n

## Conchas e estrela-do-mar na areia, por código.
static func _conchas(pos: Vector3, escala: float) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.scale = Vector3.ONE * escala
	n.set_meta("tipo_decoracao", "conchas_v17")
	var cores := [Color(1.0, 0.82, 0.72), Color(0.98, 0.72, 0.62), Color(0.95, 0.88, 0.95)]
	for i in range(5):
		var concha := MeshInstance3D.new()
		var esf := SphereMesh.new()
		esf.radius = 0.30
		esf.height = 0.60
		concha.mesh = esf
		concha.scale = Vector3(1.0, 0.42, 0.8)
		concha.position = Vector3(cos(float(i) * 1.7) * 0.85, 0.10, sin(float(i) * 1.7) * 0.65)
		concha.rotation.y = float(i) * 1.3
		concha.material_override = _mat(cores[i % cores.size()], 0.6)
		n.add_child(concha)
	# Estrela-do-mar: centro + 5 pontas achatadas.
	var mat_estrela := _mat(Color(1.0, 0.55, 0.22), 0.8)
	_caixa_no(n, Vector3(0.42, 0.12, 0.42), Vector3(0.9, 0.08, 0.7), mat_estrela)
	for i in range(5):
		var ang := TAU * float(i) / 5.0
		var ponta := _caixa_no(n, Vector3(0.62, 0.10, 0.20), Vector3(0.9 + cos(ang) * 0.42, 0.07, 0.7 + sin(ang) * 0.42), mat_estrela)
		ponta.rotation.y = -ang
	return n

## Barco encalhado na praia: casco inclinado, mastro quebrado,
## vela rasgada e caixotes ao lado. Só visual, sem colisão.
static func _barco_encalhado(pos: Vector3, escala: float) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.scale = Vector3.ONE * escala
	n.rotation.z = 0.10
	n.set_meta("tipo_decoracao", "barco_encalhado_v17")
	var mat_casco := _mat(Color(0.48, 0.30, 0.17), 0.9)
	var mat_casco2 := _mat(Color(0.20, 0.45, 0.62), 0.8)
	_caixa_no(n, Vector3(4.6, 0.55, 1.7), Vector3(0, 0.45, 0), mat_casco)
	_caixa_no(n, Vector3(4.9, 0.35, 1.95), Vector3(0, 0.85, 0), mat_casco2)
	var proa := _caixa_no(n, Vector3(1.5, 0.5, 1.2), Vector3(2.85, 0.75, 0), mat_casco)
	proa.rotation.z = 0.35
	_caixa_no(n, Vector3(3.9, 0.16, 1.35), Vector3(-0.1, 1.08, 0), _mat(Color(0.72, 0.56, 0.36), 0.9))
	var mastro := _cilindro_no(n, 0.07, 0.10, 3.4, Vector3(-0.4, 2.7, 0), mat_casco)
	mastro.rotation.z = 0.16
	var vela := _caixa_no(n, Vector3(0.06, 1.7, 1.25), Vector3(-0.75, 3.15, 0), _mat(Color(0.94, 0.90, 0.80), 0.95))
	vela.rotation.z = 0.22
	_caixa_no(n, Vector3(0.8, 0.8, 0.8), Vector3(1.5, 0.4, 1.45), _mat(Color(0.62, 0.47, 0.30), 0.9))
	_caixa_no(n, Vector3(0.65, 0.65, 0.65), Vector3(2.35, 0.33, 1.2), _mat(Color(0.55, 0.41, 0.26), 0.9))
	return n

## Farol da ilha com luz girando de verdade (v17): torre listrada
## branca/vermelha, cúpula, lâmpada brilhante e dois feixes
## translúcidos que giram sem parar (classe FarolIlha abaixo).
static func _farol_ilha(pos: Vector3) -> Node3D:
	var n := FarolIlha.new()
	n.name = "FarolIlhaV17"
	n.position = pos
	n.set_meta("tipo_decoracao", "farol_v17")
	var mat_branco := _mat(Color(0.95, 0.95, 0.93), 0.7)
	var mat_vermelho := _mat(Color(0.85, 0.18, 0.16), 0.7)
	_cilindro_no(n, 1.55, 1.95, 1.2, Vector3(0, 0.6, 0), _mat(Color(0.45, 0.44, 0.42), 0.95))
	for i in range(5):
		var raio_b := 1.45 - 0.13 * float(i)
		var raio_t := 1.45 - 0.13 * float(i + 1)
		_cilindro_no(n, raio_t, raio_b, 1.85, Vector3(0, 1.2 + 0.925 + 1.85 * float(i), 0), mat_vermelho if i % 2 == 0 else mat_branco)
	var topo_y := 1.2 + 1.85 * 5.0
	_cilindro_no(n, 1.05, 1.05, 0.35, Vector3(0, topo_y + 0.18, 0), _mat(Color(0.16, 0.17, 0.20), 0.6))
	var mat_lampada := _mat(Color(1.0, 0.88, 0.45), 0.3)
	mat_lampada.emission_enabled = true
	mat_lampada.emission = Color(1.0, 0.80, 0.35)
	mat_lampada.emission_energy_multiplier = 2.6
	_cilindro_no(n, 0.62, 0.62, 1.05, Vector3(0, topo_y + 0.88, 0), mat_lampada)
	var cupula := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.05
	cone.bottom_radius = 0.95
	cone.height = 1.0
	cupula.mesh = cone
	cupula.position = Vector3(0, topo_y + 1.9, 0)
	cupula.material_override = mat_vermelho
	n.add_child(cupula)
	# Feixes de luz girando: pivô no topo com dois cones opostos.
	var pivo := Node3D.new()
	pivo.name = "PivoLuzFarolV17"
	pivo.position = Vector3(0, topo_y + 0.88, 0)
	n.add_child(pivo)
	var mat_feixe := StandardMaterial3D.new()
	mat_feixe.albedo_color = Color(1.0, 0.90, 0.55, 0.20)
	mat_feixe.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_feixe.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_feixe.emission_enabled = true
	mat_feixe.emission = Color(1.0, 0.85, 0.45)
	mat_feixe.emission_energy_multiplier = 1.4
	mat_feixe.cull_mode = BaseMaterial3D.CULL_DISABLED
	for lado in [-1.0, 1.0]:
		var feixe := MeshInstance3D.new()
		feixe.name = "FeixeFarolV17_%d" % (0 if lado < 0.0 else 1)
		var cone_f := CylinderMesh.new()
		cone_f.top_radius = 0.35
		cone_f.bottom_radius = 2.6
		cone_f.height = 17.0
		feixe.mesh = cone_f
		feixe.rotation.z = lado * PI * 0.5
		feixe.position = Vector3(lado * 8.5, 0, 0)
		feixe.material_override = mat_feixe
		feixe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivo.add_child(feixe)
	var luz_farol := OmniLight3D.new()
	luz_farol.name = "LuzFarolV17"
	luz_farol.position = Vector3(0, topo_y + 0.88, 0)
	luz_farol.light_color = Color(1.0, 0.86, 0.50)
	luz_farol.light_energy = 1.6
	luz_farol.omni_range = 26.0
	luz_farol.shadow_enabled = false
	n.add_child(luz_farol)
	n.pivo_luz = pivo
	n.luz = luz_farol
	_sem_sombra(n)
	return n

## Farol animado (v17): gira os feixes e pulsa a luz no _process.
class FarolIlha:
	extends Node3D
	var pivo_luz: Node3D = null
	var luz: OmniLight3D = null
	var _tempo := 0.0
	func _process(delta: float) -> void:
		_tempo += delta
		if pivo_luz != null:
			pivo_luz.rotation.y += delta * 0.85
		if luz != null:
			luz.light_energy = 1.35 + 0.55 * (0.5 + 0.5 * sin(_tempo * 1.7))
