extends RefCounted
## Sprites da cavaleira (heroína) do Alice.
##
## As folhas da cavaleira (heroina_mapa.png e heroina_luta.png) têm o
## MESMO layout e tamanho das folhas do cavaleiro
## (dokapon_warrior_frames.png e warrior_battle_all_frames.png), e o
## retrato heroina_32x32.png tem o mesmo tamanho do hero_32x32.png.
## Elas NÃO vêm no repositório (o envio ao GitHub só aceita texto):
## o Edlu copia os PNGs de ~/workspace/alice-sprites/ para
## alice/img/sprites/ manualmente, como os outros sprites.
##
## Enquanto os arquivos não estiverem copiados, o jogo usa o sprite
## do cavaleiro com a tinta rosa (o comportamento antigo) — nada quebra.
## Uso:
##   const Heroina := preload("res://heroina.gd")
##   var frames := Heroina.frames_mapa()  # null se o PNG não existir

const CAMINHO_MAPA := "res://img/sprites/heroina_mapa.png"
const CAMINHO_LUTA := "res://img/sprites/heroina_luta.png"
const CAMINHO_32 := "res://img/sprites/heroina_32x32.png"


static func tem_mapa() -> bool:
	return ResourceLoader.exists(CAMINHO_MAPA) or FileAccess.file_exists(CAMINHO_MAPA)


static func tem_luta() -> bool:
	return ResourceLoader.exists(CAMINHO_LUTA) or FileAccess.file_exists(CAMINHO_LUTA)


static func tem_32() -> bool:
	return ResourceLoader.exists(CAMINHO_32) or FileAccess.file_exists(CAMINHO_32)


# Carrega um PNG como textura. Tenta primeiro a textura importada
# (ResourceLoader), que funciona no editor E no jogo exportado
# (o .png vira textura dentro do .pck); se não houver textura
# importada, carrega o arquivo solto direto do disco (editor, antes
# da importação). Devolve null se não existir ou falhar.
static func _carregar(caminho: String) -> Texture2D:
	if ResourceLoader.exists(caminho):
		var tex := ResourceLoader.load(caminho) as Texture2D
		if tex != null:
			return tex
	if not FileAccess.file_exists(caminho):
		return null
	var img := Image.load_from_file(caminho)
	if img == null:
		return null
	return ImageTexture.create_from_image(img)


static func _atlas(tex: Texture2D, x: int, y: int, w: int, h: int) -> AtlasTexture:
	var a := AtlasTexture.new()
	a.atlas = tex
	a.region = Rect2(x, y, w, h)
	return a


static func _adicionar(sf: SpriteFrames, nome: String, tex: Texture2D,
		y: int, w: int, h: int, xs: Array, velocidade: float) -> void:
	sf.add_animation(nome)
	sf.set_animation_speed(nome, velocidade)
	sf.set_animation_loop(nome, true)
	for x in xs:
		sf.add_frame(nome, _atlas(tex, x, y, w, h))


# Frames do mapa: andar_baixo/cima/esq/dir (5 frames de 240x300 cada,
# nas linhas y=0/300/600/900 da folha) e parado (3 frames de 245x300
# da folha de luta, linha y=0 — igual ao cavaleiro).
# Devolve null se a folha do mapa não existir.
static func frames_mapa() -> SpriteFrames:
	var tex := _carregar(CAMINHO_MAPA)
	if tex == null:
		return null
	var sf := SpriteFrames.new()
	_adicionar(sf, "andar_baixo", tex, 0, 240, 300, [0, 240, 480, 720, 960], 5.0)
	_adicionar(sf, "andar_cima", tex, 300, 240, 300, [0, 240, 480, 720, 960], 5.0)
	_adicionar(sf, "andar_esq", tex, 600, 240, 300, [0, 240, 480, 720, 960], 5.0)
	_adicionar(sf, "andar_dir", tex, 900, 240, 300, [0, 240, 480, 720, 960], 5.0)
	# Parado: usa a folha de luta quando ela existe; senão repete o
	# primeiro frame de andar_baixo (a heroína fica parada de frente).
	var tex_luta := _carregar(CAMINHO_LUTA)
	if tex_luta != null:
		_adicionar(sf, "parado", tex_luta, 0, 245, 300, [0, 490, 245], 1.0)
	else:
		_adicionar(sf, "parado", tex, 0, 240, 300, [0], 1.0)
	return sf


# Frames da luta: atacar (5 frames de 249x312, y=312), defender
# (3 frames de 240x298, y=894) e parado (3 frames de 245x300, y=600).
# Devolve null se a folha de luta não existir.
static func frames_luta() -> SpriteFrames:
	var tex := _carregar(CAMINHO_LUTA)
	if tex == null:
		return null
	var sf := SpriteFrames.new()
	_adicionar(sf, "atacar", tex, 312, 249, 312, [0, 249, 498, 747, 996], 5.0)
	_adicionar(sf, "defender", tex, 894, 240, 298, [0, 480, 240], 5.0)
	_adicionar(sf, "parado", tex, 600, 245, 300, [0, 490, 245], 2.0)
	return sf


# Retrato 32x32 da cavaleira para a tela de seleção de personagem.
# Devolve null se o PNG não existir (a tela usa o cavaleiro rosado).
static func textura_32() -> Texture2D:
	return _carregar(CAMINHO_32)


# Retrato 32x32 do cavaleiro (já existe no repositório).
static func textura_32_cavaleiro() -> Texture2D:
	return _carregar("res://teste/characters/hero_32x32.png")
