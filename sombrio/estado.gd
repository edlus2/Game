extends Node
## Estado global do SOMBRIO (autoload).
## Guarda progresso do herói, inimigos, loot e flags da campanha.

const INIMIGOS := {
	"lobo": {
		"nome": "Lobo Sombrio", "hp": 30, "ataque": 6, "xp": 40,
		"moedas_min": 8, "moedas_max": 16, "cor": Color(0.25, 0.25, 0.32),
		"descricao": "Um lobo de olhos vermelhos, faminto nas brumas.",
	},
	"morto": {
		"nome": "Morto-vivo", "hp": 36, "ataque": 7, "xp": 45,
		"moedas_min": 10, "moedas_max": 18, "cor": Color(0.45, 0.6, 0.4),
		"descricao": "Um cadáver que se recusa a descansar.",
	},
	"aranha": {
		"nome": "Aranha da Bruma", "hp": 28, "ataque": 8, "xp": 45,
		"moedas_min": 10, "moedas_max": 20, "cor": Color(0.15, 0.12, 0.2),
		"descricao": "Patas longas tecendo armadilhas na névoa.",
	},
	"cultista": {
		"nome": "Cultista Cinzento", "hp": 42, "ataque": 8, "xp": 60,
		"moedas_min": 14, "moedas_max": 24, "cor": Color(0.45, 0.3, 0.6),
		"descricao": "Um servo das brumas que murmura nomes antigos.",
	},
	"chefe": {
		"nome": "Senhor das Brumas", "hp": 95, "ataque": 11, "xp": 150,
		"moedas_min": 50, "moedas_max": 50, "cor": Color(0.55, 0.1, 0.14),
		"descricao": "A névoa tomou forma. Ele guarda a Cripta das Brasas Frias.",
	},
}

var hp := 60
var hp_max := 60
var mp := 20
var mp_max := 20
var nivel := 1
var xp := 0
var moedas := 0
var pocoes := 3
var ataque := 10
var area_atual := "vilarejo"
var areas_visitadas: Array = ["vilarejo"]
var pos_antes_luta := Vector2(576, 420)
var inimigo_atual := {}
var derrotados: Array = []
var chefe_vencido := false
var lutas_vencidas := 0
var dano_causado := 0
var inicio_ms := 0
var som_ligado := true

func _ready() -> void:
	inicio_ms = Time.get_ticks_msec()
	novo_jogo()

func novo_jogo() -> void:
	hp = 60
	hp_max = 60
	mp = 20
	mp_max = 20
	nivel = 1
	xp = 0
	moedas = 0
	pocoes = 3
	ataque = 10
	area_atual = "vilarejo"
	areas_visitadas = ["vilarejo"]
	pos_antes_luta = Vector2(576, 420)
	inimigo_atual = {}
	derrotados = []
	chefe_vencido = false
	lutas_vencidas = 0
	dano_causado = 0
	inicio_ms = Time.get_ticks_msec()

func xp_proximo() -> int:
	return 100 * nivel

## Registra vitória numa luta. Retorna true se subiu de nível.
func registrar_vitoria(id_instancia: String, tipo: String) -> bool:
	var dados: Dictionary = INIMIGOS[tipo]
	lutas_vencidas += 1
	if not derrotados.has(id_instancia):
		derrotados.append(id_instancia)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	moedas += rng.randi_range(dados["moedas_min"], dados["moedas_max"])
	if tipo == "chefe":
		chefe_vencido = true
		pocoes += 1
	elif rng.randf() < 0.4:
		pocoes += 1
	xp += dados["xp"]
	var subiu := false
	while xp >= xp_proximo():
		xp -= xp_proximo()
		nivel += 1
		hp_max += 8
		ataque += 2
		hp = hp_max
		mp = mp_max
		subiu = true
	if subiu:
		hp = hp_max
	return subiu

func tempo_jogado_seg() -> int:
	return int((Time.get_ticks_msec() - inicio_ms) / 1000)

func tempo_formatado() -> String:
	var s := tempo_jogado_seg()
	return "%02d:%02d" % [s / 60, s % 60]

func iniciar_luta(id_instancia: String, tipo: String, area: String, pos: Vector2) -> void:
	inimigo_atual = {"id": id_instancia, "tipo": tipo, "area": area}
	area_atual = area
	pos_antes_luta = pos
