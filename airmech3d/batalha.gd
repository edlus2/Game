class_name Batalha
extends Node3D
## Batalha 3D do AirMech 3D (v1): terreno com relevo, bases, naves,
## tropas, guardas neutros, IA inimiga, captura, vitória/derrota e pausa.
## O nó roda com process_mode ALWAYS para o Esc funcionar pausado;
## a lógica só avança quando Jogo.estado == JOGANDO e não pausado.

var pronto := false
var bases: Array[Base] = []
var tropas: Array[Tropa] = []
var naves: Array[Nave] = []
var guardas: Array[Guarda] = []
var nave_jogador: Nave = null
var nave_inimiga: Nave = null
var camera: Camera3D
var luz: DirectionalLight3D
var hud: Hud

var _regiao: NavigationRegion3D
var _tempo_ia := 0.0
var _intervalo_ia := 7.0
var _idx_ia := 0
var _pausado := false
var _fim_agendado := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var def_mapa: Dictionary = Dados.MAPAS.get(Jogo.mapa_id, Dados.MAPAS["mapa1"])
	Terreno.definir_tema(String(def_mapa["tema"]))
	var neutras: Array = def_mapa["neutras"]
	Terreno.definir_bases([Terreno.POS_BASE_JOGADOR, Terreno.POS_BASE_INIMIGO, neutras[0], neutras[1]])
	add_child(Efeitos.criar_ambiente(String(def_mapa["tema"])))
	luz = Efeitos.criar_luz()
	luz.shadow_enabled = Jogo.qualidade > 0
	add_child(luz)
	Jogo.qualidade_mudou.connect(func(nivel: int) -> void: luz.shadow_enabled = nivel > 0)
	camera = Camera3D.new()
	camera.fov = 50.0
	camera.current = true
	add_child(camera)
	_construir_terreno()
	hud = Hud.new()
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(hud)
	hud.setup(self)
	await get_tree().process_frame
	_regiao.bake_navigation_mesh()
	_criar_bases()
	_criar_naves()
	Jogo.registrar_bases(1, 1)
	var def_mapa2: Dictionary = Dados.MAPAS.get(Jogo.mapa_id, Dados.MAPAS["mapa1"])
	_intervalo_ia = float(def_mapa2["intervalo_ia"]) if Jogo.modo == "campanha" else 6.0
	pronto = true

func _construir_terreno() -> void:
	_regiao = NavigationRegion3D.new()
	_regiao.name = "RegiaoNavegacao"
	var nav_mesh := NavigationMesh.new()
	nav_mesh.cell_size = 0.5
	nav_mesh.cell_height = 0.3
	nav_mesh.agent_radius = 1.0
	nav_mesh.agent_height = 2.0
	nav_mesh.agent_max_climb = 1.0
	nav_mesh.agent_max_slope = 45.0
	nav_mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	nav_mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_MESH_INSTANCES
	_regiao.navigation_mesh = nav_mesh
	add_child(_regiao)
	var t := Terreno.construir()
	_regiao.add_child(t["malha"])
	add_child(t["corpo"])
	add_child(t["chao"])
	add_child(Terreno.decoracoes())

func _criar_bases() -> void:
	var def_mapa: Dictionary = Dados.MAPAS.get(Jogo.mapa_id, Dados.MAPAS["mapa1"])
	var neutras: Array = def_mapa["neutras"]
	_adicionar_base(0, true, Terreno.POS_BASE_JOGADOR)
	_adicionar_base(1, true, Terreno.POS_BASE_INIMIGO)
	_adicionar_base(2, false, neutras[0])
	_adicionar_base(2, false, neutras[1])
	for b in bases:
		if b.e_principal:
			continue
		for i in range(2):
			var ang := TAU * float(i) / 2.0
			var g := Guarda.new()
			g.base = b
			g.tree_exited.connect(func() -> void: b.guardas_vivos = maxi(0, b.guardas_vivos - 1))
			add_child(g)
			var pos := b.global_position + Vector3(cos(ang) * 6.0, 0, sin(ang) * 6.0)
			pos.y = Terreno.altura(pos.x, pos.z)
			g.global_position = pos
			b.guardas_vivos += 1
			guardas.append(g)

func _adicionar_base(dono: int, principal: bool, pos2: Vector2) -> Base:
	var b := Base.new()
	var pos := Vector3(pos2.x, Terreno.altura(pos2.x, pos2.y), pos2.y)
	add_child(b)
	b.configurar(dono, principal, pos)
	b.destruida.connect(_ao_base_destruida)
	b.capturada.connect(_ao_base_capturada)
	bases.append(b)
	return b

func _criar_naves() -> void:
	nave_jogador = Nave.new()
	nave_jogador.dono = 0
	nave_jogador.e_jogador = true
	nave_jogador.velocidade = 20.0
	add_child(nave_jogador)
	nave_jogador.global_position = Vector3(0, Terreno.altura(0, -36) + 7.0, -36)
	naves.append(nave_jogador)
	var def_mapa: Dictionary = Dados.MAPAS.get(Jogo.mapa_id, Dados.MAPAS["mapa1"])
	var mult_hp: float = float(def_mapa["hp_mult_inimigo"])
	nave_inimiga = Nave.new()
	nave_inimiga.dono = 1
	nave_inimiga.e_jogador = false
	nave_inimiga.velocidade = 16.0
	nave_inimiga.hp_max = 120.0 * mult_hp
	nave_inimiga.hp = nave_inimiga.hp_max
	add_child(nave_inimiga)
	nave_inimiga.global_position = Vector3(0, Terreno.altura(0, 36) + 7.0, 36)
	nave_inimiga.definir_patrulha([Vector3(-25, 0, 20), Vector3(25, 0, 20), Vector3(0, 0, 0)])
	naves.append(nave_inimiga)

func _process(delta: float) -> void:
	if Input.is_action_just_pressed("pausar"):
		alternar_pausa()
	if Input.is_action_just_pressed("invocar_1"):
		invocar_tropa(0)
	if Input.is_action_just_pressed("invocar_2"):
		invocar_tropa(1)
	if Input.is_action_just_pressed("invocar_3"):
		invocar_tropa(2)
	if not pronto or _pausado or Jogo.estado != Jogo.Estado.JOGANDO:
		return
	Jogo.tick(delta)
	_tempo_ia += delta
	if _tempo_ia >= _intervalo_ia:
		_tempo_ia = 0.0
		_spawn_ia()
	_atualizar_capturas()
	_atualizar_camera(delta)
	hud.atualizar()
	_limpar_listas()

func _atualizar_camera(delta: float) -> void:
	if nave_jogador == null or not is_instance_valid(nave_jogador) or camera == null:
		return
	var alvo := nave_jogador.global_position
	var desejada := alvo + Vector3(0, 52, 40)
	camera.global_position = camera.global_position.lerp(desejada, minf(1.0, delta * 3.0))
	camera.look_at(alvo + Vector3(0, 0, 4), Vector3.UP)

func _atualizar_capturas() -> void:
	for b in bases:
		if b.e_principal or b.esta_morto():
			continue
		var qj := 0
		var qi := 0
		for u in todas_unidades():
			if u == null or not is_instance_valid(u):
				continue
			if u.global_position.distance_to(b.global_position) <= Base.RAIO_CAPTURA:
				if int(u.get("dono")) == 0:
					qj += 1
				elif int(u.get("dono")) == 1:
					qi += 1
		b.definir_presenca(qj, qi)

func _ao_base_capturada(_base: Base, _novo_dono: int) -> void:
	if _novo_dono == 0 and not _base.e_principal:
		Jogo.neutras_capturadas += 1
	var j := 0
	var i := 0
	for b in bases:
		if b.dono == 0:
			j += 1
		elif b.dono == 1:
			i += 1
	Jogo.registrar_bases(j, i)

func _ao_base_destruida(base: Base) -> void:
	if _fim_agendado or not base.e_principal:
		return
	_fim_agendado = true
	if base.dono == 0:
		Jogo.terminar("derrota")
		Sons.tocar("derrota")
	else:
		Jogo.terminar("vitoria")
		Sons.tocar("vitoria")
	var t := get_tree().create_timer(1.0)
	t.timeout.connect(_ir_para_fim)

func _ir_para_fim() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://fim.tscn")

func _spawn_ia() -> void:
	var qtd := 0
	for t in tropas:
		if is_instance_valid(t) and t.dono == 1:
			qtd += 1
	if qtd >= 10:
		return
	var tipos := ["soldado", "tanque", "artilharia"]
	var id: String = tipos[_idx_ia % tipos.size()]
	_idx_ia += 1
	var origem := base_principal(1)
	if origem == null:
		return
	var t := Tropa.new()
	t.dono = 1
	t.tipo = id
	var def_mapa3: Dictionary = Dados.MAPAS.get(Jogo.mapa_id, Dados.MAPAS["mapa1"])
	t.hp_mult = float(def_mapa3["hp_mult_inimigo"])
	add_child(t)
	var pos := origem.global_position + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
	pos.y = Terreno.altura(pos.x, pos.z)
	t.global_position = pos
	tropas.append(t)

func invocar_tropa(idx: int) -> void:
	if not pronto or _pausado or Jogo.estado != Jogo.Estado.JOGANDO:
		return
	if idx < 0 or idx >= Jogo.deck.size():
		return
	var id: String = Jogo.deck[idx]
	if not Jogo.invocar(id):
		return
	var origem := _base_spawn(0)
	if origem == null:
		return
	var t := Tropa.new()
	t.dono = 0
	t.tipo = id
	add_child(t)
	var pos := origem.global_position + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
	pos.y = Terreno.altura(pos.x, pos.z)
	t.global_position = pos
	tropas.append(t)
	Sons.tocar("clique")

func alternar_pausa() -> void:
	if Jogo.estado != Jogo.Estado.JOGANDO and Jogo.estado != Jogo.Estado.PAUSADO:
		return
	_pausado = not _pausado
	get_tree().paused = _pausado
	Jogo.estado = Jogo.Estado.PAUSADO if _pausado else Jogo.Estado.JOGANDO
	hud.mostrar_pausa(_pausado)
	Sons.tocar("clique")

func sair_para_menu() -> void:
	get_tree().paused = false
	_pausado = false
	Jogo.estado = Jogo.Estado.MENU
	get_tree().change_scene_to_file("res://menu.tscn")

func base_principal(dono: int) -> Base:
	for b in bases:
		if b.e_principal and b.dono == dono:
			return b
	return null

func _base_spawn(dono: int) -> Base:
	var melhor: Base = null
	for b in bases:
		if b.dono == dono and not b.esta_morto():
			if melhor == null or b.global_position.z > melhor.global_position.z:
				melhor = b
	if melhor != null:
		return melhor
	return base_principal(dono)

func objetivo_para(dono: int, de_pos: Vector3) -> Node3D:
	var melhor: Base = null
	var melhor_dist := 1e9
	for b in bases:
		if b.dono == dono or b.esta_morto():
			continue
		var d := de_pos.distance_to(b.global_position)
		if d < melhor_dist:
			melhor_dist = d
			melhor = b
	return melhor

func todas_unidades() -> Array:
	var lista: Array = []
	lista.append_array(tropas)
	lista.append_array(naves)
	lista.append_array(guardas)
	return lista

func _limpar_listas() -> void:
	var tv: Array[Tropa] = []
	for t in tropas:
		if is_instance_valid(t):
			tv.append(t)
	tropas = tv
	var nv: Array[Nave] = []
	for n in naves:
		if is_instance_valid(n):
			nv.append(n)
	naves = nv
	var gv: Array[Guarda] = []
	for g in guardas:
		if is_instance_valid(g):
			gv.append(g)
	guardas = gv
