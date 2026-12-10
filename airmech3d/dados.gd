class_name Dados
## Definições do AirMech 3D (v4). Tudo em código, sem binários.
## dono: 0 = jogador (azul), 1 = inimigo (vermelho), 2 = neutro (cinza).
## preco_moedas: 0 = já é sua; maior que 0 = precisa comprar na loja.
## Mapa de lado (v3): 160 de largura em X por 60 em Z; bases ao
## longo do centro (Z≈0): jogador à esquerda, inimigo à direita.

const TROPAS := {
	"soldado": {"nome": "Soldado", "custo": 20, "hp": 40, "dano": 8, "velocidade": 7.0, "alcance": 3.0, "visao": 14.0, "cooldown": 3.0, "preco_moedas": 0, "area": 0.0, "descricao": "Infantaria rápida. Boa em grupo."},
	"tanque": {"nome": "Tanque Leve", "custo": 35, "hp": 90, "dano": 14, "velocidade": 5.0, "alcance": 3.5, "visao": 13.0, "cooldown": 5.0, "preco_moedas": 0, "area": 0.0, "descricao": "Blindado, segura a linha de frente."},
	"artilharia": {"nome": "Artilharia", "custo": 50, "hp": 30, "dano": 25, "velocidade": 4.0, "alcance": 14.0, "visao": 16.0, "cooldown": 8.0, "preco_moedas": 0, "area": 0.0, "descricao": "Atira de longe. Frágil de perto."},
	"atirador": {"nome": "Atirador", "custo": 30, "hp": 25, "dano": 18, "velocidade": 5.0, "alcance": 18.0, "visao": 20.0, "cooldown": 6.0, "preco_moedas": 200, "area": 0.0, "descricao": "Franco-atirador de longo alcance. Frágil."},
	"fogueteiro": {"nome": "Fogueteiro", "custo": 45, "hp": 50, "dano": 30, "velocidade": 4.0, "alcance": 10.0, "visao": 14.0, "cooldown": 9.0, "preco_moedas": 350, "area": 4.0, "descricao": "Foguetes com dano em área. Lento."},
	"cerco": {"nome": "Canhão de Cerco", "custo": 60, "hp": 70, "dano": 45, "velocidade": 3.0, "alcance": 20.0, "visao": 22.0, "cooldown": 12.0, "preco_moedas": 450, "area": 3.0, "descricao": "Canhão pesado. Demole bases de longe."},
	"engenheiro": {"nome": "Engenheiro", "custo": 25, "hp": 35, "dano": 5, "velocidade": 5.0, "alcance": 3.0, "visao": 10.0, "cooldown": 5.0, "preco_moedas": 250, "area": 0.0, "cura": 4.0, "descricao": "Cura aliados próximos (4 HP/s). Atira pouco."},
	"lanca_misseis": {"nome": "Lança-mísseis", "custo": 55, "hp": 40, "dano": 35, "velocidade": 4.0, "alcance": 16.0, "visao": 18.0, "cooldown": 10.0, "preco_moedas": 550, "area": 5.0, "descricao": "Mísseis com dano em área. Alcance longo."},
	"drone": {"nome": "Drone de Combate", "custo": 35, "hp": 15, "dano": 10, "velocidade": 9.0, "alcance": 8.0, "visao": 14.0, "cooldown": 2.0, "preco_moedas": 300, "area": 0.0, "voa": true, "descricao": "Drone voador, muito rápido e frágil."},
}

const ORDEM_TROPAS := ["soldado", "tanque", "artilharia"]
const ORDEM_TODAS_TROPAS := ["soldado", "tanque", "artilharia", "atirador", "fogueteiro", "cerco", "engenheiro", "lanca_misseis", "drone"]
const ORDEM_TROPAS_LOJA := ["atirador", "fogueteiro", "cerco", "engenheiro", "lanca_misseis", "drone"]

## Naves comandantes: multiplicadores sobre a base do Falcão
## (velocidade 20, HP 120, dano 10, intervalo de ataque 0,8 s).
const NAVES := {
	"falcao": {"nome": "Falcão", "preco": 0, "vel_mult": 1.0, "hp_mult": 1.0, "dano_mult": 1.0, "int_mult": 1.0, "descricao": "Nave padrão, equilibrada em tudo."},
	"trovao": {"nome": "Trovão", "preco": 300, "vel_mult": 1.4, "hp_mult": 0.75, "dano_mult": 1.0, "int_mult": 0.7, "descricao": "Muito rápida, ataque mais veloz, mas frágil."},
	"tita": {"nome": "Titã", "preco": 500, "vel_mult": 0.7, "hp_mult": 1.6, "dano_mult": 1.5, "int_mult": 1.15, "descricao": "Lenta e pesada, mas aguenta tudo e bate forte."},
	"vespa": {"nome": "Vespa", "preco": 180, "vel_mult": 1.7, "hp_mult": 0.6, "dano_mult": 0.9, "int_mult": 1.0, "descricao": "Veloz demais, mas frágil e com dano menor."},
	"colosso": {"nome": "Colosso", "preco": 700, "vel_mult": 0.5, "hp_mult": 2.2, "dano_mult": 1.8, "int_mult": 1.3, "descricao": "Uma fortaleza voadora. Lenta, ataca devagar, destrói tudo."},
	"fenix": {"nome": "Fênix", "preco": 900, "vel_mult": 1.1, "hp_mult": 1.1, "dano_mult": 1.1, "int_mult": 1.0, "regen": 2.0, "descricao": "Regenera HP devagar. Equilibrada, com tons de fogo."},
	"sentinela": {"nome": "Sentinela", "preco": 1100, "vel_mult": 0.8, "hp_mult": 1.8, "dano_mult": 1.2, "int_mult": 1.0, "escudo_passivo": 0.1, "descricao": "Blindada e com escudo passivo (-10% do dano). Lenta."},
}

const ORDEM_NAVES := ["falcao", "trovao", "tita", "vespa", "colosso", "fenix", "sentinela"]

## Skins: só mudam as cores (por código) da nave e das tropas do jogador.
const SKINS := {
	"padrao": {"nome": "Padrão", "preco": 0, "cor": Color(0.25, 0.55, 1.0)},
	"dourada": {"nome": "Dourada", "preco": 150, "cor": Color(1.0, 0.8, 0.2)},
	"carmesim": {"nome": "Carmesim", "preco": 150, "cor": Color(0.85, 0.15, 0.25)},
	"esmeralda": {"nome": "Esmeralda", "preco": 150, "cor": Color(0.15, 0.8, 0.45)},
	"sombra": {"nome": "Sombra", "preco": 200, "cor": Color(0.18, 0.12, 0.3)},
	"oceano": {"nome": "Oceano", "preco": 200, "cor": Color(0.1, 0.6, 0.9)},
	"vulcao": {"nome": "Vulcão", "preco": 250, "cor": Color(0.9, 0.25, 0.1)},
	"selva": {"nome": "Selva", "preco": 250, "cor": Color(0.2, 0.55, 0.2)},
}

const ORDEM_SKINS := ["padrao", "dourada", "carmesim", "esmeralda", "sombra", "oceano", "vulcao", "selva"]

## Poderes especiais da nave (v5): teclas Q/E/F + botões no HUD.
## Custo em energia, cooldown em segundos. A IA usa no Normal e
## no Difícil (nunca no Fácil).
const PODERES := {
	"missil": {"nome": "Míssil Teleguiado", "tecla": "Q", "energia": 30, "cd": 15.0, "dano": 60.0, "descricao": "Míssil de 60 de dano no inimigo mais próximo."},
	"escudo": {"nome": "Escudo", "tecla": "E", "energia": 25, "cd": 20.0, "duracao": 5.0, "descricao": "Invulnerável por 5 s (bolha visível)."},
	"reparo": {"nome": "Reparo de Emergência", "tecla": "F", "energia": 20, "cd": 25.0, "cura": 40.0, "descricao": "Recupera 40 de HP na hora."},
}

const ORDEM_PODERES := ["missil", "escudo", "reparo"]

## Chefe do Sobrevivência (v5): "Destruidor" na onda 10 e, no
## infinito, de novo a cada 5 ondas (15, 20, ...).
const CHEFE_NOME := "Destruidor"
const CHEFE_HP := 800.0
const CHEFE_DANO := 25.0
const CHEFE_VELOCIDADE := 10.0
const CHEFE_INTERVALO_INVOCAR := 20.0
const CHEFE_ESCOLTA := ["soldado", "tanque", "artilharia", "soldado"]

## Dificuldade da IA (v3): vale para Campanha, Batalha Rápida e
## Sobrevivência (escala as ondas). Persistida no config.
const DIFICULDADES := {
	"facil": {"nome": "Fácil", "spawn_mult": 1.5, "hp_mult": 0.8, "dano_mult": 0.8},
	"normal": {"nome": "Normal", "spawn_mult": 1.0, "hp_mult": 1.0, "dano_mult": 1.0},
	"dificil": {"nome": "Difícil", "spawn_mult": 0.7, "hp_mult": 1.25, "dano_mult": 1.25},
}

const ORDEM_DIFICULDADES := ["facil", "normal", "dificil"]

## Mapas de campanha: tema, intervalo de spawn da IA, multiplicador de
## HP das tropas inimigas, posições das bases neutras e desbloqueio.
const MAPAS := {
	"mapa1": {"nome": "Planície", "tema": "planicie", "intervalo_ia": 9.0, "hp_mult_inimigo": 1.0, "proximo": "mapa2", "neutras": [Vector2(-20, 0), Vector2(20, 0)]},
	"mapa2": {"nome": "Deserto", "tema": "deserto", "intervalo_ia": 8.0, "hp_mult_inimigo": 1.1, "proximo": "mapa3", "neutras": [Vector2(-22, 6), Vector2(22, -6)]},
	"mapa3": {"nome": "Neve", "tema": "neve", "intervalo_ia": 7.0, "hp_mult_inimigo": 1.2, "proximo": "mapa4", "neutras": [Vector2(-20, -6), Vector2(20, 6)]},
	"mapa4": {"nome": "Vulcão", "tema": "vulcao", "intervalo_ia": 6.0, "hp_mult_inimigo": 1.3, "proximo": "mapa5", "neutras": [Vector2(-22, -6), Vector2(22, 6)]},
	"mapa5": {"nome": "Selva", "tema": "selva", "intervalo_ia": 5.0, "hp_mult_inimigo": 1.4, "proximo": "", "neutras": [Vector2(-22, 6), Vector2(22, -6)]},
}

const ORDEM_MAPAS := ["mapa1", "mapa2", "mapa3", "mapa4", "mapa5"]

## Sobrevivência (v3): 10 ondas para vencer (depois, infinito).
const SOBREVIVENCIA_ONDAS_VITORIA := 10
const SOBREVIVENCIA_PREPARO := 10.0
const MOEDAS_POR_ONDA := 20
const MOEDAS_VITORIA_SOBREVIVENCIA := 100

## Missões diárias (v4): as mesmas 3 para todo mundo naquele dia,
## resetadas à meia-noite (a data é a chave). tipo "soma" acumula
## (vitórias); tipo "max" guarda o melhor da partida (neutras num
## só jogo, maior onda sobrevivida).
const MISSOES := {
	"vencer_batalha": {"nome": "Vença 1 batalha", "descricao": "Vença qualquer partida.", "meta": 1, "recompensa": 50, "tipo": "soma"},
	"capturar_neutras": {"nome": "Capture 2 bases neutras numa partida", "descricao": "Capture as 2 bases neutras no mesmo jogo.", "meta": 2, "recompensa": 75, "tipo": "max"},
	"onda5": {"nome": "Sobreviva até a onda 5 no Sobrevivência", "descricao": "Chegue à onda 5 sem perder a base.", "meta": 5, "recompensa": 100, "tipo": "max"},
}

const ORDEM_MISSOES := ["vencer_batalha", "capturar_neutras", "onda5"]

const CORES_DONO := {
	0: Color(0.25, 0.55, 1.0),
	1: Color(1.0, 0.3, 0.2),
	2: Color(0.65, 0.65, 0.7),
}

const NOMES_DONO := {0: "Jogador", 1: "Inimigo", 2: "Neutro"}
