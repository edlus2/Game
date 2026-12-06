extends Node2D
class_name AirMech
## O AirMech do jogador ou do inimigo.
## MODO NAVE: voa rápido, passa por cima de tudo, carrega 1 unidade, não captura nem atira.
## MODO MECH: no chão, mais lento, captura postos e atira sozinho no inimigo mais próximo.
## ESPAÇO transforma. F pega/solta a unidade carregada (perto da própria base).
## Ao morrer, renasce na própria fortaleza depois de 3 s.

var dono := 1 # 1 = jogador, 2 = inimigo
var eh_inimigo := false
var modo := "nave" # "nave" ou "mech"
var hp := 100
var hp_max := 100
var raio_colisao := 22.0
var velocidade_nave := 320.0
var velocidade_mech := 170.0
var velocidade := Vector2.ZERO
var angulo := 0.0
var angulo_arma := 0.0
var carregando: Tanque = null
var recarga_tiro := 0.0
var intervalo_tiro := 0.5
var dano_tiro := 10
var vivo := true
var tempo_morto := 0.0
var recarga_transformar := 0.0
var tempo_anim := 0.0
# IA (só para o inimigo)
var estado_ia := "capturar" # "capturar" ou "atacar"
var alvo_ia: Node2D = null
var tick_ia := 0.0
var _arena: Node = null

func _ready() -> void:
	z_index = 3
	_arena = get_tree().get_first_node_in_group("arena")
	if dono == 1:
		add_to_group("dano_jogador")
	else:
		add_to_group("dano_inimigo")
	if eh_inimigo:
		angulo = PI

func _cor() -> Color:
	return Color(0.25, 0.75, 1.0) if dono == 1 else Color(1.0, 0.55, 0.15)

func _cor_escura() -> Color:
	return Color(0.1, 0.35, 0.75) if dono == 1 else Color(0.75, 0.3, 0.05)

func _process(delta: float) -> void:
	tempo_anim += delta
	recarga_transformar -= delta
	if not vivo:
		tempo_morto -= delta
		if tempo_morto <= 0.0:
			_renascer()
		return
	if eh_inimigo:
		_ia(delta)
	else:
		_jogador(delta)
	_capturar(delta)
	_atirar_automatico(delta)
	if carregando != null and is_instance_valid(carregando):
		carregando.position = position + Vector2(0, -36)
	queue_redraw()

func _jogador(delta: float) -> void:
	var dir := Input.get_vector("mover_esquerda", "mover_direita", "mover_cima", "mover_baixo")
	if Input.is_action_just_pressed("transformar"):
		_transformar()
	if Input.is_action_just_pressed("pegar_soltar"):
		if _arena != null and _arena.has_method("tentar_pegar_soltar"):
			_arena.call("tentar_pegar_soltar", self)
	_mover(dir, delta)

func _ia(delta: float) -> void:
	tick_ia -= delta
	if tick_ia <= 0.0:
		tick_ia = 0.4
		_decidir_ia()
	var dir := Vector2.ZERO
	if estado_ia == "capturar":
		if alvo_ia != null and is_instance_valid(alvo_ia):
			var d := alvo_ia.global_position - global_position
			if d.length() > 50.0:
				if modo != "nave":
					_transformar()
				dir = d.normalized()
			else:
				if modo != "mech":
					_transformar()
				dir = Vector2.ZERO
		else:
			estado_ia = "atacar"
	else: # atacar
		var alvo := _alvo_ataque_mais_proximo()
		if alvo != null:
			var d := alvo.global_position - global_position
			var dist := d.length()
			var raio_alvo := 20.0
			if alvo.get("raio_colisao") != null:
				raio_alvo = float(alvo.get("raio_colisao"))
			if modo != "mech":
				_transformar()
			if dist > 200.0 + raio_alvo:
				dir = d.normalized()
			else:
				dir = Vector2.ZERO
		else:
			estado_ia = "capturar"
	_mover(dir, delta)

func _decidir_ia() -> void:
	if estado_ia != "capturar":
		return
	var melhor: Node2D = null
	var melhor_d := INF
	for p in get_tree().get_nodes_in_group("postos"):
		if int(p.get("dono")) == 2:
			continue
		var d := global_position.distance_to(p.global_position)
		if d < melhor_d:
			melhor_d = d
			melhor = p
	alvo_ia = melhor
	if melhor == null:
		estado_ia = "atacar"

func _alvo_ataque_mais_proximo() -> Node2D:
	var grupo := "dano_jogador" if dono == 2 else "dano_inimigo"
	var melhor: Node2D = null
	var melhor_d := INF
	for n in get_tree().get_nodes_in_group(grupo):
		var t := n as Node2D
		if t == null:
			continue
		if t.get("vivo") == false:
			continue
		if t.get("modo") == "nave":
			continue
		var d := global_position.distance_to(t.global_position)
		if d < melhor_d:
			melhor_d = d
			melhor = t
	return melhor

func _mover(dir: Vector2, delta: float) -> void:
	var vel := velocidade_nave if modo == "nave" else velocidade_mech
	velocidade = dir * vel
	position += velocidade * delta
	position.x = clampf(position.x, 36.0, 1244.0)
	position.y = clampf(position.y, 36.0, 684.0)
	if dir != Vector2.ZERO:
		angulo = lerp_angle(angulo, dir.angle(), minf(1.0, delta * 10.0))

func _transformar() -> void:
	if recarga_transformar > 0.0 or not vivo:
		return
	recarga_transformar = 0.35
	modo = "mech" if modo == "nave" else "nave"

func _capturar(delta: float) -> void:
	if modo != "mech":
		return
	var parado := velocidade.length() < 12.0
	for n in get_tree().get_nodes_in_group("postos"):
		var p := n as Base
		if p == null:
			continue
		if global_position.distance_to(p.global_position) <= p.raio_colisao:
			p.capturar_tick(dono, delta, parado)

func _atirar_automatico(delta: float) -> void:
	if modo != "mech":
		return
	recarga_tiro -= delta
	var alvo := _alvo_mais_proximo(260.0)
	if alvo != null:
		angulo_arma = (alvo.global_position - global_position).angle()
		if recarga_tiro <= 0.0:
			recarga_tiro = intervalo_tiro
			if _arena != null and _arena.has_method("criar_projetil"):
				var dir := (alvo.global_position - global_position).normalized()
				_arena.call("criar_projetil", global_position + dir * 24.0, dir, dono, dano_tiro, 520.0, false)
	else:
		angulo_arma = angulo

func _alvo_mais_proximo(alcance: float) -> Node2D:
	var grupo := "dano_inimigo" if dono == 1 else "dano_jogador"
	var melhor: Node2D = null
	var melhor_d := INF
	for n in get_tree().get_nodes_in_group(grupo):
		var t := n as Node2D
		if t == null:
			continue
		if t.get("vivo") == false:
			continue
		if t.get("modo") == "nave":
			continue
		var raio_alvo := 20.0
		if t.get("raio_colisao") != null:
			raio_alvo = float(t.get("raio_colisao"))
		var d := global_position.distance_to(t.global_position) - raio_alvo
		if d <= alcance and d < melhor_d:
			melhor_d = d
			melhor = t
	return melhor

func receber_dano(d: int) -> void:
	if not vivo:
		return
	hp -= d
	if hp <= 0:
		hp = 0
		_morrer()

func _morrer() -> void:
	vivo = false
	visible = false
	tempo_morto = 3.0
	remove_from_group("dano_jogador")
	remove_from_group("dano_inimigo")
	if carregando != null and is_instance_valid(carregando):
		var t := carregando
		carregando = null
		t.position = position + Vector2(40, 0).rotated(angulo)
		t.set_carregado(false)

func _renascer() -> void:
	hp = hp_max
	modo = "nave"
	var fort: Node2D = null
	for n in get_tree().get_nodes_in_group("fortalezas"):
		if int(n.get("dono")) == dono:
			fort = n
	if fort != null:
		position = fort.position + (Vector2(70, 0) if dono == 1 else Vector2(-70, 0))
	vivo = true
	visible = true
	if dono == 1:
		add_to_group("dano_jogador")
	else:
		add_to_group("dano_inimigo")

func _draw() -> void:
	var cor := _cor()
	var escura := _cor_escura()
	if modo == "nave":
		# sombra no chão
		draw_circle(Vector2(12, 16), 20, Color(0, 0, 0, 0.22))
		var pts := PackedVector2Array([
			Vector2(28, 0).rotated(angulo),
			Vector2(-16, 16).rotated(angulo),
			Vector2(-8, 0).rotated(angulo),
			Vector2(-16, -16).rotated(angulo)])
		draw_colored_polygon(pts, cor)
		draw_colored_polygon(PackedVector2Array([
			Vector2(10, 0).rotated(angulo),
			Vector2(-12, 9).rotated(angulo),
			Vector2(-12, -9).rotated(angulo)]), escura)
		draw_circle(Vector2(9, 0).rotated(angulo), 6, Color(0.85, 1.0, 1.0))
		var chama := 5.0 + sin(tempo_anim * 18.0) * 2.5
		draw_circle(Vector2(-19, 0).rotated(angulo), chama, Color(0.45, 0.9, 1.0, 0.9))
		for i in 3:
			var a := angulo + PI + (float(i) - 1.0) * 0.5
			draw_circle(Vector2(cos(a), sin(a)) * 14.0, 2.0, Color(1, 1, 1, 0.8))
	else:
		draw_circle(Vector2(0, 5), 19, Color(0, 0, 0, 0.3))
		var passo := 0.0
		if velocidade.length() > 10.0:
			passo = sin(tempo_anim * 12.0) * 4.0
		draw_rect(Rect2(Vector2(-9, 4) + Vector2(passo, 0), Vector2(8, 13)), escura)
		draw_rect(Rect2(Vector2(1, 4) + Vector2(-passo, 0), Vector2(8, 13)), escura)
		draw_rect(Rect2(-13, -11, 26, 20), cor)
		draw_rect(Rect2(-9, -7, 18, 12), cor.lightened(0.15))
		draw_circle(Vector2(-11, -12), 6, escura)
		draw_circle(Vector2(11, -12), 6, escura)
		draw_circle(Vector2(10, 0).rotated(angulo), 6, Color(0.85, 1.0, 1.0))
		var dir_arma := Vector2(cos(angulo_arma), sin(angulo_arma))
		draw_line(dir_arma * 10.0, dir_arma * 30.0, Color(0.08, 0.08, 0.09), 5.0)
	# indicador de unidade carregada
	if carregando != null:
		draw_rect(Rect2(Vector2(-11, -52), Vector2(22, 14)), cor.darkened(0.2))
		draw_rect(Rect2(Vector2(-7, -49), Vector2(14, 8)), cor)
	# barra de HP
	var y_hp := -30.0 if modo == "nave" else -34.0
	draw_rect(Rect2(-24, y_hp, 48, 5), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(-24, y_hp, 48 * float(hp) / float(hp_max), 5), Color(0.3, 0.9, 0.3))
