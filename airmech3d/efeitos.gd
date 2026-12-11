class_name Efeitos
## Efeitos visuais em código (partículas), sem arquivos.

static var _tex_branca: Texture2D = null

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
	return {"sprite": s, "img": img, "tex": tex}

static func atualizar_barra_hp(barra: Dictionary, fracao: float) -> void:
	if barra.is_empty():
		return
	var f := clampf(fracao, 0.0, 1.0)
	var img: Image = barra["img"]
	img.fill(Color(0, 0, 0, 0.85))
	var cor := Color(0.9, 0.2, 0.15).lerp(Color(0.2, 0.9, 0.2), f)
	img.fill_rect(Rect2i(1, 1, maxi(0, int(62.0 * f)), 6), cor)
	(barra["tex"] as ImageTexture).update(img)

## Cria o ambiente (céu procedural + luz ambiente) da cena.
## O tema muda as cores do céu (deserto mais quente, neve mais pálida).
static func criar_ambiente(tema: String = "planicie") -> WorldEnvironment:
	var ceu := ProceduralSkyMaterial.new()
	match tema:
		"deserto":
			ceu.sky_top_color = Color(0.35, 0.55, 0.85)
			ceu.sky_horizon_color = Color(0.95, 0.8, 0.55)
			ceu.ground_bottom_color = Color(0.35, 0.28, 0.15)
			ceu.ground_horizon_color = Color(0.85, 0.7, 0.45)
		"neve":
			ceu.sky_top_color = Color(0.45, 0.6, 0.85)
			ceu.sky_horizon_color = Color(0.85, 0.88, 0.95)
			ceu.ground_bottom_color = Color(0.6, 0.65, 0.75)
			ceu.ground_horizon_color = Color(0.85, 0.88, 0.95)
		"vulcao":
			ceu.sky_top_color = Color(0.12, 0.08, 0.1)
			ceu.sky_horizon_color = Color(0.7, 0.3, 0.12)
			ceu.ground_bottom_color = Color(0.12, 0.08, 0.08)
			ceu.ground_horizon_color = Color(0.55, 0.25, 0.12)
		"selva":
			ceu.sky_top_color = Color(0.15, 0.45, 0.7)
			ceu.sky_horizon_color = Color(0.7, 0.85, 0.6)
			ceu.ground_bottom_color = Color(0.08, 0.2, 0.1)
			ceu.ground_horizon_color = Color(0.4, 0.6, 0.35)
		# Pântano (v10): céu baixo e esverdeado, com névoa (a névoa
		# é do ambiente: fog baixo e esverdeado, ver abaixo).
		"pantano":
			ceu.sky_top_color = Color(0.12, 0.22, 0.16)
			ceu.sky_horizon_color = Color(0.45, 0.55, 0.4)
			ceu.ground_bottom_color = Color(0.05, 0.12, 0.07)
			ceu.ground_horizon_color = Color(0.3, 0.4, 0.28)
		# Estação Orbital (v12): céu espacial quase preto; as
		# estrelas e o planeta são objetos 3D (criar_ceu_orbital).
		"orbital":
			ceu.sky_top_color = Color(0.01, 0.02, 0.06)
			ceu.sky_horizon_color = Color(0.05, 0.08, 0.16)
			ceu.ground_bottom_color = Color(0.01, 0.01, 0.03)
			ceu.ground_horizon_color = Color(0.04, 0.06, 0.12)
		_:
			ceu.sky_top_color = Color(0.25, 0.5, 0.9)
			ceu.sky_horizon_color = Color(0.6, 0.75, 0.9)
			ceu.ground_bottom_color = Color(0.15, 0.25, 0.15)
			ceu.ground_horizon_color = Color(0.6, 0.7, 0.6)
	var sky := Sky.new()
	sky.sky_material = ceu
	var amb := Environment.new()
	amb.background_mode = Environment.BG_SKY
	amb.sky = sky
	amb.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	amb.ambient_light_energy = 0.45
	# Névoa baixa do Pântano (v10): fog suave e esverdeado, que
	# esconde o fundo do mapa sem esconder as bases.
	if tema == "pantano":
		amb.fog_enabled = true
		amb.fog_light_color = Color(0.55, 0.65, 0.5)
		amb.fog_light_energy = 0.6
		amb.fog_density = 0.012
	var w := WorldEnvironment.new()
	w.environment = amb
	return w

## Clima por mapa (v6): partículas caindo/subindo sobre o campo de
## batalha (e no fundo do menu). O nó deve ser posicionado sobre a
## câmera (a batalha atualiza a posição a cada frame). Planície não
## tem clima (céu limpo). GPUParticles3D com caixa de emissão larga
## (140 x 30 m) para cobrir a tela inteira na vista de lado.
static func criar_clima(tema: String) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Clima"
	match tema:
		"neve":
			raiz.add_child(_particulas_clima(150, 6.0, Vector3(0, -4.0, 0), Vector3(70, 2, 15), Color(0.95, 0.97, 1.0), 0.12, 0.22, Vector3.ZERO))
		"deserto":
			raiz.add_child(_particulas_clima(80, 5.0, Vector3(-9.0, 0.5, 0), Vector3(70, 6, 15), Color(0.85, 0.7, 0.45), 0.3, 0.6, Vector3.ZERO))
		"vulcao":
			# Cinzas subindo + brasas laranja subindo mais rápido.
			raiz.add_child(_particulas_clima(90, 5.0, Vector3(0, 2.5, 0), Vector3(70, 2, 15), Color(0.4, 0.35, 0.35), 0.15, 0.3, Vector3.ZERO))
			raiz.add_child(_particulas_clima(40, 4.0, Vector3(0, 5.0, 0), Vector3(70, 2, 15), Color(1.0, 0.45, 0.1), 0.1, 0.2, Vector3.ZERO))
		"selva":
			# Chuva rápida + folhas verdes caindo devagar.
			raiz.add_child(_particulas_clima(220, 1.1, Vector3(0, -26.0, 0), Vector3(70, 8, 15), Color(0.7, 0.85, 1.0), 0.05, 0.09, Vector3.ZERO))
			raiz.add_child(_particulas_clima(40, 7.0, Vector3(-1.5, -2.0, 0), Vector3(70, 6, 15), Color(0.25, 0.55, 0.2), 0.2, 0.35, Vector3.ZERO))
		"pantano":
			# Chuva fina (v10): muitas gotas pequenas caindo devagar,
			# + névoa flutuando rente ao chão.
			raiz.add_child(_particulas_clima(300, 1.6, Vector3(0, -14.0, 0), Vector3(70, 8, 15), Color(0.7, 0.85, 1.0), 0.03, 0.05, Vector3.ZERO))
			raiz.add_child(_particulas_clima(24, 9.0, Vector3(-1.5, 0.0, 0), Vector3(70, 4, 15), Color(0.6, 0.7, 0.55), 0.8, 1.5, Vector3.ZERO))
		"orbital":
			# Chuva de meteoros (v12): riscos de luz rápidos e
			# diagonais cruzando o céu da estação.
			raiz.add_child(_particulas_clima(26, 1.4, Vector3(-22.0, -16.0, 0), Vector3(70, 10, 15), Color(1.0, 0.85, 0.6), 0.06, 0.12, Vector3.ZERO))
			raiz.add_child(_particulas_clima(14, 2.0, Vector3(-14.0, -10.0, 0), Vector3(70, 10, 15), Color(0.7, 0.9, 1.0), 0.04, 0.08, Vector3.ZERO))
		_:
			pass # Planície: céu limpo, sem clima.
	return raiz

static func _particulas_clima(qtd: int, vida: float, vel: Vector3, caixa: Vector3, cor: Color, esc_min: float, esc_max: float, gravidade: Vector3) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = qtd
	p.lifetime = vida
	p.preprocess = vida # Já começa cheio: sem "começar do zero".
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, -1, 0)
	mat.spread = 0.0
	mat.initial_velocity_min = vel.length() * 0.8
	mat.initial_velocity_max = vel.length() * 1.2
	if vel.length() > 0.01:
		mat.direction = vel.normalized()
	mat.gravity = gravidade
	mat.scale_min = esc_min
	mat.scale_max = esc_max
	mat.color = cor
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = caixa
	p.process_material = mat
	var malha := SphereMesh.new()
	malha.radius = 0.5
	malha.height = 1.0
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.emission_enabled = true
	m.emission = cor
	m.emission_energy_multiplier = 0.4
	malha.material = m
	p.draw_pass_1 = malha
	p.emitting = true
	return p
static func criar_luz() -> DirectionalLight3D:
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-50, -30, 0)
	luz.light_energy = 1.0
	luz.shadow_enabled = true
	return luz

static func explosao(pai: Node, pos: Vector3, cor: Color) -> void:
	if pai == null or not pai.is_inside_tree():
		return
	var p := GPUParticles3D.new()
	p.amount = 16
	p.lifetime = 0.5
	p.one_shot = true
	p.explosiveness = 0.9
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 1, 0)
	mat.spread = 60.0
	mat.initial_velocity_min = 4.0
	mat.initial_velocity_max = 9.0
	mat.gravity = Vector3(0, -12, 0)
	mat.scale_min = 0.15
	mat.scale_max = 0.35
	mat.color = cor
	p.process_material = mat
	var malha := SphereMesh.new()
	malha.radius = 0.3
	malha.height = 0.6
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.emission_enabled = true
	m.emission = cor
	malha.material = m
	p.draw_pass_1 = malha
	pai.add_child(p)
	p.global_position = pos
	p.emitting = true
	var t := pai.get_tree().create_timer(1.2)
	t.timeout.connect(p.queue_free)

## Número de dano flutuante (v5): Label3D billboard que sobe ~1,5 m
## e some em ~0,8 s. Chamado a cada acerto real em sofrer_dano().
static func numero_dano(pai: Node, pos: Vector3, qtd: float, cor: Color) -> void:
	if pai == null or not pai.is_inside_tree():
		return
	if qtd <= 0.0:
		return
	var l := Label3D.new()
	l.text = str(int(round(qtd)))
	l.font_size = 96
	l.pixel_size = 0.02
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
	var tw := pai.get_tree().create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "global_position:y", pos.y + 1.5, 0.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.8).from(cor.a)
	tw.chain().tween_callback(l.queue_free)

## Impacto leve (v5): faísca curta a cada acerto — versão menor da
## explosao() (6 partículas, vida 0,3 s).
static func impacto(pai: Node, pos: Vector3, cor: Color) -> void:
	if pai == null or not pai.is_inside_tree():
		return
	var p := GPUParticles3D.new()
	p.amount = 6
	p.lifetime = 0.3
	p.one_shot = true
	p.explosiveness = 0.9
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 1, 0)
	mat.spread = 70.0
	mat.initial_velocity_min = 2.0
	mat.initial_velocity_max = 5.0
	mat.gravity = Vector3(0, -6, 0)
	mat.scale_min = 0.08
	mat.scale_max = 0.2
	mat.color = cor
	p.process_material = mat
	var malha := SphereMesh.new()
	malha.radius = 0.18
	malha.height = 0.36
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.emission_enabled = true
	m.emission = cor
	malha.material = m
	p.draw_pass_1 = malha
	pai.add_child(p)
	p.global_position = pos
	p.emitting = true
	var t := pai.get_tree().create_timer(0.6)
	t.timeout.connect(p.queue_free)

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
