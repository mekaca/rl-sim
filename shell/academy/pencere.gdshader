// Bina camı: gündüz koyu ve parlak (gökyüzünü ve karşı binaları yansıtır); gece rastgele pencerelerde
// sıcak ya da soğuk ışık yanar. Hangi pencerenin yanacağı dünya konumundan çıkar (her açılışta aynı).
shader_type spatial;

uniform float night = 0.0;
uniform vec3 glass_color : source_color = vec3(0.045, 0.06, 0.075);
uniform float lit_fraction = 0.38;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

void fragment() {
	ALBEDO = glass_color;
	METALLIC = 0.2;
	ROUGHNESS = 0.05;
	SPECULAR = 0.9;
	if (night > 0.5) {
		vec3 cell = floor(wpos / vec3(1.7, 3.0, 1.7));
		float lit = step(1.0 - lit_fraction, hash(cell));
		vec3 warm = mix(vec3(1.0, 0.76, 0.45), vec3(0.82, 0.9, 1.0), step(0.8, hash(cell + 3.1)));
		EMISSION = warm * lit * (1.1 + 1.6 * hash(cell + 7.7));
		ALBEDO = mix(glass_color, vec3(0.2, 0.15, 0.1), lit);
	}
}
