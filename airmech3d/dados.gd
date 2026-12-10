class_name Dados
## Definições das tropas do AirMech 3D (v1). Tudo em código, sem binários.
## dono: 0 = jogador (azul), 1 = inimigo (vermelho), 2 = neutro (cinza).

const TROPAS := {
	"soldado": {"nome": "Soldado", "custo": 20, "hp": 40, "dano": 8, "velocidade": 7.0, "alcance": 3.0, "visao": 14.0, "cooldown": 3.0, "descricao": "Infantaria rápida. Boa em grupo."},
	"tanque": {"nome": "Tanque Leve", "custo": 35, "hp": 90, "dano": 14, "velocidade": 5.0, "alcance": 3.5, "visao": 13.0, "cooldown": 5.0, "descricao": "Blindado, segura a linha de frente."},
	"artilharia": {"nome": "Artilharia", "custo": 50, "hp": 30, "dano": 25, "velocidade": 4.0, "alcance": 14.0, "visao": 16.0, "cooldown": 8.0, "descricao": "Atira de longe. Frágil de perto."},
}

const ORDEM_TROPAS := ["soldado", "tanque", "artilharia"]

const CORES_DONO := {
	0: Color(0.25, 0.55, 1.0),
	1: Color(1.0, 0.3, 0.2),
	2: Color(0.65, 0.65, 0.7),
}

const NOMES_DONO := {0: "Jogador", 1: "Inimigo", 2: "Neutro"}
