extends RefCounted
# Estilo visual único das telas do Alice (menu, seleções, intro, loja,
# vitória). Usa a mesma paleta da Bolsa: painel escuro + borda dourada.
# Uso: const Estilo := preload("res://estilo_telas.gd")

const PAINEL := Color(0.09, 0.07, 0.16, 0.97)
const OURO := Color(0.85, 0.65, 0.2)
const OURO_CLARO := Color(0.95, 0.83, 0.54)
const CREME := Color(1.0, 0.99, 0.95)
const VERDE_FUNDO := Color(0.05, 0.12, 0.05)
const VERDE_BOTAO := Color(0.15, 0.45, 0.2)
const VERDE_BOTAO_HOVER := Color(0.2, 0.58, 0.26)
const VERDE_BOTAO_PRESS := Color(0.1, 0.32, 0.14)
const AZUL_BOTAO := Color(0.15, 0.3, 0.65)
const AZUL_BOTAO_HOVER := Color(0.2, 0.4, 0.8)
const AZUL_BORDA := Color(0.5, 0.7, 1.0)
const ROSA_BOTAO := Color(0.65, 0.25, 0.5)
const ROSA_BOTAO_HOVER := Color(0.78, 0.32, 0.6)
const ROSA_BORDA := Color(1.0, 0.6, 0.85)
const CINZA_DESATIVADO := Color(0.25, 0.25, 0.28)
const TEXTO_FRACO := Color(0.75, 0.75, 0.78)
const VERDE_MSG := Color(0.55, 0.95, 0.55)
const VERMELHO_MSG := Color(1.0, 0.55, 0.5)


static func caixa_painel() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = PAINEL
	s.border_color = OURO
	s.set_border_width_all(3)
	s.set_corner_radius_all(16)
	s.content_margin_left = 28
	s.content_margin_right = 28
	s.content_margin_top = 24
	s.content_margin_bottom = 24
	return s


static func _caixa_botao(cor: Color, borda: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.border_color = borda
	s.set_border_width_all(3)
	s.set_corner_radius_all(12)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s


static func estilizar_botao_cor(b: Button, cor: Color, cor_hover: Color, borda: Color, tamanho_fonte := 26) -> void:
	b.add_theme_stylebox_override("normal", _caixa_botao(cor, borda))
	b.add_theme_stylebox_override("hover", _caixa_botao(cor_hover, OURO_CLARO))
	b.add_theme_stylebox_override("pressed", _caixa_botao(cor.darkened(0.25), borda))
	b.add_theme_stylebox_override("disabled", _caixa_botao(CINZA_DESATIVADO, Color(0.4, 0.4, 0.42)))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", CREME)
	b.add_theme_color_override("font_hover_color", CREME)
	b.add_theme_color_override("font_pressed_color", OURO_CLARO)
	b.add_theme_color_override("font_disabled_color", TEXTO_FRACO)
	b.add_theme_font_size_override("font_size", tamanho_fonte)


static func estilizar_botao(b: Button, tamanho_fonte := 26) -> void:
	estilizar_botao_cor(b, VERDE_BOTAO, VERDE_BOTAO_HOVER, OURO, tamanho_fonte)


static func estilizar_botao_azul(b: Button, tamanho_fonte := 26) -> void:
	estilizar_botao_cor(b, AZUL_BOTAO, AZUL_BOTAO_HOVER, AZUL_BORDA, tamanho_fonte)


static func estilizar_botao_rosa(b: Button, tamanho_fonte := 26) -> void:
	estilizar_botao_cor(b, ROSA_BOTAO, ROSA_BOTAO_HOVER, ROSA_BORDA, tamanho_fonte)


static func titulo(l: Label, tamanho := 44) -> void:
	l.add_theme_color_override("font_color", OURO_CLARO)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_font_size_override("font_size", tamanho)
