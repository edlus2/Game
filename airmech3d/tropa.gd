class_name Tropa
extends CharacterBody3D
## Tropa terrestre: segue NavigationAgent3D até a base inimiga/neutra
## mais próxima, detecta inimigos por Area3D, para para atacar e
## retoma a marcha. A altura Y sempre acompanha Terreno.altura().

signal morreu(tropa: Tropa)

const INTERVALO_ATAQUE := 0.9

var dono: int = 0
var jogador_num: int = 1 # 1P ou 2P (dano separado no 2P, v10).
var tipo: String = "soldado"
var def: Dictionary = {}
var hp: float = 40.0
var hp_max: float = 40.0
var hp_mult: float = 1.0 # Multiplicador de HP (dificuldade do mapa, IA).
var dano_mult: float = 1.0 # Multiplicador de dano (dificuldade, IA).
var cooldown_ataque: float = 0.0
var congelado_tempo: float = 0.0 # Rainha do Gelo (v16).
var alvo: Node3D = null
var objetivo: Node3D = null

var _morto := false
var _tempo_busca := 0.0
var _tempo_caminho := 0.0
var _tempo_cura := 0.0
var _voa := false # Drone de Combate: voa 3 m acima do terreno.
var _agente: NavigationAgent3D
var _inimigos_perto: Array[Node3D] = []
var _visual: Node3D
var _barra: Dictionary = {}
# Detalhes visuais v13: rotores/hélices girando, recuo do cano e
# fumaça com HP baixo (nenhuma regra muda).
var _rotores: Array[Node3D] = []
var _cano_visual: MeshInstance3D = null
var _pos_cano := Vector3.ZERO
var _fumaca_hp: GPUParticles3D = null
var _tempo_visual := 0.0
var _recuo_visual := 0.0
# Animações v14: passo da infantaria, torre do veículo, balanço de
# voo e farol noturno (só visual, sem mudar movimento/combate).
var _pernas: Array[Node3D] = []
var _bracos: Array[Node3D] = []
var _torre_veiculo: Node3D = null
var _fase_passo := 0.0
var _mat_cone_farol: StandardMaterial3D = null
var _luz_farol: SpotLight3D = null
var _fator_noite := 0.0
# v19: formação (cada tropa marcha numa faixa própria, sem
# empilhar todas no mesmo ponto), separação dos aliados próximos
# e visual a cada 2 quadros na qualidade Baixa.
var _desvio_formacao := 0.0
var _separacao := Vector3.ZERO
var _tempo_separacao := 0.0
var _tempo_objetivo := 0.0
var _quadro_visual := 0

func _ready() -> void:
	def = Dados.TROPAS[tipo]
	_desvio_formacao = float(int(get_instance_id()) % 5 - 2) * 1.7
	hp_max = float(def["hp"]) * hp_mult
	hp = hp_max
	_voa = bool(def.get("voa", false))
	collision_layer = 1 << dono
	collision_mask = 0
	floor_snap_length = 0.0
	add_to_group("unidades")
	# Corpo físico da tropa (só para ser DETECTADA: mask 0, então não
	# colide com nada e o movimento não muda). Sem forma, o corpo não
	# existe para a física e nenhuma Area3D de visão o enxergava — as
	# tropas nunca se atacavam e o Míssil nunca achava alvo (bug v1).
	var corpo := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.8
	cap.height = 2.0
	corpo.shape = cap
	add_child(corpo)
	_agente = NavigationAgent3D.new()
	_agente.radius = 0.8
	_agente.height = 2.0
	_agente.target_desired_distance = 1.5
	_agente.path_desired_distance = 1.0
	_agente.avoidance_enabled = false
	add_child(_agente)
	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 7
	area.monitoring = true
	area.monitorable = false
	var forma := CollisionShape3D.new()
	var esfera := SphereShape3D.new()
	esfera.radius = float(def["visao"])
	forma.shape = esfera
	area.add_child(forma)
	area.body_entered.connect(_ao_entrar)
	area.body_exited.connect(_ao_sair)
	add_child(area)
	_construir_visual()
	# v22: nasce olhando para o lado do inimigo (jogador +X,
	# inimigo -X) em vez de de frente para a câmera.
	_visual.rotation.y = -PI * 0.5 if dono == 0 else PI * 0.5
	_barra = Efeitos.criar_barra_hp(self, 2.6, 2.2)
	global_position.y = Terreno.altura(global_position.x, global_position.z)

func esta_morto() -> bool:
	return _morto
## Congelamento da Rainha do Gelo (v16): não anda nem atira.
func congelar(tempo: float) -> void:
	if esta_morto():
		return
	congelado_tempo = maxf(congelado_tempo, tempo)
	if get_node_or_null("BlocoGeloV16") == null:
		var bloco := MeshInstance3D.new()
		bloco.name = "BlocoGeloV16"
		var caixa := BoxMesh.new()
		caixa.size = Vector3(2.2, 2.8, 2.2)
		bloco.mesh = caixa
		bloco.position.y = 1.25
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.55, 0.85, 1.0, 0.42)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.emission_enabled = true
		mat.emission = Color(0.35, 0.7, 1.0)
		mat.emission_energy_multiplier = 0.9
		bloco.material_override = mat
		bloco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bloco)


## Unidade voadora? (Antiaérea só acerta quem voa — v11.)
func voa() -> bool:
	return _voa

func _ao_entrar(corpo: Node3D) -> void:
	if corpo == self:
		return
	if not corpo.has_method("sofrer_dano"):
		return
	if int(corpo.get("dono")) == dono:
		return
	if not _inimigos_perto.has(corpo):
		_inimigos_perto.append(corpo)

func _ao_sair(corpo: Node3D) -> void:
	_inimigos_perto.erase(corpo)

func _construir_visual() -> void:
	_visual = Node3D.new()
	add_child(_visual)
	var cor: Color = Dados.CORES_DONO[dono]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.roughness = 0.8
	var mat_escuro := StandardMaterial3D.new()
	mat_escuro.albedo_color = Color(0.12, 0.12, 0.14)
	mat_escuro.roughness = 0.9
	# Anel no chão: cor da skin equipada (tropas do jogador).
	var mat_anel := mat
	if dono == 0 and Dados.SKINS.has(Jogo.skin_equipada):
		mat_anel = StandardMaterial3D.new()
		mat_anel.albedo_color = Color(Dados.SKINS[Jogo.skin_equipada]["cor"])
		mat_anel.roughness = 0.8
	var anel := MeshInstance3D.new()
	var cil_anel := CylinderMesh.new()
	cil_anel.top_radius = 1.0
	cil_anel.bottom_radius = 1.0
	cil_anel.height = 0.08
	anel.mesh = cil_anel
	anel.position.y = 0.06
	anel.material_override = mat_anel
	_visual.add_child(anel)
	if tipo == "soldado":
		_adicionar_caixa(Vector3(0.8, 1.0, 0.5), Vector3(0, 1.0, 0), mat)
		_adicionar_caixa(Vector3(0.45, 0.45, 0.45), Vector3(0, 1.75, 0), mat_escuro)
		_cano_visual = _adicionar_caixa(Vector3(0.14, 0.14, 1.0), Vector3(0.2, 1.1, -0.6), mat_escuro, "ArmaSoldado")
	elif tipo == "tanque":
		_adicionar_caixa(Vector3(1.7, 0.7, 2.3), Vector3(0, 0.6, 0), mat)
		_torre_veiculo = Node3D.new()
		_torre_veiculo.name = "PivoTorreVeiculoV14"
		_torre_veiculo.position = Vector3(0, 1.15, 0)
		_visual.add_child(_torre_veiculo)
		var torre := MeshInstance3D.new()
		var cil := CylinderMesh.new()
		cil.top_radius = 0.55
		cil.bottom_radius = 0.55
		cil.height = 0.45
		torre.mesh = cil
		torre.material_override = mat_escuro
		_torre_veiculo.add_child(torre)
		_cano_visual = _adicionar_caixa(Vector3(0.2, 0.2, 1.6), Vector3(0, 0, -1.3), mat_escuro, "CanoTanque", Vector3.ZERO, _torre_veiculo)
	elif tipo == "atirador":
		_adicionar_caixa(Vector3(0.7, 1.0, 0.45), Vector3(0, 1.0, 0), mat)
		_adicionar_caixa(Vector3(0.45, 0.45, 0.45), Vector3(0, 1.75, 0), mat_escuro)
		# Rifle longo com mira.
		_cano_visual = _adicionar_caixa(Vector3(0.1, 0.1, 1.8), Vector3(0.25, 1.2, -0.8), mat_escuro, "RifleAtirador")
		_adicionar_caixa(Vector3(0.08, 0.3, 0.08), Vector3(0.25, 1.45, -0.4), mat_escuro)
	elif tipo == "fogueteiro":
		_adicionar_caixa(Vector3(0.85, 1.0, 0.55), Vector3(0, 1.0, 0), mat)
		_adicionar_caixa(Vector3(0.45, 0.45, 0.45), Vector3(0, 1.75, 0), mat_escuro)
		# Mochila + tubo lança-foguetes no ombro.
		_adicionar_caixa(Vector3(0.6, 0.8, 0.3), Vector3(0, 1.1, 0.4), mat_escuro)
		var tubo := MeshInstance3D.new()
		var cil_t := CylinderMesh.new()
		cil_t.top_radius = 0.22
		cil_t.bottom_radius = 0.22
		cil_t.height = 1.6
		tubo.mesh = cil_t
		tubo.rotation.x = PI * 0.5
		tubo.position = Vector3(-0.35, 1.5, -0.3)
		tubo.material_override = mat_escuro
		_visual.add_child(tubo)
	elif tipo == "cerco":
		# Canhão pesado sobre lagartas, cano enorme apontado para frente.
		_adicionar_caixa(Vector3(1.9, 0.7, 2.6), Vector3(0, 0.6, 0), mat)
		var cano := MeshInstance3D.new()
		var cil_c := CylinderMesh.new()
		cil_c.top_radius = 0.32
		cil_c.bottom_radius = 0.38
		cil_c.height = 3.0
		cano.mesh = cil_c
		cano.rotation.x = PI * 0.5 - 0.25
		cano.position = Vector3(0, 1.5, -1.2)
		cano.material_override = mat_escuro
		_visual.add_child(cano)
		_adicionar_caixa(Vector3(0.9, 0.9, 0.9), Vector3(0, 1.3, 0.4), mat_escuro)
	elif tipo == "engenheiro":
		# Macacão com colete e caixa de ferramentas; anel verde de cura.
		_adicionar_caixa(Vector3(0.8, 1.0, 0.5), Vector3(0, 1.0, 0), mat)
		_adicionar_caixa(Vector3(0.45, 0.45, 0.45), Vector3(0, 1.75, 0), mat_escuro)
		var mat_verde := StandardMaterial3D.new()
		mat_verde.albedo_color = Color(0.2, 0.85, 0.35)
		mat_verde.emission_enabled = true
		mat_verde.emission = Color(0.15, 0.6, 0.25)
		mat_verde.emission_energy_multiplier = 0.8
		_adicionar_caixa(Vector3(0.6, 0.5, 0.3), Vector3(0, 1.1, 0.4), mat_verde)
		_adicionar_caixa(Vector3(0.12, 0.12, 0.7), Vector3(0.3, 1.1, -0.5), mat_verde)
	elif tipo == "lanca_misseis":
		# Infantaria com dois tubos de mísseis nas costas.
		_adicionar_caixa(Vector3(0.85, 1.0, 0.55), Vector3(0, 1.0, 0), mat)
		_adicionar_caixa(Vector3(0.45, 0.45, 0.45), Vector3(0, 1.75, 0), mat_escuro)
		for lado in [-0.3, 0.3]:
			var tubo := MeshInstance3D.new()
			var cil_m := CylinderMesh.new()
			cil_m.top_radius = 0.18
			cil_m.bottom_radius = 0.18
			cil_m.height = 1.5
			tubo.mesh = cil_m
			tubo.rotation.x = PI * 0.5 - 0.35
			tubo.position = Vector3(lado, 1.6, -0.2)
			tubo.material_override = mat_escuro
			_visual.add_child(tubo)
	elif tipo == "tanque_pesado":
		# Tanque Pesado (v9): chassi maior e mais largo, torre
		# reforçada e cano grosso — o mais resistente do jogo.
		_adicionar_caixa(Vector3(2.2, 0.9, 2.9), Vector3(0, 0.7, 0), mat)
		_torre_veiculo = Node3D.new()
		_torre_veiculo.name = "PivoTorreVeiculoV14"
		_torre_veiculo.position = Vector3(0, 1.45, 0)
		_visual.add_child(_torre_veiculo)
		var torre_p := MeshInstance3D.new()
		var cil_p := CylinderMesh.new()
		cil_p.top_radius = 0.75
		cil_p.bottom_radius = 0.75
		cil_p.height = 0.6
		torre_p.mesh = cil_p
		torre_p.material_override = mat_escuro
		_torre_veiculo.add_child(torre_p)
		_cano_visual = _adicionar_caixa(Vector3(0.3, 0.3, 2.0), Vector3(0, 0, -1.5), mat_escuro, "CanoTanquePesado", Vector3.ZERO, _torre_veiculo)
		for lado in [-1.15, 1.15]:
			var lagarta := MeshInstance3D.new()
			var cil_l := CylinderMesh.new()
			cil_l.top_radius = 0.5
			cil_l.bottom_radius = 0.5
			cil_l.height = 3.0
			lagarta.mesh = cil_l
			lagarta.rotation.x = PI * 0.5
			lagarta.position = Vector3(lado, 0.5, 0)
			lagarta.material_override = mat_escuro
			_visual.add_child(lagarta)
	elif tipo == "lanca_chamas":
		# Lança-chamas (v9): infantaria com tanque de combustível
		# laranja nas costas e bico cônico apontado para frente.
		_adicionar_caixa(Vector3(0.8, 1.0, 0.5), Vector3(0, 1.0, 0), mat)
		_adicionar_caixa(Vector3(0.45, 0.45, 0.45), Vector3(0, 1.75, 0), mat_escuro)
		var mat_fogo_t := StandardMaterial3D.new()
		mat_fogo_t.albedo_color = Color(1.0, 0.45, 0.1)
		mat_fogo_t.emission_enabled = true
		mat_fogo_t.emission = Color(1.0, 0.4, 0.08)
		mat_fogo_t.emission_energy_multiplier = 1.2
		_adicionar_caixa(Vector3(0.55, 0.8, 0.35), Vector3(0, 1.15, 0.45), mat_fogo_t)
		var bico := MeshInstance3D.new()
		var cone_f := CylinderMesh.new()
		cone_f.top_radius = 0.06
		cone_f.bottom_radius = 0.22
		cone_f.height = 1.1
		bico.mesh = cone_f
		bico.rotation.x = PI * 0.5
		bico.position = Vector3(0.25, 1.2, -0.9)
		bico.material_override = mat_escuro
		_visual.add_child(bico)
	elif tipo == "antiaerea":
		# Antiaérea (v11): veículo com 4 canos apontados para cima
		# sobre uma base giratória — só acerta unidades voadoras.
		_adicionar_caixa(Vector3(1.8, 0.6, 2.4), Vector3(0, 0.55, 0), mat)
		_torre_veiculo = Node3D.new()
		_torre_veiculo.name = "PivoTorreVeiculoV14"
		_torre_veiculo.position = Vector3(0, 1.1, 0)
		_visual.add_child(_torre_veiculo)
		var base_aa := MeshInstance3D.new()
		var cil_aa := CylinderMesh.new()
		cil_aa.top_radius = 0.7
		cil_aa.bottom_radius = 0.8
		cil_aa.height = 0.5
		base_aa.mesh = cil_aa
		base_aa.material_override = mat_escuro
		_torre_veiculo.add_child(base_aa)
		for px in [-0.45, 0.45]:
			for pz in [-0.3, 0.3]:
				var cano_aa := MeshInstance3D.new()
				var cil_cano := CylinderMesh.new()
				cil_cano.top_radius = 0.09
				cil_cano.bottom_radius = 0.11
				cil_cano.height = 2.0
				cano_aa.mesh = cil_cano
				cano_aa.rotation.x = -0.7
				cano_aa.position = Vector3(px, 0.8, pz - 0.4)
				cano_aa.material_override = mat_escuro
				_torre_veiculo.add_child(cano_aa)
		var mat_mira := StandardMaterial3D.new()
		mat_mira.albedo_color = Color(0.2, 0.9, 1.0)
		mat_mira.emission_enabled = true
		mat_mira.emission = Color(0.1, 0.7, 0.9)
		mat_mira.emission_energy_multiplier = 1.4
		_adicionar_caixa(Vector3(0.3, 0.3, 0.3), Vector3(0, 0.45, 0.55), mat_mira, "MiraAntiaerea", Vector3.ZERO, _torre_veiculo)
	elif tipo == "robo_assalto":
		# Robô de Assalto (v15): blindado corpo a corpo — torso
		# largo, visor e núcleo brilhando, ombreiras enormes.
		_adicionar_caixa(Vector3(1.18, 1.28, 0.72), Vector3(0, 1.28, 0), mat, "TorsoRoboAssaltoV15")
		_adicionar_caixa(Vector3(0.82, 0.42, 0.58), Vector3(0, 0.58, 0), mat_escuro, "QuadrilRoboAssaltoV15")
		_adicionar_caixa(Vector3(0.64, 0.52, 0.58), Vector3(0, 2.18, 0), mat_escuro, "CabecaRoboAssaltoV15")
		var mat_visor_robo := _mat_tropa(Color(0.25, 0.95, 1.0), 2.2)
		_adicionar_caixa(Vector3(0.50, 0.13, 0.07), Vector3(0, 2.22, -0.31), mat_visor_robo, "VisorRoboAssaltoV15")
		_esfera_tropa("NucleoRoboAssaltoV15", 0.24, Vector3(0, 1.38, -0.40), _mat_tropa(Color(1.0, 0.62, 0.16), 2.4), Vector3(1.0, 1.0, 0.45))
		_adicionar_caixa(Vector3(0.92, 0.20, 0.10), Vector3(0, 1.78, -0.38), mat_escuro, "PlacaPeitoRoboAssaltoV15")
		_cilindro_tropa("AntenaRoboAssaltoV15", 0.025, 0.04, 0.85, Vector3(0.34, 2.72, 0.12), mat_escuro, Vector3(0.12, 0, -0.18))
		_esfera_tropa("LuzAntenaRoboAssaltoV15", 0.09, Vector3(0.42, 3.12, 0.18), _mat_tropa(Color(1.0, 0.35, 0.20), 2.2))
	elif tipo == "lanca_granadas":
		# Lança-granadas (v15): tubo grosso e curto inclinado,
		# tambor lateral e granadas no cinto/mochila.
		_adicionar_caixa(Vector3(0.82, 1.02, 0.52), Vector3(0, 1.0, 0), mat, "TorsoLancaGranadasV15")
		_adicionar_caixa(Vector3(0.46, 0.46, 0.46), Vector3(0, 1.76, 0), mat_escuro, "CabecaLancaGranadasV15")
		var tubo_granada := _cilindro_tropa("TuboLancaGranadasV15", 0.20, 0.24, 1.25, Vector3(0.30, 1.28, -0.62), mat_escuro, Vector3(PI * 0.5 - 0.42, 0, 0))
		_cano_visual = tubo_granada
		_cilindro_tropa("TamborLancaGranadasV15", 0.34, 0.34, 0.28, Vector3(0.52, 0.96, -0.18), _mat_tropa(Color(0.22, 0.38, 0.18)), Vector3(0, 0, PI * 0.5))
		_adicionar_caixa(Vector3(0.58, 0.72, 0.30), Vector3(0, 1.12, 0.42), _mat_tropa(Color(0.22, 0.38, 0.18)), "MochilaLancaGranadasV15")
		for i in range(4):
			_esfera_tropa("GranadaCintoV15", 0.13, Vector3(-0.30 + 0.20 * float(i), 0.62, -0.30), _mat_tropa(Color(0.25, 0.45, 0.20), 0.35))
	elif tipo == "atirador_elite":
		# Atirador de Elite (v17): rifle ainda mais longo com mira
		# telescópica brilhante, capa curta e bipé — tiro certeiro.
		_adicionar_caixa(Vector3(0.72, 1.02, 0.46), Vector3(0, 1.0, 0), mat, "TorsoEliteV17")
		_adicionar_caixa(Vector3(0.45, 0.45, 0.45), Vector3(0, 1.75, 0), mat_escuro, "CabecaEliteV17")
		_cano_visual = _adicionar_caixa(Vector3(0.09, 0.09, 2.5), Vector3(0.25, 1.28, -1.15), mat_escuro, "RifleEliteV17")
		_adicionar_caixa(Vector3(0.16, 0.16, 0.55), Vector3(0.25, 1.52, -0.55), mat_escuro, "MiraEliteV17")
		_esfera_tropa("LenteEliteV17", 0.09, Vector3(0.25, 1.52, -0.86), _mat_tropa(Color(0.35, 0.95, 1.0), 2.4))
		for lado_bipe in [-0.16, 0.16]:
			var pe_bipe := _adicionar_caixa(Vector3(0.06, 0.85, 0.06), Vector3(0.25 + lado_bipe, 0.72, -1.85), mat_escuro, "BipeEliteV17")
			pe_bipe.rotation.z = lado_bipe * 1.6
		var capa := _adicionar_caixa(Vector3(0.78, 1.05, 0.10), Vector3(0, 1.05, 0.34), _mat_tropa(Color(0.16, 0.30, 0.18)), "CapaEliteV17")
		capa.rotation.x = 0.14
		_adicionar_caixa(Vector3(0.84, 0.14, 0.06), Vector3(0, 1.42, -0.26), _mat_tropa(Color(1.0, 0.82, 0.30), 1.2), "FaixaEliteV17")
	elif tipo == "muralha_movel":
		# Muralha Móvel (v17): parede blindada gigante sobre
		# lagartas, sem canhão — só escudo, rebites e faróis.
		_adicionar_caixa(Vector3(2.5, 0.8, 2.6), Vector3(0, 0.65, 0.35), mat, "ChassiMuralhaV17")
		var escudo := _adicionar_caixa(Vector3(3.1, 2.7, 0.42), Vector3(0, 1.85, -1.05), mat, "EscudoMuralhaV17")
		escudo.rotation.x = -0.10
		_adicionar_caixa(Vector3(3.3, 0.38, 0.55), Vector3(0, 3.28, -1.18), mat_escuro, "TopoMuralhaV17")
		_adicionar_caixa(Vector3(0.55, 2.2, 0.30), Vector3(0, 1.85, -1.32), mat_escuro, "NervuraMuralhaV17")
		for px in [-1.25, -0.62, 0.62, 1.25]:
			for py in [0.95, 1.85, 2.75]:
				_esfera_tropa("RebiteMuralhaV17", 0.11, Vector3(px, py, -1.30), _mat_tropa(Color(0.75, 0.78, 0.82), 0.4))
		for lado_f in [-1.05, 1.05]:
			_esfera_tropa("FarolMuralhaV17", 0.17, Vector3(lado_f, 2.95, -1.36), _mat_tropa(Color(1.0, 0.88, 0.45), 2.2))
		_adicionar_caixa(Vector3(1.5, 0.55, 1.1), Vector3(0, 1.32, 0.75), mat_escuro, "MotorMuralhaV17")
		_cilindro_tropa("EscapeMuralhaV17", 0.13, 0.17, 0.9, Vector3(-0.85, 1.85, 1.15), mat_escuro, Vector3(0.25, 0, 0.15))
	elif tipo == "medico":
		# Médico de Combate (v11): uniforme branco com cruz vermelha
		# no peito e nas costas + mochila de primeiros socorros.
		var mat_branco := StandardMaterial3D.new()
		mat_branco.albedo_color = Color(0.95, 0.95, 0.95)
		mat_branco.roughness = 0.8
		var mat_cruz := StandardMaterial3D.new()
		mat_cruz.albedo_color = Color(0.9, 0.15, 0.15)
		mat_cruz.emission_enabled = true
		mat_cruz.emission = Color(0.7, 0.1, 0.1)
		mat_cruz.emission_energy_multiplier = 0.8
		_adicionar_caixa(Vector3(0.8, 1.0, 0.5), Vector3(0, 1.0, 0), mat_branco)
		_adicionar_caixa(Vector3(0.45, 0.45, 0.45), Vector3(0, 1.75, 0), mat_escuro)
		_adicionar_caixa(Vector3(0.5, 0.18, 0.06), Vector3(0, 1.15, -0.28), mat_cruz)
		_adicionar_caixa(Vector3(0.18, 0.5, 0.06), Vector3(0, 1.15, -0.28), mat_cruz)
		_adicionar_caixa(Vector3(0.55, 0.65, 0.3), Vector3(0, 1.1, 0.42), mat_branco)
		_adicionar_caixa(Vector3(0.4, 0.14, 0.06), Vector3(0, 1.1, 0.6), mat_cruz)
		_adicionar_caixa(Vector3(0.14, 0.4, 0.06), Vector3(0, 1.1, 0.6), mat_cruz)
	elif tipo == "drone":
		# Drone voador: corpo compacto com 4 rotores (discos finos).
		var corpo_d := MeshInstance3D.new()
		var esf_d := SphereMesh.new()
		esf_d.radius = 0.55
		esf_d.height = 1.1
		corpo_d.mesh = esf_d
		corpo_d.scale = Vector3(1.2, 0.6, 1.2)
		corpo_d.position.y = 1.2
		corpo_d.material_override = mat
		_visual.add_child(corpo_d)
		_adicionar_caixa(Vector3(0.3, 0.3, 0.3), Vector3(0, 1.2, -0.5), mat_escuro)
		for px in [-0.8, 0.8]:
			for pz in [-0.8, 0.8]:
				var rotor := MeshInstance3D.new()
				var cil_r := CylinderMesh.new()
				cil_r.top_radius = 0.45
				cil_r.bottom_radius = 0.45
				cil_r.height = 0.06
				rotor.mesh = cil_r
				rotor.position = Vector3(px, 1.6, pz)
				rotor.material_override = mat_escuro
				_visual.add_child(rotor)
	elif tipo == "bombardeiro":
		# Bombardeiro voador: fuselagem grande, asas largas, baía de
		# bombas escura embaixo e 2 motores com brasa laranja.
		var fuselagem := MeshInstance3D.new()
		var esf_b := SphereMesh.new()
		esf_b.radius = 0.8
		esf_b.height = 1.6
		fuselagem.mesh = esf_b
		fuselagem.scale = Vector3(1.0, 0.7, 1.8)
		fuselagem.position.y = 1.4
		fuselagem.material_override = mat
		_visual.add_child(fuselagem)
		_adicionar_caixa(Vector3(4.6, 0.18, 1.1), Vector3(0, 1.5, 0.2), mat)
		_adicionar_caixa(Vector3(1.1, 0.5, 1.2), Vector3(0, 0.85, 0), mat_escuro)
		var mat_fogo := StandardMaterial3D.new()
		mat_fogo.albedo_color = Color(1.0, 0.45, 0.1)
		mat_fogo.emission_enabled = true
		mat_fogo.emission = Color(1.0, 0.4, 0.08)
		mat_fogo.emission_energy_multiplier = 1.8
		for lado in [-1.1, 1.1]:
			_adicionar_caixa(Vector3(0.35, 0.35, 0.7), Vector3(lado, 1.3, 0.9), mat_fogo)
	elif tipo == "caca":
		# Caça voador: fuselagem fina e comprida, asas em seta e
		# estabilizador vertical — o mais rápido do jogo.
		_adicionar_caixa(Vector3(0.55, 0.4, 2.6), Vector3(0, 1.3, 0), mat)
		_adicionar_caixa(Vector3(2.6, 0.12, 0.9), Vector3(0, 1.3, 0.5), mat)
		_adicionar_caixa(Vector3(0.12, 0.9, 0.8), Vector3(0, 1.8, 1.0), mat_escuro)
		var cabine_c := MeshInstance3D.new()
		var esf_c := SphereMesh.new()
		esf_c.radius = 0.3
		esf_c.height = 0.6
		cabine_c.mesh = esf_c
		cabine_c.scale = Vector3(1.0, 0.6, 1.6)
		cabine_c.position = Vector3(0, 1.55, -0.6)
		cabine_c.material_override = mat_escuro
		_visual.add_child(cabine_c)
	else: # artilharia
		_adicionar_caixa(Vector3(1.3, 0.5, 1.7), Vector3(0, 0.55, 0), mat)
		var cano := MeshInstance3D.new()
		var caixa := BoxMesh.new()
		caixa.size = Vector3(0.22, 0.22, 2.4)
		cano.mesh = caixa
		cano.position = Vector3(0, 1.2, -0.6)
		cano.rotation.x = -0.5
		cano.material_override = mat_escuro
		cano.name = "CanoArtilharia"
		_visual.add_child(cano)
		_cano_visual = cano
		for lado in [-0.75, 0.75]:
			var roda := MeshInstance3D.new()
			var cil2 := CylinderMesh.new()
			cil2.top_radius = 0.4
			cil2.bottom_radius = 0.4
			cil2.height = 0.2
			roda.mesh = cil2
			roda.rotation.z = PI * 0.5
			roda.position = Vector3(lado, 0.4, 0)
			roda.material_override = mat_escuro
			_visual.add_child(roda)
	_adicionar_detalhes(mat, mat_escuro, cor)
	_criar_farol()
	if _cano_visual != null:
		_pos_cano = _cano_visual.position
	_fumaca_hp = Efeitos.criar_fumaca_hp_baixo(self, Vector3(0, 1.9 if not _voa else 2.2, 0), 0.85)

func _adicionar_caixa(tamanho: Vector3, pos: Vector3, mat: Material, nome: String = "PecaTropa", rotacao: Vector3 = Vector3.ZERO, pai: Node3D = null) -> MeshInstance3D:
	var destino: Node3D = pai if pai != null else _visual
	var mi := MeshInstance3D.new()
	mi.name = nome if destino.get_node_or_null(nome) == null else nome + str(destino.get_child_count())
	var caixa := BoxMesh.new()
	caixa.size = tamanho
	mi.mesh = caixa
	mi.position = pos
	mi.rotation = rotacao
	mi.material_override = mat
	destino.add_child(mi)
	return mi

func _mat_tropa(cor: Color, emissao: float = 0.0, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(cor.r, cor.g, cor.b, alpha)
	m.roughness = 0.62
	if alpha < 0.999:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emissao > 0.0:
		m.emission_enabled = true
		m.emission = Color(cor.r, cor.g, cor.b)
		m.emission_energy_multiplier = emissao
	return m

func _cilindro_tropa(nome: String, raio_topo: float, raio_base: float, altura: float, pos: Vector3, mat: Material, rotacao: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome if _visual.get_node_or_null(nome) == null else nome + str(_visual.get_child_count())
	var cil := CylinderMesh.new()
	cil.top_radius = raio_topo
	cil.bottom_radius = raio_base
	cil.height = altura
	cil.radial_segments = 16
	mi.mesh = cil
	mi.position = pos
	mi.rotation = rotacao
	mi.material_override = mat
	_visual.add_child(mi)
	return mi

func _esfera_tropa(nome: String, raio: float, pos: Vector3, mat: Material, escala: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome if _visual.get_node_or_null(nome) == null else nome + str(_visual.get_child_count())
	var esf := SphereMesh.new()
	esf.radius = raio
	esf.height = raio * 2.0
	esf.radial_segments = 16
	esf.rings = 8
	mi.mesh = esf
	mi.position = pos
	mi.scale = escala
	mi.material_override = mat
	_visual.add_child(mi)
	return mi

## Detalhes por categoria (v13). A cor do time continua dominante:
## capacete/placas/faixas usam `mat`, então azul x vermelho se lê
## de longe mesmo com skin equipada.
func _adicionar_detalhes(mat: Material, mat_escuro: Material, cor: Color) -> void:
	var mat_luz := _mat_tropa(Color(1.0, 0.86, 0.42), 1.8)
	var mat_vidro := _mat_tropa(Color(0.35, 0.85, 1.0), 0.8, 0.62)
	var infantaria := tipo in ["soldado", "atirador", "fogueteiro", "engenheiro", "lanca_misseis", "lanca_chamas", "medico", "lanca_granadas", "atirador_elite"]
	var veiculo := tipo in ["tanque", "cerco", "tanque_pesado", "antiaerea", "artilharia", "muralha_movel"]
	if infantaria:
		# Capacete do time, visor, ombreiras, mochila, pernas e botas.
		_esfera_tropa("Capacete", 0.34, Vector3(0, 1.92, 0), mat, Vector3(1.0, 0.72, 1.0))
		_adicionar_caixa(Vector3(0.42, 0.11, 0.06), Vector3(0, 1.78, -0.25), mat_vidro, "VisorSoldado")
		for lado in [-1.0, 1.0]:
			var braco := Node3D.new()
			braco.name = "PivoBracoTropaV14_%d" % _bracos.size()
			braco.position = Vector3(lado * 0.48, 1.42, 0)
			_visual.add_child(braco)
			_bracos.append(braco)
			var ombreira := MeshInstance3D.new()
			ombreira.name = "OmbreiraSoldado"
			var esf_omb := SphereMesh.new()
			esf_omb.radius = 0.24
			esf_omb.height = 0.48
			ombreira.mesh = esf_omb
			ombreira.scale = Vector3(1.0, 0.75, 1.0)
			ombreira.material_override = mat
			braco.add_child(ombreira)
			_adicionar_caixa(Vector3(0.22, 0.64, 0.26), Vector3(0, -0.38, 0), mat, "BracoSoldado", Vector3.ZERO, braco)
			var perna := Node3D.new()
			perna.name = "PivoPernaTropaV14_%d" % _pernas.size()
			perna.position = Vector3(lado * 0.22, 0.67, 0)
			_visual.add_child(perna)
			_pernas.append(perna)
			_adicionar_caixa(Vector3(0.28, 0.62, 0.34), Vector3(0, -0.31, 0), mat_escuro, "PernaSoldado", Vector3.ZERO, perna)
			_adicionar_caixa(Vector3(0.34, 0.16, 0.58), Vector3(0, -0.59, -0.10), mat_escuro, "BotaSoldado", Vector3.ZERO, perna)
		_adicionar_caixa(Vector3(0.58, 0.72, 0.28), Vector3(0, 1.08, 0.42), mat, "MochilaSoldado")
		_adicionar_caixa(Vector3(0.84, 0.16, 0.06), Vector3(0, 1.28, -0.29), mat_luz, "FaixaTime")
	elif tipo == "robo_assalto":
		# Braços/pernas grandes em pivôs (v15): passo pesado, punhos
		# de demolição e garras — o ataque é corpo a corpo.
		for lado in [-1.0, 1.0]:
			var braco_robo := Node3D.new()
			braco_robo.name = "PivoBracoRoboV15_%d" % _bracos.size()
			braco_robo.position = Vector3(lado * 0.78, 1.72, 0)
			_visual.add_child(braco_robo)
			_bracos.append(braco_robo)
			var ombreira_robo := MeshInstance3D.new()
			ombreira_robo.name = "OmbreiraRoboAssaltoV15"
			var esf_omb_robo := SphereMesh.new()
			esf_omb_robo.radius = 0.42
			esf_omb_robo.height = 0.84
			ombreira_robo.mesh = esf_omb_robo
			ombreira_robo.scale = Vector3(1.0, 0.82, 1.0)
			ombreira_robo.material_override = mat
			braco_robo.add_child(ombreira_robo)
			_adicionar_caixa(Vector3(0.36, 0.88, 0.40), Vector3(0, -0.58, 0), mat_escuro, "BracoRoboAssaltoV15", Vector3.ZERO, braco_robo)
			_adicionar_caixa(Vector3(0.52, 0.48, 0.55), Vector3(0, -1.16, -0.05), mat, "PunhoRoboAssaltoV15", Vector3.ZERO, braco_robo)
			for garra in range(3):
				_cilindro_tropa("GarraRoboAssaltoV15", 0.015, 0.055, 0.42, Vector3(lado * 0.78 - 0.16 + 0.16 * float(garra), 0.48, -0.42), mat_escuro, Vector3(PI * 0.5, 0, 0))
			var perna_robo := Node3D.new()
			perna_robo.name = "PivoPernaRoboV15_%d" % _pernas.size()
			perna_robo.position = Vector3(lado * 0.34, 0.72, 0)
			_visual.add_child(perna_robo)
			_pernas.append(perna_robo)
			_adicionar_caixa(Vector3(0.42, 0.72, 0.48), Vector3(0, -0.34, 0), mat_escuro, "PernaRoboAssaltoV15", Vector3.ZERO, perna_robo)
			_adicionar_caixa(Vector3(0.54, 0.20, 0.78), Vector3(0, -0.66, -0.10), mat, "PeRoboAssaltoV15", Vector3.ZERO, perna_robo)
		_adicionar_caixa(Vector3(0.72, 0.82, 0.34), Vector3(0, 1.34, 0.52), mat_escuro, "MochilaRoboAssaltoV15")
		for lado in [-0.24, 0.24]:
			_cilindro_tropa("PropulsorRoboAssaltoV15", 0.13, 0.19, 0.62, Vector3(lado, 1.72, 0.58), mat_luz)
		_adicionar_caixa(Vector3(1.20, 0.16, 0.07), Vector3(0, 1.02, -0.39), mat_luz, "FaixaTimeRoboAssaltoV15")
	elif veiculo:
		# Esteiras com rodas, placas laterais, faróis, antena e escape.
		var largura := 1.05
		var comprimento := 2.45
		if tipo == "tanque_pesado":
			largura = 1.28
			comprimento = 3.05
		elif tipo == "cerco":
			largura = 1.08
			comprimento = 2.75
		elif tipo == "artilharia":
			largura = 0.82
			comprimento = 1.85
		elif tipo == "muralha_movel":
			largura = 1.32
			comprimento = 2.9
		for lado in [-1.0, 1.0]:
			_adicionar_caixa(Vector3(0.42, 0.62, comprimento), Vector3(lado * largura, 0.38, 0), mat_escuro, "Esteira")
			for i in range(4):
				var z := -comprimento * 0.36 + comprimento * 0.24 * float(i)
				_cilindro_tropa("RodaEsteira", 0.27, 0.27, 0.46, Vector3(lado * largura, 0.38, z), mat, Vector3(0, 0, PI * 0.5))
			_adicionar_caixa(Vector3(0.16, 0.55, comprimento * 0.72), Vector3(lado * (largura + 0.08), 0.86, 0), mat, "PlacaBlindagem", Vector3(0, 0, lado * 0.10))
			_esfera_tropa("FarolVeiculo", 0.16, Vector3(lado * largura * 0.62, 0.82, -comprimento * 0.52), mat_luz)
		_adicionar_caixa(Vector3(largura * 1.55, 0.14, 0.22), Vector3(0, 1.02, -comprimento * 0.42), mat_luz, "FaixaTimeVeiculo")
		_cilindro_tropa("AntenaVeiculo", 0.025, 0.045, 1.15, Vector3(largura * 0.72, 1.65, comprimento * 0.34), mat_escuro, Vector3(0.18, 0, -0.16))
		_esfera_tropa("LuzAntenaVeiculo", 0.10, Vector3(largura * 0.82, 2.24, comprimento * 0.44), mat_luz)
		_cilindro_tropa("EscapeVeiculo", 0.13, 0.17, 0.65, Vector3(-largura * 0.62, 0.92, comprimento * 0.52), mat_escuro, Vector3(PI * 0.5, 0, 0))
	elif tipo == "drone":
		# Braços, pás girando de verdade, olho luminoso e perninhas.
		for px in [-0.8, 0.8]:
			for pz in [-0.8, 0.8]:
				_adicionar_caixa(Vector3(0.85, 0.10, 0.14), Vector3(px * 0.55, 1.42, pz * 0.55), mat_escuro, "BracoDrone", Vector3(0, atan2(px, pz) + PI * 0.5, 0))
				var rotor := Node3D.new()
				rotor.name = "RotorDrone" + str(_rotores.size())
				rotor.position = Vector3(px, 1.68, pz)
				_visual.add_child(rotor)
				for eixo in [0.0, PI * 0.5]:
					var pa := MeshInstance3D.new()
					pa.name = "PaRotor"
					var caixa_pa := BoxMesh.new()
					caixa_pa.size = Vector3(1.05, 0.045, 0.16)
					pa.mesh = caixa_pa
					pa.rotation.y = eixo
					pa.material_override = mat_escuro
					rotor.add_child(pa)
				_rotores.append(rotor)
		_esfera_tropa("OlhoDrone", 0.20, Vector3(0, 1.22, -0.62), _mat_tropa(cor, 1.9), Vector3(1.0, 1.0, 0.55))
		for lado in [-0.35, 0.35]:
			_cilindro_tropa("PernaDrone", 0.035, 0.05, 0.55, Vector3(lado, 0.72, 0.25), mat_escuro, Vector3(0.25, 0, lado))
	elif tipo == "bombardeiro":
		# Cockpit, leme, bombas, luzes e duas hélices girando.
		_esfera_tropa("CockpitBombardeiro", 0.46, Vector3(0, 1.72, -0.82), mat_vidro, Vector3(0.9, 0.62, 1.35))
		_adicionar_caixa(Vector3(0.14, 0.85, 0.85), Vector3(0, 1.95, 1.18), mat, "LemeBombardeiro", Vector3(-0.16, 0, 0))
		_adicionar_caixa(Vector3(1.75, 0.13, 0.62), Vector3(0, 1.62, 1.28), mat, "EstabilizadorBombardeiro")
		for lado in [-1.1, 1.1]:
			_cilindro_tropa("MotorBombardeiro", 0.30, 0.38, 1.05, Vector3(lado, 1.38, 0.05), mat_escuro, Vector3(PI * 0.5, 0, 0))
			var helice := Node3D.new()
			helice.name = "HeliceBombardeiro" + str(_rotores.size())
			helice.position = Vector3(lado, 1.38, -0.55)
			_visual.add_child(helice)
			for eixo in [0.0, PI * 0.5]:
				var pa := MeshInstance3D.new()
				pa.name = "PaHelice"
				var caixa_pa := BoxMesh.new()
				caixa_pa.size = Vector3(0.16, 1.45, 0.05)
				pa.mesh = caixa_pa
				pa.rotation.z = eixo
				pa.material_override = mat_escuro
				helice.add_child(pa)
			_rotores.append(helice)
			_esfera_tropa("Bomba", 0.24, Vector3(lado * 0.45, 0.58, -0.15), mat_escuro, Vector3(0.85, 0.85, 1.55))
		_esfera_tropa("LuzAsaEsquerda", 0.14, Vector3(-2.35, 1.58, 0.2), _mat_tropa(Color(1, 0.15, 0.12), 2.2))
		_esfera_tropa("LuzAsaDireita", 0.14, Vector3(2.35, 1.58, 0.2), _mat_tropa(Color(0.15, 1, 0.35), 2.2))
	elif tipo == "caca":
		# Nariz, vidro, pontas de asa, chama do jato, luzes e turbina.
		_cilindro_tropa("NarizCaca", 0.04, 0.25, 0.95, Vector3(0, 1.3, -1.72), mat, Vector3(-PI * 0.5, 0, 0))
		_esfera_tropa("CockpitCaca", 0.34, Vector3(0, 1.62, -0.62), mat_vidro, Vector3(0.9, 0.58, 1.55))
		for lado in [-1.0, 1.0]:
			_adicionar_caixa(Vector3(0.62, 0.11, 0.78), Vector3(lado * 1.48, 1.48, 0.58), mat, "PontaAsaCaca", Vector3(0, 0, -lado * 0.32))
			_cilindro_tropa("CanhaoCaca", 0.055, 0.08, 0.95, Vector3(lado * 0.42, 1.18, -0.95), mat_escuro, Vector3(PI * 0.5, 0, 0))
		_esfera_tropa("LuzAsaEsquerda", 0.13, Vector3(-1.78, 1.62, 0.58), _mat_tropa(Color(1, 0.15, 0.12), 2.2))
		_esfera_tropa("LuzAsaDireita", 0.13, Vector3(1.78, 1.62, 0.58), _mat_tropa(Color(0.15, 1, 0.35), 2.2))
		var chama := _cilindro_tropa("ChamaJatoCaca", 0.24, 0.04, 0.95, Vector3(0, 1.3, 1.72), _mat_tropa(Color(0.35, 0.8, 1.0), 2.3, 0.72), Vector3(PI * 0.5, 0, 0))
		chama.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var turbina := Node3D.new()
		turbina.name = "TurbinaCaca"
		turbina.position = Vector3(0, 1.3, 1.34)
		_visual.add_child(turbina)
		for i in range(3):
			var pa := MeshInstance3D.new()
			pa.name = "PaTurbina"
			var caixa_pa := BoxMesh.new()
			caixa_pa.size = Vector3(0.10, 0.62, 0.04)
			pa.mesh = caixa_pa
			pa.rotation.z = float(i) * PI / 3.0
			pa.material_override = mat_escuro
			turbina.add_child(pa)
		_rotores.append(turbina)

## Farol noturno da tropa (v14): cone translúcido em todas e luz
## real só nos veículos/voadores, para não pesar com muitas tropas.
func _criar_farol() -> void:
	_mat_cone_farol = _mat_tropa(Color(1.0, 0.88, 0.55), 1.5, 0.0)
	_mat_cone_farol.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var infantaria := tipo in ["soldado", "atirador", "fogueteiro", "engenheiro", "lanca_misseis", "lanca_chamas", "medico", "lanca_granadas", "robo_assalto", "atirador_elite"]
	var pos_cone := Vector3(0, 0.95, -2.35)
	var raio_cone := 0.78
	var comprimento := 3.2
	if infantaria:
		pos_cone = Vector3(0, 1.05, -1.65)
		raio_cone = 0.50
		comprimento = 2.3
	elif _voa:
		pos_cone = Vector3(0, 1.05, -2.75)
		raio_cone = 0.88
		comprimento = 3.8
	var cone := _cilindro_tropa("ConeFarolTropaV14", raio_cone, 0.10, comprimento, pos_cone, _mat_cone_farol, Vector3(-PI * 0.5, 0, 0))
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not infantaria:
		_luz_farol = SpotLight3D.new()
		_luz_farol.name = "FarolTropaV14"
		_luz_farol.position = Vector3(0, 1.05, -1.25)
		_luz_farol.rotation_degrees = Vector3(-12, 0, 0)
		_luz_farol.light_color = Color(1.0, 0.88, 0.58)
		_luz_farol.light_energy = 0.0
		_luz_farol.spot_range = 17.0
		_luz_farol.spot_angle = 28.0
		_luz_farol.shadow_enabled = false
		_visual.add_child(_luz_farol)
	definir_noite(_fator_noite)

func definir_noite(fator: float, _emergencia: float = 0.0) -> void:
	_fator_noite = clampf(fator, 0.0, 1.0)
	if _mat_cone_farol != null:
		_mat_cone_farol.albedo_color.a = _fator_noite * 0.15
		_mat_cone_farol.emission_energy_multiplier = 0.4 + _fator_noite * 1.8
	if _luz_farol != null:
		_luz_farol.light_energy = _fator_noite * 1.65

func _atualizar_visual(delta: float) -> void:
	_tempo_visual += delta
	var velocidade_rotor := 28.0 if tipo == "drone" else 20.0
	for rotor in _rotores:
		if not is_instance_valid(rotor):
			continue
		if tipo == "drone":
			rotor.rotation.y += delta * velocidade_rotor
		else:
			rotor.rotation.z += delta * velocidade_rotor
	if _fumaca_hp != null and is_instance_valid(_fumaca_hp):
		_fumaca_hp.emitting = hp_max > 0.0 and hp / hp_max <= 0.32
	_recuo_visual = move_toward(_recuo_visual, 0.0, delta * 1.6)
	if _visual != null:
		var velocidade_xz := Vector2(velocity.x, velocity.z).length()
		var velocidade_max := maxf(1.0, float(def.get("velocidade", 5.0)))
		var amplitude := clampf(velocidade_xz / velocidade_max, 0.0, 1.0)
		var infantaria := tipo in ["soldado", "atirador", "fogueteiro", "engenheiro", "lanca_misseis", "lanca_chamas", "medico", "lanca_granadas", "robo_assalto", "atirador_elite"]
		var veiculo := tipo in ["tanque", "cerco", "tanque_pesado", "antiaerea", "artilharia", "muralha_movel"]
		if infantaria:
			if velocidade_xz > 0.25:
				_fase_passo += delta * (5.0 + velocidade_xz * 0.85)
			for i in range(_pernas.size()):
				_pernas[i].rotation.x = sin(_fase_passo) * 0.62 * amplitude * (1.0 if i == 0 else -1.0)
			for i in range(_bracos.size()):
				_bracos[i].rotation.x = sin(_fase_passo) * 0.46 * amplitude * (-1.0 if i == 0 else 1.0)
			_visual.position.y = absf(sin(_fase_passo)) * 0.055 * amplitude
			_visual.rotation.x = -0.06 * amplitude
			_visual.rotation.z = sin(_fase_passo) * 0.035 * amplitude
		elif veiculo:
			_fase_passo += delta * (2.0 + velocidade_xz * 0.45)
			_visual.position.y = absf(sin(_fase_passo * 1.7)) * 0.025 * amplitude
			_visual.rotation.x = sin(_fase_passo * 1.35) * 0.018 * amplitude
			_visual.rotation.z = cos(_fase_passo * 1.15) * 0.022 * amplitude
			if _torre_veiculo != null:
				# Balanço leve da torre ao marchar (não muda a mira real).
				_torre_veiculo.rotation.y = sin(_fase_passo * 0.72) * 0.10 * amplitude
				_torre_veiculo.rotation.x = sin(_fase_passo * 1.45) * 0.035 * amplitude
				_torre_veiculo.rotation.z = cos(_fase_passo * 1.2) * 0.028 * amplitude
		else:
			# Voadores: balanço de voo além do rotor/hélice/turbina.
			_visual.position.y = sin(_tempo_visual * 2.35 + float(get_instance_id() % 7)) * 0.11
			_visual.rotation.x = -0.10 * amplitude + sin(_tempo_visual * 1.8) * 0.025
			_visual.rotation.z = sin(_tempo_visual * 1.55 + float(get_instance_id() % 5)) * (0.045 + amplitude * 0.055)
		_visual.position.z = _recuo_visual
	if _cano_visual != null and is_instance_valid(_cano_visual):
		_cano_visual.position = _pos_cano + Vector3(0, 0, _recuo_visual * 0.8)

func _physics_process(delta: float) -> void:
	if _morto:
		return
	if congelado_tempo > 0.0:
		congelado_tempo = maxf(0.0, congelado_tempo - delta)
		velocity = Vector3.ZERO
		move_and_slide()
		_fixar_altura()
		if congelado_tempo <= 0.0:
			var bloco := get_node_or_null("BlocoGeloV16")
			if bloco != null:
				bloco.queue_free()
		return
	cooldown_ataque = maxf(0.0, cooldown_ataque - delta)
	_quadro_visual += 1
	if Jogo.qualidade > 0 or _quadro_visual % 2 == 0:
		_atualizar_visual(delta * (2.0 if Jogo.qualidade <= 0 else 1.0))
	_tempo_busca -= delta
	_tempo_caminho -= delta
	_tempo_cura -= delta
	if alvo != null and (not is_instance_valid(alvo) or (alvo.has_method("esta_morto") and alvo.esta_morto())):
		alvo = null
	if _tempo_busca <= 0.0:
		_tempo_busca = 0.4
		_escolher_alvo()
	# Engenheiro e Médico (v11): curam aliados próximos em vez de
	# atacar (Engenheiro 4 HP/s, Médico 8 HP/s — valor em def["cura"]).
	if tipo == "engenheiro" or tipo == "medico":
		_curar_aliados()
	# Atacar se o alvo estiver ao alcance.
	if alvo != null and int(alvo.get("dono")) == dono:
		alvo = null # Virou aliado (ex.: base capturada); volta a marchar.
	if alvo != null:
		var alcance_total := float(def["alcance"]) + (Base.RAIO if alvo is Base else 0.0)
		var dist_alvo := global_position.distance_to(alvo.global_position)
		if dist_alvo <= alcance_total:
			_olhar_para(alvo.global_position, delta)
			if cooldown_ataque <= 0.0:
				_atacar()
			# v19: tropa de tiro longo recua se o inimigo colar —
			# mantém a distância onde ela é forte.
			if float(def["alcance"]) >= 8.0 and not (alvo is Base) and dist_alvo < float(def["alcance"]) * 0.38:
				var fuga := global_position - alvo.global_position
				fuga.y = 0.0
				velocity = fuga.normalized() * float(def["velocidade"]) * 0.65 if fuga.length() > 0.1 else Vector3.ZERO
			else:
				velocity = Vector3.ZERO
			move_and_slide()
			_fixar_altura()
			return
		# v19: alvo visível fora de alcance (e não é base): persegue
		# em vez de ignorar e marchar para a base.
		if not (alvo is Base) and dist_alvo <= float(def["visao"]) + 2.0:
			var dir_alvo := alvo.global_position - global_position
			dir_alvo.y = 0.0
			velocity = dir_alvo.normalized() * float(def["velocidade"]) if dir_alvo.length() > 0.1 else Vector3.ZERO
			_olhar_para(alvo.global_position, delta)
			move_and_slide()
			_fixar_altura()
			return
	# Sem alvo ao alcance: marchar até o objetivo.
	_tempo_objetivo -= delta
	if objetivo == null or not is_instance_valid(objetivo) or (objetivo.has_method("esta_morto") and objetivo.esta_morto()) or ((tipo == "medico" or tipo == "engenheiro") and _tempo_objetivo <= 0.0):
		_tempo_objetivo = 2.0
		objetivo = _pedir_objetivo()
	if objetivo == null:
		velocity = Vector3.ZERO
		move_and_slide()
		_fixar_altura()
		return
	# Chegou na base neutra sem guardas: fica parado (presença p/ captura).
	if objetivo is Base and (objetivo as Base).dono == 2 and (objetivo as Base).guardas_vivos == 0:
		if global_position.distance_to(objetivo.global_position) <= Base.RAIO + 2.0:
			velocity = Vector3.ZERO
			move_and_slide()
			_fixar_altura()
			return
	if _tempo_caminho <= 0.0:
		_tempo_caminho = 1.0
		# v19: faixa de formação própria (desvio em Z) — o grupo
		# avança espalhado, não numa fila única empilhada.
		_agente.target_position = objetivo.global_position + Vector3(0, 0, _desvio_formacao)
	# Separação (v19): empurrão suave para longe de aliados colados,
	# recalculado 4x/s (não a cada quadro).
	_tempo_separacao -= delta
	if _tempo_separacao <= 0.0:
		_tempo_separacao = 0.25
		_separacao = Vector3.ZERO
		var pai_sep := get_parent()
		if pai_sep != null and "tropas" in pai_sep:
			for outra in pai_sep.tropas:
				if outra == self or not is_instance_valid(outra) or outra.dono != dono:
					continue
				var afastar: Vector3 = global_position - outra.global_position
				afastar.y = 0.0
				var d_sep: float = afastar.length()
				if d_sep > 0.05 and d_sep < 2.3:
					_separacao += afastar.normalized() * (2.3 - d_sep)
	var proximo: Vector3 = _agente.get_next_path_position()
	var dir := proximo - global_position
	dir.y = 0.0
	if dir.length() > 0.3:
		dir = (dir.normalized() + _separacao * 0.55).normalized()
		velocity = dir * float(def["velocidade"])
		_olhar_para(global_position + dir, delta)
	else:
		velocity = _separacao * float(def["velocidade"]) * 0.4
	move_and_slide()
	_fixar_altura()
	Efeitos.atualizar_barra_hp(_barra, hp / hp_max)

func _fixar_altura() -> void:
	# Drone: voa 3 m acima do terreno; as outras andam no chão.
	global_position.y = Terreno.altura(global_position.x, global_position.z) + (3.0 if _voa else 0.0)

func _olhar_para(ponto: Vector3, delta: float) -> void:
	var dir := ponto - global_position
	dir.y = 0.0
	if dir.length() < 0.1:
		return
	# v22 (correção): o modelo da tropa tem a frente para -Z
	# (mochila em z=+0,42, faróis/nariz em z negativo), então o
	# yaw certo é atan2(-x, -z) — atan2(x, z) fazia andar de costas.
	var alvo_yaw := atan2(-dir.x, -dir.z)
	_visual.rotation.y = lerp_angle(_visual.rotation.y, alvo_yaw, minf(1.0, delta * 8.0))

func _escolher_alvo() -> void:
	# Médico/Muralha não atacam (dano 0): só curam/absorvem e marcham.
	if float(def.get("dano", 0)) <= 0.0:
		alvo = null
		return
	# v19: alvo pontuado — perto pesa, mas suporte/artilharia e
	# quem está quase morto valem o desvio; a Muralha Móvel continua
	# provocando (valor alto), sem arrastar a tropa pelo mapa todo.
	var melhor: Node3D = null
	var melhor_pontos := 1e9
	for inimigo in _inimigos_perto:
		if inimigo == null or not is_instance_valid(inimigo):
			continue
		if inimigo.has_method("esta_morto") and inimigo.esta_morto():
			continue
		if int(inimigo.get("dono")) == dono:
			continue
		if inimigo is Base and (inimigo as Base).dono == 2:
			continue
		if bool(def.get("antiaerea", false)):
			var voador := false
			if inimigo is Nave:
				voador = not (inimigo as Nave).e_mech()
			elif inimigo is Tropa:
				voador = (inimigo as Tropa).voa()
			if not voador:
				continue
		var d := global_position.distance_to(inimigo.global_position)
		var pontos := d
		if inimigo is Tropa:
			match (inimigo as Tropa).tipo:
				"muralha_movel":
					pontos -= 14.0
				"medico":
					pontos -= 10.0
				"engenheiro", "artilharia", "cerco", "lanca_misseis", "bombardeiro":
					pontos -= 7.0
				"atirador", "atirador_elite", "fogueteiro", "lanca_granadas":
					pontos -= 4.0
		if "hp" in inimigo and "hp_max" in inimigo and float(inimigo.get("hp_max")) > 0.0:
			pontos -= (1.0 - clampf(float(inimigo.get("hp")) / float(inimigo.get("hp_max")), 0.0, 1.0)) * 6.0
		if pontos < melhor_pontos:
			melhor_pontos = pontos
			melhor = inimigo
	alvo = melhor

func _pedir_objetivo() -> Node3D:
	var pai := get_parent()
	# v19: Médico/Engenheiro acompanham o aliado mais ferido por
	# perto, em vez de marchar sozinhos para a base inimiga.
	if (tipo == "medico" or tipo == "engenheiro") and pai != null and "tropas" in pai:
		var melhor_aliado: Node3D = null
		var pior_fracao := 0.85
		for aliada in pai.tropas:
			if aliada == self or not is_instance_valid(aliada) or aliada.dono != dono or aliada.esta_morto():
				continue
			if global_position.distance_to(aliada.global_position) > 20.0:
				continue
			var fracao: float = aliada.hp / maxf(1.0, aliada.hp_max)
			if fracao < pior_fracao:
				pior_fracao = fracao
				melhor_aliado = aliada
		if melhor_aliado != null:
			return melhor_aliado
	if pai != null and pai.has_method("objetivo_para"):
		return pai.objetivo_para(dono, global_position)
	return null

func _atacar() -> void:
	# Intervalo de ataque próprio da tropa (v9): o Lança-chamas
	# ataca a cada 0,5 s; as outras usam o padrão de 0,9 s.
	cooldown_ataque = float(def.get("intervalo_ataque", INTERVALO_ATAQUE))
	if alvo == null:
		return
	# Caça (v7): +50% de dano contra naves no ar.
	var mult := 1.0
	if tipo == "caca" and alvo is Nave:
		mult = 1.5
	# Clarão + recuo visual (v13); dano/intervalo iguais.
	var frente := -_visual.global_transform.basis.z
	if tipo == "robo_assalto":
		# Golpe corpo a corpo (v15): impacto no alvo, sem clarão.
		Efeitos.impacto(get_parent(), alvo.global_position + Vector3(0, 1.1, 0), Color(1.0, 0.72, 0.25))
		_recuo_visual = 0.24
	else:
		var cor_clarao := Color(1.0, 0.48, 0.10) if tipo == "lanca_chamas" else Color(1.0, 0.78, 0.28)
		Efeitos.clarao_cano(get_parent(), global_position + frente * 1.55 + Vector3(0, 1.35, 0), cor_clarao, 1.15 if tipo in ["tanque", "cerco", "tanque_pesado", "antiaerea", "artilharia", "muralha_movel"] else 0.8)
		_recuo_visual = 0.24 if tipo in ["tanque", "tanque_pesado", "cerco", "artilharia"] else 0.16 # v22: recuo do canhão pesado.
	if float(def["alcance"]) <= 4.0:
		if alvo.has_method("sofrer_dano"):
			alvo.sofrer_dano(float(def["dano"]) * dano_mult * mult, self)
		# Sons próprios (v16): golpe do robô e tiro pesado do tanque.
		if tipo == "robo_assalto":
			Sons.tocar("golpe_robo")
		elif tipo in ["tanque", "tanque_pesado"]:
			Sons.tocar("tiro_pesado")
		else:
			Sons.tocar("tiro")
	else:
		var p := Projetil.new()
		p.alvo = alvo
		p.dano = float(def["dano"]) * dano_mult * mult
		p.raio_area = float(def.get("area", 0.0))
		if tipo == "atirador_elite":
			# Tiro certeiro (v17): projétil fino e muito rápido.
			p.cor = Color(0.55, 0.95, 1.0)
			p.raio = 0.16
			p.velocidade = 46.0
		elif tipo == "lanca_granadas":
			# Granada visível (v15): maior, verde-laranja e mais lenta.
			p.cor = Color(0.55, 0.95, 0.30)
			p.raio = 0.34
			p.velocidade = 22.0
			p.som_impacto = "granada"
		p.fonte = self
		get_parent().add_child(p)
		p.global_position = global_position + Vector3(0, 1.4, 0)
		Sons.tocar("tiro_elite" if tipo == "atirador_elite" else ("tiro_pesado" if tipo in ["tanque", "tanque_pesado", "cerco", "artilharia"] else "tiro"))

## Engenheiro/Médico: cura aliados (tropas e naves) num raio
## (def["cura_raio"], padrão 6 m).
func _curar_aliados() -> void:
	if _tempo_cura > 0.0:
		return
	_tempo_cura = 0.5
	var cura: float = float(def.get("cura", 0.0)) * 0.5
	if cura <= 0.0:
		return
	var raio_cura := float(def.get("cura_raio", 6.0))
	var pai := get_parent()
	if pai == null:
		return
	var efeito_feito := false
	# v19: itera as listas da batalha direto (sem montar array novo).
	var candidatos: Array = []
	if "tropas" in pai:
		candidatos.append_array(pai.tropas)
	if "naves" in pai:
		candidatos.append_array(pai.naves)
	for u in candidatos:
		if u == null or not is_instance_valid(u) or u == self:
			continue
		if int(u.get("dono")) != dono:
			continue
		if u.has_method("esta_morto") and u.esta_morto():
			continue
		if (u as Node3D).global_position.distance_to(global_position) > raio_cura:
			continue
		if "hp" in u and "hp_max" in u and float(u.get("hp")) < float(u.get("hp_max")):
			u.set("hp", minf(float(u.get("hp_max")), float(u.get("hp")) + cura))
			if not efeito_feito:
				efeito_feito = true
				# Faísca verde no aliado curado (a barra de HP já mostra a cura).
				Efeitos.explosao(get_parent(), (u as Node3D).global_position + Vector3(0, 1.5, 0), Color(0.2, 0.9, 0.35))
				if tipo == "medico":
					Sons.tocar("cura")

## Dano recebido. "silencioso" (veneno do Leviatã, v11): sem número
## de dano nem faísca a cada tick — só a barra de HP mostra.
func sofrer_dano(qtd: float, fonte: Node3D = null, silencioso: bool = false) -> void:
	if _morto:
		return
	# Unidades voadoras (v7): 20% de chance de desviar de tiros de
	# tropas terrestres. Naves, torretas e a Antiaérea (v11, feita
	# para acertar voadores) acertam sempre.
	if _voa and fonte != null and is_instance_valid(fonte) and fonte is Tropa and not (fonte as Tropa)._voa and (fonte as Tropa).tipo != "antiaerea":
		if randf() < 0.2:
			var pai0 := get_parent()
			if pai0 != null and is_instance_valid(pai0):
				Efeitos.impacto(pai0, global_position + Vector3(0, 1, 0), Color(0.7, 0.9, 1.0))
			return
	hp -= qtd
	if tipo == "muralha_movel" and not silencioso and qtd >= 4.0:
		Sons.tocar("blindagem")
	Jogo.registrar_dano(fonte, qtd)
	Efeitos.atualizar_barra_hp(_barra, hp / hp_max)
	# Feedback de acerto (v5): número de dano + faísca no impacto.
	var pai := get_parent()
	if not silencioso and pai != null and is_instance_valid(pai):
		var cor_num := Color(1.0, 0.85, 0.3) if dono == 1 else (Color(1.0, 0.45, 0.35) if dono == 0 else Color.WHITE)
		Efeitos.numero_dano(pai, global_position + Vector3(0, 2, 0), qtd, cor_num)
		Efeitos.impacto(pai, global_position + Vector3(0, 1, 0), Dados.CORES_DONO[dono], clampf(0.75 + qtd * 0.03, 0.75, 1.9))
	if hp <= 0.0:
		_morto = true
		# Missões da História (v12): o Cap. 2 conta as tropas
		# inimigas destruídas na partida.
		if dono == 1:
			Jogo.tropas_inimigas_derrotadas += 1
		var pesada := tipo in ["tanque", "cerco", "tanque_pesado", "antiaerea", "bombardeiro", "caca", "robo_assalto", "muralha_movel"]
		Efeitos.explosao(get_parent(), global_position + Vector3(0, 1, 0), Dados.CORES_DONO[dono], 1.25 if pesada else 0.92)
		Sons.tocar("explosao_grande" if pesada else "explosao") # v22: peso do estrondo.
		morreu.emit(self)
		queue_free()
