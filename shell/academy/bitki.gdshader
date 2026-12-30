// Bitki örtüsü: yapraklar, çimen kartları ve uzak ağaç kartları. Rüzgârda salınır (gövdeden uzaklaştıkça
// daha çok), yaprak kenarları kesiktir (alfa eşiği), güneş yaprakların arkasından geçer (yarı saydamlık).
// Salınımın evresi her örneğin dünya konumundan çıkar: aynı modelden yüzlerce ağaç birlikte sallanmaz.
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool has_normal = false;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform float alpha_cut = 0.45;
uniform float sway = 0.06;
uniform float sway_height = 6.0;
uniform float flutter = 0.15;
uniform float wind_speed = 1.2;
uniform vec3 backlight : source_color = vec3(0.30, 0.34, 0.16);
uniform float roughness = 0.78;
uniform float tint_var = 0.12;
// Yaprak kümelerinin içi köşe rengiyle koyulaşır (çimen kartlarında kapalı)
uniform bool use_color = true;
// Kameraya bundan yakın yapraklar seyrelip kaybolur (metre; 0 = kapalı): takip kamerası ağacın içinden
// geçerken görüşü kapatmasınlar. Gölgeleri durur.
uniform float near_fade = 0.0;

varying float v_tint;

void vertex() {
	vec3 origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float h = clamp(VERTEX.y / sway_height, 0.0, 1.2);
	float ph = dot(origin.xz, vec2(0.131, 0.173));
	float t = TIME * wind_speed;
	vec2 w = vec2(sin(t + ph) + 0.35 * sin(2.7 * t + ph * 1.7), 0.6 * cos(0.83 * t + ph)) * sway * h * h;
	w += vec2(sin(t * 5.7 + VERTEX.x * 2.3 + ph), cos(t * 4.9 + VERTEX.z * 2.1 + ph)) * sway * flutter * h;
	VERTEX.xz += w;
	v_tint = fract(sin(ph * 91.7) * 4375.85);
}

void fragment() {
	if (near_fade > 0.0 && !IN_SHADOW_PASS) {
		float keep = smoothstep(near_fade * 0.5, near_fade, length(VERTEX));
		float n = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (n >= keep) {
			discard;
		}
	}
	vec4 a = texture(albedo_tex, UV) * albedo_color;
	vec3 vc = use_color ? COLOR.rgb : vec3(1.0);
	ALBEDO = a.rgb * vc * (1.0 - tint_var * 0.5 + tint_var * v_tint);
	ALPHA = a.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_cut;
	if (has_normal) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
	}
	ROUGHNESS = roughness;
	SPECULAR = 0.3;
	BACKLIGHT = backlight;
}
