// Yol boyası: şerit çizgileri, yaya geçidi, dur çizgisi. Lastik geçtikçe aşınmış görünür (dünya
// koordinatlı gürültüyle kenarları yenmiş, yer yer silikleşmiş), hafif parlak. Islakken daha parlak.
shader_type spatial;
render_mode cull_disabled;

uniform vec4 color : source_color = vec4(0.93, 0.93, 0.92, 1.0);
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float wear = 0.35;
uniform float wet = 0.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float n1 = texture(noise_tex, wpos.xz * 0.35).r;
	float n2 = texture(noise_tex, wpos.xz * 2.1 + vec2(0.3, 0.7)).r;
	float n3 = texture(noise_tex, wpos.xz * 0.05 + vec2(0.61, 0.19)).r;
	float erosion = n1 * 0.55 + n2 * 0.45;
	float local_wear = wear * (0.6 + 0.8 * n3);
	ALPHA = step(local_wear * 0.75, erosion);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALBEDO = color.rgb * (0.82 + 0.25 * n2) * mix(1.0, 0.85, wet);
	ROUGHNESS = mix(0.55, 0.12, wet);
	SPECULAR = 0.5;
}
