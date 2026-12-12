class_name Base
extends StaticBody3D
## Base capturável: estrutura com plataforma, torre, núcleo, antena,
## bandeira, holofotes e barra de HP 3D (visual detalhado da v13).
## Principal (jogador/inimigo): pode ser destruída (fim de jogo).
## Neutra: invulnerável; muda de dono por captura (guardas mortos +
## presença de um só lado no raio por TEMPO_CAPTURA segundos).

signal destruida(base: Base)
signal capturada(base: Base, novo_dono: int)

const RAIO := 4.0
const RAIO_CAPTURA := 9.0
const TEMPO_CAPTURA := 5.0

var dono: int = 2
var hp_max: float = 150.0
var hp: float = 150.0
var e_principal: bool = false
var e_colina: bool = false # Rei da Colina (v8): base central a segurar.
var invulneravel: bool = false # Treino (v8): a base do jogador não cai.
var progresso_captura: float = 0.0
var capturando_por: int = -1
var guardas_vivos: int = 0

## Um guarda da base neutra saiu da árvore (morreu ou a cena
## mudou). Método nomeado (v20): a batalha conectava uma lambda
## capturando a base, que logava erro ao trocar de cena.
func ao_guarda_saiu() -> void:
	guardas_vivos = maxi(0, guardas_vivos - 1)

var _morta := false
var _nucleo: MeshInstance3D
var _anel: MeshInstance3D
var _torre: Node3D
var _bandeira: Node3D
var _segmentos_bandeira: Array[MeshInstance3D] = []
var _luz_topo: MeshInstance3D
var _holofotes: Array[MeshInstance3D] = []
var _feixe_captura: MeshInstance3D
var _mat_nucleo: StandardMaterial3D
var _mat_plataforma: StandardMaterial3D
var _mat_bandeira: StandardMaterial3D
var _mat_luzes: StandardMaterial3D
var _mat_holofote: StandardMaterial3D
var _mat_feixe: StandardMaterial3D
var _fumaca: GPUParticles3D
var _luz_noite: OmniLight3D = null
var _fator_noite := 0.0
var _emergencia_noite := 0.0
var _tempo_visual := 0.0
var _barra: Dictionary = {}

func _ready() -> void:
	collision_layer = 1 << dono
	collision_mask = 0
	add_to_group("bases")
	_construir_visual()

func configurar(novo_dono: int, principal: bool, pos: Vector3) -> void:
	dono = novo_dono
	e_principal = principal
	hp_max = 300.0 if principal else 150.0
	hp = hp_max
	global_position = pos
	collision_layer = 1 << dono
	_aplicar_cor()

func esta_morto() -> bool:
	return _morta

## Restaura o HP cheio (reset do treino): atualiza a barra também.
func restaurar() -> void:
	hp = hp_max
	_atualizar_barra()

## Rei da Colina (v8): marca a base central — HP 200 e um anel
## dourado para ninguém confundir com uma neutra comum.
func marcar_colina() -> void:
	e_colina = true
	hp_max = Dados.COLINA_HP
	hp = hp_max
	_atualizar_barra()
	var mat_ouro := StandardMaterial3D.new()
	mat_ouro.albedo_color = Color(1.0, 0.8, 0.2)
	mat_ouro.emission_enabled = true
	mat_ouro.emission = Color(1.0, 0.75, 0.15)
	mat_ouro.emission_energy_multiplier = 1.6
	var anel_ouro := MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = 5.0
	toro.outer_radius = 5.6
	anel_ouro.mesh = toro
	anel_ouro.position.y = 0.4
	anel_ouro.material_override = mat_ouro
	add_child(anel_ouro)

func _material(cor: Color, rugosidade: float = 0.65, emissao: float = 0.0, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(cor.r, cor.g, cor.b, alpha)
	m.roughness = rugosidade
	if alpha < 0.999:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if emissao > 0.0:
		m.emission_enabled = true
		m.emission = Color(cor.r, cor.g, cor.b)
		m.emission_energy_multiplier = emissao
	return m

func _caixa(pai: Node3D, nome: String, tamanho: Vector3, pos: Vector3, mat: Material, rotacao: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome if pai.get_node_or_null(nome) == null else nome + str(pai.get_child_count())
	var caixa := BoxMesh.new()
	caixa.size = tamanho
	mi.mesh = caixa
	mi.position = pos
	mi.rotation = rotacao
	mi.material_override = mat
	pai.add_child(mi)
	return mi

func _cilindro(pai: Node3D, nome: String, raio_topo: float, raio_base: float, altura: float, pos: Vector3, mat: Material, rotacao: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome if pai.get_node_or_null(nome) == null else nome + str(pai.get_child_count())
	var cil := CylinderMesh.new()
	cil.top_radius = raio_topo
	cil.bottom_radius = raio_base
	cil.height = altura
	cil.radial_segments = 24
	mi.mesh = cil
	mi.position = pos
	mi.rotation = rotacao
	mi.material_override = mat
	pai.add_child(mi)
	return mi

func _esfera(pai: Node3D, nome: String, raio: float, pos: Vector3, mat: Material, escala: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome if pai.get_node_or_null(nome) == null else nome + str(pai.get_child_count())
	var esf := SphereMesh.new()
	esf.radius = raio
	esf.height = raio * 2.0
	esf.radial_segments = 20
	esf.rings = 10
	mi.mesh = esf
	mi.position = pos
	mi.scale = escala
	mi.material_override = mat
	pai.add_child(mi)
	return mi

func _construir_visual() -> void:
	var cor: Color = Dados.CORES_DONO[dono]
	var mat_metal := _material(Color(0.20, 0.23, 0.29), 0.48)
	var mat_metal_claro := _material(Color(0.48, 0.54, 0.64), 0.42)
	_mat_plataforma = _material(cor.darkened(0.55), 0.62)
	_mat_nucleo = _material(cor, 0.28, 0.45)
	_mat_bandeira = _material(cor, 0.72, 0.16)
	_mat_luzes = _material(cor, 0.30, 1.25)
	_mat_holofote = _material(cor, 0.20, 0.85, 0.16)
	_mat_feixe = _material(cor, 0.20, 0.75, 0.14)
	# Plataforma em camadas: base larga de metal, disco do time e
	# anel de luz girando (o raio visual continua dentro da captura).
	_cilindro(self, "PlataformaExterna", 5.15, 5.75, 0.72, Vector3(0, 0.36, 0), mat_metal)
	var plataforma := _cilindro(self, "PlataformaTime", 4.45, 5.05, 0.72, Vector3(0, 0.88, 0), _mat_plataforma)
	plataforma.set_meta("visual_v13", true)
	_anel = MeshInstance3D.new()
	_anel.name = "AnelLuz"
	var toro := TorusMesh.new()
	toro.inner_radius = 4.28
	toro.outer_radius = 4.62
	toro.rings = 48
	toro.ring_segments = 10
	_anel.mesh = toro
	_anel.position.y = 1.30
	_anel.material_override = _mat_luzes
	add_child(_anel)
	# Painéis laterais inclinados e postes de luz ao redor.
	for i in range(8):
		var ang := TAU * float(i) / 8.0
		var pos := Vector3(cos(ang) * 4.55, 0.0, sin(ang) * 4.55)
		_cilindro(self, "PosteLuzBase", 0.07, 0.10, 1.25, pos + Vector3(0, 1.45, 0), mat_metal_claro)
		_esfera(self, "LuzPerimetro", 0.20, pos + Vector3(0, 2.18, 0), _mat_luzes)
		if i % 2 == 0:
			var painel := _caixa(self, "PainelLateral", Vector3(1.55, 1.15, 0.18), Vector3(cos(ang) * 3.65, 1.45, sin(ang) * 3.65), mat_metal_claro)
			painel.rotation.y = -ang + PI * 0.5
			painel.rotation.x = -0.16
	# Torre central: corpo afunilado, anéis, janelas luminosas e
	# núcleo de energia no topo (não é mais só uma esfera solta).
	_torre = Node3D.new()
	_torre.name = "TorreCentral"
	add_child(_torre)
	_cilindro(_torre, "CorpoTorre", 1.15, 1.85, 3.45, Vector3(0, 2.85, 0), mat_metal)
	_cilindro(_torre, "AnelTorreBaixo", 1.72, 1.92, 0.34, Vector3(0, 1.35, 0), _mat_plataforma)
	_cilindro(_torre, "AnelTorreAlto", 1.28, 1.45, 0.30, Vector3(0, 4.28, 0), _mat_luzes)
	for i in range(6):
		var ang := TAU * float(i) / 6.0
		var janela := _caixa(_torre, "JanelaTorre", Vector3(0.42, 0.62, 0.08), Vector3(cos(ang) * 1.38, 3.05, sin(ang) * 1.38), _mat_luzes)
		janela.rotation.y = -ang + PI * 0.5
	_nucleo = _esfera(_torre, "NucleoEnergia", 1.08, Vector3(0, 5.18, 0), _mat_nucleo, Vector3(1.0, 1.12, 1.0))
	var anel_nucleo := MeshInstance3D.new()
	anel_nucleo.name = "AnelNucleo"
	var toro_n := TorusMesh.new()
	toro_n.inner_radius = 1.48
	toro_n.outer_radius = 1.68
	toro_n.rings = 40
	toro_n.ring_segments = 8
	anel_nucleo.mesh = toro_n
	anel_nucleo.position.y = 5.18
	anel_nucleo.rotation.x = PI * 0.42
	anel_nucleo.material_override = _mat_luzes
	_torre.add_child(anel_nucleo)
	# Antena com luz piscando no topo.
	_cilindro(_torre, "Antena", 0.045, 0.075, 1.65, Vector3(0, 6.65, 0), mat_metal_claro)
	_luz_topo = _esfera(_torre, "LuzTopo", 0.24, Vector3(0, 7.55, 0), _mat_luzes)
	# Bandeira em segmentos, tremulando no _process.
	var mastro := _cilindro(self, "MastroBandeira", 0.055, 0.08, 3.4, Vector3(2.75, 2.85, 2.05), mat_metal_claro)
	mastro.set_meta("visual_v13", true)
	_bandeira = Node3D.new()
	_bandeira.name = "Bandeira"
	_bandeira.position = Vector3(2.82, 4.28, 2.05)
	add_child(_bandeira)
	for i in range(3):
		var segmento := _caixa(_bandeira, "SegmentoBandeira", Vector3(0.72, 0.98, 0.06), Vector3(0.38 + 0.70 * float(i), 0, 0), _mat_bandeira)
		_segmentos_bandeira.append(segmento)
	_caixa(_bandeira, "FaixaBandeira", Vector3(2.05, 0.16, 0.075), Vector3(1.08, 0.18, 0.01), _material(Color.WHITE, 0.7, 0.15))
	# Holofotes: lâmpadas laterais + cones translúcidos de luz.
	for lado in [-1.0, 1.0]:
		var suporte := _caixa(self, "SuporteHolofote", Vector3(0.55, 1.15, 0.55), Vector3(lado * 3.25, 1.65, 2.55), mat_metal)
		suporte.rotation.z = -lado * 0.12
		_esfera(self, "LampadaHolofote", 0.34, Vector3(lado * 3.25, 2.38, 2.55), _mat_luzes)
		var cone := _cilindro(self, "Holofote", 0.28, 1.55, 4.8, Vector3(lado * 3.65, 4.35, 2.75), _mat_holofote, Vector3(0.22, 0.0, -lado * 0.20))
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_holofotes.append(cone)
	# Feixe de captura: aparece e pulsa enquanto um mech captura.
	_feixe_captura = _cilindro(self, "FeixeCaptura", 3.85, 4.25, 6.4, Vector3(0, 4.0, 0), _mat_feixe)
	_feixe_captura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_feixe_captura.visible = false
	var forma := CollisionShape3D.new()
	var cil_col := CylinderShape3D.new()
	cil_col.radius = 4.5
	cil_col.height = 3.0
	forma.shape = cil_col
	forma.position.y = 1.5
	add_child(forma)
	_fumaca = Efeitos.criar_fumaca_hp_baixo(self, Vector3(0, 5.6, 0), 1.35)
	# Luz real da base à noite (v14): fraca de dia, forte no escuro;
	# na emergência da estação orbital fica avermelhada.
	_luz_noite = OmniLight3D.new()
	_luz_noite.name = "LuzNoiteBaseV14"
	_luz_noite.position = Vector3(0, 6.2, 0)
	_luz_noite.light_color = cor
	_luz_noite.light_energy = 0.12
	_luz_noite.omni_range = 19.0
	_luz_noite.omni_attenuation = 1.15
	_luz_noite.shadow_enabled = false
	add_child(_luz_noite)
	_barra = Efeitos.criar_barra_hp(self, 8.65, 5.0)
	_aplicar_cor()
	_atualizar_barra()

func _aplicar_cor() -> void:
	var cor: Color = Dados.CORES_DONO[dono]
	var cor_luz := Color(0.96, 0.98, 1.0) if dono == 2 else cor
	if _mat_plataforma != null:
		_mat_plataforma.albedo_color = cor.darkened(0.48)
	if _mat_nucleo != null:
		_mat_nucleo.albedo_color = cor_luz
		_mat_nucleo.emission = cor_luz
		_mat_nucleo.emission_energy_multiplier = 0.45
	if _mat_bandeira != null:
		_mat_bandeira.albedo_color = cor
		_mat_bandeira.emission = cor
		_mat_bandeira.emission_energy_multiplier = 0.16
	if _mat_luzes != null:
		_mat_luzes.albedo_color = cor_luz
		_mat_luzes.emission = cor_luz
		_mat_luzes.emission_energy_multiplier = 1.25
	if _mat_holofote != null:
		_mat_holofote.albedo_color = Color(cor_luz.r, cor_luz.g, cor_luz.b, 0.16)
		_mat_holofote.emission = cor_luz
	if _mat_feixe != null and capturando_por < 0:
		_mat_feixe.albedo_color = Color(cor_luz.r, cor_luz.g, cor_luz.b, 0.14)
		_mat_feixe.emission = cor_luz
	if _luz_noite != null:
		_luz_noite.light_color = cor_luz.lerp(Color(1.0, 0.28, 0.20), _emergencia_noite)
	definir_noite(_fator_noite, _emergencia_noite)

## Intensidade das luzes da base conforme o ciclo dia/noite (v14).
func definir_noite(fator: float, emergencia: float = 0.0) -> void:
	_fator_noite = clampf(fator, 0.0, 1.0)
	_emergencia_noite = clampf(emergencia, 0.0, 1.0)
	if _morta:
		if _luz_noite != null:
			_luz_noite.light_energy = 0.0
		return
	if _luz_noite != null:
		var cor: Color = Dados.CORES_DONO[dono]
		var cor_luz := Color(0.96, 0.98, 1.0) if dono == 2 else cor
		_luz_noite.light_color = cor_luz.lerp(Color(1.0, 0.28, 0.20), _emergencia_noite)
		_luz_noite.light_energy = lerpf(0.12, 1.75, _fator_noite)
	if _mat_luzes != null:
		var cor_dono: Color = Dados.CORES_DONO[dono]
		var cor_base_luz := Color(0.96, 0.98, 1.0) if dono == 2 else cor_dono
		var cor_final := cor_base_luz.lerp(Color(1.0, 0.28, 0.20), _emergencia_noite)
		_mat_luzes.albedo_color = cor_final
		_mat_luzes.emission = cor_final
		_mat_luzes.emission_energy_multiplier = lerpf(1.25, 3.1, _fator_noite)
	if _mat_nucleo != null:
		_mat_nucleo.emission_energy_multiplier = lerpf(0.45, 1.65, _fator_noite)
	if _mat_holofote != null:
		_mat_holofote.albedo_color.a = lerpf(0.16, 0.34, _fator_noite)

func _atualizar_barra() -> void:
	Efeitos.atualizar_barra_hp(_barra, hp / hp_max)

func _process(delta: float) -> void:
	_tempo_visual += delta
	if _anel != null:
		_anel.rotation.y += delta * 0.6
	if _nucleo != null and _nucleo.visible:
		var pulso := 1.0 + 0.08 * sin(_tempo_visual * 3.4)
		_nucleo.scale = Vector3(pulso, pulso * 1.12, pulso)
	# Bandeira tremulando em ondas, luz do topo piscando e holofotes
	# respirando devagar (tudo só visual).
	for i in range(_segmentos_bandeira.size()):
		var segmento := _segmentos_bandeira[i]
		if is_instance_valid(segmento):
			segmento.rotation.y = sin(_tempo_visual * 5.2 - float(i) * 0.85) * (0.16 + 0.08 * float(i))
			segmento.position.y = sin(_tempo_visual * 4.4 - float(i) * 0.7) * 0.05
	if _luz_topo != null and is_instance_valid(_luz_topo):
		var pisca := 0.72 + 0.55 * (0.5 + 0.5 * sin(_tempo_visual * 4.8))
		_luz_topo.scale = Vector3.ONE * pisca
	if _mat_holofote != null:
		_mat_holofote.emission_energy_multiplier = (0.72 + 0.28 * sin(_tempo_visual * 1.7)) * lerpf(1.0, 2.35, _fator_noite)
	if _feixe_captura != null:
		var capturando := capturando_por >= 0 and not e_principal and not _morta
		_feixe_captura.visible = capturando
		if capturando:
			var cor_cap: Color = Dados.CORES_DONO[capturando_por]
			_mat_feixe.albedo_color = Color(cor_cap.r, cor_cap.g, cor_cap.b, 0.10 + 0.16 * clampf(progresso_captura / TEMPO_CAPTURA, 0.0, 1.0))
			_mat_feixe.emission = cor_cap
			_feixe_captura.rotation.y += delta * 1.4
	if _fumaca != null:
		_fumaca.emitting = not _morta and hp_max > 0.0 and hp / hp_max <= 0.32
	# Lógica de captura (só bases não principais, sem guardas vivos).
	if e_principal or _morta:
		return
	if guardas_vivos > 0:
		progresso_captura = 0.0
		capturando_por = -1
		return
	if capturando_por < 0:
		progresso_captura = 0.0
		return
	progresso_captura += delta
	if progresso_captura >= TEMPO_CAPTURA:
		_trocar_dono(capturando_por)

## Chamado todo frame pela batalha com a presença no raio de captura.
## Uma base já pertencente ao lado presente não é "recapturada":
## sem isso, ficar parado na própria base somava +15 moedas a cada
## 5 s e restaurava o HP dela sem parar.
func definir_presenca(qtd_jogador: int, qtd_inimigo: int) -> void:
	if e_principal or _morta or guardas_vivos > 0:
		capturando_por = -1
		return
	if qtd_jogador > 0 and qtd_inimigo == 0:
		if dono == 0:
			capturando_por = -1
			progresso_captura = 0.0
			return
		if capturando_por != 0:
			capturando_por = 0
			progresso_captura = 0.0
	elif qtd_inimigo > 0 and qtd_jogador == 0:
		if dono == 1:
			capturando_por = -1
			progresso_captura = 0.0
			return
		if capturando_por != 1:
			capturando_por = 1
			progresso_captura = 0.0
	else:
		capturando_por = -1
		progresso_captura = 0.0

func _trocar_dono(novo_dono: int) -> void:
	if novo_dono == dono:
		return # Já é desse lado: sem recaptura.
	dono = novo_dono
	progresso_captura = 0.0
	capturando_por = -1
	hp = hp_max
	collision_layer = 1 << dono
	_aplicar_cor()
	_atualizar_barra()
	Sons.tocar("captura")
	capturada.emit(self, novo_dono)

func sofrer_dano(qtd: float, fonte: Node3D = null) -> void:
	if _morta:
		return
	if invulneravel:
		return # Treino (v8): a base do jogador não pode cair.
	if dono == 2:
		return # Base neutra é invulnerável: só muda por captura.
	hp -= qtd
	Jogo.registrar_dano(fonte, qtd)
	# Dano pesado na base do jogador treme a tela um pouquinho (v13).
	if dono == 0 and qtd >= 28.0:
		var pai_tremida := get_parent()
		if pai_tremida != null and pai_tremida.has_method("tremer_camera"):
			pai_tremida.tremer_camera(0.34, 0.38)
	_atualizar_barra()
	# Feedback de acerto (v5): número de dano + faísca no núcleo.
	var pai := get_parent()
	if pai != null and is_instance_valid(pai):
		var cor_num := Color(1.0, 0.85, 0.3) if dono == 1 else (Color(1.0, 0.45, 0.35) if dono == 0 else Color.WHITE)
		Efeitos.numero_dano(pai, global_position + Vector3(0, 4, 0), qtd, cor_num)
		Efeitos.impacto(pai, global_position + Vector3(0, 2.6, 0), Dados.CORES_DONO[dono], clampf(0.9 + qtd * 0.03, 0.9, 2.1))
	if hp <= 0.0:
		hp = 0.0
		_morta = true
		# Explosão grande + estrutura apagada/torta (v13). A regra é a
		# mesma: sinal destruida e fim de jogo pelo caminho de sempre.
		Efeitos.explosao(get_parent(), global_position + Vector3(0, 3.4, 0), Dados.CORES_DONO[dono], 2.35)
		Sons.tocar("explosao_grande") # v22: base caindo é o maior estrondo.
		if _nucleo != null:
			_nucleo.visible = false
		if _bandeira != null:
			_bandeira.visible = false
		if _luz_topo != null:
			_luz_topo.visible = false
		for holofote in _holofotes:
			if is_instance_valid(holofote):
				holofote.visible = false
		if _luz_noite != null:
			_luz_noite.light_energy = 0.0
		if _torre != null:
			_torre.rotation.z = 0.16
		if _fumaca != null:
			_fumaca.emitting = true
		var pai_destruida := get_parent()
		if pai_destruida != null and pai_destruida.has_method("tremer_camera"):
			pai_destruida.tremer_camera(0.72, 0.65)
		destruida.emit(self)
