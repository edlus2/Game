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
	var w := WorldEnvironment.new()
	w.environment = amb
	return w

## Cria a luz direcional (sol). O chamador liga/desliga sombras
## conforme a qualidade.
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
