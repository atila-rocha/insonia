shader_type canvas_item;
render_mode unshaded;
// Efeito de tela de "pouca sanidade": dessatura a imagem do mundo (B&W) e a
// tinge de vermelho, ambos de forma progressiva via uniforms.
// O quad cheio amostra a cena já renderizada (camadas abaixo do CanvasLayer
// que usa este material) e a recompõe desaturada/envermelhada, cobrindo tudo.

// Amostra a tela já desenhada ANTES deste CanvasLayer começar a compor.
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_nearest;
// 0 = cor original, 1 = totalmente cinza (dessaturado).
uniform float intensidade : hint_range(0.0, 1.0) = 0.0;
// 0 = sem tinta, 1 = tinta vermelha cheia aplicada sobre o (possível) cinza.
uniform float vermelho : hint_range(0.0, 1.0) = 0.0;
uniform vec4 cor_tinta : source_color = vec4(0.78, 0.03, 0.03, 1.0);

void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	// Luminância relativa (Rec. 601) para dessaturar.
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 cor = mix(c, vec3(lum), intensidade);
	// Tinge de vermelho preservando brilho (multiplicativo) conforme `vermelho`.
	cor = mix(cor, cor * cor_tinta.rgb, vermelho);
	COLOR = vec4(cor, 1.0);
}