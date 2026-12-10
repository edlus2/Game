class_name Dados
## Definições do AirMech 3D (v2). Tudo em código, sem binários.
## dono: 0 = jogador (azul), 1 = inimigo (vermelho), 2 = neutro (cinza).
## preco_moedas: 0 = já é sua; maior que 0 = precisa comprar na loja.

const TROPAS := {
	"soldado": {"nome": "Soldado", "custo": 20, "hp": 40, "dano": 8, "velocidade": 7.0, "alcance": 3.0, "visao": 14.0, "cooldown": 3.0, "preco_moedas": 0, "area": 0.0, "descricao": "Infantaria rápida. Boa em grupo."},
	"tanque": {"nome": "Tanque Leve", "custo": 35, "hp": 90, "dano": 14, "velocidade": 5.0, "alcance": 3.5, "visao": 13.0, "cooldown": 5.0, "preco_moedas": 0, "area": 0.0, "descricao": "Blindado, segura a linha de frente."},
	"artilharia": {"nome": "Artilharia", "custo": 50, "hp": 30, "dano": 25, "velocidade": 4.0, "alcance": 14.0, "visao": 16.0, "cooldown": 8.0, "preco_moedas": 0, "area": 0.0, "descricao": "Atira de longe. Frágil de perto."},
	"atirador": {"nome": "Atirador", "custo": 30, "hp": 25, "dano": 18, "velocidade": 5.0, "alcance": 18.0, "visao": 20.0, "cooldown": 6.0, "preco_moedas": 200, "area": 0.0, "descricao": "Franco-atirador de longo alcance. Frágil."},
	"fogueteiro": {"nome": "Fogueteiro", "custo": 45, "hp": 50, "dano": 30, "velocidade": 4.0, "alcance": 10.0, "visao": 14.0, "cooldown": 9.0, "preco_moedas": 350, "area": 4.0, "descricao": "Foguetes com dano em área. Lento."},
}

const ORDEM_TROPAS := ["soldado", "tanque", "artilharia"]
const ORDEM_TODAS_TROPAS := ["soldado", "tanque", "artilharia", "atirador", "fogueteiro"]

## Naves comandantes: multiplicadores sobre a base do Falcão
## (velocidade 20, HP 120, dano 10, intervalo de ataque 0,8 s).
const NAVES := {
	"falcao": {"nome": "Falcão", "preco": 0, "vel_mult": 1.0, "hp_mult": 1.0, "dano_mult": 1.0, "int_mult": 1.0, "descricao": "Nave padrão, equilibrada em tudo."},
	"trovao": {"nome": "Trovão", "preco": 300, "vel_mult": 1.4, "hp_mult": 0.75, "dano_mult": 1.0, "int_mult": 0.7, "descricao": "Muito rápida, ataque mais veloz, mas frágil."},
	"tita": {"nome": "Titã", "preco": 500, "vel_mult": 0.7, "hp_mult": 1.6, "dano_mult": 1.5, "int_mult": 1.15, "descricao": "Lenta e pesada, mas aguenta tudo e bate forte."},
}

const ORDEM_NAVES := ["falcao", "trovao", "tita"]

## Skins: só mudam as cores (por código) da nave e das tropas do jogador.
const SKINS := {
	"padrao": {"nome": "Padrão", "preco": 0, "cor": Color(0.25, 0.55, 1.0)},
	"dourada": {"nome": "Dourada", "preco": 150, "cor": Color(1.0, 0.8, 0.2)},
	"carmesim": {"nome": "Carmesim", "preco": 150, "cor": Color(0.85, 0.15, 0.25)},
	"esmeralda": {"nome": "Esmeralda", "preco": 150, "cor": Color(0.15, 0.8, 0.45)},
}

const ORDEM_SKINS := ["padrao", "dourada", "carmesim", "esmeralda"]

## Mapas de campanha: tema, intervalo de spawn da IA, multiplicador de
## HP das tropas inimigas, posições das bases neutras e desbloqueio.
const MAPAS := {
	"mapa1": {"nome": "Planície", "tema": "planicie", "intervalo_ia": 9.0, "hp_mult_inimigo": 1.0, "proximo": "mapa2", "neutras": [Vector2(-32, 0), Vector2(32, 0)]},
	"mapa2": {"nome": "Deserto", "tema": "deserto", "intervalo_ia": 8.0, "hp_mult_inimigo": 1.1, "proximo": "mapa3", "neutras": [Vector2(-36, 8), Vector2(36, -8)]},
	"mapa3": {"nome": "Neve", "tema": "neve", "intervalo_ia": 7.0, "hp_mult_inimigo": 1.2, "proximo": "", "neutras": [Vector2(-30, -10), Vector2(30, 10)]},
}

const ORDEM_MAPAS := ["mapa1", "mapa2", "mapa3"]

const CORES_DONO := {
	0: Color(0.25, 0.55, 1.0),
	1: Color(1.0, 0.3, 0.2),
	2: Color(0.65, 0.65, 0.7),
}

const NOMES_DONO := {0: "Jogador", 1: "Inimigo", 2: "Neutro"}
