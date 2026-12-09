class_name PixelArt
## Pixel art desenhado por código: sprites definidos como mapas de pixels
## (arrays de strings, um caractere por pixel), com paleta de cores.
## Nada de PNGs: tudo continua em texto, para o push ir completo.
## Cada mapa tem todas as linhas com o mesmo comprimento.

const PALETA := {
	".": Color(0, 0, 0, 0),
	"O": Color(0.05, 0.05, 0.08),
	"A": Color(0.62, 0.66, 0.72),
	"a": Color(0.38, 0.42, 0.50),
	"C": Color(0.20, 0.26, 0.46),
	"c": Color(0.34, 0.42, 0.64),
	"D": Color(0.13, 0.17, 0.32),
	"G": Color(0.85, 0.68, 0.32),
	"g": Color(0.55, 0.42, 0.16),
	"S": Color(0.88, 0.90, 0.94),
	"s": Color(0.55, 0.60, 0.68),
	"B": Color(0.45, 0.32, 0.18),
	"b": Color(0.28, 0.19, 0.11),
	"F": Color(0.86, 0.68, 0.52),
	"f": Color(0.62, 0.45, 0.34),
	"E": Color(0.55, 0.95, 0.95),
	"R": Color(0.48, 0.13, 0.15),
	"r": Color(0.62, 0.22, 0.16),
	"Y": Color(1.0, 0.55, 0.2),
	"P": Color(0.42, 0.28, 0.58),
	"p": Color(0.28, 0.18, 0.40),
	"V": Color(0.65, 0.85, 1.0),
	"M": Color(0.42, 0.55, 0.38),
	"m": Color(0.28, 0.38, 0.26),
	"N": Color(0.88, 0.86, 0.78),
	"n": Color(0.62, 0.60, 0.52),
	"U": Color(0.30, 0.30, 0.37),
	"u": Color(0.42, 0.42, 0.50),
	"T": Color(0.55, 0.48, 0.40),
	"H": Color(0.75, 0.75, 0.78),
	"L": Color(0.55, 0.48, 0.65),
	"l": Color(0.38, 0.32, 0.48),
	"X": Color(0.10, 0.08, 0.14),
	"x": Color(0.22, 0.14, 0.30),
	"J": Color(0.85, 0.25, 0.25),
	"I": Color(0.65, 0.9, 1.0),
	"Q": Color(0.90, 0.78, 0.45),
	"Z": Color(0.32, 0.30, 0.42),
	"z": Color(0.20, 0.18, 0.30),
	"W": Color(0.92, 0.90, 0.82),
	"K": Color(0.16, 0.30, 0.16),
	"e": Color(0.10, 0.22, 0.12),
	"v": Color(0.25, 0.45, 0.22),
	"1": Color(1.0, 0.6, 0.2),
	"2": Color(1.0, 0.85, 0.4),
	"4": Color(0.85, 0.5, 0.65),
	"5": Color(0.95, 0.85, 0.4),
}

## Desenha o mapa de pixels em `c`, com o canto superior esquerdo em
## `origem` e cada pixel com `px` x `px`. `espelhar` vira na horizontal.
static func desenhar(c: CanvasItem, mapa: Array, origem: Vector2, px: float, espelhar := false) -> void:
	var largura := 0
	for linha in mapa:
		largura = maxi(largura, (linha as String).length())
	for y in mapa.size():
		var linha: String = mapa[y]
		for x in linha.length():
			var ch := linha.substr(x, 1)
			if ch == ".":
				continue
			var cor: Color = PALETA.get(ch, Color.MAGENTA)
			var dx := (largura - 1 - x) if espelhar else x
			c.draw_rect(Rect2(origem + Vector2(dx * px, y * px), Vector2(px, px)), cor)

## Tamanho do mapa em pixels (largura, altura).
static func tamanho(mapa: Array) -> Vector2:
	var largura := 0
	for linha in mapa:
		largura = maxi(largura, (linha as String).length())
	return Vector2(largura, mapa.size())

## Desenha o mapa centralizado em `centro` (o centro do sprite fica em
## `centro`, com os pés um pouco abaixo). Devolve a origem usada.
static func desenhar_centrado(c: CanvasItem, mapa: Array, centro: Vector2, px: float, espelhar := false) -> Vector2:
	var tam := tamanho(mapa)
	var origem := Vector2(centro.x - tam.x * px / 2.0, centro.y - tam.y * px / 2.0)
	desenhar(c, mapa, origem, px, espelhar)
	return origem

## Valida um mapa: linhas com o mesmo comprimento e só caracteres da paleta.
static func validar(mapa: Array, nome: String) -> Array:
	var erros: Array = []
	if mapa.is_empty():
		erros.append(nome + ": mapa vazio")
		return erros
	var larg := (mapa[0] as String).length()
	for i in mapa.size():
		var linha: String = mapa[i]
		if linha.length() != larg:
			erros.append("%s linha %d: %d colunas, esperado %d" % [nome, i, linha.length(), larg])
		for x in linha.length():
			var ch := linha.substr(x, 1)
			if not PALETA.has(ch):
				erros.append("%s linha %d col %d: caractere '%s' fora da paleta" % [nome, i, x, ch])
	return erros

static func validar_todos() -> Array:
	var erros: Array = []
	for par in [
		["HEROI_LUTA", HEROI_LUTA], ["HEROI_MAPA", HEROI_MAPA],
		["MIRA_MAPA", MIRA_MAPA], ["LOBO_LUTA", LOBO_LUTA],
		["LOBO_MAPA", LOBO_MAPA], ["MORTO_LUTA", MORTO_LUTA],
		["MORTO_MAPA", MORTO_MAPA], ["ARANHA_LUTA", ARANHA_LUTA],
		["ARANHA_MAPA", ARANHA_MAPA], ["CULTISTA_LUTA", CULTISTA_LUTA],
		["CULTISTA_MAPA", CULTISTA_MAPA], ["CHEFE_LUTA", CHEFE_LUTA],
		["CHEFE_MAPA", CHEFE_MAPA], ["PINHEIRO", PINHEIRO],
		["CASA", CASA], ["POCO", POCO], ["TOCHA", TOCHA],
		["LAPIDE", LAPIDE], ["COGUMELO", COGUMELO], ["ESCUDO", ESCUDO],
	]:
		erros.append_array(validar(par[1], par[0]))
	return erros

# ---------------- Kael, o Vigia ----------------
# Luta: vista lateral, de frente para a direita, espada erguida. 20x30.
const HEROI_LUTA := [
	".................SS.",
	".................SS.",
	".................SS.",
	".................SS.",
	".................SS.",
	".................SS.",
	"........OOOO.....SS.",
	".......OOOOOO....SS.",
	"......OOCCCCOO...SS.",
	"......OCFEEFCO...SS.",
	"......OCCFFCCO...SS.",
	".......OCCCCO....SS.",
	"........OCCO....GGSS",
	"......OOOOOOOO...BB.",
	".....OCCCCCCCCO..BB.",
	"....OCCCDCCCCCCO....",
	"....OCCCDCCCCCCO....",
	"....OCCDCCCCCCCO....",
	"....OCCDCCCCCCCO....",
	"....OCCDCCCCCCCO....",
	"....OCCDGGGGGCCO....",
	"....OCCDCCCCCCCO....",
	"....OCCDCCCCCCCO....",
	"....OCCDCCCCCCCO....",
	"...OOCCDCCCCCCCDOO..",
	"...OCCDCCCCCCCDDDO..",
	"...OCCDCCCCCCCDDDO..",
	"...OOCCCCCCCCCDDDO..",
	"....BBBB....BBBB....",
	"....BBBB....BBBB....",
]

# Mapa: visto de cima/por trás, capuz e manto, espada ao lado. 14x18.
const HEROI_MAPA := [
	"......OOOO......",
	".....OOOOOO.....",
	".....OCCCCO.....",
	".....OCCCCO.....",
	".....OCCCCO.....",
	"......OCCO......",
	"....OOOOOOOO....",
	"...OCCCCCCCCO...",
	"...OCCCDCCCCO...",
	"...OCCCDCCCCO...",
	"S..OCCCDCCCCO...",
	"S..OCCCDCCCCO...",
	"S.OOCCDCCCCDOO..",
	"S.OCCDCCCCCDDO..",
	"..OOCCCCCCCCOO..",
	"...BBBB..BBBB...",
	"...BBBB..BBBB...",
	"................",
]

# ---------------- Anciã Mira (só no mapa) ----------------
# Cabelo cinza, manto lilás, cajado dourado à direita. 12x18.
const MIRA_MAPA := [
	".....OO....G",
	"....OHHO...B",
	"....OHHO...B",
	"....OFFO...B",
	"....OFFO...B",
	".....OO....B",
	"...OOOOOO..B",
	"..OLLLLLLO.B",
	"..OLLLLLLO.B",
	"..OLLLLLLO.B",
	"..OLLLLLLO.B",
	"..OLLLLLLO.B",
	"..OLLLLLLLOB",
	"..OOOOLLLLOO",
	"...OOO..OOO.",
	"............",
	"............",
	"............",
]

# ---------------- Lobo Sombrio ----------------
# Luta: de perfil para a esquerda (em direção ao herói), orelhas,
# olho vermelho, rabo erguido. 22x14.
const LOBO_LUTA := [
	"......................",
	"...OO.................",
	"..OUUO................",
	"..OUYOO...............",
	"..OUUUOO............UU",
	".OUUUUUUUUUOOOO.....UU",
	"..OUUUUUUUUUUUUUUOOOUU",
	"..OUUUUUUUUUUUUUUUUUO.",
	"...UUUUUUUUUUUUUUUUU..",
	"....UUUUUUUUUUUUUUU...",
	"....UU.U..UU.U..UU....",
	"....UU.U..UU.U..UU....",
	"...TUU.T..UU.T..UUT...",
	"......................",
]

# Mapa: quadrúpede pequeno, visto de cima. 16x10.
const LOBO_MAPA := [
	"................",
	"..OO............",
	".OUUO...........",
	".OUUUUUUUUUO....",
	"..UUUUUUUUUUO...",
	"..UUUUUUUUUU....",
	"...UU.UU.UU.....",
	"...UU.UU.UU.....",
	"................",
	"................",
]

# ---------------- Morto-vivo ----------------
# Luta: corpo esverdeado, rosto de ossos, olhos amarelos, manto rasgado.
# 16x26.
const MORTO_LUTA := [
	"......OOOO......",
	".....ONNNNO.....",
	".....ONYYNO.....",
	".....ONNNNO.....",
	"......ONNO......",
	".......OO.......",
	"....OOMMMMMOOO..",
	"...OMMMMMMMMMO..",
	"...OMMMMMMMMMO..",
	"..OMMMMMMMMMMMO.",
	"..OMMOMMMMMMMMO.",
	"..OMMMMMMMMMMMO.",
	"..OMMMMMMMMMMMO.",
	"..OMMMmMMMMMMMO.",
	"...OMMMMMMMMMO..",
	"...OMMMMMMMMMO..",
	"...OMMMmMMMMMO..",
	"...OMMMMMMMMMO..",
	"....MMMMMMMMMM..",
	"....MMMMMMMMMM..",
	"....MM..MMMMMM..",
	"....MM..MMMMMM..",
	"...NNN...NNN....",
	"...NNN...NNN....",
	"................",
	"................",
]

# Mapa: versão pequena. 12x18.
const MORTO_MAPA := [
	"....OOOO....",
	"...ONNNNO...",
	"...ONYYNO...",
	"...ONNNNO...",
	"....ONNO....",
	".....OO.....",
	"...OMMMMO...",
	"..OMMMMMMO..",
	"..OMMMMMMO..",
	"..OMMMMMMO..",
	"..OMMMMMMO..",
	"..OMMMMMMO..",
	"...MMMMMM...",
	"...MMMMMM...",
	"...MM..MM...",
	"...NN...NN..",
	"............",
	"............",
]

# ---------------- Aranha da Bruma ----------------
# Luta: corpo escuro, 8 patas, olhos vermelhos, presas de osso. 20x14.
const ARANHA_LUTA := [
	"....................",
	"....................",
	"..X.............X...",
	"...X...........X....",
	"....X.........X.....",
	".....X..OOOO..X.....",
	"......XOOOOOOX......",
	".....OOOOOOOOOO.....",
	"....OOXXOOOOXXOO....",
	"....OOJJOOOOJJOO....",
	"....OOOOOOOOOOOO....",
	".....OOOOOOOOOO.....",
	"......OONNNOOO......",
	"....................",
]

# Mapa: versão pequena. 16x10.
const ARANHA_MAPA := [
	"................",
	"................",
	"..X..........X..",
	"...X..OOOO..X...",
	"....OOOOOOOO....",
	"...OOJJOOJJOO...",
	"...OOOOOOOOOO...",
	"....OOOOOOOO....",
	".....OONNOO.....",
	"................",
]

# ---------------- Cultista Cinzento ----------------
# Luta: manto roxo, capuz, olhos de gelo, orbe brilhante na mão. 16x28.
const CULTISTA_LUTA := [
	"......OOOO......",
	".....OPPPPO.....",
	".....OPPIIPO....",
	".....OPPPPO.....",
	"......OPPO......",
	".......OO.......",
	"....OOPPPPPPOO..",
	"...OPPPPPPPPPO..",
	"...OPPPPPPPPPO..",
	"..OPPPPPPPPPPPO.",
	"..OPPPPPPPPPPPO.",
	"..OPPPPPPPPPPPOV",
	"..OPPPPPPPPPPPO.",
	"..OPPPPPPPPPPPO.",
	"..OPPPPPPPPPPPO.",
	"..OPPPPPPPPPPPO.",
	"...OPPPPPPPPPO..",
	"...OPPPPPPPPPO..",
	"...OPPPPPPPPPO..",
	"...OPPPPPPPPPO..",
	"...OPPPPPPPPPO..",
	"....PPPPPPPPPP..",
	"....PPPPPPPPPP..",
	"....PPPPPPPPPP..",
	"....PPP..PPPPP..",
	"....PPP..PPPPP..",
	".....PP...PP....",
	"................",
]

# Mapa: versão pequena. 12x18.
const CULTISTA_MAPA := [
	"....OOOO....",
	"...OPPPPO...",
	"...OPPIIPO..",
	"...OPPPPO...",
	"....OPPO....",
	".....OO.....",
	"...OPPPPO...",
	"..OPPPPPPO..",
	"..OPPPPPPO..",
	"..OPPPPPPO..",
	"..OPPPPPPO..",
	"..OPPPPPPO..",
	"..OPPPPPPO..",
	"...PPPPPP...",
	"...PPPPPP...",
	"...PPP.PP...",
	"............",
	"............",
]

# ---------------- Senhor das Brumas (chefe) ----------------
# Luta: coroa de chifres dourados, olhos de brasa, manto de névoa com
# peito carmesim, espada à direita. 24x36.
const CHEFE_LUTA := [
	"....QQ............QQ....",
	"...QQQ............QQQ...",
	"...QQQ............QQQ...",
	"....QQQ..........QQQ....",
	".....OOOOOOOOOOOOOO.....",
	"....OOZZZZZZZZZZZZOO....",
	"....OZYYZZZZZZYYZO......",
	"....OZZZZZZZZZZZZZO.....",
	"....OZZZZZZZZZZZZZO.....",
	".....OZZZZZZZZZZO.......",
	"......OZZZZZZZZO........",
	"....OOOOOOOOOOOOOO......",
	"...OZZRRRRRRRRRRZZO.....",
	"..OZZRRRRRRRRRRRRZZO....",
	"..OZZRRRRRRRRRRRRZZO....",
	"..OZZRRRRRRRRRRRRZZO....",
	"..OZZRRZZZZZZZZZZZZO....",
	"..OZZRRZZZZZZZZZZZZO....",
	"..OZZRRZZZZZZZZZZZZO....",
	"..OZZRRZZZZZZZZZZZZO....",
	"..OZZRRZZZZZZZZZZZZO....",
	"..OZZRRZZZZZZZZZZZZO....",
	"..OZZRRZZZZZZZZZZZZO....",
	"..OZZRRZZZZZZZZZZZZO....",
	".OOZZRRZZZZZZZZZZZZOO...",
	".OOZZRRZZZZZZZZZZZZOO...",
	".OOZZRRZZZZZZZZZZZZOO...",
	".OOZZRRZZZZZZZZZZZZOO...",
	".OOZZRRZZZZZZZZZZZZOO...",
	".OOZZZZZZZZZZZZZZZZOO.SS",
	".OOZZZZZZZZZZZZZZZZOO.SS",
	".OOZZZZZZZZZZZZZZZZOO.SS",
	"..OZZZZZZZZZZZZZZZZO..SS",
	"..OOOOOOOOOOOOOOOOOO..SS",
	"......................SS",
	"......................SS",
]

# Mapa: versão menor, mas ainda imponente. 18x24.
const CHEFE_MAPA := [
	"...QQ........QQ...",
	"..QQQ........QQQ..",
	"..QQQ........QQQ..",
	"...OOOOOOOOOOOO...",
	"..OOZZZZZZZZZZOO..",
	"..OZYYZZZZYYZO....",
	"..OZZZZZZZZZZZO...",
	"..OZZZZZZZZZZZO...",
	"...OZZZZZZZZZO....",
	"..OOOOOOOOOOOOOO..",
	".OZZRRRRRRRRRRZZO.",
	".OZZRRRRRRRRRRZZO.",
	".OZZRRZZZZZZZZZZO.",
	".OZZRRZZZZZZZZZZO.",
	".OZZRRZZZZZZZZZZO.",
	".OZZRRZZZZZZZZZZO.",
	".OZZRRZZZZZZZZZZO.",
	"OOZZRRZZZZZZZZZZOO",
	"OOZZZZZZZZZZZZZZOO",
	"OOZZZZZZZZZZZZZZOO",
	".OZZZZZZZZZZZZZZO.",
	".OOOOOOOOOOOOOOOO.",
	"................SS",
	"................SS",
]

# ---------------- Cenário ----------------
# Pinheiro em camadas, com luz e sombra na copa. 12x16.
const PINHEIRO := [
	"......K.....",
	".....KKK....",
	"....KKKKK...",
	"....KeKKK...",
	"...KKKKKKK..",
	"...KKeKKKK..",
	"..KKKKKKKKK.",
	"..KKeKKKKKK.",
	".KKKKKKKKKKK",
	".KKKKeKKKKKK",
	".KKKKKKKKKKK",
	"....BBBBB...",
	"....BBBBB...",
	"....BBBBB...",
	"............",
	"............",
]

# Casa da vila: telhado de telhas, parede com vigas de madeira,
# janela acesa e porta. 18x13.
const CASA := [
	"..................",
	".....OOOOOOOO.....",
	"...OOOOOOOOOOOO...",
	"..OrrrrrrrrrrrrO..",
	"..OrrrrrrrrrrrrO..",
	"..OWWWWWWWWWWWWO..",
	"..OWBWWWWWWWWBWO..",
	"..OWBWWGGWWWWBWO..",
	"..OWBWWGGWWWWBWO..",
	"..OWBWWWWWWWWBWO..",
	"..OWBWWWWbbWWBWO..",
	"..OWBWWWWbbWWBWO..",
	"..OOOOOOOOOOOOOO..",
]

# Poço da vila: telhadinho, pedra e água escura. 12x10.
const POCO := [
	"....rrrrrr....",
	"...rrrrrrrr...",
	"..ODDDDDDO....",
	"..ODDDDDDO....",
	"..OssssssO....",
	"..OssssssO....",
	"..OOOOOOOO....",
	"...OOOOOO.....",
	"..............",
	"..............",
]

# Tocha da cripta: chama laranja e amarela, suporte de madeira. 8x12.
const TOCHA := [
	"...11...",
	"..1221..",
	"..1221..",
	"...11...",
	"...22...",
	"....1...",
	"...BB...",
	"...BB...",
	"..BBBB..",
	"...BB...",
	"........",
	"........",
]

# Lápide da arena do morto-vivo. 8x10.
const LAPIDE := [
	"..OOOO..",
	".ONNNNO.",
	".ONNNNO.",
	".ONNNNO.",
	".ONNNNO.",
	".ONNNNO.",
	".ONNNNO.",
	"OOOOOOOO",
	"........",
	"........",
]

# Cogumelo da floresta. 8x8.
const COGUMELO := [
	"..RRRR..",
	".RRRRRR.",
	"RWWRRWWR",
	"RRRRRRRR",
	"..WWWW..",
	"...WW...",
	"........",
	"........",
]

# Escudo do Kael, usado na pose de defesa. 10x12.
const ESCUDO := [
	".OOOOOOOO.",
	"OSSSSSSSSO",
	"OSSSSSSSSO",
	"OSSSGGSSSO",
	"OSSSGGSSSO",
	"OSSSSSSSSO",
	".OSSSSSSO.",
	"..OSSSSO..",
	"...OSSO...",
	"....OO....",
	"..........",
	"..........",
]
