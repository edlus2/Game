class_name Efeitos
## Efeitos visuais em código (partículas), sem arquivos.

static var _tex_branca: Texture2D = null
static var _numeros_dano_ativos := 0 # v19: teto de números simultâneos.

static func _textura_branca() -> Texture2D:
	if _tex_branca == null:
		var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_tex_branca = ImageTexture.create_from_image(img)
	return _tex_branca

## Cria a barra de HP 3D como UM sprite só, com a barra desenhada
## numa textura (fundo escuro + preenchimento verde->vermelho).
## Dois sprites sobrepostos não funcionam: o fundo transparente
## cobre o preenchimento. Devolve um Dictionary; atualize com
## atualizar_barra_hp().
static func criar_barra_hp(pai: Node3D, y: float, largura: float) -> Dictionary:
	var img := Image.create(64, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0.85))
	var tex := ImageTexture.create_from_image(img)
	var s := Sprite3D.new()
	s.texture = tex
	s.pixel_size = 0.1
	s.shaded = false
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.position.y = y
	s.scale = Vector3(largura / 6.4, 0.625, 1.0)
	pai.add_child(s)
	return {"sprite": s, "img": img, "tex": tex, "ultimo_px": -1}

## Acessibilidade (v21), lida do autoload como a qualidade.
static func _jogo() -> Node:
	var loop := Engine.get_main_loop() as SceneTree
	if loop != null and loop.root != null:
		return loop.root.get_node_or_null("Jogo")
	return null

static func fator_clarao() -> float:
	var jogo := _jogo()
	return float(jogo.call("fator_clarao")) if jogo != null and jogo.has_method("fator_clarao") else 1.0

static func alto_contraste() -> bool:
	var jogo := _jogo()
	return bool(jogo.get("acess_alto_contraste")) if jogo != null else false

static func atualizar_barra_hp(barra: Dictionary, fracao: float) -> void:
	if barra.is_empty():
		return
	var f := clampf(fracao, 0.0, 1.0)
	# v19 (desempenho): só redesenha/reenvia a textura quando a
	# largura em pixels muda. Antes era a cada frame, para cada
	# unidade — dezenas de uploads de textura por frame à toa.
	# v21: o alto contraste entra na chave, para redesenhar ao ligar.
	var contraste := alto_contraste()
	var px := maxi(0, int(62.0 * f)) + (1000 if contraste else 0)
	if int(barra.get("ultimo_px", -1)) == px:
		return
	barra["ultimo_px"] = px
	var img: Image = barra["img"]
	img.fill(Color(0, 0, 0, 0.95 if contraste else 0.85))
	var cor := Color(0.9, 0.2, 0.15).lerp(Color(0.2, 0.9, 0.2), f)
	if contraste:
		# Cores puras por faixa + moldura branca: lê de longe.
		cor = Color(0.1, 1.0, 0.25) if f > 0.5 else (Color(1.0, 0.85, 0.1) if f > 0.25 else Color(1.0, 0.15, 0.1))
		img.fill_rect(Rect2i(0, 0, 64, 1), Color.WHITE)
		img.fill_rect(Rect2i(0, 7, 64, 1), Color.WHITE)
		img.fill_rect(Rect2i(0, 0, 1, 8), Color.WHITE)
		img.fill_rect(Rect2i(63, 0, 1, 8), Color.WHITE)
	img.fill_rect(Rect2i(1, 1, px % 1000, 6), cor)
	(barra["tex"] as ImageTexture).update(img)

## Qualidade gráfica atual (0 baixa, 1 média, 2 alta), lida do
## autoload sem acoplar os efeitos a uma cena específica.
static func qualidade_visual() -> int:
	var loop := Engine.get_main_loop() as SceneTree
	if loop != null and loop.root != null:
		var jogo := loop.root.get_node_or_null("Jogo")
		if jogo != null:
			return clampi(int(jogo.get("qualidade")), 0, 2)
	return 1

static func _fator_particulas() -> float:
	match qualidade_visual():
		0:
			return 0.30
		2:
			return 1.0
		_:
			return 0.65

## Cria o ambiente (céu procedural em degradê + luz ambiente +
## névoa de distância) da cena. Cada mapa tem horário/clima próprios:
## manhã na Planície, entardecer no Deserto, frio azulado na Neve,
## brasa no Vulcão, verde úmido na Selva/Pântano e espaço no Orbital.
## A névoa é de profundidade e suave: só apaga o fundo distante,
## sem clarear o campo de batalha (nem o Pântano).
static func criar_ambiente(tema: String = "planicie", qualidade: int = 2) -> WorldEnvironment:
	var ceu := ProceduralSkyMaterial.new()
	var cor_nevoa := Color(0.62, 0.74, 0.88)
	var inicio_nevoa := 98.0
	var fim_nevoa := 265.0
	var energia_ambiente := 0.36
	var energia_nevoa := 0.55
	var densidade_nevoa := 0.006
	var nevoa_no_ceu := 0.18
	match tema:
		"deserto":
			ceu.sky_top_color = Color(0.24, 0.42, 0.78)
			ceu.sky_horizon_color = Color(1.0, 0.62, 0.34)
			ceu.ground_bottom_color = Color(0.30, 0.20, 0.10)
			ceu.ground_horizon_color = Color(0.92, 0.62, 0.36)
			# Tempestade de areia (v15): névoa alaranjada bem mais
			# presente, só visual (visão/alcance/IA não mudam).
			cor_nevoa = Color(0.98, 0.58, 0.28)
			inicio_nevoa = 52.0
			fim_nevoa = 185.0
			energia_ambiente = 0.42
			energia_nevoa = 0.72
			densidade_nevoa = 0.011
			nevoa_no_ceu = 0.42
		"neve":
			ceu.sky_top_color = Color(0.34, 0.52, 0.84)
			ceu.sky_horizon_color = Color(0.88, 0.92, 1.0)
			ceu.ground_bottom_color = Color(0.48, 0.56, 0.70)
			ceu.ground_horizon_color = Color(0.86, 0.90, 0.98)
			cor_nevoa = Color(0.82, 0.88, 0.98)
			inicio_nevoa = 82.0
			fim_nevoa = 225.0
			energia_ambiente = 0.44
		"vulcao":
			ceu.sky_top_color = Color(0.08, 0.05, 0.09)
			ceu.sky_horizon_color = Color(0.82, 0.30, 0.10)
			ceu.ground_bottom_color = Color(0.08, 0.05, 0.05)
			ceu.ground_horizon_color = Color(0.52, 0.20, 0.09)
			cor_nevoa = Color(0.48, 0.24, 0.16)
			inicio_nevoa = 76.0
			fim_nevoa = 215.0
			energia_ambiente = 0.32
		"selva":
			ceu.sky_top_color = Color(0.10, 0.38, 0.68)
			ceu.sky_horizon_color = Color(0.62, 0.84, 0.55)
			ceu.ground_bottom_color = Color(0.05, 0.16, 0.08)
			ceu.ground_horizon_color = Color(0.32, 0.55, 0.30)
			cor_nevoa = Color(0.48, 0.68, 0.50)
			inicio_nevoa = 82.0
			fim_nevoa = 225.0
			energia_ambiente = 0.36
		"pantano":
			ceu.sky_top_color = Color(0.08, 0.18, 0.13)
			ceu.sky_horizon_color = Color(0.36, 0.48, 0.34)
			ceu.ground_bottom_color = Color(0.03, 0.09, 0.05)
			ceu.ground_horizon_color = Color(0.22, 0.34, 0.22)
			cor_nevoa = Color(0.34, 0.48, 0.36)
			inicio_nevoa = 68.0
			fim_nevoa = 195.0
			energia_ambiente = 0.34
			energia_nevoa = 0.42
			densidade_nevoa = 0.009
			nevoa_no_ceu = 0.34
		"orbital":
			ceu.sky_top_color = Color(0.005, 0.01, 0.04)
			ceu.sky_horizon_color = Color(0.04, 0.07, 0.16)
			ceu.ground_bottom_color = Color(0.005, 0.008, 0.02)
			ceu.ground_horizon_color = Color(0.03, 0.05, 0.11)
			cor_nevoa = Color(0.04, 0.07, 0.14)
			inicio_nevoa = 125.0
			fim_nevoa = 370.0
			energia_ambiente = 0.30
		"ilha":
			# Ilha Tropical (v17): manhã clara de praia, céu azul
			# vivo, horizonte turquesa do mar e névoa bem leve.
			ceu.sky_top_color = Color(0.10, 0.45, 0.95)
			ceu.sky_horizon_color = Color(0.62, 0.88, 0.98)
			ceu.ground_bottom_color = Color(0.04, 0.30, 0.58)
			ceu.ground_horizon_color = Color(0.35, 0.75, 0.92)
			cor_nevoa = Color(0.70, 0.88, 0.97)
			inicio_nevoa = 110.0
			fim_nevoa = 300.0
			energia_ambiente = 0.42
			energia_nevoa = 0.45
			densidade_nevoa = 0.004
			nevoa_no_ceu = 0.12
		"cidade":
			# Cidade em Ruínas (v15): céu cinza-azulado de fim de
			# tarde, poeira no ar e horizonte quente de incêndios longe.
			ceu.sky_top_color = Color(0.16, 0.20, 0.30)
			ceu.sky_horizon_color = Color(0.78, 0.58, 0.42)
			ceu.ground_bottom_color = Color(0.08, 0.08, 0.10)
			ceu.ground_horizon_color = Color(0.38, 0.34, 0.30)
			cor_nevoa = Color(0.62, 0.52, 0.42)
			inicio_nevoa = 68.0
			fim_nevoa = 210.0
			energia_ambiente = 0.34
			energia_nevoa = 0.58
			densidade_nevoa = 0.008
			nevoa_no_ceu = 0.30
		_:
			ceu.sky_top_color = Color(0.18, 0.45, 0.92)
			ceu.sky_horizon_color = Color(0.68, 0.82, 0.96)
			ceu.ground_bottom_color = Color(0.12, 0.22, 0.13)
			ceu.ground_horizon_color = Color(0.55, 0.68, 0.55)
	ceu.sky_curve = 0.12
	ceu.sky_energy_multiplier = 1.08
	ceu.ground_curve = 0.08
	# v20: disco do sol menor e mais definido no céu.
	ceu.sun_angle_max = 9.0
	ceu.sun_curve = 0.045
	var sky := Sky.new()
	sky.sky_material = ceu
	sky.process_mode = Sky.PROCESS_MODE_AUTOMATIC
	var amb := Environment.new()
	amb.background_mode = Environment.BG_SKY
	amb.sky = sky
	amb.background_energy_multiplier = 0.92
	amb.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	amb.ambient_light_energy = energia_ambiente
	amb.ambient_light_sky_contribution = 0.38
	amb.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	amb.tonemap_mode = Environment.TONE_MAPPER_ACES
	amb.tonemap_exposure = 0.90
	amb.tonemap_white = 1.08
	amb.adjustment_enabled = true
	amb.adjustment_brightness = 1.0
	amb.adjustment_contrast = 1.11
	amb.adjustment_saturation = 1.20
	# Brilho (glow) só na qualidade alta: realça luzes, explosões e
	# núcleos sem pesar nas máquinas fracas.
	amb.glow_enabled = qualidade >= 2
	amb.glow_intensity = 0.42
	amb.glow_strength = 0.72
	amb.glow_bloom = 0.10
	amb.set("glow_levels/1", 0.55)
	amb.set("glow_levels/2", 0.35)
	amb.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	amb.fog_enabled = true
	amb.fog_mode = Environment.FOG_MODE_DEPTH
	amb.fog_light_color = cor_nevoa
	amb.fog_light_energy = energia_nevoa
	amb.fog_sun_scatter = 0.22
	amb.fog_density = densidade_nevoa
	amb.fog_sky_affect = nevoa_no_ceu
	amb.fog_depth_begin = inicio_nevoa
	amb.fog_depth_end = fim_nevoa
	amb.fog_depth_curve = 1.15
	var w := WorldEnvironment.new()
	w.name = "AmbienteV13"
	w.environment = amb
	w.set_meta("tema", tema)
	w.set_meta("qualidade", qualidade)
	w.set_meta("nevoa_inicio", inicio_nevoa)
	w.set_meta("nevoa_fim", fim_nevoa)
	return w

## Clima por mapa (v6; reforçado na v15): chuva com respingos,
## neve com flocos maiores, tempestade de areia, brasas subindo e
## poeira da cidade. Só visual: não muda visão, alcance nem IA.
## O nó deve ser posicionado sobre a câmera (a batalha atualiza a
## posição a cada frame). Planície não tem clima (céu limpo).
## Qualidade Baixa reduz muito as partículas e desliga respingos.
static func criar_clima(tema: String, qualidade: int = 2) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Clima"
	raiz.set_meta("tema", tema)
	raiz.set_meta("qualidade", qualidade)
	match tema:
		"neve":
			# Flocos maiores (v15) caindo com balanço lateral.
			raiz.add_child(_particulas_clima("NeveForteV15", 280, 7.0, Vector3(1.2, -4.6, 0), Vector3(70, 2, 15), Color(0.96, 0.98, 1.0), 0.24, 0.46, Vector3.ZERO, qualidade, {"alpha": 0.92, "emissao": 0.35, "spread": 16.0, "orbita": 0.18}))
		"deserto":
			# Tempestade de areia (v15): riscos horizontais rápidos
			# + nuvens grandes de névoa alaranjada.
			raiz.add_child(_particulas_clima("TempestadeAreiaV15", 360, 4.5, Vector3(-31.0, 1.4, 0), Vector3(70, 7, 15), Color(0.98, 0.66, 0.34), 0.8, 1.9, Vector3.ZERO, qualidade, {"forma": "risco", "alpha": 0.50, "emissao": 0.30, "spread": 5.0, "alinhar": true}))
			raiz.add_child(_particulas_clima("NevoaAreiaV15", 48, 7.0, Vector3(-10.0, 0.4, 0), Vector3(70, 6, 15), Color(0.96, 0.62, 0.32), 2.4, 4.8, Vector3.ZERO, qualidade, {"alpha": 0.15, "emissao": 0.18, "spread": 8.0}))
		"vulcao":
			# Cinzas subindo + brasas laranja subindo mais rápido (v15).
			raiz.add_child(_particulas_clima("CinzasVulcaoV15", 110, 5.0, Vector3(0.6, 2.8, 0), Vector3(70, 2, 15), Color(0.42, 0.36, 0.36), 0.16, 0.34, Vector3.ZERO, qualidade, {"alpha": 0.75, "emissao": 0.10, "spread": 14.0}))
			raiz.add_child(_particulas_clima("BrasasVulcaoV15", 150, 4.0, Vector3(0.8, 7.2, 0), Vector3(70, 2, 15), Color(1.0, 0.42, 0.08), 0.14, 0.32, Vector3(0, 1.2, 0), qualidade, {"alpha": 0.96, "emissao": 2.3, "spread": 18.0}))
		"selva":
			# Chuva forte em riscos + respingos no chão + folhas.
			raiz.add_child(_particulas_clima("ChuvaForteV15", 440, 0.85, Vector3(-2.5, -34.0, 0), Vector3(70, 8, 15), Color(0.72, 0.86, 1.0), 0.75, 1.25, Vector3.ZERO, qualidade, {"forma": "risco", "alpha": 0.55, "emissao": 0.30, "spread": 2.0, "alinhar": true}))
			if qualidade > 0:
				raiz.add_child(_respingos_chuva(qualidade))
			raiz.add_child(_particulas_clima("FolhasSelvaV15", 42, 7.0, Vector3(-1.5, -2.0, 0), Vector3(70, 6, 15), Color(0.25, 0.55, 0.2), 0.2, 0.38, Vector3.ZERO, qualidade, {"alpha": 0.9, "emissao": 0.15, "spread": 20.0}))
		"pantano":
			# Chuva forte (v15) + respingos + névoa rente ao chão.
			# Os relâmpagos ocasionais são disparados pela batalha.
			raiz.add_child(_particulas_clima("ChuvaForteV15", 540, 1.0, Vector3(-1.8, -29.0, 0), Vector3(70, 8, 15), Color(0.72, 0.86, 1.0), 0.70, 1.15, Vector3.ZERO, qualidade, {"forma": "risco", "alpha": 0.52, "emissao": 0.28, "spread": 2.0, "alinhar": true}))
			if qualidade > 0:
				raiz.add_child(_respingos_chuva(qualidade))
			raiz.add_child(_particulas_clima("NevoaPantanoV15", 28, 9.0, Vector3(-1.5, 0.0, 0), Vector3(70, 4, 15), Color(0.6, 0.7, 0.55), 0.9, 1.7, Vector3.ZERO, qualidade, {"alpha": 0.30, "emissao": 0.08, "spread": 10.0}))
		"orbital":
			# Chuva de meteoros (v12): riscos de luz rápidos e
			# diagonais cruzando o céu da estação.
			raiz.add_child(_particulas_clima("MeteorosOrbitalV15", 30, 1.4, Vector3(-22.0, -16.0, 0), Vector3(70, 10, 15), Color(1.0, 0.85, 0.6), 0.7, 1.2, Vector3.ZERO, qualidade, {"forma": "risco", "alpha": 0.85, "emissao": 1.6, "spread": 3.0, "alinhar": true}))
			raiz.add_child(_particulas_clima("MeteorosAzuisV15", 16, 2.0, Vector3(-14.0, -10.0, 0), Vector3(70, 10, 15), Color(0.7, 0.9, 1.0), 0.55, 0.95, Vector3.ZERO, qualidade, {"forma": "risco", "alpha": 0.8, "emissao": 1.3, "spread": 3.0, "alinhar": true}))
		"ilha":
			# Brisa da Ilha Tropical (v17): ar leve atravessando a
			# praia + gaivotas brancas voando em círculos.
			raiz.add_child(_particulas_clima("BrisaIlhaV17", 90, 6.0, Vector3(-7.0, 0.6, 0), Vector3(70, 6, 15), Color(0.92, 0.98, 1.0), 0.35, 0.8, Vector3.ZERO, qualidade, {"forma": "risco", "alpha": 0.28, "emissao": 0.35, "spread": 9.0, "alinhar": true}))
			raiz.add_child(_gaivotas_ilha(qualidade))
		"cidade":
			# Poeira da Cidade em Ruínas (v15): vento horizontal
			# cinza-areia entre os prédios, menos forte que o Deserto.
			raiz.add_child(_particulas_clima("PoeiraCidadeV15", 190, 5.0, Vector3(-13.0, 0.8, 0), Vector3(70, 6, 15), Color(0.78, 0.70, 0.58), 0.65, 1.35, Vector3.ZERO, qualidade, {"forma": "risco", "alpha": 0.38, "emissao": 0.16, "spread": 6.0, "alinhar": true}))
			raiz.add_child(_particulas_clima("NevoaCidadeV15", 30, 8.0, Vector3(-5.0, 0.3, 0), Vector3(70, 5, 15), Color(0.66, 0.58, 0.48), 2.0, 4.0, Vector3.ZERO, qualidade, {"alpha": 0.13, "emissao": 0.08, "spread": 8.0}))
		_:
			pass # Planície: céu limpo, sem clima.
	raiz.set_meta("sistemas", raiz.get_child_count())
	return raiz

## Respingos da chuva no chão (v15): gotinhas que pulam de volta
## rente ao solo. O emissor fica ~13 m abaixo da raiz do clima
## (que a batalha mantém a 14 m de altura sobre a câmera).
static func _respingos_chuva(qualidade: int) -> GPUParticles3D:
	var p := _particulas_clima("RespingosChuvaV15", 260, 0.38, Vector3(0, 2.6, 0), Vector3(70, 0.25, 15), Color(0.78, 0.90, 1.0), 0.07, 0.15, Vector3(0, -10.0, 0), qualidade, {"alpha": 0.75, "emissao": 0.45, "spread": 38.0})
	p.position = Vector3(0, -13.1, 0)
	return p

static func _particulas_clima(nome: String, qtd: int, vida: float, vel: Vector3, caixa: Vector3, cor: Color, esc_min: float, esc_max: float, gravidade: Vector3, qualidade: int = 2, opcoes: Dictionary = {}) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = nome
	var fator := 0.22 if qualidade <= 0 else (0.95 if qualidade >= 2 else 0.60) # v19: clima mais leve
	p.amount = maxi(4, int(round(float(qtd) * fator)))
	p.lifetime = vida
	p.preprocess = vida # Já começa cheio: sem "começar do zero".
	p.local_coords = false
	var mat := ParticleProcessMaterial.new()
	mat.direction = vel.normalized() if vel.length() > 0.01 else Vector3(0, -1, 0)
	mat.spread = float(opcoes.get("spread", 0.0))
	mat.initial_velocity_min = vel.length() * 0.82
	mat.initial_velocity_max = vel.length() * 1.18
	mat.gravity = gravidade
	mat.scale_min = esc_min
	mat.scale_max = esc_max
	var alpha := float(opcoes.get("alpha", 1.0))
	mat.color = Color(cor.r, cor.g, cor.b, alpha)
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = caixa
	if bool(opcoes.get("alinhar", false)):
		mat.set_particle_flag(ParticleProcessMaterial.PARTICLE_FLAG_ALIGN_Y_TO_VELOCITY, true)
	var orbita := float(opcoes.get("orbita", 0.0))
	if orbita > 0.0:
		mat.orbit_velocity_min = -orbita
		mat.orbit_velocity_max = orbita
	p.process_material = mat
	var emissao := float(opcoes.get("emissao", 0.4))
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(cor.r, cor.g, cor.b, alpha)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if alpha < 0.999:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emissao > 0.0:
		m.emission_enabled = true
		m.emission = cor
		m.emission_energy_multiplier = emissao
	if String(opcoes.get("forma", "esfera")) == "risco":
		# Risco alongado (chuva/areia/poeira/meteoro): caixa fina
		# com o eixo Y alinhado à velocidade da partícula.
		var risco := BoxMesh.new()
		risco.size = Vector3(0.035, 1.0, 0.035)
		risco.material = m
		p.draw_pass_1 = risco
	else:
		var malha := SphereMesh.new()
		malha.radius = 0.5
		malha.height = 1.0
		malha.radial_segments = 8
		malha.rings = 4
		malha.material = m
		p.draw_pass_1 = malha
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = true
	p.set_meta("qualidade", qualidade)
	p.set_meta("quantidade_base", qtd)
	return p

## Relâmpago do Pântano (v15): raio em zigue-zague por código +
## clarão de luz. Só visual; quem chama toca o trovão sintetizado.
## Some sozinho em ~0,45 s e nunca bloqueia a batalha.
static func criar_relampago(pai: Node, pos: Vector3) -> Node3D:
	if pai == null or not pai.is_inside_tree():
		return null
	var raiz := Node3D.new()
	raiz.name = "RelampagoV15"
	pai.add_child(raiz)
	raiz.global_position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.88, 0.94, 1.0, 0.96)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled = true
	mat.emission = Color(0.78, 0.88, 1.0)
	mat.emission_energy_multiplier = 4.0
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	# Tronco principal: do céu (y≈34) até perto do chão, em zigue-zague.
	var pontos: Array[Vector3] = []
	var x := 0.0
	for i in range(9):
		pontos.append(Vector3(x, 34.0 - float(i) * 4.1, 0))
		x += rng.randf_range(-2.6, 2.6)
	var segmentos := 0
	for i in range(pontos.size() - 1):
		_segmento_raio(raiz, pontos[i], pontos[i + 1], 0.52, mat)
		segmentos += 1
	# Dois galhos menores saindo do meio do tronco.
	for galho in range(2):
		var origem: Vector3 = pontos[2 + galho * 2]
		var dir := Vector3(rng.randf_range(4.0, 8.0) * (1.0 if galho == 0 else -1.0), -6.0, 0)
		_segmento_raio(raiz, origem, origem + dir * 0.55, 0.20, mat)
		_segmento_raio(raiz, origem + dir * 0.55, origem + dir, 0.14, mat)
		segmentos += 2
	var clarao := OmniLight3D.new()
	clarao.name = "ClaraoRelampagoV15"
	clarao.position = Vector3(0, 20, 6)
	clarao.light_color = Color(0.78, 0.88, 1.0)
	clarao.light_energy = 5.0 * fator_clarao() # v21: clarão reduzível.
	clarao.omni_range = 95.0
	clarao.shadow_enabled = false
	raiz.add_child(clarao)
	raiz.set_meta("segmentos", segmentos)
	var tw := raiz.create_tween()
	tw.tween_property(clarao, "light_energy", 0.0, 0.42)
	# v20 (bug): tween preso ao nó (morre com a cena).
	var tw_limpeza := raiz.create_tween()
	tw_limpeza.tween_interval(0.48)
	tw_limpeza.tween_callback(raiz.queue_free)
	return raiz

static func _segmento_raio(pai: Node3D, a: Vector3, b: Vector3, grossura: float, mat: Material) -> void:
	var seg := MeshInstance3D.new()
	seg.name = "SegmentoRaioV15"
	var caixa := BoxMesh.new()
	caixa.size = Vector3(grossura, a.distance_to(b), grossura)
	caixa.material = mat
	seg.mesh = caixa
	seg.position = (a + b) * 0.5
	seg.rotation.z = -atan2(b.x - a.x, b.y - a.y)
	seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(seg)

## Sol por mapa (v13): cor, ângulo e energia mudam com o tema;
## sombras dinâmicas com alcance para o mapa inteiro. A qualidade
## baixa desliga a sombra (quem chama também reforça isso).
static func criar_luz(tema: String = "planicie", qualidade: int = 2) -> DirectionalLight3D:
	var luz := DirectionalLight3D.new()
	luz.name = "LuzSolV13"
	match tema:
		"deserto": # Entardecer quente, sol baixo vindo da esquerda.
			luz.rotation_degrees = Vector3(-34, -52, 0)
			luz.light_color = Color(1.0, 0.68, 0.42)
			luz.light_energy = 1.22
		"neve": # Manhã fria e azulada.
			luz.rotation_degrees = Vector3(-48, -24, 0)
			luz.light_color = Color(0.82, 0.90, 1.0)
			luz.light_energy = 1.08
		"vulcao": # Luz avermelhada, como brasa no céu.
			luz.rotation_degrees = Vector3(-42, 38, 0)
			luz.light_color = Color(1.0, 0.52, 0.34)
			luz.light_energy = 1.02
		"selva":
			luz.rotation_degrees = Vector3(-56, -18, 0)
			luz.light_color = Color(0.92, 1.0, 0.82)
			luz.light_energy = 1.05
		"pantano":
			luz.rotation_degrees = Vector3(-44, -36, 0)
			luz.light_color = Color(0.78, 0.95, 0.78)
			luz.light_energy = 0.92
		"orbital": # Sol duro do espaço, branco-azulado.
			luz.rotation_degrees = Vector3(-52, -42, 0)
			luz.light_color = Color(0.88, 0.94, 1.0)
			luz.light_energy = 1.28
		"ilha": # Sol forte de praia, alto e claro (v17).
			luz.rotation_degrees = Vector3(-58, -28, 0)
			luz.light_color = Color(1.0, 0.96, 0.86)
			luz.light_energy = 1.22
		"cidade": # Fim de tarde empoeirado entre os prédios (v15).
			luz.rotation_degrees = Vector3(-40, -58, 0)
			luz.light_color = Color(1.0, 0.80, 0.58)
			luz.light_energy = 1.04
		_: # Planície: manhã clara.
			luz.rotation_degrees = Vector3(-52, -30, 0)
			luz.light_color = Color(1.0, 0.94, 0.82)
			luz.light_energy = 1.12
	luz.shadow_enabled = qualidade > 0
	luz.shadow_opacity = 0.78
	luz.shadow_bias = 0.04
	luz.shadow_normal_bias = 0.65
	luz.shadow_blur = 1.0 if qualidade >= 2 else 0.7
	# v19 (desempenho): sombra só onde a câmera está olhando —
	# alcance menor e, na Média, um split só. Visual igual perto
	# da ação; o fundo distante já está na névoa.
	luz.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if qualidade >= 2 else DirectionalLight3D.SHADOW_ORTHOGONAL
	luz.directional_shadow_max_distance = 135.0 if qualidade >= 2 else 95.0
	luz.directional_shadow_split_1 = 0.08
	luz.directional_shadow_split_2 = 0.24
	luz.directional_shadow_split_3 = 0.52
	luz.directional_shadow_blend_splits = true
	luz.directional_shadow_pancake_size = 24.0
	luz.set_meta("tema", tema)
	luz.set_meta("qualidade", qualidade)
	return luz

## Ciclo dia/noite visual da batalha (v14): manhã → tarde →
## entardecer → noite → amanhecer em ~4 minutos. Só mexe em luz,
## céu, névoa e brilho das luzes; visão/alcance/IA não mudam.
## Na Estação Orbital vira claro → penumbra → luz de emergência.
## Qualidade Baixa: ciclo simplificado (só a energia do sol oscila
## um pouco; céu/névoa/estrelas ficam como na v13).
class CicloDiaNoite:
	extends Node3D
	var tema := "planicie"
	var qualidade := 2
	var fase := 0.08 # 0 = manhã, 0,48 = entardecer, 0,62 = noite.
	var duracao := 240.0
	var fator_noite := 0.0
	var emergencia := 0.0
	var _ambiente: WorldEnvironment = null
	var _luz: DirectionalLight3D = null
	var _ceu: ProceduralSkyMaterial = null
	var _base: Dictionary = {}
	var _mat_estrelas: StandardMaterial3D = null
	var _estrelas: Node3D = null

	func configurar(ambiente: WorldEnvironment, luz: DirectionalLight3D, novo_tema: String, nova_qualidade: int) -> void:
		name = "CicloDiaNoiteV14"
		_ambiente = ambiente
		_luz = luz
		tema = novo_tema
		qualidade = clampi(nova_qualidade, 0, 2)
		set_meta("tema", tema)
		set_meta("qualidade", qualidade)
		set_meta("duracao", duracao)
		set_meta("ciclo_completo", qualidade > 0)
		if _ambiente != null and _ambiente.environment != null:
			var env := _ambiente.environment
			_ceu = env.sky.sky_material as ProceduralSkyMaterial if env.sky != null else null
			_base = {
				"ceu_topo": _ceu.sky_top_color if _ceu != null else Color(0.18, 0.45, 0.92),
				"ceu_horizonte": _ceu.sky_horizon_color if _ceu != null else Color(0.68, 0.82, 0.96),
				"chao_fundo": _ceu.ground_bottom_color if _ceu != null else Color(0.12, 0.22, 0.13),
				"chao_horizonte": _ceu.ground_horizon_color if _ceu != null else Color(0.55, 0.68, 0.55),
				"nevoa": env.fog_light_color,
				"nevoa_energia": env.fog_light_energy,
				"ambiente_energia": env.ambient_light_energy,
				"fundo_energia": env.background_energy_multiplier,
				"exposicao": env.tonemap_exposure,
			}
		if _luz != null:
			_base["sol_cor"] = _luz.light_color
			_base["sol_energia"] = _luz.light_energy
			_base["sol_rotacao"] = _luz.rotation_degrees
		_criar_estrelas()
		aplicar()

	func definir_qualidade(nova_qualidade: int) -> void:
		qualidade = clampi(nova_qualidade, 0, 2)
		set_meta("qualidade", qualidade)
		set_meta("ciclo_completo", qualidade > 0)
		if _estrelas != null:
			_estrelas.visible = qualidade > 0 and fator_noite > 0.03
		aplicar()

	func definir_fase(nova_fase: float) -> void:
		fase = fposmod(nova_fase, 1.0)
		aplicar()

	func avancar(delta: float) -> void:
		if qualidade <= 0:
			return
		fase = fposmod(fase + delta / duracao, 1.0)
		aplicar()

	func _criar_estrelas() -> void:
		if tema == "orbital":
			return # A estação já tem o céu estrelado próprio (v12).
		_estrelas = Node3D.new()
		_estrelas.name = "EstrelasNoiteV14"
		add_child(_estrelas)
		_mat_estrelas = StandardMaterial3D.new()
		_mat_estrelas.albedo_color = Color(1.0, 0.97, 0.88, 0.0)
		_mat_estrelas.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_estrelas.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_estrelas.emission_enabled = true
		_mat_estrelas.emission = Color(1.0, 0.96, 0.86)
		_mat_estrelas.emission_energy_multiplier = 1.5
		var malha := SphereMesh.new()
		malha.radius = 1.35
		malha.height = 2.7
		malha.radial_segments = 6
		malha.rings = 3
		malha.material = _mat_estrelas
		var rng := RandomNumberGenerator.new()
		rng.seed = 14014 + tema.hash()
		for i in range(130):
			var estrela := MeshInstance3D.new()
			estrela.name = "EstrelaNoiteV14_%d" % i
			estrela.mesh = malha
			estrela.position = Vector3(rng.randf_range(-240.0, 240.0), rng.randf_range(12.0, 78.0), rng.randf_range(-190.0, -125.0))
			var escala := rng.randf_range(0.55, 1.65)
			estrela.scale = Vector3.ONE * escala
			estrela.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_estrelas.add_child(estrela)
		_estrelas.visible = false
		set_meta("estrelas", 130)

	func _quadros() -> Array:
		if tema == "orbital":
			return [
				{"fase": 0.0, "noite": 0.0, "emergencia": 0.0, "sol_energia": 1.0, "sol_cor": Color.WHITE, "ceu_topo": Color.WHITE, "ceu_horizonte": Color.WHITE, "nevoa": Color.WHITE, "ambiente": 1.0, "exposicao": 1.0, "rot_x": 0.0, "rot_y": 0.0},
				{"fase": 0.42, "noite": 0.45, "emergencia": 0.15, "sol_energia": 0.62, "sol_cor": Color(0.72, 0.86, 1.0), "ceu_topo": Color(0.55, 0.65, 0.9), "ceu_horizonte": Color(0.62, 0.72, 1.0), "nevoa": Color(0.62, 0.72, 1.0), "ambiente": 0.72, "exposicao": 0.92, "rot_x": 4.0, "rot_y": 28.0},
				{"fase": 0.62, "noite": 1.0, "emergencia": 1.0, "sol_energia": 0.34, "sol_cor": Color(1.0, 0.38, 0.30), "ceu_topo": Color(0.42, 0.38, 0.62), "ceu_horizonte": Color(1.0, 0.42, 0.34), "nevoa": Color(1.0, 0.42, 0.34), "ambiente": 0.55, "exposicao": 0.84, "rot_x": 8.0, "rot_y": 52.0},
				{"fase": 0.84, "noite": 0.48, "emergencia": 0.18, "sol_energia": 0.66, "sol_cor": Color(0.78, 0.90, 1.0), "ceu_topo": Color(0.62, 0.72, 0.96), "ceu_horizonte": Color(0.72, 0.82, 1.0), "nevoa": Color(0.72, 0.82, 1.0), "ambiente": 0.78, "exposicao": 0.94, "rot_x": 3.0, "rot_y": -24.0},
				{"fase": 1.0, "noite": 0.0, "emergencia": 0.0, "sol_energia": 1.0, "sol_cor": Color.WHITE, "ceu_topo": Color.WHITE, "ceu_horizonte": Color.WHITE, "nevoa": Color.WHITE, "ambiente": 1.0, "exposicao": 1.0, "rot_x": 0.0, "rot_y": 0.0},
			]
		return [
			{"fase": 0.0, "noite": 0.0, "emergencia": 0.0, "sol_energia": 1.0, "sol_cor": Color.WHITE, "ceu_topo": Color.WHITE, "ceu_horizonte": Color.WHITE, "nevoa": Color.WHITE, "ambiente": 1.0, "exposicao": 1.0, "rot_x": 0.0, "rot_y": 0.0},
			{"fase": 0.30, "noite": 0.0, "emergencia": 0.0, "sol_energia": 1.06, "sol_cor": Color(1.0, 0.98, 0.92), "ceu_topo": Color(0.92, 0.98, 1.05), "ceu_horizonte": Color(1.02, 1.0, 0.96), "nevoa": Color.WHITE, "ambiente": 1.04, "exposicao": 1.01, "rot_x": -10.0, "rot_y": 34.0},
			{"fase": 0.48, "noite": 0.38, "emergencia": 0.0, "sol_energia": 0.72, "sol_cor": Color(1.0, 0.52, 0.26), "ceu_topo": Color(0.34, 0.34, 0.72), "ceu_horizonte": Color(1.15, 0.48, 0.24), "nevoa": Color(1.05, 0.54, 0.32), "ambiente": 0.76, "exposicao": 0.94, "rot_x": 24.0, "rot_y": 76.0},
			{"fase": 0.62, "noite": 1.0, "emergencia": 0.0, "sol_energia": 0.20, "sol_cor": Color(0.52, 0.66, 1.0), "ceu_topo": Color(0.08, 0.12, 0.34), "ceu_horizonte": Color(0.18, 0.24, 0.48), "nevoa": Color(0.20, 0.28, 0.52), "ambiente": 0.48, "exposicao": 0.84, "rot_x": 14.0, "rot_y": 108.0},
			{"fase": 0.82, "noite": 0.86, "emergencia": 0.0, "sol_energia": 0.30, "sol_cor": Color(0.58, 0.70, 1.0), "ceu_topo": Color(0.14, 0.20, 0.46), "ceu_horizonte": Color(0.30, 0.36, 0.62), "nevoa": Color(0.34, 0.42, 0.66), "ambiente": 0.58, "exposicao": 0.88, "rot_x": 8.0, "rot_y": -72.0},
			{"fase": 0.94, "noite": 0.30, "emergencia": 0.0, "sol_energia": 0.70, "sol_cor": Color(1.0, 0.62, 0.42), "ceu_topo": Color(0.48, 0.52, 0.88), "ceu_horizonte": Color(1.08, 0.62, 0.42), "nevoa": Color(1.0, 0.68, 0.50), "ambiente": 0.82, "exposicao": 0.96, "rot_x": 22.0, "rot_y": -42.0},
			{"fase": 1.0, "noite": 0.0, "emergencia": 0.0, "sol_energia": 1.0, "sol_cor": Color.WHITE, "ceu_topo": Color.WHITE, "ceu_horizonte": Color.WHITE, "nevoa": Color.WHITE, "ambiente": 1.0, "exposicao": 1.0, "rot_x": 0.0, "rot_y": 0.0},
		]

	func _interpolar() -> Dictionary:
		var quadros := _quadros()
		var a: Dictionary = quadros[0]
		var b: Dictionary = quadros[quadros.size() - 1]
		for i in range(quadros.size() - 1):
			if fase >= float(quadros[i]["fase"]) and fase <= float(quadros[i + 1]["fase"]):
				a = quadros[i]
				b = quadros[i + 1]
				break
		var span := maxf(0.0001, float(b["fase"]) - float(a["fase"]))
		var t := clampf((fase - float(a["fase"])) / span, 0.0, 1.0)
		t = t * t * (3.0 - 2.0 * t)
		var resultado := {}
		for chave in a.keys():
			if chave == "fase":
				continue
			var va = a[chave]
			var vb = b[chave]
			if va is Color:
				resultado[chave] = (va as Color).lerp(vb as Color, t)
			else:
				resultado[chave] = lerpf(float(va), float(vb), t)
		return resultado

	func _multiplicar_cor(base: Color, mult: Color) -> Color:
		return Color(clampf(base.r * mult.r, 0.0, 1.4), clampf(base.g * mult.g, 0.0, 1.4),
			clampf(base.b * mult.b, 0.0, 1.4), base.a)

	func aplicar() -> void:
		var q := _interpolar()
		if qualidade <= 0:
			# Baixa: sem ciclo completo — só uma oscilação discreta
			# da energia do sol; céu/névoa/ambiente ficam na v13.
			fator_noite = minf(float(q["noite"]), 0.15)
			emergencia = 0.0
			if _luz != null and _base.has("sol_energia"):
				_luz.light_energy = float(_base["sol_energia"]) * lerpf(1.0, 0.92, fator_noite / 0.15)
			if _estrelas != null:
				_estrelas.visible = false
			set_meta("fator_noite", fator_noite)
			return
		fator_noite = float(q["noite"])
		emergencia = float(q["emergencia"])
		if _luz != null and _base.has("sol_energia"):
			_luz.light_energy = float(_base["sol_energia"]) * float(q["sol_energia"])
			_luz.light_color = _multiplicar_cor(_base["sol_cor"], q["sol_cor"])
			var rot_base: Vector3 = _base["sol_rotacao"]
			_luz.rotation_degrees = rot_base + Vector3(float(q["rot_x"]), float(q["rot_y"]), 0.0)
			_luz.shadow_opacity = lerpf(0.78, 0.42, fator_noite)
		if _ambiente != null and _ambiente.environment != null and not _base.is_empty():
			var env := _ambiente.environment
			if _ceu != null:
				_ceu.sky_top_color = _multiplicar_cor(_base["ceu_topo"], q["ceu_topo"])
				_ceu.sky_horizon_color = _multiplicar_cor(_base["ceu_horizonte"], q["ceu_horizonte"])
				_ceu.ground_bottom_color = _multiplicar_cor(_base["chao_fundo"], q["ceu_topo"])
				_ceu.ground_horizon_color = _multiplicar_cor(_base["chao_horizonte"], q["ceu_horizonte"])
				_ceu.sky_energy_multiplier = lerpf(1.08, 0.55, fator_noite)
			env.fog_light_color = _multiplicar_cor(_base["nevoa"], q["nevoa"])
			env.fog_light_energy = float(_base["nevoa_energia"]) * lerpf(1.0, 0.55, fator_noite)
			env.ambient_light_energy = float(_base["ambiente_energia"]) * float(q["ambiente"])
			env.background_energy_multiplier = float(_base["fundo_energia"]) * lerpf(1.0, 0.62, fator_noite)
			env.tonemap_exposure = float(_base["exposicao"]) * float(q["exposicao"])
			env.glow_intensity = lerpf(0.38, 0.62, fator_noite) if qualidade >= 2 else 0.38
		if _estrelas != null:
			_estrelas.visible = fator_noite > 0.03
			if _mat_estrelas != null:
				_mat_estrelas.albedo_color.a = clampf(fator_noite, 0.0, 1.0) * 0.95
				_mat_estrelas.emission_energy_multiplier = 0.7 + fator_noite * 1.5
		set_meta("fator_noite", fator_noite)
		set_meta("emergencia", emergencia)

static func _material_particula(cor: Color, emissao: float, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(cor.r, cor.g, cor.b, alpha)
	m.roughness = 0.85
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if alpha < 0.999:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emissao > 0.0:
		m.emission_enabled = true
		m.emission = Color(cor.r, cor.g, cor.b)
		m.emission_energy_multiplier = emissao
	return m

static func _rampa_alpha(cor: Color, alpha_inicio: float = 1.0) -> GradientTexture1D:
	var gradiente := Gradient.new()
	gradiente.set_color(0, Color(cor.r, cor.g, cor.b, alpha_inicio))
	gradiente.set_color(1, Color(cor.r, cor.g, cor.b, 0.0))
	var textura := GradientTexture1D.new()
	textura.gradient = gradiente
	return textura

static func _particulas_efeito(nome: String, qtd: int, vida: float, cor: Color, emissao: float, alpha: float, velocidade_min: float, velocidade_max: float, gravidade: Vector3, escala_min: float, escala_max: float, direcao: Vector3 = Vector3.UP, espalhamento: float = 70.0, continuo: bool = false) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.name = nome
	p.amount = maxi(2, int(round(float(qtd) * _fator_particulas())))
	p.lifetime = vida
	p.one_shot = not continuo
	p.explosiveness = 0.92 if not continuo else 0.0
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ParticleProcessMaterial.new()
	mat.direction = direcao
	mat.spread = espalhamento
	mat.initial_velocity_min = velocidade_min
	mat.initial_velocity_max = velocidade_max
	mat.gravity = gravidade
	mat.damping_min = 0.4
	mat.damping_max = 1.4
	mat.scale_min = escala_min
	mat.scale_max = escala_max
	mat.color = Color(cor.r, cor.g, cor.b, alpha)
	mat.color_ramp = _rampa_alpha(cor, alpha)
	p.process_material = mat
	var malha := SphereMesh.new()
	malha.radius = 0.32
	malha.height = 0.64
	malha.radial_segments = 8
	malha.rings = 4
	malha.material = _material_particula(cor, emissao, alpha)
	p.draw_pass_1 = malha
	return p

## Explosão em camadas (v13): núcleo de fogo, fumaça subindo,
## faíscas da cor do time e clarao de luz curto. A qualidade baixa
## reduz as partículas e não cria a luz temporária.
static func explosao(pai: Node, pos: Vector3, cor: Color, escala: float = 1.0) -> Node3D:
	if pai == null or not pai.is_inside_tree():
		return null
	var raiz := Node3D.new()
	raiz.name = "ExplosaoVisual"
	raiz.set_meta("escala", escala)
	raiz.set_meta("qualidade", qualidade_visual())
	pai.add_child(raiz)
	raiz.global_position = pos
	# v22: clarão inicial da explosão (esfera quente que encolhe
	# rápido) — o primeiro instante ganha peso, respeitando a
	# opção de reduzir clarões.
	if qualidade_visual() > 0:
		var clarao_ini := MeshInstance3D.new()
		clarao_ini.name = "ClaraoInicialExplosao"
		var esf_ini := SphereMesh.new()
		esf_ini.radius = 1.15 * escala
		esf_ini.height = 2.3 * escala
		esf_ini.radial_segments = 14
		esf_ini.rings = 7
		clarao_ini.mesh = esf_ini
		clarao_ini.material_override = _material_particula(Color(1.0, 0.78, 0.38), 3.2 * fator_clarao(), 0.92 * fator_clarao())
		clarao_ini.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(clarao_ini)
		var tw_ini := clarao_ini.create_tween()
		tw_ini.set_parallel(true)
		tw_ini.tween_property(clarao_ini, "scale", Vector3.ONE * 0.25, 0.22)
		tw_ini.tween_property(clarao_ini, "transparency", 1.0, 0.22)
	var fogo := _particulas_efeito("FogoExplosao", int(24.0 * escala), 0.62, Color(1.0, 0.48, 0.10), 2.4, 0.96, 3.5 * escala, 8.5 * escala, Vector3(0, 2.5, 0), 0.45 * escala, 1.05 * escala, Vector3.UP, 82.0)
	raiz.add_child(fogo)
	var fumaca := _particulas_efeito("FumacaExplosao", int(16.0 * escala), 1.25, Color(0.16, 0.16, 0.18), 0.0, 0.52, 1.2 * escala, 3.4 * escala, Vector3(0, 3.2, 0), 0.75 * escala, 1.55 * escala, Vector3.UP, 58.0)
	raiz.add_child(fumaca)
	var faiscas := _particulas_efeito("FaiscasExplosao", int(22.0 * escala), 0.72, cor, 2.0, 1.0, 5.0 * escala, 11.0 * escala, Vector3(0, -11.0, 0), 0.10 * escala, 0.28 * escala, Vector3.UP, 88.0)
	raiz.add_child(faiscas)
	for emissor in [fogo, fumaca, faiscas]:
		emissor.emitting = true
	# v20: onda de choque (anel achatado expandindo e sumindo) e
	# detritos (caixinhas com gravidade) — a explosão ganha corpo.
	# Qualidade Baixa fica só com as partículas de antes.
	if qualidade_visual() > 0:
		var anel := MeshInstance3D.new()
		anel.name = "OndaChoqueExplosao"
		var toro := TorusMesh.new()
		toro.inner_radius = 0.82 * escala
		toro.outer_radius = 1.0 * escala
		toro.rings = 24
		toro.ring_segments = 6
		anel.mesh = toro
		anel.scale = Vector3(1, 0.35, 1)
		anel.material_override = _material_particula(Color(1.0, 0.72, 0.35), 1.6, 0.75)
		anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(anel)
		var tw_anel := anel.create_tween()
		tw_anel.set_parallel(true)
		tw_anel.tween_property(anel, "scale", Vector3(4.6, 0.5, 4.6), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw_anel.tween_property(anel, "transparency", 1.0, 0.42)
		var detritos := _particulas_efeito("DetritosExplosao", int(10.0 * escala), 0.85, Color(0.32, 0.26, 0.22), 0.0, 1.0, 4.0 * escala, 9.0 * escala, Vector3(0, -16.0, 0), 0.5 * escala, 1.0 * escala, Vector3.UP, 80.0)
		var caixa := BoxMesh.new()
		caixa.size = Vector3(0.34, 0.34, 0.34)
		caixa.material = _material_particula(Color(0.32, 0.26, 0.22), 0.0, 1.0)
		detritos.draw_pass_1 = caixa
		raiz.add_child(detritos)
		detritos.emitting = true
	if qualidade_visual() > 0:
		var clarao := OmniLight3D.new()
		clarao.name = "ClaraoExplosao"
		clarao.light_color = Color(1.0, 0.58, 0.22)
		clarao.light_energy = 2.6 * escala * fator_clarao() # v21.
		clarao.omni_range = 11.0 * escala
		clarao.shadow_enabled = false
		raiz.add_child(clarao)
		var tw := raiz.create_tween()
		tw.tween_property(clarao, "light_energy", 0.0, 0.34)
	var tw_limpeza := raiz.create_tween()
	tw_limpeza.tween_interval(1.55)
	tw_limpeza.tween_callback(raiz.queue_free)
	return raiz

## Número de dano flutuante (v5): Label3D billboard que sobe ~1,5 m
## e some em ~0,8 s. Chamado a cada acerto real em sofrer_dano().
static func zerar_numeros_dano() -> void:
	_numeros_dano_ativos = 0

## Fim da animação de um número de dano (v20): libera o contador
## e o rótulo. Método estático ligado por bind — sem lambda.
static func _ao_numero_dano_fim(rotulo: Label3D) -> void:
	_numeros_dano_ativos = maxi(0, _numeros_dano_ativos - 1)
	if rotulo != null and is_instance_valid(rotulo):
		rotulo.queue_free()

static func numero_dano(pai: Node, pos: Vector3, qtd: float, cor: Color) -> void:
	if pai == null or not pai.is_inside_tree():
		return
	if qtd <= 0.0:
		return
	# v19 (desempenho): batalha cheia gera dezenas de acertos/s;
	# acima do teto o número é pulado (o dano continua igual).
	var teto := 8 if qualidade_visual() <= 0 else (16 if qualidade_visual() == 1 else 24)
	if _numeros_dano_ativos >= teto:
		return
	_numeros_dano_ativos += 1
	var l := Label3D.new()
	l.text = str(int(round(qtd)))
	l.font_size = 96
	# v22: acerto pesado mostra número maior (leitura do impacto).
	l.pixel_size = 0.02 * clampf(0.85 + qtd * 0.012, 0.85, 1.6)
	l.modulate = cor
	l.outline_size = 12
	l.outline_modulate = Color(0, 0, 0, 0.9)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.shaded = false
	l.no_depth_test = true
	l.render_priority = 10
	pai.add_child(l)
	# Pequeno deslocamento aleatório: vários acertos no mesmo frame
	# (ex.: tiro em área) não empilham os números no mesmo lugar.
	pos += Vector3(randf_range(-1.3, 1.3), randf_range(0.0, 0.8), 0)
	l.global_position = pos
	# v20 (bug): tween preso ao rótulo e callback por método —
	# a lambda capturava o rótulo e logava erro se a cena mudava
	# com números de dano na tela. O contador zera a cada batalha.
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "global_position:y", pos.y + 1.5, 0.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.8).from(cor.a)
	tw.chain().tween_callback(_ao_numero_dano_fim.bind(l))

## Impacto leve: faíscas curtas a cada acerto. A quantidade segue
## a qualidade gráfica; o dano em si não muda. v22: "escala"
## acompanha o peso do acerto (tiro pesado = impacto maior).
static func impacto(pai: Node, pos: Vector3, cor: Color, escala: float = 1.0) -> Node3D:
	if pai == null or not pai.is_inside_tree():
		return null
	var raiz := Node3D.new()
	raiz.name = "ImpactoVisual"
	raiz.set_meta("escala", escala)
	pai.add_child(raiz)
	raiz.global_position = pos
	var faiscas := _particulas_efeito("FaiscasImpacto", int(9.0 * escala), 0.34, cor, 2.0, 1.0, 2.5 * escala, 6.0 * escala, Vector3(0, -7.0, 0), 0.08 * escala, 0.22 * escala, Vector3.UP, 78.0)
	raiz.add_child(faiscas)
	faiscas.emitting = true
	# v20: clarão curto no ponto do acerto (esfera que encolhe).
	if qualidade_visual() > 0:
		var clarao := MeshInstance3D.new()
		clarao.name = "ClaraoImpacto"
		var esf := SphereMesh.new()
		esf.radius = 0.42 * escala
		esf.height = 0.84 * escala
		esf.radial_segments = 10
		esf.rings = 5
		clarao.mesh = esf
		clarao.material_override = _material_particula(cor.lightened(0.45), 2.6 * fator_clarao(), 0.9 * fator_clarao()) # v21.
		clarao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raiz.add_child(clarao)
		var tw_clarao := clarao.create_tween()
		tw_clarao.set_parallel(true)
		tw_clarao.tween_property(clarao, "scale", Vector3.ONE * 0.15, 0.16)
		tw_clarao.tween_property(clarao, "transparency", 1.0, 0.16)
	var tw_limpeza := raiz.create_tween()
	tw_limpeza.tween_interval(0.55)
	tw_limpeza.tween_callback(raiz.queue_free)
	return raiz

## Anel de energia da transformação (v20): toro emissivo na cor da
## unidade expandindo na horizontal enquanto ela vira mech/nave.
static func anel_energia(pai: Node, pos: Vector3, cor: Color) -> Node3D:
	if pai == null or not pai.is_inside_tree():
		return null
	var raiz := Node3D.new()
	raiz.name = "AnelTransformacao"
	pai.add_child(raiz)
	raiz.global_position = pos
	var anel := MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = 1.5
	toro.outer_radius = 1.85
	toro.rings = 32
	toro.ring_segments = 6
	anel.mesh = toro
	anel.scale = Vector3(0.45, 0.45, 0.45)
	anel.material_override = _material_particula(cor.lightened(0.25), 2.2, 0.85)
	anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(anel)
	var tw := anel.create_tween()
	tw.set_parallel(true)
	tw.tween_property(anel, "scale", Vector3(1.7, 1.7, 1.7), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(anel, "transparency", 1.0, 0.5)
	var tw_limpeza := raiz.create_tween()
	tw_limpeza.tween_interval(0.6)
	tw_limpeza.tween_callback(raiz.queue_free)
	return raiz

## Clarão no cano ao atirar: esfera emissiva rápida + poucas
## faíscas na direção do tiro. Não cria luz dinâmica (só visual).
static func clarao_cano(pai: Node, pos: Vector3, cor: Color = Color(1.0, 0.72, 0.22), escala: float = 1.0) -> Node3D:
	if pai == null or not pai.is_inside_tree():
		return null
	var raiz := Node3D.new()
	raiz.name = "ClaraoCano"
	pai.add_child(raiz)
	raiz.global_position = pos
	var nucleo := MeshInstance3D.new()
	nucleo.name = "NucleoClarao"
	var esf := SphereMesh.new()
	esf.radius = 0.34 * escala
	esf.height = 0.68 * escala
	esf.radial_segments = 10
	esf.rings = 5
	nucleo.mesh = esf
	nucleo.scale = Vector3(1.0, 0.82, 1.65)
	nucleo.material_override = _material_particula(cor, 3.0, 0.96)
	nucleo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(nucleo)
	var faiscas := _particulas_efeito("FaiscasCano", 7, 0.24, cor, 2.2, 1.0, 3.0, 7.0, Vector3(0, -2.0, 0), 0.06 * escala, 0.16 * escala, Vector3(0, 0.25, -1), 42.0)
	raiz.add_child(faiscas)
	faiscas.emitting = true
	# v22: tiro pesado (canhão) acende uma luz curta no cano —
	# o clarão ilumina o entorno por um instante.
	if escala >= 1.1 and qualidade_visual() > 0:
		var luz_cano := OmniLight3D.new()
		luz_cano.name = "LuzClaraoCano"
		luz_cano.light_color = cor
		luz_cano.light_energy = 1.6 * escala * fator_clarao()
		luz_cano.omni_range = 7.0 * escala
		luz_cano.shadow_enabled = false
		raiz.add_child(luz_cano)
		var tw_luz := luz_cano.create_tween()
		tw_luz.tween_property(luz_cano, "light_energy", 0.0, 0.13)
	var tw := raiz.create_tween()
	tw.set_parallel(true)
	tw.tween_property(nucleo, "scale", Vector3.ONE * 0.08, 0.13)
	tw.tween_property(raiz, "position:y", raiz.position.y + 0.08, 0.13)
	tw.chain().tween_callback(raiz.queue_free)
	return raiz

## Fumaça contínua para unidade/base com HP baixo. Quem chama liga
## e desliga `emitting` conforme o HP; as partículas ficam no mundo.
static func criar_fumaca_hp_baixo(pai: Node3D, deslocamento: Vector3, escala: float = 1.0) -> GPUParticles3D:
	var fumaca := _particulas_efeito("FumacaHpBaixo", 18, 1.15, Color(0.13, 0.13, 0.15), 0.0, 0.58, 0.7 * escala, 1.7 * escala, Vector3(0, 2.8, 0), 0.38 * escala, 0.85 * escala, Vector3.UP, 24.0, true)
	fumaca.position = deslocamento
	fumaca.emitting = false
	pai.add_child(fumaca)
	return fumaca

## Rastro de fogo/fumaça do motor da nave. Fica preso à parte de
## trás do visual; `amount_ratio` é ajustado pela nave conforme a
## velocidade (parada = chama curta; acelerando = rastro forte).
static func criar_rastro_motor(pai: Node3D, deslocamento: Vector3, cor: Color, escala: float = 1.0) -> GPUParticles3D:
	var rastro := _particulas_efeito("RastroMotor", 34, 0.55, cor, 2.1, 0.82, 4.5 * escala, 8.0 * escala, Vector3(0, 0.7, 0), 0.20 * escala, 0.52 * escala, Vector3(0, 0.08, 1), 13.0, true)
	rastro.position = deslocamento
	rastro.amount_ratio = 0.28
	rastro.emitting = true
	pai.add_child(rastro)
	return rastro

## Céu da Estação Orbital (v12): planeta grande ao fundo (norte,
## atrás do campo de batalha) + estrelas emissivas espalhadas.
## Tudo por código, longe o bastante para nunca entrar na luta.
static func criar_ceu_orbital() -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "CeuOrbital"
	# Planeta: esfera azul-esverdeada com brilho próprio.
	var planeta := MeshInstance3D.new()
	var esf := SphereMesh.new()
	esf.radius = 55.0
	esf.height = 110.0
	esf.radial_segments = 32
	esf.rings = 16
	planeta.mesh = esf
	var mat_p := StandardMaterial3D.new()
	mat_p.albedo_color = Color(0.15, 0.4, 0.75)
	mat_p.emission_enabled = true
	mat_p.emission = Color(0.1, 0.3, 0.65)
	mat_p.emission_energy_multiplier = 0.55
	mat_p.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	planeta.material_override = mat_p
	planeta.position = Vector3(85, 62, -260)
	raiz.add_child(planeta)
	# Anel fino ao redor do planeta (torus achatado, inclinado).
	var anel := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 62.0
	tor.outer_radius = 82.0
	anel.mesh = tor
	var mat_a := StandardMaterial3D.new()
	mat_a.albedo_color = Color(0.75, 0.8, 0.9, 0.7)
	mat_a.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_a.emission_enabled = true
	mat_a.emission = Color(0.6, 0.7, 0.9)
	mat_a.emission_energy_multiplier = 0.5
	mat_a.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	anel.material_override = mat_a
	anel.position = planeta.position
	anel.rotation_degrees = Vector3(72, 0, -18)
	raiz.add_child(anel)
	# Estrelas: esferinhas emissivas em posições fixas (semente).
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261211
	var mat_e := StandardMaterial3D.new()
	mat_e.albedo_color = Color.WHITE
	mat_e.emission_enabled = true
	mat_e.emission = Color.WHITE
	mat_e.emission_energy_multiplier = 1.6
	mat_e.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in range(140):
		var estrela := MeshInstance3D.new()
		var e := SphereMesh.new()
		var r := rng.randf_range(0.35, 0.9)
		e.radius = r
		e.height = r * 2.0
		e.radial_segments = 6
		e.rings = 3
		estrela.mesh = e
		estrela.material_override = mat_e
		estrela.position = Vector3(rng.randf_range(-320.0, 320.0), rng.randf_range(18.0, 190.0), rng.randf_range(-320.0, -180.0))
		raiz.add_child(estrela)
	return raiz

## Gaivotas da Ilha Tropical (v17): pontos brancos voando em
## círculos sobre a praia, com asinhas batendo. Só visual.
static func _gaivotas_ilha(qualidade: int) -> Node3D:
	var bando := GaivotasIlha.new()
	bando.name = "GaivotasIlhaV17"
	var qtd := 7 if qualidade <= 0 else (16 if qualidade >= 2 else 11)
	bando.set_meta("gaivotas", qtd)
	var mat_corpo := StandardMaterial3D.new()
	mat_corpo.albedo_color = Color(0.98, 0.99, 1.0)
	mat_corpo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_corpo.emission_enabled = true
	mat_corpo.emission = Color(0.95, 0.97, 1.0)
	mat_corpo.emission_energy_multiplier = 0.7
	var rng := RandomNumberGenerator.new()
	rng.seed = 17017
	for i in range(qtd):
		var gaivota := Node3D.new()
		gaivota.name = "GaivotaV17_%d" % i
		var corpo := MeshInstance3D.new()
		var esf := SphereMesh.new()
		esf.radius = 0.30
		esf.height = 0.60
		esf.radial_segments = 10
		esf.rings = 5
		corpo.mesh = esf
		corpo.scale = Vector3(1.5, 0.75, 0.8)
		corpo.material_override = mat_corpo
		corpo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gaivota.add_child(corpo)
		for lado in [-1.0, 1.0]:
			var pivo_asa := Node3D.new()
			pivo_asa.name = "AsaGaivotaV17"
			gaivota.add_child(pivo_asa)
			var asa := MeshInstance3D.new()
			var caixa := BoxMesh.new()
			caixa.size = Vector3(0.55, 0.05, 1.35)
			asa.mesh = caixa
			asa.position = Vector3(0, 0.05, lado * 0.75)
			asa.material_override = mat_corpo
			asa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pivo_asa.add_child(asa)
			bando.asas.append({"pivo": pivo_asa, "lado": lado, "fase": rng.randf_range(0.0, TAU)})
		bando.add_child(gaivota)
		bando.bando.append({
			"no": gaivota,
			"centro": Vector3(rng.randf_range(-45.0, 45.0), rng.randf_range(4.0, 12.0), rng.randf_range(-16.0, 6.0)),
			"raio": rng.randf_range(9.0, 26.0),
			"velocidade": rng.randf_range(0.16, 0.34) * (1.0 if i % 2 == 0 else -1.0),
			"fase": rng.randf_range(0.0, TAU),
		})
	return bando

## Bando de gaivotas animado (v17): cada uma gira em círculo com
## altura ondulando e as asas batendo.
class GaivotasIlha:
	extends Node3D
	var bando: Array = []
	var asas: Array = []
	var _tempo := 0.0
	func _process(delta: float) -> void:
		_tempo += delta
		for g in bando:
			var no: Node3D = g["no"]
			if no == null or not is_instance_valid(no):
				continue
			var ang := float(g["fase"]) + _tempo * float(g["velocidade"])
			var centro: Vector3 = g["centro"]
			var raio := float(g["raio"])
			no.position = centro + Vector3(cos(ang) * raio, sin(_tempo * 0.9 + float(g["fase"])) * 1.6, sin(ang) * raio * 0.45)
			no.rotation.y = -ang + (PI * 0.5 if float(g["velocidade"]) > 0.0 else -PI * 0.5)
		for a in asas:
			var pivo: Node3D = a["pivo"]
			if pivo == null or not is_instance_valid(pivo):
				continue
			pivo.rotation.x = float(a["lado"]) * sin(_tempo * 7.0 + float(a["fase"])) * 0.55

## Nuvens do céu da batalha (v20): aglomerados de esferas achatadas
## translúcidas derivando devagar ao fundo (atrás do campo, nunca
## na frente da ação). Cor por tema: brancas de manhã, quentes no
## deserto/cidade, escuras de fumaça no vulcão/pântano. Orbital
## não tem nuvem (espaço). Qualidade Baixa: nenhuma; Média: metade.
static func criar_nuvens(tema: String, qualidade: int = 2) -> Node3D:
	if qualidade <= 0 or tema == "orbital":
		return null
	var cor := Color(1.0, 1.0, 1.0, 0.55)
	match tema:
		"deserto":
			cor = Color(1.0, 0.82, 0.66, 0.5)
		"neve":
			cor = Color(0.92, 0.95, 1.0, 0.6)
		"vulcao":
			cor = Color(0.16, 0.13, 0.14, 0.62)
		"selva":
			cor = Color(0.94, 1.0, 0.94, 0.5)
		"pantano":
			cor = Color(0.42, 0.52, 0.44, 0.55)
		"cidade":
			cor = Color(0.78, 0.72, 0.68, 0.5)
		"ilha":
			cor = Color(1.0, 1.0, 1.0, 0.65)
	var raiz := NuvensCeu.new()
	raiz.name = "NuvensCeuV20"
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.no_depth_test = false
	var rng := RandomNumberGenerator.new()
	rng.seed = 20020 + tema.hash()
	var qtd := 9 if qualidade >= 2 else 5 # v20: poucas e leves (overdraw)
	for i in range(qtd):
		var nuvem := Node3D.new()
		nuvem.name = "Nuvem%d" % i
		var escala := rng.randf_range(0.8, 1.7)
		var bolas := rng.randi_range(3, 4)
		for b in range(bolas):
			var mi := MeshInstance3D.new()
			var esf := SphereMesh.new()
			var r := rng.randf_range(2.2, 4.2) * escala
			esf.radius = r
			esf.height = r * 2.0
			esf.radial_segments = 8
			esf.rings = 4
			mi.mesh = esf
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.position = Vector3(float(b - bolas / 2) * 3.4 * escala + rng.randf_range(-1.0, 1.0), rng.randf_range(-0.7, 0.9), rng.randf_range(-1.6, 1.6))
			mi.scale = Vector3(1.25, 0.42, 0.8)
			nuvem.add_child(mi)
		nuvem.position = Vector3(rng.randf_range(-130.0, 130.0), rng.randf_range(38.0, 55.0), rng.randf_range(-110.0, -70.0))
		raiz.add_child(nuvem)
		raiz.nuvens.append({"no": nuvem, "velocidade": rng.randf_range(0.5, 1.3)})
	return raiz

## Deriva lenta das nuvens (v20): andam para a direita e voltam
## pelo outro lado, sem nunca entrar no campo de batalha.
class NuvensCeu:
	extends Node3D
	var nuvens: Array = []
	func _process(delta: float) -> void:
		for entrada in nuvens:
			var no: Node3D = entrada["no"]
			if no == null or not is_instance_valid(no):
				continue
			no.position.x += float(entrada["velocidade"]) * delta
			if no.position.x > 150.0:
				no.position.x = -150.0
