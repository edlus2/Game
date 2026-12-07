extends Node

var personagem_escolhido = ""
var casa_pausa = 1

# Status do Jogador
var hp_max = 50
var hp_atual = 50
var ataque = 10
var defesa = 5

# --- SISTEMA DE NÍVEL ---
# O herói ganha XP nas vitórias (o mesmo valor dos pontos: 50 luta
# comum, 100 chefe de mundo, 200 Rei Sombrio). Ao juntar o XP
# necessário, sobe de nível: HP máximo +5, MP máximo +5 e ataque +1.
var nivel = 1
var xp = 0

# XP necessário para o próximo nível: 100 × nível atual.
func xp_para_proximo_nivel() -> int:
	return 100 * nivel

# Ganha XP e sobe de nível quantas vezes for preciso (se o XP passar
# de um nível, sobe em sequência). Ao subir, soma +5 no HP e no MP
# atual (limitado ao novo máximo). Retorna quantos níveis subiu.
func ganhar_xp(quantidade: int) -> int:
	xp += quantidade
	var subiu := 0
	while xp >= xp_para_proximo_nivel():
		xp -= xp_para_proximo_nivel()
		nivel += 1
		hp_max += 5
		mp_max += 5
		ataque += 1
		hp_atual = min(hp_atual + 5, hp_max)
		mp_atual = min(mp_atual + 5, mp_max)
		subiu += 1
	return subiu
var escudo = 0
var moedas = 0
var mp_max = 20
var mp_atual = 20
var ataque_magico = 15 # O dano que a magia vai causar
var mp_recuperado = 10 # Quanto a poção de MP cura
var menu_aberto = false # Se for true, o jogador não pode rodar dados
var pontos = 0
var recorde_pontos = 0
var inventario = {
	"porcoes": 3,
	"porcoes_mp": 3,   # Nova: Poção de MP
	"magias": ["Fogo Inicial"],
	"equipamentos": ["Espada de Madeira"]
}
# Adicione ou atualize estas informações no DadosGlobais.gd
var magias_desbloqueadas = {
	"fogo": true,
	"agua": false
}
var cena_anterior = "res://MapaMundi.tscn" # Lembra de onde o jogador veio
var equipamentos_possuidos = {
	"espada_ferro": true, # Começa com uma
	"escudo_madeira": false
}

# --- SISTEMA DE GÊNERO ---
# Pode ser "masculino" ou "feminino". Você mudará isso no menu de seleção depois!
var genero_heroi = "masculino"

# --- MODO 2 JOGADORES ---
# Dois heróis no mesmo tabuleiro, em turnos alternados. O Jogador 1 é
# o cavaleiro (pai) e o Jogador 2 é a cavaleira (mãe). Cada herói tem
# seus próprios Nv, XP, HP/MP, moedas e poções (guardados em heroi1 /
# heroi2); as chaves dos mundos, o tabuleiro e o chefe final são do
# grupo (qualquer herói que vença o chefe ganha a chave).
# As variáveis "soltas" (nivel, hp_atual, moedas, inventario...) são
# sempre as do herói da vez — por isso o resto do código (mapa, luta,
# bolsa, loja) continua lendo elas sem mudar. A troca de vez salva o
# herói atual no dicionário dele e carrega o outro.
var modo_dois_jogadores = false
var jogador_da_vez = 1
# A vez troca quando o mapa recarrega depois de uma luta/fuga.
var trocar_vez_ao_voltar = false
# Quem derrotou o Rei Sombrio (1 ou 2; só vale no modo 2P).
var vencedor = 0
var heroi1 = {}
var heroi2 = {}


func _novo_heroi(genero: String) -> Dictionary:
	return {
		"genero": genero,
		"nivel": 1, "xp": 0,
		"hp_max": 50, "hp_atual": 50,
		"mp_max": 20, "mp_atual": 20,
		"ataque": 10, "defesa": 5,
		"moedas": 0, "pontos": 0,
		"inventario": {"porcoes": 3, "porcoes_mp": 3,
			"magias": ["Fogo Inicial"], "equipamentos": ["Espada de Madeira"]},
		"magias_desbloqueadas": {"fogo": true, "agua": false},
		"equipamentos_possuidos": {"espada_ferro": true, "escudo_madeira": false},
		"casa": 1,
	}


# Começa uma partida de 2 jogadores: zera tudo e prepara os dois
# heróis (o 1 é o cavaleiro, o 2 é a cavaleira).
func iniciar_dois_jogadores() -> void:
	reiniciar_jogo()
	modo_dois_jogadores = true
	jogador_da_vez = 1
	trocar_vez_ao_voltar = false
	vencedor = 0
	heroi1 = _novo_heroi("masculino")
	heroi2 = _novo_heroi("feminino")
	personagem_escolhido = "dois"
	_carregar_heroi_atual()


func _heroi_atual_dict() -> Dictionary:
	return heroi1 if jogador_da_vez == 1 else heroi2


# Salva as variáveis soltas no dicionário do herói da vez.
func salvar_heroi_atual() -> void:
	if not modo_dois_jogadores:
		return
	var h := _heroi_atual_dict()
	h["nivel"] = nivel
	h["xp"] = xp
	h["hp_max"] = hp_max
	h["hp_atual"] = hp_atual
	h["mp_max"] = mp_max
	h["mp_atual"] = mp_atual
	h["ataque"] = ataque
	h["defesa"] = defesa
	h["moedas"] = moedas
	h["pontos"] = pontos
	h["inventario"] = inventario.duplicate(true)
	h["magias_desbloqueadas"] = magias_desbloqueadas.duplicate()
	h["equipamentos_possuidos"] = equipamentos_possuidos.duplicate()
	# A casa é gerenciada por ler_casa()/salvar_casa(), não aqui.


func _carregar_heroi_atual() -> void:
	if not modo_dois_jogadores:
		return
	var h := _heroi_atual_dict()
	nivel = h["nivel"]
	xp = h["xp"]
	hp_max = h["hp_max"]
	hp_atual = h["hp_atual"]
	mp_max = h["mp_max"]
	mp_atual = h["mp_atual"]
	ataque = h["ataque"]
	defesa = h["defesa"]
	moedas = h["moedas"]
	pontos = h["pontos"]
	inventario = (h["inventario"] as Dictionary).duplicate(true)
	magias_desbloqueadas = (h["magias_desbloqueadas"] as Dictionary).duplicate()
	equipamentos_possuidos = (h["equipamentos_possuidos"] as Dictionary).duplicate()
	genero_heroi = h["genero"]


# Passa a vez para o outro herói (só faz alguma coisa no modo 2P).
func trocar_para_jogador(n: int) -> void:
	if not modo_dois_jogadores:
		return
	salvar_heroi_atual()
	jogador_da_vez = n
	_carregar_heroi_atual()


# Casa do herói da vez no tabuleiro atual (no 1P é o casa_pausa).
func ler_casa() -> int:
	if modo_dois_jogadores:
		return int(_heroi_atual_dict().get("casa", 1))
	return casa_pausa


func salvar_casa(n: int) -> void:
	if modo_dois_jogadores:
		_heroi_atual_dict()["casa"] = n
	else:
		casa_pausa = n


# Os dois heróis vão para a mesma casa (ao entrar/sair de um mundo,
# os dois viajam juntos e começam na entrada).
func definir_casas_todas(n: int) -> void:
	if modo_dois_jogadores:
		heroi1["casa"] = n
		heroi2["casa"] = n
	else:
		casa_pausa = n


# Nome do herói da vez para o HUD ("Jogador 1 — Cavaleiro").
func nome_jogador_da_vez() -> String:
	if jogador_da_vez == 2:
		return "Jogador 2 — Cavaleira"
	return "Jogador 1 — Cavaleiro"

# --- SISTEMA DE MAPAS E MONSTROS ---
var mapa_atual = "vilarejo"  # Registra em qual território o jogador está andando
var inimigo_atual = "goblin" # Salva qual monstro foi sorteado para a luta atual
var chefe_derrotado = false # Vira true quando o Chefe de Fogo for derrotado

# --- SISTEMA DOS SETE MUNDOS ---
# tabuleiro_atual: "hub" (Mapa dos Mundos, centro = vila) ou o id de um mundo.
var tabuleiro_atual = "hub"
var mundo_atual = ""
# Ordem em que as portas dos mundos se abrem no mapa inicial:
# a porta da Lava já nasce aberta; cada chefe derrotado abre a
# próxima porta da lista. A porta final abre com as 6 chaves.
const ORDEM_PORTAS = ["lava", "terra", "mar", "gelo", "ceu", "sombras"]


# A porta de um mundo está aberta? A primeira (Lava) sempre; as
# outras abrem quando a chave do mundo anterior foi ganha.
func porta_aberta(id_mundo: String) -> bool:
	var indice := ORDEM_PORTAS.find(id_mundo)
	if indice <= 0:
		return true
	return chaves[ORDEM_PORTAS[indice - 1]]


# Uma chave por mundo conquistado (derrotando o chefe da última casa).
var chaves = {"terra": false, "mar": false, "gelo": false, "ceu": false, "lava": false, "sombras": false}
var chefe_final_derrotado = false # Vira true quando o Rei Sombrio for derrotado

# Mundos: id -> nome, chefe da última casa e cor do mundo (tinta do tabuleiro).
var MUNDOS = {
	"terra": {"nome": "Mundo da Terra", "chefe": "golem_pedra", "cor": Color(0.25, 0.5, 0.2)},
	"mar": {"nome": "Mundo do Mar", "chefe": "leviata", "cor": Color(0.1, 0.3, 0.55)},
	"gelo": {"nome": "Mundo do Gelo", "chefe": "gigante_gelo", "cor": Color(0.55, 0.75, 0.9)},
	"ceu": {"nome": "Mundo do Céu", "chefe": "dragao_ceu", "cor": Color(0.85, 0.75, 0.35)},
	"lava": {"nome": "Mundo da Lava", "chefe": "chefe_fogo", "cor": Color(0.6, 0.2, 0.1)},
	"sombras": {"nome": "Mundo das Sombras", "chefe": "cavaleiro_sombrio", "cor": Color(0.2, 0.12, 0.35)}
}

# Tabelas de monstros por território (aqui você colocará os 8 de cada mapa no futuro)
var pools_de_monstros = {
	"vilarejo": ["goblin", "gosma"],
	"vulcao": ["chefe_fogo"], # O chefe é o único monstro do vulcão
	"terra": ["goblin", "gosma", "limo_verde", "sapo_mata", "esporo", "besouro_casca", "cogumelo_vivo"],
	"mar": ["peixe_azul", "sereia", "caranguejo", "polvo", "agua_viva"],
	"gelo": ["lobo_branco", "golem_gelo", "fada_fria", "urso_polar", "neve_viva"],
	"ceu": ["grifo", "harpia", "fenix", "nuvem", "aguia"],
	"lava": ["brasa", "salamandra", "morcego_brasa", "golem_magma", "lagarto_fogo"],
	"sombras": ["sombra", "fantasma", "vampiro", "zumbi", "corvo"]
}

# Atributos e configurações de cada monstro
# frames: nome do arquivo res://animacoes_<frames>.tres
# cor: tinta aplicada sobre o sprite (branco = sem mudança)
# escala: escala do nó Inimigo na luta (frames do goblin/gosma já são grandes;
# os PNGs de teste/characters são pequenos e precisam de escala maior).
var banco_de_monstros = {
	"goblin": {
		"nome": "Goblin",
		"hp": 30,
		"ataque": 10,
		"frames": "goblin",
		"cor": Color(1, 1, 1),
		"escala": 2.0,
		"sprite_folder": "res://img/goblin_side_view_sprite.png" # Exemplo do caminho da sua imagem
	},
	"gosma": {
		"nome": "Gosma",
		"hp": 20,
		"ataque": 6,
		"frames": "gosma",
		"cor": Color(1, 1, 1),
		"escala": 2.0,
		"sprite_folder": "res://img/gosma_sprite.png"
	},
	# O chefe é bem mais forte que os monstros comuns. Ele reusa os
	# frames do goblin, mas na luta aparece maior e tingido de laranja.
	"chefe_fogo": {
		"nome": "Chefe de Fogo",
		"hp": 80,
		"ataque": 15,
		"frames": "goblin",
		"cor": Color(1, 0.45, 0.15),
		"escala": 3.0,
		"sprite_folder": "res://img/goblin_side_view_sprite.png"
	},
	# --- Terra ---
	"limo_verde": {"nome": "Limo Verde", "hp": 24, "ataque": 8, "frames": "limo", "cor": Color(1, 1, 1), "escala": 11.0},
	"sapo_mata": {"nome": "Sapo da Mata", "hp": 26, "ataque": 9, "frames": "sapo", "cor": Color(1, 1, 1), "escala": 11.0},
	"esporo": {"nome": "Esporo", "hp": 22, "ataque": 7, "frames": "gosma", "cor": Color(0.5, 0.9, 0.5), "escala": 2.0},
	"besouro_casca": {"nome": "Besouro de Casca", "hp": 28, "ataque": 10, "frames": "goblin", "cor": Color(0.55, 0.4, 0.25), "escala": 2.0},
	"cogumelo_vivo": {"nome": "Cogumelo Vivo", "hp": 24, "ataque": 8, "frames": "gosma", "cor": Color(1, 0.45, 0.35), "escala": 2.0},
	# --- Mar ---
	"peixe_azul": {"nome": "Peixe Azul", "hp": 24, "ataque": 8, "frames": "criatura_azul", "cor": Color(1, 1, 1), "escala": 11.0},
	"sereia": {"nome": "Sereia", "hp": 26, "ataque": 9, "frames": "goblin", "cor": Color(0.5, 0.9, 1), "escala": 2.0},
	"caranguejo": {"nome": "Caranguejo", "hp": 28, "ataque": 10, "frames": "gosma", "cor": Color(1, 0.4, 0.4), "escala": 2.0},
	"polvo": {"nome": "Polvo", "hp": 22, "ataque": 7, "frames": "gosma", "cor": Color(0.7, 0.5, 1), "escala": 2.2},
	"agua_viva": {"nome": "Água-Viva", "hp": 20, "ataque": 6, "frames": "gosma", "cor": Color(0.6, 0.8, 1), "escala": 1.8},
	# --- Gelo ---
	"lobo_branco": {"nome": "Lobo Branco", "hp": 26, "ataque": 9, "frames": "goblin", "cor": Color(0.9, 0.95, 1), "escala": 2.0},
	"golem_gelo": {"nome": "Golem de Gelo", "hp": 28, "ataque": 10, "frames": "gosma", "cor": Color(0.7, 0.9, 1), "escala": 2.2},
	"fada_fria": {"nome": "Fada Fria", "hp": 22, "ataque": 7, "frames": "criatura_azul", "cor": Color(0.6, 0.95, 1), "escala": 11.0},
	"urso_polar": {"nome": "Urso Polar", "hp": 30, "ataque": 11, "frames": "goblin", "cor": Color(0.95, 0.95, 1), "escala": 2.4},
	"neve_viva": {"nome": "Neve Viva", "hp": 20, "ataque": 6, "frames": "gosma", "cor": Color(0.95, 0.95, 1), "escala": 1.8},
	# --- Céu ---
	"grifo": {"nome": "Grifo", "hp": 28, "ataque": 10, "frames": "goblin", "cor": Color(1, 0.85, 0.4), "escala": 2.0},
	"harpia": {"nome": "Harpia", "hp": 24, "ataque": 8, "frames": "morcego", "cor": Color(1, 1, 1), "escala": 11.0},
	"fenix": {"nome": "Fênix", "hp": 26, "ataque": 9, "frames": "goblin", "cor": Color(1, 0.6, 0.2), "escala": 2.0},
	"nuvem": {"nome": "Nuvem", "hp": 20, "ataque": 6, "frames": "gosma", "cor": Color(0.95, 0.95, 1), "escala": 1.8},
	"aguia": {"nome": "Águia", "hp": 26, "ataque": 9, "frames": "goblin", "cor": Color(0.7, 0.55, 0.4), "escala": 2.0},
	# --- Lava ---
	"brasa": {"nome": "Brasa", "hp": 24, "ataque": 8, "frames": "gosma", "cor": Color(1, 0.55, 0.2), "escala": 2.0},
	"salamandra": {"nome": "Salamandra", "hp": 26, "ataque": 9, "frames": "goblin", "cor": Color(1, 0.35, 0.3), "escala": 2.0},
	"morcego_brasa": {"nome": "Morcego de Brasa", "hp": 22, "ataque": 7, "frames": "morcego", "cor": Color(1, 0.55, 0.2), "escala": 11.0},
	"golem_magma": {"nome": "Golem de Magma", "hp": 30, "ataque": 11, "frames": "goblin", "cor": Color(0.7, 0.2, 0.15), "escala": 2.4},
	"lagarto_fogo": {"nome": "Lagarto de Fogo", "hp": 24, "ataque": 8, "frames": "sapo", "cor": Color(1, 0.55, 0.2), "escala": 11.0},
	# --- Sombras ---
	"sombra": {"nome": "Sombra", "hp": 24, "ataque": 8, "frames": "gosma", "cor": Color(0.45, 0.35, 0.7), "escala": 2.0},
	"fantasma": {"nome": "Fantasma", "hp": 20, "ataque": 6, "frames": "gosma", "cor": Color(0.75, 0.75, 0.8), "escala": 1.8},
	"vampiro": {"nome": "Vampiro", "hp": 28, "ataque": 10, "frames": "goblin", "cor": Color(0.7, 0.2, 0.25), "escala": 2.0},
	"zumbi": {"nome": "Zumbi", "hp": 26, "ataque": 9, "frames": "goblin", "cor": Color(0.4, 0.7, 0.4), "escala": 2.0},
	"corvo": {"nome": "Corvo", "hp": 22, "ataque": 7, "frames": "morcego", "cor": Color(0.35, 0.35, 0.5), "escala": 11.0},
	# --- Chefes dos mundos ---
	"golem_pedra": {"nome": "Golem de Pedra", "hp": 60, "ataque": 12, "frames": "goblin", "cor": Color(0.6, 0.6, 0.65), "escala": 3.0},
	"leviata": {"nome": "Leviatã", "hp": 65, "ataque": 13, "frames": "criatura_azul", "cor": Color(0.4, 0.6, 1), "escala": 16.0},
	"gigante_gelo": {"nome": "Gigante de Gelo", "hp": 70, "ataque": 14, "frames": "gosma", "cor": Color(0.6, 0.85, 1), "escala": 3.0},
	"dragao_ceu": {"nome": "Dragão do Céu", "hp": 75, "ataque": 14, "frames": "goblin", "cor": Color(1, 0.75, 0.3), "escala": 3.0},
	"cavaleiro_sombrio": {"nome": "Cavaleiro Sombrio", "hp": 80, "ataque": 15, "frames": "cavaleiro_sombrio", "cor": Color(1, 1, 1), "escala": 8.0},
	# --- Chefe final ---
	"rei_sombrio": {"nome": "Rei Sombrio", "hp": 120, "ataque": 20, "frames": "rei_sombrio", "cor": Color(1, 1, 1), "escala": 5.0}
}

# Zera o progresso de uma partida (chamado ao apertar INICIAR no menu).
func reiniciar_jogo():
	# O nível também zera: volta aos valores iniciais antes de
	# encher a vida e a mana (senão o HP máximo crescido ficaria).
	nivel = 1
	xp = 0
	hp_max = 50
	mp_max = 20
	ataque = 10
	defesa = 5
	hp_atual = hp_max
	mp_atual = mp_max
	escudo = 0
	moedas = 0
	pontos = 0
	inventario = {
		"porcoes": 3,
		"porcoes_mp": 3,
		"magias": ["Fogo Inicial"],
		"equipamentos": ["Espada de Madeira"]
	}
	magias_desbloqueadas = {"fogo": true, "agua": false}
	equipamentos_possuidos = {"espada_ferro": true, "escudo_madeira": false}
	inimigo_atual = "goblin"
	mapa_atual = "vilarejo"
	cena_anterior = "res://MapaMundi.tscn"
	casa_pausa = 1
	tabuleiro_atual = "hub"
	mundo_atual = ""
	chaves = {"terra": false, "mar": false, "gelo": false, "ceu": false, "lava": false, "sombras": false}
	chefe_derrotado = false
	chefe_final_derrotado = false
	# O modo 2 jogadores também zera (a escolha do modo vem depois).
	modo_dois_jogadores = false
	jogador_da_vez = 1
	trocar_vez_ao_voltar = false
	vencedor = 0
	heroi1 = _novo_heroi("masculino")
	heroi2 = _novo_heroi("feminino")
