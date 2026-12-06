shader_type canvas_item;

// Tira o fundo branco sólido dos sprites de inimigos que vieram
// sem transparência (npc_enemy_01/02/03/04.png). Pixels quase
// brancos (todos os canais acima do limiar) ficam transparentes.
// NÃO usar nos monstros de goblin/gosma (as folhas já têm
// transparência e têm brilhos brancos) nem no rei/cavaleiro
// sombrio (PNGs já transparentes).
uniform vec4 cor_chave : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float limiar = 0.92;
uniform float suavidade = 0.04;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float branco = min(tex.r, min(tex.g, tex.b));
	float chave = smoothstep(limiar, limiar + suavidade, branco);
	COLOR = vec4(tex.rgb, tex.a * (1.0 - chave));
}
