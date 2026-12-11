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
			return 0.38
		2:
			return 1.25
		_:
			return 0.8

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
	match tema:
		"deserto":
			ceu.sky_top_color = Color(0.24, 0.42, 0.78)
			ceu.sky_horizon_color = Color(1.0, 0.62, 0.34)
			ceu.ground_bottom_color = Color(0.30, 0.20, 0.10)
			ceu.ground_horizon_color = Color(0.92, 0.62, 0.36)
			cor_nevoa = Color(0.96, 0.68, 0.42)
			inicio_nevoa = 88.0
			fim_nevoa = 235.0
			energia_ambiente = 0.40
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
		"orbital":
			ceu.sky_top_color = Color(0.005, 0.01, 0.04)
			ceu.sky_horizon_color = Color(0.04, 0.07, 0.16)
			ceu.ground_bottom_color = Color(0.005, 0.008, 0.02)
			ceu.ground_horizon_color = Color(0.03, 0.05, 0.11)
			cor_nevoa = Color(0.04, 0.07, 0.14)
			inicio_nevoa = 125.0
			fim_nevoa = 370.0
			energia_ambiente = 0.30
		_:
			ceu.sky_top_color = Color(0.18, 0.45, 0.92)
			ceu.sky_horizon_color = Color(0.68, 0.82, 0.96)
			ceu.ground_bottom_color = Color(0.12, 0.22, 0.13)
			ceu.ground_horizon_color = Color(0.55, 0.68, 0.55)
	ceu.sky_curve = 0.12
	ceu.sky_energy_multiplier = 1.08
	ceu.ground_curve = 0.08
	ceu.sun_angle_max = 18.0
	ceu.sun_curve = 0.08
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
	amb.adjustment_brightness = 0.99
	amb.adjustment_contrast = 1.09
	amb.adjustment_saturation = 1.16
	# Brilho (glow) só na qualidade alta: realça luzes, explosões e
	# núcleos sem pesar nas máquinas fracas.
	amb.glow_enabled = qualidade >= 2
	amb.glow_intensity = 0.38
	amb.glow_strength = 0.65
	amb.glow_bloom = 0.08
	amb.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	amb.fog_enabled = true
	amb.fog_mode = Environment.FOG_MODE_DEPTH
	amb.fog_light_color = cor_nevoa
	amb.fog_light_energy = 0.55 if tema != "pantano" else 0.42
	amb.fog_sun_scatter = 0.22
	amb.fog_density = 0.006 if tema != "pantano" else 0.009
	amb.fog_sky_affect = 0.18 if tema != "pantano" else 0.34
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

## Clima por mapa (v6): partículas caindo/subindo sobre o campo de
## batalha (e no fundo do menu). O nó deve ser posicionado sobre a
## câmera (a batalha atualiza a posição a cada frame). Planície não
## tem clima (céu limpo). GPUParticles3D com caixa de emissão larga
## (140 x 30 m) para cobrir a tela inteira na vista de lado.
static func criar_clima(tema: String, qualidade: int = 2) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Clima"
	raiz.set_meta("tema", tema)
	raiz.set_meta("qualidade", qualidade)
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
	p.amount = maxi(4, int(round(float(qtd) * (0.38 if qualidade_visual() == 0 else (1.15 if qualidade_visual() >= 2 else 0.75)))))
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
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = true
	return p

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
		_: # Planície: manhã clara.
			luz.rotation_degrees = Vector3(-52, -30, 0)
			luz.light_color = Color(1.0, 0.94, 0.82)
			luz.light_energy = 1.12
	luz.shadow_enabled = qualidade > 0
	luz.shadow_opacity = 0.78
	luz.shadow_bias = 0.04
	luz.shadow_normal_bias = 0.65
	luz.shadow_blur = 1.0 if qualidade >= 2 else 0.7
	luz.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	luz.directional_shadow_max_distance = 190.0
	luz.directional_shadow_split_1 = 0.08
	luz.directional_shadow_split_2 = 0.24
	luz.directional_shadow_split_3 = 0.52
	luz.directional_shadow_blend_splits = true
	luz.directional_shadow_pancake_size = 24.0
	luz.set_meta("tema", tema)
	luz.set_meta("qualidade", qualidade)
	return luz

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
	var fogo := _particulas_efeito("FogoExplosao", int(24.0 * escala), 0.62, Color(1.0, 0.48, 0.10), 2.4, 0.96, 3.5 * escala, 8.5 * escala, Vector3(0, 2.5, 0), 0.45 * escala, 1.05 * escala, Vector3.UP, 82.0)
	raiz.add_child(fogo)
	var fumaca := _particulas_efeito("FumacaExplosao", int(16.0 * escala), 1.25, Color(0.16, 0.16, 0.18), 0.0, 0.52, 1.2 * escala, 3.4 * escala, Vector3(0, 3.2, 0), 0.75 * escala, 1.55 * escala, Vector3.UP, 58.0)
	raiz.add_child(fumaca)
	var faiscas := _particulas_efeito("FaiscasExplosao", int(22.0 * escala), 0.72, cor, 2.0, 1.0, 5.0 * escala, 11.0 * escala, Vector3(0, -11.0, 0), 0.10 * escala, 0.28 * escala, Vector3.UP, 88.0)
	raiz.add_child(faiscas)
	for emissor in [fogo, fumaca, faiscas]:
		emissor.emitting = true
	if qualidade_visual() > 0:
		var clarao := OmniLight3D.new()
		clarao.name = "ClaraoExplosao"
		clarao.light_color = Color(1.0, 0.58, 0.22)
		clarao.light_energy = 2.6 * escala
		clarao.omni_range = 11.0 * escala
		clarao.shadow_enabled = false
		raiz.add_child(clarao)
		var tw := raiz.create_tween()
		tw.tween_property(clarao, "light_energy", 0.0, 0.34)
	var t := pai.get_tree().create_timer(1.55)
	t.timeout.connect(raiz.queue_free)
	return raiz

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

## Impacto leve: faíscas curtas a cada acerto. A quantidade segue
## a qualidade gráfica; o dano em si não muda.
static func impacto(pai: Node, pos: Vector3, cor: Color) -> Node3D:
	if pai == null or not pai.is_inside_tree():
		return null
	var raiz := Node3D.new()
	raiz.name = "ImpactoVisual"
	pai.add_child(raiz)
	raiz.global_position = pos
	var faiscas := _particulas_efeito("FaiscasImpacto", 9, 0.34, cor, 2.0, 1.0, 2.5, 6.0, Vector3(0, -7.0, 0), 0.08, 0.22, Vector3.UP, 78.0)
	raiz.add_child(faiscas)
	faiscas.emitting = true
	var t := pai.get_tree().create_timer(0.55)
	t.timeout.connect(raiz.queue_free)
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
