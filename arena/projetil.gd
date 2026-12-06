extends Node2D
class_name Projetil
## Projétil simples: voa em linha reta e verifica acerto por distância.

var velocidade := 500.0
var dano := 10
var dono := 1 # 1 = jogador, 2 = inimigo
var direcao := Vector2.RIGHT
var pode_atingir_ar := false # tanques e mechs não atingem nave; torres sim
var alcance_max := 650.0
var percorrido := 0.0

func _ready() -> void:
	z_index = 5

func _process(delta: float) -> void:
	var passo := velocidade * delta
	position += direcao * passo
	percorrido += passo
	if percorrido >= alcance_max:
		queue_free()
		return
	if _acertou():
		queue_free()

func _acertou() -> bool:
	var grupo := "dano_inimigo" if dono == 1 else "dano_jogador"
	for n in get_tree().get_nodes_in_group(grupo):
		var t := n as Node2D
		if t == null:
			continue
		if t.get("vivo") == false:
			continue
		if t.get("modo") == "nave" and not pode_atingir_ar:
			continue
		var raio_alvo := 20.0
		if t.get("raio_colisao") != null:
			raio_alvo = float(t.get("raio_colisao"))
		if global_position.distance_to(t.global_position) < raio_alvo + 6.0:
			t.receber_dano(dano)
			return true
	return false

func _draw() -> void:
	draw_circle(Vector2.ZERO, 5, Color(1.0, 0.85, 0.25))
	draw_circle(Vector2.ZERO, 2.5, Color(1, 1, 1))
