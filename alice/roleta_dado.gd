extends Control

## Dado grande da roleta estilo Dokapon, desenhado por código.
## Fica fixo na parte de baixo da tela (CanvasLayer), embaixo do
## tabuleiro/personagem. Ao girar, os números de 1 a 6 passam rápido
## na face do dado e ele para no número sorteado. Clicar no dado
## também gira a roleta, como no Dokapon.

signal giro_terminou(resultado: int)
signal clicado

const DURACAO_GIRO := 0.9
const INTERVALO_TROCA := 0.07

var face: int = 1
var girando: bool = false

var _resultado: int = 1
var _tempo_giro: float = 0.0
var _tempo_troca: float = 0.0
var _fundo: StyleBoxFlat

func _ready() -> void:
	_fundo = StyleBoxFlat.new()
	# Dado creme (como o da referência), com borda dourada e sombra.
	_fundo.bg_color = Color(0.96, 0.91, 0.78)
	_fundo.border_color = Color(0.55, 0.42, 0.20)
	_fundo.set_border_width_all(5)
	_fundo.set_corner_radius_all(16)
	_fundo.shadow_color = Color(0, 0, 0, 0.4)
	_fundo.shadow_size = 8
	_fundo.shadow_offset = Vector2(0, 4)
	# Clicar no dado gira a roleta (o dado é o botão).
	mouse_filter = MOUSE_FILTER_STOP
	set_process(false)

# Começa o giro e para no número sorteado.
func girar(resultado: int) -> void:
	if girando:
		return
	_resultado = clampi(resultado, 1, 6)
	girando = true
	_tempo_giro = 0.0
	_tempo_troca = 0.0
	Sons.tocar("dado")
	set_process(true)

func _process(delta: float) -> void:
	if not girando:
		return
	_tempo_giro += delta
	_tempo_troca += delta
	if _tempo_troca >= INTERVALO_TROCA:
		_tempo_troca = 0.0
		face = randi_range(1, 6)
		queue_redraw()
	if _tempo_giro >= DURACAO_GIRO:
		girando = false
		face = _resultado
		queue_redraw()
		set_process(false)
		Sons.tocar("dado_fim")
		giro_terminou.emit(_resultado)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var botao := event as InputEventMouseButton
		if botao.pressed and botao.button_index == MOUSE_BUTTON_LEFT:
			clicado.emit()

func _draw() -> void:
	draw_style_box(_fundo, Rect2(Vector2.ZERO, size))
	# Sombra 3D leve: faixa mais escura embaixo e à direita, e um
	# brilho em cima — o dado parece ter volume, como na referência.
	draw_rect(Rect2(12, size.y - 13, size.x - 24, 6), Color(0.70, 0.62, 0.45, 0.45))
	draw_rect(Rect2(size.x - 13, 12, 6, size.y - 24), Color(0.70, 0.62, 0.45, 0.45))
	draw_rect(Rect2(12, 7, size.x - 24, 5), Color(1, 1, 1, 0.35))
	var cor_pip := Color(0.16, 0.12, 0.10)
	var raio := size.x * 0.085
	var cx := size.x / 2.0
	var cy := size.y / 2.0
	var dx := size.x * 0.27
	var dy := size.y * 0.27
	# Posição das bolinhas de cada face, como num dado de verdade.
	var pontos := {
		1: [Vector2(cx, cy)],
		2: [Vector2(cx - dx, cy - dy), Vector2(cx + dx, cy + dy)],
		3: [Vector2(cx - dx, cy - dy), Vector2(cx, cy), Vector2(cx + dx, cy + dy)],
		4: [Vector2(cx - dx, cy - dy), Vector2(cx + dx, cy - dy), Vector2(cx - dx, cy + dy), Vector2(cx + dx, cy + dy)],
		5: [Vector2(cx - dx, cy - dy), Vector2(cx + dx, cy - dy), Vector2(cx, cy), Vector2(cx - dx, cy + dy), Vector2(cx + dx, cy + dy)],
		6: [Vector2(cx - dx, cy - dy), Vector2(cx + dx, cy - dy), Vector2(cx - dx, cy), Vector2(cx + dx, cy), Vector2(cx - dx, cy + dy), Vector2(cx + dx, cy + dy)],
	}
	for p in pontos[face]:
		draw_circle(p, raio, cor_pip)
