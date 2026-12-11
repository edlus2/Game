class_name Base
extends StaticBody3D
## Base capturável: plataforma + núcleo + barra de HP 3D.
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

var _morta := false
var _nucleo: MeshInstance3D
var _anel: MeshInstance3D
var _mat_nucleo: StandardMaterial3D
var _mat_plataforma: StandardMaterial3D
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

func _construir_visual() -> void:
	_mat_plataforma = StandardMaterial3D.new()
	_mat_plataforma.roughness = 0.7
	var plataforma := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 4.5
	cil.bottom_radius = 5.2
	cil.height = 1.0
	plataforma.mesh = cil
	plataforma.position.y = 0.5
	plataforma.material_override = _mat_plataforma
	add_child(plataforma)
	_mat_nucleo = StandardMaterial3D.new()
	_mat_nucleo.emission_enabled = true
	_mat_nucleo.roughness = 0.3
	_nucleo = MeshInstance3D.new()
	var esf := SphereMesh.new()
	esf.radius = 1.6
	esf.height = 3.2
	_nucleo.mesh = esf
	_nucleo.position.y = 2.6
	_nucleo.material_override = _mat_nucleo
	add_child(_nucleo)
	_anel = MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = 3.4
	toro.outer_radius = 4.0
	_anel.mesh = toro
	_anel.position.y = 1.2
	_anel.material_override = _mat_nucleo
	add_child(_anel)
	var forma := CollisionShape3D.new()
	var cil_col := CylinderShape3D.new()
	cil_col.radius = 4.5
	cil_col.height = 3.0
	forma.shape = cil_col
	forma.position.y = 1.5
	add_child(forma)
	_barra = Efeitos.criar_barra_hp(self, 7.5, 5.0)
	_aplicar_cor()
	_atualizar_barra()

func _aplicar_cor() -> void:
	var cor: Color = Dados.CORES_DONO[dono]
	if _mat_plataforma != null:
		_mat_plataforma.albedo_color = cor.darkened(0.55)
	if _mat_nucleo != null:
		_mat_nucleo.albedo_color = cor
		_mat_nucleo.emission = cor
		_mat_nucleo.emission_energy_multiplier = 1.2

func _atualizar_barra() -> void:
	Efeitos.atualizar_barra_hp(_barra, hp / hp_max)

func _process(delta: float) -> void:
	if _anel != null:
		_anel.rotation.y += delta * 0.6
	if _nucleo != null:
		var pulso := 1.0 + 0.08 * sin(Time.get_ticks_msec() / 300.0)
		_nucleo.scale = Vector3(pulso, pulso, pulso)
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
	_atualizar_barra()
	# Feedback de acerto (v5): número de dano + faísca no núcleo.
	var pai := get_parent()
	if pai != null and is_instance_valid(pai):
		var cor_num := Color(1.0, 0.85, 0.3) if dono == 1 else (Color(1.0, 0.45, 0.35) if dono == 0 else Color.WHITE)
		Efeitos.numero_dano(pai, global_position + Vector3(0, 4, 0), qtd, cor_num)
		Efeitos.impacto(pai, global_position + Vector3(0, 2.6, 0), Dados.CORES_DONO[dono])
	if hp <= 0.0:
		hp = 0.0
		_morta = true
		_nucleo.visible = false
		destruida.emit(self)
