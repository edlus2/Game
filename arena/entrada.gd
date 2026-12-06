extends RefCounted
class_name Entrada
## Configura as ações de entrada do jogo em tempo de execução
## (WASD/setas, ESPAÇO, F). Idempotente: pode ser chamado sempre.

static func configurar() -> void:
	_acao("mover_cima", [KEY_W, KEY_UP])
	_acao("mover_baixo", [KEY_S, KEY_DOWN])
	_acao("mover_esquerda", [KEY_A, KEY_LEFT])
	_acao("mover_direita", [KEY_D, KEY_RIGHT])
	_acao("transformar", [KEY_SPACE])
	_acao("pegar_soltar", [KEY_F])

static func _acao(nome: String, teclas: Array) -> void:
	if not InputMap.has_action(nome):
		InputMap.add_action(nome)
	for tecla in teclas:
		var existe := false
		for ev in InputMap.action_get_events(nome):
			if ev is InputEventKey and (ev as InputEventKey).physical_keycode == tecla:
				existe = true
		if not existe:
			var e := InputEventKey.new()
			e.physical_keycode = tecla
			e.keycode = tecla
			InputMap.action_add_event(nome, e)
