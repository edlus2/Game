extends Node2D
class_name Base
## Fortaleza ou posto neutro.
## Fortaleza: tem HP, torre de defesa que atira (inclusive em nave) e produz tanques.
## Posto: sem HP; é capturado por um AirMech parado em cima, em modo mech, por 5 s.
## Posto capturado produz tanques automaticamente.

var tipo := "posto" # "fortaleza" ou "posto"
var dono := 0 # 0 = neutro, 1 = jogador, 2 = inimigo
var hp := 300
var hp_max := 300
var raio_colisao := 55.0
var tempo_captura := 5.0
var progresso_captura := 0.0
var capturando_por := 0
var intervalo_producao := 10.0
var max_unidades := 4
var tempo_producao := 0.0
var unidades_vivas: Array = []
var alcance_torre := 300.0
var dano_torre := 12
var recarga_torre := 0.0
var intervalo_torre := 0.8
var angulo_torre := -PI / 2
var destruida := false
var _arena: Node = null
var _teve_captura := false

func _ready() -> void:
	z_index = 1
	_arena = get_tree().get_first_node_in_group("arena")
	if tipo == "fortaleza":
		hp_max = 300
		hp = 300
		raio_colisao = 55.0
		intervalo_producao = 10.0
		max_unidades = 4
		add_to_group("fortalezas")
		if dono == 1:
			add_to_group("dano_jogador")
		elif dono == 2:
			add_to_group("dano_inimigo")
	else:
		raio_colisao = 48.0
		intervalo_producao = 8.0
		max_unidades = 3
		add_to_group("postos")

func _cor_dono() -> Color:
	if dono == 1:
		return Color(0.2, 0.55, 1.0)
	if dono == 2:
		return Color(1.0, 0.5, 0.1)
	return Color(0.6, 0.6, 0.6)

## Chamado todo frame por um AirMech em modo mech parado sobre o posto.
func capturar_tick(dono_cap: int, delta: float, parado: bool) -> void:
	if tipo != "posto" or destruida or not parado:
		return
	if dono_cap == dono:
		progresso_captura = 0.0
		capturando_por = 0
		return
	_teve_captura = true
	if capturando_por != 0 and capturando_por != dono_cap:
		# Posto disputado: o progresso do outro lado regride primeiro.
		progresso_captura -= delta * 2.0
		if progresso_captura <= 0.0:
			progresso_captura = 0.0
			capturando_por = dono_cap
		return
	capturando_por = dono_cap
	progresso_captura += delta
	if progresso_captura >= tempo_captura:
		dono = dono_cap
		progresso_captura = 0.0
		capturando_por = 0

func _process(delta: float) -> void:
	if tipo == "posto":
		if not _teve_captura and progresso_captura > 0.0:
			progresso_captura = maxf(0.0, progresso_captura - delta * 1.5)
		_teve_captura = false
	if destruida:
		queue_redraw()
		return
	if dono != 0:
		_produzir(delta)
		if tipo == "fortaleza":
			_torre(delta)
	queue_redraw()

func _produzir(delta: float) -> void:
	unidades_vivas = unidades_vivas.filter(func(t): return is_instance_valid(t))
	tempo_producao += delta
	if tempo_producao >= intervalo_producao and unidades_vivas.size() < max_unidades:
		tempo_producao = 0.0
		if _arena != null and _arena.has_method("criar_tanque"):
			var a := randf() * TAU
			var pos := position + Vector2(cos(a), sin(a)) * 85.0
			pos.x = clampf(pos.x, 40.0, 1240.0)
			pos.y = clampf(pos.y, 40.0, 680.0)
			var t: Tanque = _arena.call("criar_tanque", dono, pos)
			if t != null:
				unidades_vivas.append(t)

func _torre(delta: float) -> void:
	recarga_torre -= delta
	var alvo := _alvo_torre()
	if alvo == null:
		return
	angulo_torre = (alvo.global_position - global_position).angle()
	if recarga_torre <= 0.0:
		recarga_torre = intervalo_torre
		if _arena != null and _arena.has_method("criar_projetil"):
			var dir := Vector2(cos(angulo_torre), sin(angulo_torre))
			_arena.call("criar_projetil", global_position + dir * 30.0, dir, dono, dano_torre, 460.0, true)

func _alvo_torre() -> Node2D:
	var grupo := "dano_inimigo" if dono == 1 else "dano_jogador"
	var melhor: Node2D = null
	var melhor_d := INF
	for n in get_tree().get_nodes_in_group(grupo):
		var t := n as Node2D
		if t == null:
			continue
		if t.get("vivo") == false:
			continue
		var raio_alvo := 20.0
		if t.get("raio_colisao") != null:
			raio_alvo = float(t.get("raio_colisao"))
		var d := global_position.distance_to(t.global_position) - raio_alvo
		if d < alcance_torre and d < melhor_d:
			melhor_d = d
			melhor = t
	return melhor

func receber_dano(d: int) -> void:
	if tipo != "fortaleza" or destruida:
		return
	hp -= d
	if hp <= 0:
		hp = 0
		destruida = true
		remove_from_group("dano_jogador")
		remove_from_group("dano_inimigo")
		if _arena != null and _arena.has_method("fortaleza_destruida"):
			_arena.call("fortaleza_destruida", self)
	queue_redraw()

func _draw() -> void:
	var cor := _cor_dono()
	if tipo == "fortaleza":
		if destruida:
			draw_rect(Rect2(-55, -55, 110, 110), Color(0.16, 0.16, 0.16))
			draw_rect(Rect2(-40, -40, 30, 30), Color(0.1, 0.1, 0.1))
			draw_rect(Rect2(10, 5, 35, 25), Color(0.12, 0.12, 0.12))
			draw_circle(Vector2(-20, 20), 12, Color(0.2, 0.2, 0.2))
			return
		draw_rect(Rect2(-55, -55, 110, 110), Color(0.12, 0.12, 0.14))
		draw_rect(Rect2(-48, -48, 96, 96), cor.darkened(0.35))
		for c in [Vector2(-55, -55), Vector2(41, -55), Vector2(-55, 41), Vector2(41, 41)]:
			draw_rect(Rect2(c, Vector2(14, 14)), cor)
		# torre giratória
		draw_circle(Vector2.ZERO, 22, Color(0.15, 0.15, 0.17))
		var ponta := Vector2(cos(angulo_torre), sin(angulo_torre)) * 34.0
		draw_line(Vector2.ZERO, ponta, Color(0.05, 0.05, 0.06), 7.0)
		draw_circle(Vector2.ZERO, 10, cor)
		# bandeira
		draw_line(Vector2(-48, -48), Vector2(-48, -72), Color(0.9, 0.9, 0.9), 3.0)
		draw_colored_polygon(PackedVector2Array([Vector2(-48, -72), Vector2(-28, -66), Vector2(-48, -60)]), cor)
		# barra de HP
		draw_rect(Rect2(-55, -88, 110, 9), Color(0, 0, 0, 0.6))
		var cor_hp := Color(0.3, 0.9, 0.3) if hp > hp_max * 0.35 else Color(0.9, 0.25, 0.2)
		draw_rect(Rect2(-55, -88, 110 * float(hp) / float(hp_max), 9), cor_hp)
	else:
		draw_circle(Vector2.ZERO, 50, Color(0, 0, 0, 0.3))
		draw_circle(Vector2.ZERO, 48, Color(0.25, 0.25, 0.27))
		draw_arc(Vector2.ZERO, 48, 0, TAU, 48, cor, 5.0)
		var losango := PackedVector2Array([Vector2(0, -18), Vector2(14, 0), Vector2(0, 18), Vector2(-14, 0)])
		draw_colored_polygon(losango, cor.darkened(0.15))
		draw_colored_polygon(PackedVector2Array([Vector2(0, -9), Vector2(7, 0), Vector2(0, 9), Vector2(-7, 0)]), Color(1, 1, 1, 0.85))
		if progresso_captura > 0.0:
			draw_arc(Vector2.ZERO, 40, -PI / 2, -PI / 2 + TAU * progresso_captura / tempo_captura, 40, Color(0.4, 0.95, 1.0), 6.0)
		if dono != 0:
			draw_line(Vector2(0, -48), Vector2(0, -66), Color(0.9, 0.9, 0.9), 3.0)
			draw_colored_polygon(PackedVector2Array([Vector2(0, -66), Vector2(18, -61), Vector2(0, -56)]), cor)
