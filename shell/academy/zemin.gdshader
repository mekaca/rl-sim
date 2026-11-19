// Arazi: çimen ve toprak dokusu (Poly Haven, CC0) büyük ölçekli gürültüyle karışır; doku tekrarını
// kırmak için ikinci, döndürülmüş bir örnek ve geniş renk değişimi kullanılır. Eğimli yamaçlarda
// toprak ve taş çıkar. Dünya koordinatıyla dokulanır (UV gerekmez).
shader_type spatial;
render_mode cull_back;

uniform sampler2D grass_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float scale = 0.18;
uniform float dirt_scale = 0.22;
uniform float dirt_amount = 0.22;
uniform vec3 grass_tint : source_color = vec3(1.0);
uniform vec3 dry_tint : source_color = vec3(0.86, 0.80, 0.55);
uniform float dryness = 0.25;
uniform float wet = 0.0;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec3 tex2(sampler2D t, vec2 uv, vec2 uv2, float k) {
	return mix(texture(t, uv).rgb, texture(t, uv2).rgb, k);
}

void fragment() {
	float n_big = texture(noise_tex, wpos.xz * 0.0035).r;
	float n_mid = texture(noise_tex, wpos.xz * 0.019 + vec2(0.37, 0.11)).r;
	float n_small = texture(noise_tex, wpos.xz * 0.09 + vec2(0.71, 0.53)).r;
	mat2 rot = mat2(vec2(0.8, -0.6), vec2(0.6, 0.8));
	vec2 uv = wpos.xz * scale;
	vec2 uv2 = rot * uv * 0.71 + vec2(0.31, 0.77);
	float k = smoothstep(0.35, 0.65, n_mid);
	vec3 g_alb = tex2(grass_albedo, uv, uv2, k);
	vec3 g_nrm = tex2(grass_normal, uv, uv2, k);
	vec3 g_arm = tex2(grass_arm, uv, uv2, k);
	vec2 duv = wpos.xz * dirt_scale;
	vec2 duv2 = rot * duv * 0.67 + vec2(0.13, 0.41);
	vec3 d_alb = tex2(dirt_albedo, duv, duv2, k);
	vec3 d_nrm = tex2(dirt_normal, duv, duv2, k);
	vec3 d_arm = tex2(dirt_arm, duv, duv2, k);
	// Kuru ve yeşil alanlar, geniş ölçekte renk değişimi
	float dry = smoothstep(0.45, 0.85, n_big + n_small * 0.25) * dryness;
	g_alb *= grass_tint * mix(vec3(1.0), dry_tint, dry) * (0.82 + 0.36 * n_mid);
	// Toprak lekeleri ve eğimli yamaçlar
	float slope = 1.0 - clamp(wnrm.y, 0.0, 1.0);
	float dirt = smoothstep(1.0 - dirt_amount - 0.06, 1.0 - dirt_amount + 0.06, n_big * 0.55 + n_mid * 0.3 + n_small * 0.15);
	dirt = max(dirt, smoothstep(0.18, 0.38, slope));
	ALBEDO = mix(g_alb, d_alb * (0.85 + 0.3 * n_small), dirt);
	NORMAL_MAP = mix(g_nrm, d_nrm, dirt);
	vec3 arm = mix(g_arm, d_arm, dirt);
	AO = arm.r;
	AO_LIGHT_AFFECT = 0.4;
	ROUGHNESS = mix(arm.g, arm.g * 0.35, wet);
	METALLIC = 0.0;
	SPECULAR = 0.35;
}
