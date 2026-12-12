class_name Dados
## Definições do AirMech 3D (v23: somente Livre, Labirinto e Onda). Tudo em código, sem binários.
## dono: 0 = jogador (azul), 1 = inimigo (vermelho), 2 = neutro (cinza).
## preco_moedas: 0 = já é sua; maior que 0 = precisa comprar na loja.
## Mapa de lado (v3): 160 de largura em X por 60 em Z; bases ao
## longo do centro (Z≈0): jogador à esquerda, inimigo à direita.

const TROPAS := {
	"soldado": {"nome": "Soldado", "custo": 20, "hp": 40, "dano": 8, "velocidade": 7.0, "alcance": 3.0, "visao": 14.0, "cooldown": 3.0, "preco_moedas": 0, "area": 0.0, "descricao": "Infantaria rápida. Boa em grupo."},
	"tanque": {"nome": "Tanque Leve", "custo": 35, "hp": 90, "dano": 14, "velocidade": 5.0, "alcance": 3.5, "visao": 13.0, "cooldown": 5.0, "preco_moedas": 0, "area": 0.0, "descricao": "Blindado, segura a linha de frente."},
	"artilharia": {"nome": "Artilharia", "custo": 50, "hp": 30, "dano": 25, "velocidade": 4.0, "alcance": 14.0, "visao": 16.0, "cooldown": 8.0, "preco_moedas": 0, "area": 0.0, "descricao": "Atira de longe. Frágil de perto."},
	"atirador": {"nome": "Atirador", "custo": 32, "hp": 25, "dano": 16, "velocidade": 5.0, "alcance": 18.0, "visao": 20.0, "cooldown": 6.0, "preco_moedas": 200, "area": 0.0, "descricao": "Franco-atirador de longo alcance. Frágil."},
	"fogueteiro": {"nome": "Fogueteiro", "custo": 45, "hp": 50, "dano": 26, "velocidade": 4.0, "alcance": 10.0, "visao": 14.0, "cooldown": 9.0, "preco_moedas": 350, "area": 4.0, "descricao": "Foguetes com dano em área. Lento."},
	"cerco": {"nome": "Canhão de Cerco", "custo": 65, "hp": 70, "dano": 40, "velocidade": 3.0, "alcance": 20.0, "visao": 22.0, "cooldown": 12.0, "preco_moedas": 450, "area": 3.0, "descricao": "Canhão pesado. Demole bases de longe."},
	"engenheiro": {"nome": "Engenheiro", "custo": 25, "hp": 35, "dano": 5, "velocidade": 5.0, "alcance": 3.0, "visao": 10.0, "cooldown": 5.0, "preco_moedas": 250, "area": 0.0, "cura": 5.0, "descricao": "Cura aliados próximos (5 HP/s). Atira pouco."},
	"lanca_misseis": {"nome": "Lança-mísseis", "custo": 55, "hp": 40, "dano": 32, "velocidade": 4.0, "alcance": 16.0, "visao": 18.0, "cooldown": 10.0, "preco_moedas": 550, "area": 5.0, "descricao": "Mísseis com dano em área. Alcance longo."},
	"drone": {"nome": "Drone de Combate", "custo": 35, "hp": 18, "dano": 10, "velocidade": 9.0, "alcance": 8.0, "visao": 14.0, "cooldown": 2.0, "preco_moedas": 300, "area": 0.0, "voa": true, "descricao": "Drone voador, muito rápido e frágil."},
	"bombardeiro": {"nome": "Bombardeiro", "custo": 60, "hp": 45, "dano": 44, "velocidade": 3.0, "alcance": 12.0, "visao": 16.0, "cooldown": 12.0, "preco_moedas": 600, "area": 5.0, "voa": true, "descricao": "Bombardeio pesado em área. Lento e voa."},
	"caca": {"nome": "Caça", "custo": 40, "hp": 24, "dano": 12, "velocidade": 10.0, "alcance": 10.0, "visao": 16.0, "cooldown": 2.0, "preco_moedas": 450, "area": 0.0, "voa": true, "descricao": "Muito rápido; +50% de dano contra naves no ar."},
	"tanque_pesado": {"nome": "Tanque Pesado", "custo": 70, "hp": 180, "dano": 20, "velocidade": 2.8, "alcance": 4.0, "visao": 12.0, "cooldown": 6.0, "preco_moedas": 500, "area": 0.0, "descricao": "Muito resistente e lento. Segura tudo na frente."},
	"lanca_chamas": {"nome": "Lança-chamas", "custo": 30, "hp": 45, "dano": 7, "velocidade": 5.0, "alcance": 5.0, "visao": 12.0, "cooldown": 1.0, "preco_moedas": 400, "area": 3.0, "intervalo_ataque": 0.5, "descricao": "Jato de fogo em área, a cada 0,5 s. Ótimo contra grupos."},
	# Tropas novas da v11: Antiaérea (só acerta voadores) e Médico
	# de Combate (não ataca, cura aliados). Preços iniciais (chute).
	"antiaerea": {"nome": "Antiaérea", "custo": 40, "hp": 60, "dano": 28, "velocidade": 4.0, "alcance": 12.0, "visao": 16.0, "cooldown": 3.0, "preco_moedas": 600, "area": 0.0, "antiaerea": true, "descricao": "Só acerta unidades voadoras. Ignora alvos terrestres."},
	"medico": {"nome": "Médico de Combate", "custo": 35, "hp": 50, "dano": 0, "velocidade": 5.0, "alcance": 3.0, "visao": 10.0, "cooldown": 2.0, "preco_moedas": 500, "area": 0.0, "cura": 7.0, "cura_raio": 6.0, "descricao": "Não ataca. Cura aliados próximos (7 HP/s)."},
	# Tropas novas da v15. Preços iniciais (chute): Robô de Assalto
	# é o tanque corpo a corpo; Lança-granadas acerta grupos em área.
	"robo_assalto": {"nome": "Robô de Assalto", "custo": 50, "hp": 110, "dano": 18, "velocidade": 6.0, "alcance": 2.0, "visao": 13.0, "cooldown": 4.0, "preco_moedas": 700, "area": 0.0, "descricao": "Robô blindado corpo a corpo. Aguenta a linha de frente e esmaga de perto."},
	"lanca_granadas": {"nome": "Lança-granadas", "custo": 45, "hp": 55, "dano": 15, "velocidade": 4.0, "alcance": 9.0, "visao": 13.0, "cooldown": 3.0, "preco_moedas": 550, "area": 4.0, "descricao": "Granadas com dano em área de 4 m. Ótimo contra grupos juntos."},
	# Tropas novas da v17. Preços iniciais (chute): Atirador de
	# Elite é o tiro certeiro de longe (o "Atirador" comum já
	# existia); Muralha Móvel não ataca — avança na frente do
	# grupo absorvendo o dano (inimigos miram nela primeiro).
	"atirador_elite": {"nome": "Atirador de Elite", "custo": 45, "hp": 40, "dano": 35, "velocidade": 4.0, "alcance": 16.0, "visao": 19.0, "cooldown": 3.0, "preco_moedas": 600, "area": 0.0, "intervalo_ataque": 1.6, "descricao": "Tiro certeiro de longe: 35 de dano a 16 m. Frágil de perto."},
	"muralha_movel": {"nome": "Muralha Móvel", "custo": 45, "hp": 330, "dano": 0, "velocidade": 2.0, "alcance": 3.0, "visao": 10.0, "cooldown": 6.0, "preco_moedas": 500, "area": 0.0, "descricao": "Blindado gigante sem ataque: avança na frente absorvendo o dano do grupo."},
}

const ORDEM_TROPAS := ["soldado", "tanque", "artilharia"]
const ORDEM_TODAS_TROPAS := ["soldado", "tanque", "artilharia", "atirador", "fogueteiro", "cerco", "engenheiro", "lanca_misseis", "drone", "bombardeiro", "caca", "tanque_pesado", "lanca_chamas", "antiaerea", "medico", "robo_assalto", "lanca_granadas", "atirador_elite", "muralha_movel"]
const ORDEM_TROPAS_LOJA := ["atirador", "fogueteiro", "cerco", "engenheiro", "lanca_misseis", "drone", "bombardeiro", "caca", "tanque_pesado", "lanca_chamas", "antiaerea", "medico", "robo_assalto", "lanca_granadas", "atirador_elite", "muralha_movel"]

## Naves comandantes: multiplicadores sobre a base do Falcão
## (velocidade 20, HP 120, dano 10, intervalo de ataque 0,8 s).
const NAVES := {
	"falcao": {"nome": "Falcão", "preco": 0, "vel_mult": 1.0, "hp_mult": 1.0, "dano_mult": 1.0, "int_mult": 1.0, "descricao": "Nave padrão, equilibrada em tudo."},
	"trovao": {"nome": "Trovão", "preco": 300, "vel_mult": 1.4, "hp_mult": 0.75, "dano_mult": 1.0, "int_mult": 0.7, "descricao": "Muito rápida, ataque mais veloz, mas frágil."},
	"tita": {"nome": "Titã", "preco": 500, "vel_mult": 0.7, "hp_mult": 1.6, "dano_mult": 1.5, "int_mult": 1.15, "descricao": "Lenta e pesada, mas aguenta tudo e bate forte."},
	"vespa": {"nome": "Vespa", "preco": 250, "vel_mult": 1.7, "hp_mult": 0.6, "dano_mult": 0.9, "int_mult": 1.0, "descricao": "Veloz demais, mas frágil e com dano menor."},
	"colosso": {"nome": "Colosso", "preco": 850, "vel_mult": 0.5, "hp_mult": 2.2, "dano_mult": 1.8, "int_mult": 1.3, "descricao": "Uma fortaleza voadora. Lenta, ataca devagar, destrói tudo."},
	"fenix": {"nome": "Fênix", "preco": 900, "vel_mult": 1.1, "hp_mult": 1.1, "dano_mult": 1.1, "int_mult": 1.0, "regen": 2.5, "descricao": "Regenera HP devagar. Equilibrada, com tons de fogo."},
	"sentinela": {"nome": "Sentinela", "preco": 1100, "vel_mult": 0.8, "hp_mult": 1.8, "dano_mult": 1.2, "int_mult": 1.0, "escudo_passivo": 0.15, "descricao": "Blindada e com escudo passivo (-15% do dano). Lenta."},
	# Naves novas da v10: Relâmpago (muito rápida e frágil) e
	# Fortaleza (muito lenta e resistente). Preços iniciais (chute).
	"relampago": {"nome": "Relâmpago", "preco": 1200, "vel_mult": 1.9, "hp_mult": 0.7, "dano_mult": 1.1, "int_mult": 0.65, "descricao": "Veloz demais, ataque rápido, mas frágil. A nave mais rápida do jogo."},
	"fortaleza": {"nome": "Fortaleza", "preco": 1500, "vel_mult": 0.4, "hp_mult": 2.5, "dano_mult": 1.45, "int_mult": 1.3, "descricao": "Muito lenta e resistente: a maior blindagem do jogo, dano forte."},
	# Naves novas da v12: Libélula (metralhadora voadora: muito
	# rápida, ataque rapidíssimo, frágil) e Mamute (dano devastador
	# e lento). Os nomes "Vespa"/"Colosso" já existiam na loja
	# desde a v2, então as novas ganharam nomes próprios.
	# Preços iniciais (chute).
	"libelula": {"nome": "Libélula", "preco": 1050, "vel_mult": 1.7, "hp_mult": 0.6, "dano_mult": 0.8, "int_mult": 0.5, "descricao": "Metralhadora voadora: veloz e com ataque rapidíssimo, mas frágil."},
	"mamute": {"nome": "Mamute", "preco": 1600, "vel_mult": 0.5, "hp_mult": 1.8, "dano_mult": 2.3, "int_mult": 1.6, "descricao": "Ataque lento e devastador, muita blindagem. Uma muralha com canhão."},
	# Naves novas da v16. Preços iniciais (chute): Condor forte e
	# equilibrada; Arraia lenta, blindada e com tiro em área.
	"condor": {"nome": "Condor", "preco": 1100, "vel_mult": 0.9, "hp_mult": 1.2, "dano_mult": 1.3, "int_mult": 1.0, "descricao": "Asas enormes, dano +30% e HP +20%; velocidade -10%. Forte e equilibrada."},
	"arraia": {"nome": "Arraia", "preco": 1400, "vel_mult": 0.8, "hp_mult": 1.4, "dano_mult": 1.0, "int_mult": 1.0, "area_ataque": 3.5, "descricao": "HP +40%, velocidade -20% e ataque em área pequena ao redor do alvo."},
}

const ORDEM_NAVES := ["falcao", "trovao", "tita", "vespa", "colosso", "fenix", "sentinela", "relampago", "fortaleza", "libelula", "mamute", "condor", "arraia"]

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
	# Skins por conquista (v9): não são compradas — desbloqueiam ao
	# cumprir o requisito e aparecem na loja para equipar sem custo.
	"cacador": {"nome": "Caçador", "preco": 0, "cor": Color(0.55, 0.45, 0.12)},
	"lenda": {"nome": "Lenda Viva", "preco": 0, "cor": Color(0.95, 0.95, 0.98)},
	"campeao": {"nome": "Campeão", "preco": 0, "cor": Color(0.15, 0.25, 0.9)},
	# Skins novas da v11 (compráveis, com efeito visual animado por
	# código na nave: "efeito" diz a animação — ver nave.gd).
	"neon": {"nome": "Neon", "preco": 400, "cor": Color(0.0, 0.9, 1.0), "efeito": "neon"},
	"camuflagem": {"nome": "Camuflagem", "preco": 300, "cor": Color(0.25, 0.45, 0.2), "efeito": "camuflagem"},
	"galaxia": {"nome": "Galáxia", "preco": 600, "cor": Color(0.16, 0.08, 0.35), "efeito": "galaxia"},
	# Skins animadas novas da v17 (compráveis, efeito por código).
	"fogo": {"nome": "Fogo", "preco": 500, "cor": Color(0.95, 0.38, 0.08), "efeito": "fogo"},
	"gelo": {"nome": "Gelo", "preco": 500, "cor": Color(0.55, 0.85, 1.0), "efeito": "gelo"},
	"arco_iris": {"nome": "Arco-Íris", "preco": 800, "cor": Color(0.95, 0.30, 0.55), "efeito": "arco_iris"},
}

const ORDEM_SKINS := ["padrao", "dourada", "carmesim", "esmeralda", "sombra", "oceano", "vulcao", "selva", "cacador", "lenda", "campeao", "neon", "camuflagem", "galaxia", "fogo", "gelo", "arco_iris"]

## Requisito de cada skin por conquista (v9): "tipo" é "conquista"
## (id em Dados.CONQUISTAS) ou "patente" (nome em Dados.PATENTES).
const SKINS_CONQUISTA := {
	"cacador": {"tipo": "conquista", "id": "cacador_chefes", "requisito": "Derrote o Destruidor"},
	"lenda": {"tipo": "patente", "id": "Lenda", "requisito": "Chegue à patente Lenda"},
	"campeao": {"tipo": "conquista", "id": "sobrevivente", "requisito": "Chegue à onda 10 no modo Onda"},
}

## Poderes especiais da nave (v5): teclas Q/E/F + botões no HUD.
## Custo em energia, cooldown em segundos. A IA usa no Normal e
## no Difícil (nunca no Fácil).
const PODERES := {
	"missil": {"nome": "Míssil Teleguiado", "tecla": "Q", "energia": 30, "cd": 15.0, "dano": 65.0, "descricao": "Míssil de 65 de dano no inimigo mais próximo."},
	"escudo": {"nome": "Escudo", "tecla": "E", "energia": 25, "cd": 18.0, "duracao": 5.0, "descricao": "Invulnerável por 5 s (bolha visível)."},
	"reparo": {"nome": "Reparo de Emergência", "tecla": "F", "energia": 20, "cd": 22.0, "cura": 55.0, "descricao": "Recupera 55 de HP na hora."},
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

## Chefes do Sobrevivência (v8): a onda do chefe usa um tipo por
## onda — Destruidor na 10, Rainha na 15, Titã na 20 e depois o
## ciclo repete a cada 5 ondas (Destruidor 25, Rainha 30, Titã 35...).
## "invocar_tipos" são as tropas que o chefe invoca periodicamente;
## "resistente_missil" (Titã) faz o míssil dar metade do dano.
## Chefes novos da v11: Leviatã do Pântano na onda 25 (nuvem de
## veneno a cada 6 s: 5 de dano/s por 4 s em quem estiver no raio
## de 10 m) e Núcleo Ômega na onda 30 (escudo regenerativo de 175
## que volta após 8 s sem tomar dano; invoca 2 soldados a cada
## 10 s). Chefes novos da v16: Serpente de Lava na onda 35
## (rastro de fogo de 5 s, 8 HP/s) e Rainha do Gelo na onda 40
## (onda de gelo a cada 8 s: congela por 2 s num raio de 12 m).
## Depois da 40, o ciclo alterna os 7 chefes a cada 5 ondas.
const CHEFES := {
	"destruidor": {"nome": "Destruidor", "hp": 800.0, "dano": 25.0, "velocidade": 10.0, "escala": 2.2, "cor": Color(0.5, 0.12, 0.65), "invocar_intervalo": 20.0, "invocar_qtd": 2, "invocar_tipos": ["soldado", "tanque"], "escolta": ["soldado", "tanque", "artilharia", "soldado"], "resistente_missil": false},
	"rainha": {"nome": "Rainha da Colmeia", "hp": 700.0, "dano": 18.0, "velocidade": 14.0, "escala": 1.9, "cor": Color(0.65, 0.15, 0.8), "invocar_intervalo": 15.0, "invocar_qtd": 3, "invocar_tipos": ["drone", "drone", "drone"], "escolta": ["drone", "drone", "soldado", "soldado"], "resistente_missil": false},
	"tita": {"nome": "Titã de Aço", "hp": 1200.0, "dano": 36.0, "velocidade": 6.0, "escala": 2.8, "cor": Color(0.55, 0.55, 0.6), "invocar_intervalo": 25.0, "invocar_qtd": 2, "invocar_tipos": ["soldado", "tanque"], "escolta": ["tanque", "tanque", "soldado", "soldado"], "resistente_missil": true},
	"leviata": {"nome": "Leviatã do Pântano", "hp": 950.0, "dano": 22.0, "velocidade": 8.0, "escala": 2.4, "cor": Color(0.15, 0.5, 0.25), "invocar_intervalo": 20.0, "invocar_qtd": 0, "invocar_tipos": ["soldado"], "escolta": ["soldado", "tanque", "soldado", "soldado"], "resistente_missil": false, "veneno_intervalo": 6.0, "veneno_dps": 5.0, "veneno_duracao": 4.0, "veneno_raio": 10.0},
	"omega": {"nome": "Núcleo Ômega", "hp": 1500.0, "dano": 30.0, "velocidade": 7.0, "escala": 2.6, "cor": Color(0.55, 0.2, 0.9), "invocar_intervalo": 10.0, "invocar_qtd": 2, "invocar_tipos": ["soldado", "soldado"], "escolta": ["soldado", "tanque", "tanque", "soldado"], "resistente_missil": false, "escudo": 175.0, "escudo_regen_tempo": 8.0},
	"serpente": {"nome": "Serpente de Lava", "hp": 1150.0, "dano": 22.0, "velocidade": 9.0, "escala": 2.3, "cor": Color(0.95, 0.32, 0.06), "invocar_intervalo": 22.0, "invocar_qtd": 2, "invocar_tipos": ["soldado", "fogueteiro"], "escolta": ["soldado", "tanque", "fogueteiro", "soldado"], "resistente_missil": false, "fogo_duracao": 5.0, "fogo_dps": 8.0, "fogo_raio": 2.4},
	"rainha_gelo": {"nome": "Rainha do Gelo", "hp": 1300.0, "dano": 24.0, "velocidade": 7.0, "escala": 2.5, "cor": Color(0.35, 0.75, 1.0), "invocar_intervalo": 20.0, "invocar_qtd": 2, "invocar_tipos": ["atirador", "soldado"], "escolta": ["atirador", "tanque", "soldado", "soldado"], "resistente_missil": false, "gelo_intervalo": 8.0, "gelo_duracao": 2.0, "gelo_raio": 12.0},
}

const ORDEM_CHEFES := ["destruidor", "rainha", "tita", "leviata", "omega", "serpente", "rainha_gelo"]

## Rei da Colina (v8): base central neutra e fortificada (HP 200);
## quem segurar ela por 60 s acumulados vence a partida.
const COLINA_TEMPO_VITORIA := 60.0
const COLINA_HP := 200.0
const COLINA_POS := Vector2(0, 0)

## Patentes e XP (v8): vitória +100 XP, derrota +30, cada onda
## sobrevivida +10, cada base neutra capturada +15, cada chefe
## derrotado +150. Ao subir de patente, +100 moedas.
const XP_VITORIA := 100
const XP_DERROTA := 40
const XP_POR_ONDA := 10
const XP_POR_NEUTRA := 15
const XP_POR_CHEFE := 150
const MOEDAS_SUBIR_PATENTE := 100
const PATENTES := [
	{"nome": "Recruta", "xp": 0},
	{"nome": "Soldado", "xp": 300},
	{"nome": "Cabo", "xp": 700},
	{"nome": "Sargento", "xp": 1300},
	{"nome": "Capitão", "xp": 2200},
	{"nome": "Major", "xp": 3500},
	{"nome": "Coronel", "xp": 5500},
	{"nome": "Comandante", "xp": 8500},
	{"nome": "Lenda", "xp": 13000},
]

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
	"mapa5": {"nome": "Selva", "tema": "selva", "intervalo_ia": 5.0, "hp_mult_inimigo": 1.4, "proximo": "mapa6", "neutras": [Vector2(-22, 6), Vector2(22, -6)]},
	# Mapa 6 - Pântano (v10): IA com spawn a cada 4,5 s e +50% de HP.
	"mapa6": {"nome": "Pântano", "tema": "pantano", "intervalo_ia": 4.5, "hp_mult_inimigo": 1.5, "proximo": "mapa7", "neutras": [Vector2(-22, -6), Vector2(22, 6)]},
	# Mapa 7 - Estação Orbital (v12): IA com spawn a cada 4,25 s e
	# +65% de HP (v19; era +75%). Na v15 ela desbloqueia a Cidade em Ruínas.
	"mapa7": {"nome": "Estação Orbital", "tema": "orbital", "intervalo_ia": 4.25, "hp_mult_inimigo": 1.65, "proximo": "mapa8", "neutras": [Vector2(-22, 6), Vector2(22, -6)]},
	# Mapa 8 - Cidade em Ruínas (v15): ruas de asfalto, prédios
	# quebrados e escombros; a IA mais forte da campanha (spawn a
	# cada 3,75 s e +85% de HP (v19; era 3,5 s e +100%)). Três bases neutras no meio da cidade.
	"mapa8": {"nome": "Cidade em Ruínas", "tema": "cidade", "intervalo_ia": 3.75, "hp_mult_inimigo": 1.85, "proximo": "mapa9", "neutras": [Vector2(-24, -6), Vector2(0, 8), Vector2(24, -6)]},
	# Mapa 9 - Ilha Tropical (v17): areia clara, mar ao redor com
	# ondas animadas, palmeiras, farol com luz girando, barcos
	# encalhados e conchas; brisa com gaivotas e música praiana.
	# A IA mais forte da campanha: spawn a cada 3,25 s e +105% de HP (v19; era 3 s e +125%).
	"mapa9": {"nome": "Ilha Tropical", "tema": "ilha", "intervalo_ia": 3.25, "hp_mult_inimigo": 2.05, "proximo": "", "neutras": [Vector2(-24, 6), Vector2(0, -8), Vector2(24, 6)]},
}

const ORDEM_MAPAS := ["mapa1", "mapa2", "mapa3", "mapa4", "mapa5", "mapa6", "mapa7", "mapa8", "mapa9"]

## Sobrevivência (v3): 10 ondas para vencer (depois, infinito).
const SOBREVIVENCIA_ONDAS_VITORIA := 10
const SOBREVIVENCIA_PREPARO := 10.0
const MOEDAS_POR_ONDA := 20
const MOEDAS_VITORIA_SOBREVIVENCIA := 100

## Modo Onda (v23): ondas infinitas no mapa escolhido, chefe a
## cada 5 ondas no ciclo dos 7 chefes. +20 moedas por onda
## vencida e +50 por chefe derrotado; recorde salvo no config.
const ONDA_PREPARO := 10.0
const ONDA_MOEDAS_POR_ONDA := 20
const ONDA_MOEDAS_POR_CHEFE := 50

## Boss Rush (v10; 7 chefes na v16): só chefes, um atrás do
## outro — Destruidor, Rainha da Colmeia, Titã de Aço, Leviatã
## do Pântano, Núcleo Ômega, Serpente de Lava e Rainha do Gelo.
## Entre as lutas, 10 s de preparo e a nave recupera +50% do HP
## máx. Cada chefe dá +100 moedas; vencer os 7 paga +500 extras (v19; era +700)
## (total +1200) e a conquista
## "Caçador de Chefes Lendário" (quem já tinha a conquista dos 3
## chefes mantém). A derrota em qualquer chefe encerra mostrando
## até onde chegou. Arena da Planície, sem bases neutras.
const BOSS_RUSH_PREPARO := 10.0
const BOSS_RUSH_MOEDAS_POR_CHEFE := 100
const BOSS_RUSH_PREMIO := 500

## Defesa da Base (v12; 2P cooperativo na v15): defender só a
## base da esquerda contra ondas cada vez mais fortes vindas da
## direita (sem base inimiga para atacar). Cada onda vencida paga
## +20 moedas; a cada 5 ondas vem um chefe (ciclo dos 7). Acaba
## quando a base cai; os recordes 1P e 2P ficam salvos separados
## no config. As bases neutras existem e podem ser capturadas
## para gerar energia extra.
const DEFESA_PREPARO := 10.0
const DEFESA_MOEDAS_POR_ONDA := 20

## Missões da História (v12; capítulos 6 a 10 na v15): 10
## capítulos jogáveis com objetivo próprio e diálogo curto
## antes/depois. Desbloqueiam em sequência; a recompensa cresce
## com o capítulo (v22: primeira vitória 130→220, repetir
## 45→90 — capítulo difícil paga mais, como o bônus de mapa da
## v19). O HUD mostra o objetivo
## e o progresso durante a missão. "neutras" (opcional) troca só
## as bases neutras daquela missão, sem mudar o mapa da campanha;
## "chefe" diz qual chefe entra nas missões de derrotar chefe.
const MISSAO_RECOMPENSA_PRIMEIRA := 150 # Base antiga (v22 usa a função abaixo).
const MISSAO_RECOMPENSA_REPETIR := 50

## Recompensa de um capítulo das Missões da História (v22):
## cresce com o capítulo — primeira vitória de 130 (Cap. 1) a
## 220 (Cap. 10); repetir, de 45 a 90.
static func recompensa_missao(capitulo: int, primeira: bool) -> int:
	var cap := clampi(capitulo, 1, 10)
	return 120 + 10 * cap if primeira else 40 + 5 * cap
const MISSOES_HISTORIA := [
	{
		"nome": "Primeiro Contato", "mapa": "mapa1", "tipo": "capturar", "meta": 2,
		"objetivo": "Capture 2 bases neutras",
		"antes": [
			["azul", "Primeiro contato com o exército da General. Antes de atacar, precisamos de bases: capture as duas bases neutras da Planície."],
			["vermelha", "Meus guardas protegem cada base, Comandante. Venha pegá-las, se conseguir."],
		],
		"depois": [
			["azul", "As duas bases são nossas. A Planície tem um ponto de apoio agora."],
			["vermelha", "Isso foi só o começo..."],
			["azul", "Começo aceito, General. Que venha o próximo capítulo."],
		],
	},
	{
		"nome": "Cerco no Deserto", "mapa": "mapa2", "tipo": "derrotar_tropas", "meta": 15,
		"objetivo": "Destrua 15 tropas inimigas",
		"antes": [
			["vermelha", "O Deserto inteiro marcha contra você, Comandante. São tropas demais para contar."],
			["azul", "Então vou contar do meu jeito: destrua 15 tropas inimigas e o cerco quebra."],
		],
		"depois": [
			["azul", "Quinze tropas destruídas. O cerco do Deserto acabou."],
			["vermelha", "Você só atrasou o inevitável."],
		],
	},
	{
		"nome": "Frio e Fogo", "mapa": "mapa3", "tipo": "sobreviver", "meta": 180,
		"objetivo": "Sobreviva 3 minutos defendendo sua base",
		"antes": [
			["azul", "A Neve é o nosso escudo: segure a base por 3 minutos até os reforços chegarem."],
			["vermelha", "Três minutos é tempo demais, Comandante. Minhas tropas vão derreter esse gelo."],
			["azul", "Torretas no gelo e mech na base. Ninguém passa."],
		],
		"depois": [
			["azul", "Três minutos segurando a base. Os reforços chegaram — a Neve é nossa."],
			["vermelha", "O frio me traiu... mas o fogo do Vulcão não vai trair."],
		],
	},
	{
		"nome": "A Fúria do Vulcão", "mapa": "mapa4", "tipo": "derrotar_chefe", "meta": 1, "chefe": "destruidor",
		"objetivo": "Derrote o Destruidor",
		"antes": [
			["vermelha", "O Vulcão esconde a minha maior arma: o Destruidor. Ele vai esmagar a sua frota!"],
			["azul", "Então o objetivo é um só: derrubar o Destruidor."],
			["vermelha", "Ele invoca tropas sem parar. Você vai cair pelo cansaço."],
			["azul", "Guardei os poderes para ele. Pode acordar o monstro."],
		],
		"depois": [
			["azul", "O Destruidor caiu. O Vulcão não assusta mais ninguém."],
			["vermelha", "Impossível... ele era invencível!"],
		],
	},
	{
		"nome": "O Último Bastião", "mapa": "mapa6", "tipo": "capturar_todas", "meta": 2,
		"objetivo": "Capture todas as bases neutras antes de destruir a base inimiga",
		"antes": [
			["azul", "Último bastião, no coração do Pântano. Não basta destruir a base da General: primeiro capture todas as bases neutras, para ela não ter para onde fugir."],
			["vermelha", "Se destruir a minha base antes de tomar as neutras, meus reforços escapam pela névoa. Escolha bem, Comandante."],
		],
		"depois": [
			["azul", "Todas as bases capturadas e a base inimiga destruída. O Pântano está livre."],
			["vermelha", "Você venceu esta batalha... mas eu ainda tenho o céu."],
		],
	},
	# Capítulos 6 a 10 (v15): a guerra continua depois do Pântano.
	{
		# A Selva da campanha tem 2 neutras; nesta missão entram 3
		# bases neutras próprias para o objetivo ser possível.
		"nome": "Maré Alta", "mapa": "mapa5", "tipo": "capturar", "meta": 3,
		"neutras": [Vector2(-26, 6), Vector2(0, -8), Vector2(26, 6)],
		"objetivo": "Capture 3 bases neutras",
		"antes": [
			["azul", "A maré subiu na Selva e abriu três postos novos. Capture as três bases neutras antes que a General feche o rio."],
			["vermelha", "Três bases, Comandante? Você vai se afogar tentando."],
		],
		"depois": [
			["azul", "As três bases são nossas. O rio da Selva está aberto."],
			["vermelha", "Aproveite a maré... ela sempre baixa."],
		],
	},
	{
		"nome": "Noite sem Fim", "mapa": "mapa6", "tipo": "sobreviver", "meta": 240,
		"objetivo": "Sobreviva 4 minutos defendendo sua base",
		"antes": [
			["vermelha", "No Pântano, a noite não acaba, Comandante. Quatro minutos vão parecer uma eternidade."],
			["azul", "Então seguramos a base até o amanhecer. Quatro minutos, sem recuar."],
		],
		"depois": [
			["azul", "Quatro minutos de pé. A noite do Pântano finalmente acabou."],
			["vermelha", "Você sobreviveu... desta vez."],
		],
	},
	{
		"nome": "Duelo Orbital", "mapa": "mapa7", "tipo": "derrotar_tropas", "meta": 25,
		"objetivo": "Destrua 25 tropas inimigas",
		"antes": [
			["vermelha", "Minha frota orbital vai cobrir o céu de destroços, Comandante."],
			["azul", "Pode mandar: destrua 25 tropas inimigas e a órbita fica limpa."],
		],
		"depois": [
			["azul", "Vinte e cinco tropas destruídas. A Estação Orbital está em silêncio."],
			["vermelha", "Minha frota... eu ainda tenho a cidade."],
			["azul", "E nós temos o céu. A cidade é a próxima."],
		],
	},
	{
		"nome": "O Cerco", "mapa": "mapa8", "tipo": "derrotar_chefe", "meta": 1, "chefe": "rainha",
		"objetivo": "Derrote a Rainha da Colmeia",
		"antes": [
			["azul", "A General se refugiou na Cidade em Ruínas e soltou a Rainha da Colmeia entre os prédios."],
			["vermelha", "A Rainha cerca cada rua, Comandante. Ninguém passa pelo cerco."],
		],
		"depois": [
			["azul", "A Rainha da Colmeia caiu. O cerco da cidade quebrou."],
			["vermelha", "Então venha para a última batalha... se tiver coragem."],
		],
	},
	{
		"nome": "A Última Batalha", "mapa": "mapa8", "tipo": "capturar_todas", "meta": 3,
		"objetivo": "Capture todas as bases neutras antes de destruir a base inimiga",
		"antes": [
			["azul", "Última batalha, na Cidade em Ruínas. Capture todas as bases neutras primeiro: a General não pode escapar de novo."],
			["vermelha", "Se destruir a minha base antes de tomar a cidade, eu sumo entre as ruínas."],
			["azul", "Desta vez não há para onde sumir. Todas as bases, depois a sua."],
		],
		"depois": [
			["azul", "Todas as bases capturadas e a base inimiga destruída. A cidade está livre!"],
			["vermelha", "Você venceu, Comandante... desta vez."],
		],
	},
]

## Missões diárias (v4): as mesmas 3 para todo mundo naquele dia,
## resetadas à meia-noite (a data é a chave). tipo "soma" acumula
## (vitórias); tipo "max" guarda o melhor da partida (neutras num
## só jogo, maior onda sobrevivida).
# Recompensas revisadas na v22 (coerentes com o equilíbrio da
# v19: vitória comum paga 100 + bônus, então a missão do dia
# vale um empurrão de verdade, sem virar fonte infinita).
const MISSOES := {
	"vencer_batalha": {"nome": "Vença 1 batalha", "descricao": "Vença uma partida no modo Livre ou uma fase do Labirinto.", "meta": 1, "recompensa": 60, "tipo": "soma"},
	"capturar_neutras": {"nome": "Capture 2 bases neutras numa partida", "descricao": "Vire mech e capture 2 bases neutras no mesmo jogo.", "meta": 2, "recompensa": 90, "tipo": "max"},
	"onda5": {"nome": "Sobreviva até a onda 5 no modo Onda", "descricao": "Chegue à onda 5 sem perder a sua base.", "meta": 5, "recompensa": 90, "tipo": "max"},
}

const ORDEM_MISSOES := ["vencer_batalha", "capturar_neutras", "onda5"]

## Conquistas e troféus (v6; 22 conquistas na v15), persistidas
## no config.
## recompensa: moedas ao desbloquear (Magnata paga +100, as outras +50).
## "tipo" diz onde a condição é checada: "estat" lê Jogo.estatisticas,
## "progresso" lê o progresso geral (naves, moedas, mapas).
const CONQUISTAS := {
	"primeira_vitoria": {"nome": "Primeira Vitória", "descricao": "Vença a sua primeira batalha.", "recompensa": 50, "tipo": "estat", "chave": "vitorias", "meta": 1},
	"veterano": {"nome": "Veterano", "descricao": "Vença 10 batalhas.", "recompensa": 50, "tipo": "estat", "chave": "vitorias", "meta": 10},
	"imparavel": {"nome": "Imparável", "descricao": "Vença 5 batalhas seguidas.", "recompensa": 50, "tipo": "estat", "chave": "melhor_sequencia", "meta": 5},
	"cacador_chefes": {"nome": "Caçador de Chefes", "descricao": "Derrote o Destruidor na onda 5 do modo Onda.", "recompensa": 50, "tipo": "progresso", "chave": "chefes_derrotados", "meta": 1},
	"sobrevivente": {"nome": "Sobrevivente", "descricao": "Chegue à onda 10 no modo Onda.", "recompensa": 50, "tipo": "estat", "chave": "melhor_onda", "meta": 10},
	"dificil_e_facil": {"nome": "Difícil é Fácil", "descricao": "Vença no Livre ou no Labirinto na dificuldade Difícil.", "recompensa": 50, "tipo": "progresso", "chave": "vitorias_dificil", "meta": 1},
	# A conquista antiga de 3 naves (v6) virou "Colecionador
	# Iniciante" na v11, para a nova "Colecionador" (5 naves) não
	# repetir o nome na tela. Quem já desbloqueou mantém (o id é o
	# mesmo, só o nome mudou).
	"colecionador": {"nome": "Colecionador Iniciante", "descricao": "Tenha 3 naves na coleção.", "recompensa": 50, "tipo": "progresso", "chave": "naves", "meta": 3},
	"magnata": {"nome": "Magnata", "descricao": "Junte 2000 moedas de uma vez.", "recompensa": 100, "tipo": "progresso", "chave": "moedas", "meta": 2000},
	"conquistador": {"nome": "Conquistador", "descricao": "Capture 10 bases neutras no total.", "recompensa": 50, "tipo": "estat", "chave": "bases_capturadas", "meta": 10},
	# Na v17 o Explorador passou a pedir os 9 mapas; quem já tinha
	# desbloqueado com 7 mantém a conquista (o id é o mesmo).
	"explorador": {"nome": "Explorador", "descricao": "Libere as 9 fases do Labirinto.", "recompensa": 50, "tipo": "progresso", "chave": "mapas", "meta": 9},
	"cacador_rainha": {"nome": "Caçador da Rainha", "descricao": "Derrote a Rainha da Colmeia na onda 10 do modo Onda.", "recompensa": 50, "tipo": "progresso", "chave": "rainha_derrotados", "meta": 1},
	"destruidor_titas": {"nome": "Destruidor de Titãs", "descricao": "Derrote o Titã de Aço na onda 15 do modo Onda.", "recompensa": 50, "tipo": "progresso", "chave": "tita_derrotados", "meta": 1},
	"campeao_torneio": {"nome": "Campeão do Torneio", "descricao": "Vença as 5 rodadas do Torneio.", "recompensa": 50, "tipo": "progresso", "chave": "torneios_vencidos", "meta": 1},
	# Conquista da v10, atualizada na v16: vencer o Boss Rush (os
	# 7 chefes em sequência) dá a conquista "Caçador de Chefes
	# Lendário". Quem já tinha a conquista mantém — o id e o
	# contador são os mesmos.
	"cacador_lendario": {"nome": "Caçador de Chefes Lendário", "descricao": "Vença o Boss Rush: derrote os 7 chefes em sequência.", "recompensa": 50, "tipo": "progresso", "chave": "boss_rush_vencidos", "meta": 1},
	# Conquistas novas da v11 (+50 moedas cada): total passa a 18.
	# "Colecionador" (5 naves) é retroativa: quem já tem 5 naves
	# desbloqueia ao abrir o jogo (verificar_conquistas no load).
	"colecionador_5": {"nome": "Colecionador", "descricao": "Tenha 5 naves na coleção.", "recompensa": 50, "tipo": "progresso", "chave": "naves", "meta": 5},
	"guardiao": {"nome": "Guardião", "descricao": "Vença a Sobrevivência 2P cooperativo.", "recompensa": 50, "tipo": "progresso", "chave": "sobrevivencia_2p_vencidas", "meta": 1},
	"rei_torneio_2p": {"nome": "Rei do Torneio 2P", "descricao": "Vença o Torneio Versus 2P (melhor de 3).", "recompensa": 50, "tipo": "progresso", "chave": "torneios_versus_vencidos", "meta": 1},
	"exterminador_chefes": {"nome": "Exterminador de Chefes", "descricao": "Derrote os 7 chefes diferentes no modo Onda.", "recompensa": 50, "tipo": "progresso", "chave": "chefes_tipos", "meta": 7},
	# Conquistas novas da v15 (+50 moedas cada): total passa a 22.
	# "Colecionador Supremo" é retroativa (verificar_conquistas no load).
	"defensor_lendario": {"nome": "Defensor Lendário", "descricao": "Chegue à onda 15 no modo Onda.", "recompensa": 50, "tipo": "progresso", "chave": "defesa_maior_onda", "meta": 15},
	"historiador": {"nome": "Historiador", "descricao": "Complete os 10 capítulos das Missões da História.", "recompensa": 50, "tipo": "progresso", "chave": "capitulos_historia", "meta": 10},
	"colecionador_supremo": {"nome": "Colecionador Supremo", "descricao": "Tenha as 13 naves na coleção.", "recompensa": 50, "tipo": "progresso", "chave": "naves", "meta": 13},
	"guardiao_cidade": {"nome": "Guardião da Cidade", "descricao": "Vença a Cidade em Ruínas no Livre ou no Labirinto.", "recompensa": 50, "tipo": "progresso", "chave": "mapa8_vencidos", "meta": 1},
}

const ORDEM_CONQUISTAS := ["primeira_vitoria", "veterano", "imparavel", "cacador_chefes", "sobrevivente", "dificil_e_facil", "colecionador", "magnata", "conquistador", "explorador", "cacador_rainha", "destruidor_titas", "campeao_torneio", "cacador_lendario", "colecionador_5", "guardiao", "rei_torneio_2p", "exterminador_chefes", "defensor_lendario", "historiador", "colecionador_supremo", "guardiao_cidade"]

## Conquistas legadas (v23): ligadas a modos removidos da seleção
## (torneio, Boss Rush, 2P e capítulos). Quem já desbloqueou
## mantém e continua vendo na tela; quem não tem não vê meta
## inalcançável nem entra nas "quase prontas".
const CONQUISTAS_LEGADAS_V23 := ["campeao_torneio", "cacador_lendario", "guardiao", "rei_torneio_2p", "historiador"]

## Torneio / liga (v9): 5 rodadas contra a IA com dificuldade
## crescente (rodada 1 Fácil no Mapa 1 ... rodada 5 Difícil no Mapa 5).
## Vencer as 5 paga +500 moedas e a conquista "Campeão do Torneio".
## O torneio é numa sessão só: desistir ou fechar encerra sem prêmio.
const TORNEIO_RODADAS := [
	{"mapa": "mapa1", "dificuldade": "facil"},
	{"mapa": "mapa2", "dificuldade": "normal"},
	{"mapa": "mapa3", "dificuldade": "normal"},
	{"mapa": "mapa4", "dificuldade": "dificil"},
	{"mapa": "mapa5", "dificuldade": "dificil"},
]
const TORNEIO_PREMIO := 500

## Torneio versus 2P (v11): melhor de 3 partidas versus no mesmo
## PC (P1 à esquerda, P2 à direita). Quem vencer 2 partidas é
## campeão: +200 moedas para a conta (compartilhada) e a conquista
## "Rei do Torneio 2P". Empate (as duas bases destruídas juntas)
## não conta ponto e a partida se repete. Sessão só: desistir ou
## fechar encerra sem prêmio (avisado na tela de intervalo).
const TORNEIO_VERSUS_PREMIO := 200
const TORNEIO_VERSUS_VITORIAS := 2

## Editor de mapa (v9): o jogador monta o mapa personalizado
## escolhendo tema, número de bases neutras (0, 2 ou 4), dificuldade
## da IA e se tem Rei da Colina. As posições das neutras do mapa
## personalizado (2: como o Mapa 1; 4: espalhadas como os mapas 2-5).
const EDITOR_NEUTRAS_OPCOES := [0, 2, 4]
const EDITOR_NEUTRAS_2 := [Vector2(-20, 0), Vector2(20, 0)]
const EDITOR_NEUTRAS_4 := [Vector2(-22, 6), Vector2(22, -6), Vector2(-22, -6), Vector2(22, 6)]

## Editor avançado (v16): decorações clicáveis no mapa do editor,
## só visuais na batalha (sem colisão), e 3 slots de save. O save
## antigo de 1 slot vira o slot 1 ao carregar o config.
const EDITOR_DECORACOES := {
	"arvore": {"nome": "Árvore", "icone": "🌳"},
	"pedra": {"nome": "Pedra", "icone": "🪨"},
	"predio": {"nome": "Prédio", "icone": "🏢"},
	"lago": {"nome": "Lago", "icone": "💧"},
	"poste": {"nome": "Poste", "icone": "💡"},
}
const ORDEM_DECORACOES_EDITOR := ["arvore", "pedra", "predio", "lago", "poste"]
const EDITOR_MAX_DECORACOES := 80
const EDITOR_SLOTS := 3

## Captura a Bandeira (v16): só o mech pega a bandeira inimiga;
## carregando, a nave/mech fica 30% mais lento. Primeiro a 3
## pontos vence e recebe +150 moedas.
const BANDEIRA_PONTOS_VITORIA := 3
const BANDEIRA_MOEDAS_VITORIA := 150
const BANDEIRA_MOEDAS_DERROTA := 25
const BANDEIRA_LENTIDAO := 0.7
const BANDEIRA_RAIO_PEGAR := 3.2
const BANDEIRA_RAIO_ENTREGA := 8.0

## Upgrades permanentes da nave (v6): nova aba MELHORIAS na loja.
## O upgrade é do jogador (vale para qualquer nave equipada), com
## 5 níveis cada. Blindagem: HP +15%/nível; Canhões: dano +12%/nível;
## Reator: energia máx +20 e regen +10%/nível. Preços por nível.
const MELHORIAS := {
	"blindagem": {"nome": "Blindagem", "descricao": "HP da nave +15% por nível.", "bonus": 0.15, "precos": [100, 220, 400, 650, 950]},
	"canhoes": {"nome": "Canhões", "descricao": "Dano da nave +12% por nível.", "bonus": 0.12, "precos": [100, 220, 400, 650, 950]},
	"reator": {"nome": "Reator", "descricao": "Energia máx +20 e regeneração +10% por nível.", "bonus": 0.10, "precos": [80, 180, 340, 560, 820]},
}

const ORDEM_MELHORIAS := ["blindagem", "canhoes", "reator"]
const MELHORIA_NIVEIS := 5

## Torres defensivas (v6): construídas na batalha ao lado de uma
## base do jogador (máx 2 por base), atiram em inimigos próximos.
## Custo em energia; somem se a base trocar de dono.
const TORRETA_CUSTO := 40
const TORRETA_HP := 55.0
const TORRETA_DANO := 11.0
const TORRETA_ALCANCE := 18.0
const TORRETA_CD := 1.5
const TORRETA_MAX_POR_BASE := 2

## Música por mapa (v6): tema musical próprio por mapa, sintetizado
## por código (uma voz + baixo, em loop). "notas" são pares
## [frequência em Hz, duração em s]; 0 = pausa. "tambor": a cada 2
## notas toca também um grave de 90 Hz (ritmo de tambor da Selva).
const MUSICAS := {
	"planicie": {"nome": "Aventura", "notas": [[523.0, 0.35], [659.0, 0.35], [784.0, 0.35], [1046.0, 0.35], [784.0, 0.35], [659.0, 0.35], [784.0, 0.35], [880.0, 0.35], [784.0, 0.35], [659.0, 0.35], [523.0, 0.35], [659.0, 0.35], [587.0, 0.35], [523.0, 0.35], [392.0, 0.35], [523.0, 0.7]], "tambor": false},
	"deserto": {"nome": "Vento Quente", "notas": [[330.0, 0.55], [294.0, 0.55], [262.0, 0.55], [294.0, 0.55], [330.0, 0.55], [392.0, 0.55], [330.0, 0.55], [294.0, 0.55], [262.0, 0.55], [294.0, 0.55], [330.0, 0.55], [262.0, 0.55], [247.0, 0.55], [262.0, 0.55], [220.0, 0.55], [262.0, 1.1]], "tambor": false},
	"neve": {"nome": "Sino da Neve", "notas": [[880.0, 0.5], [1046.0, 0.5], [1318.0, 0.5], [1046.0, 0.5], [880.0, 0.5], [784.0, 0.5], [880.0, 0.5], [1046.0, 0.5], [1174.0, 0.5], [1046.0, 0.5], [880.0, 0.5], [784.0, 0.5], [659.0, 0.5], [784.0, 0.5], [880.0, 0.5], [0.0, 1.0]], "tambor": false},
	"vulcao": {"nome": "Brasas", "notas": [[220.0, 0.22], [233.0, 0.22], [220.0, 0.22], [208.0, 0.22], [220.0, 0.22], [262.0, 0.22], [233.0, 0.22], [220.0, 0.22], [196.0, 0.22], [220.0, 0.22], [233.0, 0.22], [262.0, 0.22], [233.0, 0.22], [220.0, 0.22], [196.0, 0.22], [185.0, 0.44]], "tambor": false},
	"selva": {"nome": "Tambores da Selva", "notas": [[440.0, 0.3], [523.0, 0.3], [440.0, 0.3], [392.0, 0.3], [440.0, 0.3], [523.0, 0.3], [659.0, 0.3], [523.0, 0.3], [440.0, 0.3], [392.0, 0.3], [330.0, 0.3], [392.0, 0.3], [440.0, 0.3], [523.0, 0.3], [440.0, 0.3], [0.0, 0.6]], "tambor": true},
	# Tema do Pântano (v10): lento e misterioso — notas graves e
	# longas, sem tambor.
	"pantano": {"nome": "Névoa do Pântano", "notas": [[220.0, 0.9], [196.0, 0.9], [165.0, 0.9], [196.0, 0.9], [220.0, 0.9], [262.0, 0.9], [233.0, 0.9], [196.0, 0.9], [165.0, 1.8], [0.0, 0.9]], "tambor": false},
	# Tema da Estação Orbital (v12): eletrônica lenta — notas
	# agudas e espaçadas sobre graves longos, sem tambor.
	"orbital": {"nome": "Órbita", "notas": [[1318.0, 0.6], [0.0, 0.3], [1046.0, 0.6], [0.0, 0.3], [784.0, 0.9], [880.0, 0.6], [0.0, 0.3], [1046.0, 0.9], [1174.0, 0.6], [0.0, 0.3], [880.0, 0.6], [659.0, 1.2], [0.0, 0.6]], "tambor": false},
	# Tema da Cidade em Ruínas (v15): tensa e urbana — notas graves
	# curtas com tambor, como sirenes longe entre os prédios.
	"cidade": {"nome": "Sirenes da Cidade", "notas": [[196.0, 0.28], [196.0, 0.28], [233.0, 0.28], [196.0, 0.28], [165.0, 0.42], [0.0, 0.14], [196.0, 0.28], [262.0, 0.28], [233.0, 0.28], [208.0, 0.42], [196.0, 0.28], [147.0, 0.28], [165.0, 0.56], [0.0, 0.28]], "tambor": true},
	# Tema da Ilha Tropical (v17): leve e praiano, notas claras
	# espaçadas como brisa e ondas, sem tambor.
	"ilha": {"nome": "Brisa da Ilha", "notas": [[659.0, 0.42], [784.0, 0.42], [880.0, 0.42], [784.0, 0.42], [659.0, 0.42], [587.0, 0.42], [659.0, 0.84], [523.0, 0.42], [587.0, 0.42], [659.0, 0.42], [784.0, 0.42], [880.0, 0.84], [784.0, 0.42], [659.0, 0.42], [587.0, 0.42], [523.0, 0.84]], "tambor": false},
	# Músicas de modo (v16): torneio, defesa e captura a bandeira
	# têm tema próprio, independente do mapa da batalha.
	"torneio": {"nome": "Arena do Torneio", "notas": [[392.0, 0.24], [523.0, 0.24], [659.0, 0.24], [784.0, 0.36], [659.0, 0.24], [784.0, 0.24], [880.0, 0.36], [784.0, 0.24], [659.0, 0.24], [587.0, 0.24], [523.0, 0.48], [0.0, 0.24]], "tambor": true},
	"defesa": {"nome": "Muralha Final", "notas": [[262.0, 0.42], [262.0, 0.42], [311.0, 0.42], [349.0, 0.63], [311.0, 0.42], [262.0, 0.42], [233.0, 0.42], [196.0, 0.84], [220.0, 0.42], [262.0, 0.84]], "tambor": true},
	"bandeira": {"nome": "Corrida da Bandeira", "notas": [[523.0, 0.18], [659.0, 0.18], [784.0, 0.18], [1046.0, 0.27], [784.0, 0.18], [880.0, 0.18], [1046.0, 0.36], [880.0, 0.18], [784.0, 0.18], [659.0, 0.18], [587.0, 0.27], [523.0, 0.45]], "tambor": true},
}

## Ambiente sonoro por tema (v16): loop sintetizado em sons.gd.
## Temas sem ambiente próprio ficam em silêncio ambiente.
const AMBIENTES := {
	"planicie": "passaros",
	"vulcao": "lava",
	"ilha": "mar",
	"pantano": "chuva",
	"selva": "chuva",
	"deserto": "vento",
	"neve": "vento",
	"cidade": "cidade",
	"orbital": "estacao",
}

const CORES_DONO := {
	0: Color(0.25, 0.55, 1.0),
	1: Color(1.0, 0.3, 0.2),
	2: Color(0.65, 0.65, 0.7),
}

const NOMES_DONO := {0: "Jogador", 1: "Inimigo", 2: "Neutro"}

## Desafios semanais (v7): 1 por semana, gerado pela semana do ano
## (o mesmo para todo mundo naquela semana, troca na segunda-feira).
## "tipo" igual ao das missões diárias: "soma" acumula, "max" guarda
## o melhor da semana (maior sequência de vitórias).
# Recompensas revisadas na v22: uma semana de esforço vale
# perto de uma nave média da loja.
const DESAFIOS_SEMANAIS := {
	"vencer_dificil": {"nome": "Vença 5 batalhas no Difícil", "descricao": "Vença 5 partidas no Livre ou no Labirinto na dificuldade Difícil.", "meta": 5, "recompensa": 350, "tipo": "soma"},
	"derrotar_destruidor": {"nome": "Derrote o Destruidor 2 vezes", "descricao": "Derrote o Destruidor da onda 5 do modo Onda 2 vezes.", "meta": 2, "recompensa": 300, "tipo": "soma"},
	"capturar_neutras_total": {"nome": "Capture 15 bases neutras", "descricao": "Capture 15 bases neutras no total, em qualquer um dos 3 modos.", "meta": 15, "recompensa": 250, "tipo": "soma"},
	"vencer_seguidas": {"nome": "Vença 3 batalhas seguidas", "descricao": "Ganhe 3 partidas do Livre/Labirinto em sequência, sem perder nenhuma no meio.", "meta": 3, "recompensa": 300, "tipo": "max"},
}

const ORDEM_DESAFIOS := ["vencer_dificil", "derrotar_destruidor", "capturar_neutras_total", "vencer_seguidas"]

## História da campanha (v7): diálogos curtos antes de cada mapa,
## entre o Comandante Azul (jogador) e a General Vermelha (inimiga).
## Cada fala é ["azul"|"vermelha", texto].
const HISTORIA := {
	"mapa1": [
		["azul", "A General Vermelha tomou as nove terras. Começamos aqui, na Planície — a primeira batalha da reconquista."],
		["vermelha", "Você acha mesmo que vai me parar, Comandante? Minhas bases cobrem todo o mapa."],
		["azul", "Cada base neutra que eu capturar me deixa mais forte. Vamos lá."],
		["vermelha", "Venha, então. Meus guardas estão esperando por você."],
	],
	"mapa2": [
		["vermelha", "O Deserto é meu. O calor e a areia vão engolir a sua nave."],
		["azul", "Já venci a Planície. O Deserto é só o próximo passo."],
		["vermelha", "A tempestade de areia cega quem ousa me enfrentar."],
		["azul", "Então voamos baixo e lutamos no chão. Avançar!"],
	],
	"mapa3": [
		["azul", "A Neve congela tudo, mas não congela a minha vontade."],
		["vermelha", "Meus guardas não sentem frio. Boa sorte, Comandante."],
		["azul", "Frio é só mais um terreno. O plano continua o mesmo: bases, energia e pressão."],
		["vermelha", "Vamos ver se o seu plano sobrevive ao inverno..."],
	],
	"mapa4": [
		["vermelha", "Você chegou longe demais... O Vulcão esconde o meu Destruidor. Ele vai esmagar a sua frota!"],
		["azul", "Então é aqui que a guerra vira. Vou destruir o Destruidor."],
		["vermelha", "Ele acorda com o cheiro de batalha, Comandante. Tarde demais para recuar."],
		["azul", "Ninguém aqui vai recuar. Preparem os poderes!"],
	],
	"mapa5": [
		["azul", "A Selva esconde a base da General. Estamos quase lá."],
		["vermelha", "Tudo ou nada, Comandante. Mas mesmo vencendo aqui, você nunca vai me achar no Pântano."],
		["azul", "Uma terra de cada vez, General. A Selva é a de hoje."],
	],
	# Mapa 6 - Pântano (v10): a General se esconde no pântano.
	"mapa6": [
		["azul", "O Pântano... a névoa esconde tudo. É aqui que a General se esconde."],
		["vermelha", "Você me achou. Mas o Pântano é meu — e um dos mais fortes dos meus exércitos está aqui."],
		["azul", "Então lutamos aqui. Pelas terras que faltam!"],
		["vermelha", "A névoa engole os fracos, Comandante. Mostre que você não é um deles."],
	],
	# Mapa 7 - Estação Orbital (v12): a General fugiu para a
	# estação orbital. Na v15, vencê-la só abre caminho para a cidade.
	"mapa7": [
		["vermelha", "Você tomou as terras lá embaixo, Comandante... mas o céu ainda é meu. A Estação Orbital é a minha fortaleza!"],
		["azul", "Então subimos. Depois daqui, só resta o seu refúgio na cidade."],
		["vermelha", "Venha, então. Meus canhões orbitais estão apontados para você."],
		["azul", "Que atirem. A órbita também vai ficar livre."],
	],
	# Mapa 8 - Cidade em Ruínas (v15): a General se refugia na
	# cidade; na v17, vencê-la só faz a General fugir para a ilha.
	"mapa8": [
		["vermelha", "A órbita caiu, mas a Cidade em Ruínas ainda é minha. Cada rua quebrada é uma armadilha, Comandante."],
		["azul", "A cidade é o seu penúltimo refúgio, General. Depois daqui, só resta a sua ilha."],
		["vermelha", "Venha, então. Não vou entregar a cidade sem lutar."],
		["azul", "A cidade vai voltar a ser de quem mora nela. Avançar!"],
	],
	# Mapa 9 - Ilha Tropical (v17): a General fugiu para a ilha;
	# o final da campanha é vencer este mapa.
	"mapa9": [
		["vermelha", "Você tomou a cidade, Comandante... mas a Ilha Tropical é o meu último refúgio. O mar inteiro me protege!"],
		["azul", "Então atravessamos o mar. É aqui que a guerra termina: as nove terras vão ficar livres."],
		["vermelha", "Venha para a última batalha, então. Não vou entregar a ilha sem lutar."],
		["azul", "Por todas as terras que você tomou: esta é a última."],
	],
}

## Final da campanha (v7; na v17 ao vencer o Mapa 9 - Ilha
## Tropical). Antes era ao vencer o Mapa 8 - Cidade em Ruínas.
const HISTORIA_FINAL := [
	["azul", "A guerra acabou. As nove terras estão livres!"],
	["vermelha", "Você venceu, Comandante... desta vez. Mas eu voltarei."],
	["azul", "Que venha. O AirMech 3D estará pronto."],
	["vermelha", "Então até a próxima guerra, Comandante Azul."],
]

## Falas de um mapa da campanha como Array de {"quem", "texto"}
## ("Comandante Azul" ou "General Vermelha"). Mapa desconhecido = [].
static func historia_mapa(id: String) -> Array:
	return _converter_falas(HISTORIA.get(id, []))

## Falas do final da campanha, no mesmo formato.
static func historia_final() -> Array:
	return _converter_falas(HISTORIA_FINAL)

## Falas de um capítulo das Missões da História (v12): "antes" ou
## "depois" da batalha. Capítulo fora do intervalo = [].
static func historia_missao(capitulo: int, quando: String) -> Array:
	if capitulo < 1 or capitulo > MISSOES_HISTORIA.size():
		return []
	var cap: Dictionary = MISSOES_HISTORIA[capitulo - 1]
	return _converter_falas(cap.get(quando, []))

static func _converter_falas(pares: Array) -> Array:
	var out: Array = []
	for par in pares:
		var lado := String(par[0])
		out.append({
			"quem": "Comandante Azul" if lado == "azul" else "General Vermelha",
			"texto": String(par[1]),
		})
	return out
