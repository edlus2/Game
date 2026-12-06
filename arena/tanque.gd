extends Node2D
class_name Tanque
## Unidade terrestre produzida pelas bases. Anda sozinha até o inimigo
## mais próximo e atira. Não atinge nave (só alvos no chão).

var dono := 1 # 1 = jogador, 2 = inimigo
var hp := 30
var hp_max := 30
var raio_colisao := 16.0
var velocidade := 60.0
var alcance := 180.0
var dano := 8
var recarga := 0.0
var intervalo_tiro := 1.0
var sendo_carregado := false
var alvo: Node2D = null
var tick_alvo := 0.0
var angulo := 0.0
var angulo_arma := 0.0
var _arena: Node = null

func _ready() -> void:
	z_index = 2
	_arena = get_tree().get_first_node_in_group("arena")
	add_to_group("tanques")
	if dono == 1:
		add_to_group("dano_jogador")
	else:
		add_to_group("dano_inimigo")

func set_carregado(v: bool) -> void:
	sendo_carregado = v
	visible = not v
	if v:
		remove_from_group("dano_jogador")
		remove_from_group("dano_inimigo")
	else:
		if dono == 1:
			add_to_group("dano_jogador")
		else:
			add_to_group("dano_inimigo")

func _cor() -> Color:
	return Color(0.2, 0.55, 1.0) if dono == 1 else Color(1.0, 0.5, 0.1)

func _process(delta: float) -> void:
	if sendo_carregado:
		return
	tick_alvo -= delta
	if tick_alvo <= 0.0:
		tick_alvo = 0.3
		alvo = _buscar_alvo()
	recarga -= delta
	var dir := Vector2.ZERO
	if alvo != null and is_instance_valid(alvo):
		var d := alvo.global_position - global_position
		var dist := d.length()
		var raio_alvo := 20.0
		if alvo.get("raio_colisao") != null:
			raio_alvo = float(alvo.get("raio_colisao"))
		angulo_arma = d.angle()
		if dist > alcance + raio_alvo:
			dir = d.normalized()
		elif recarga <= 0.0:
			recarga = intervalo_tiro
			_disparar(alvo.global_position)
	else:
		# Sem alvo por perto: avança para a fortaleza inimiga.
		var fort: Node2D = null
		var melhor_d := INF
		for n in get_tree().get_nodes_in_group("fortalezas"):
			if int(n.get("dono")) == dono:
				continue
			if n.get("destruida") == true:
				continue
			var dd := global_position.distance_to(n.global_position)
			if dd < melhor_d:
				melhor_d = dd
				fort = n
		if fort != null:
			dir = (fort.global_position - global_position).normalized()
			angulo_arma = dir.angle()
	if dir != Vector2.ZERO:
		angulo = lerp_angle(angulo, dir.angle(), minf(1.0, delta * 8.0))
		position += dir * velocidade * delta
	# Separação: não empilhar tanques.
	for n in get_tree().get_nodes_in_group("tanques"):
		var o := n as Tanque
		if o == null or o == self or o.sendo_carregado:
			continue
		var dif := position - o.position
		var dd := dif.length()
		if dd > 0.1 and dd < 26.0:
			position += dif.normalized() * 30.0 * delta
	position.x = clampf(position.x, 36.0, 1244.0)
	position.y = clampf(position.y, 36.0, 684.0)
	queue_redraw()

func _buscar_alvo() -> Node2D:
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
		var d := global_position.distance_to(t.global_position)
		if d < 520.0 and d < melhor_d:
			melhor_d = d
			melhor = t
	return melhor

func _disparar(alvo_pos: Vector2) -> void:
	if _arena != null and _arena.has_method("criar_projetil"):
		var dir := alvo_pos - global_position
		if dir.length() < 1.0:
			return
		_arena.call("criar_projetil", global_position + dir.normalized() * 20.0, dir.normalized(), dono, dano, 420.0, false)

func receber_dano(d: int) -> void:
	if sendo_carregado:
		return
	hp -= d
	if hp <= 0:
		queue_free()
	queue_redraw()

func _draw() -> void:
	var cor := _cor()
	# esteiras
	draw_rect(Rect2(-13, -11, 26, 7), Color(0.08, 0.08, 0.09))
	draw_rect(Rect2(-13, 4, 26, 7), Color(0.08, 0.08, 0.09))
	# corpo
	draw_rect(Rect2(-11, -8, 22, 16), cor)
	draw_rect(Rect2(-7, -5, 14, 10), cor.darkened(0.25))
	# canhão
	var dir_arma := Vector2(cos(angulo_arma), sin(angulo_arma))
	draw_line(dir_arma * 8.0, dir_arma * 26.0, Color(0.1, 0.1, 0.1), 4.0)
	draw_circle(dir_arma * 8.0, 5, cor.lightened(0.2))
	# HP
	draw_rect(Rect2(-13, -20, 26, 4), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(-13, -20, 26 * float(hp) / float(hp_max), 4), Color(0.3, 0.9, 0.3))
