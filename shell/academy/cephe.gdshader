// Bina cephesi: duvar dokusu (sıva ya da tuğla) üzerine metre ölçekli pencere ızgarası.
// UV metre cinsindendir: x duvar boyunca, y yerden yükseklik. Köşe rengi (COLOR) binanın tonu.
// Gece pencerelerin bir kısmı yanar.
shader_type spatial;

uniform sampler2D wall_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall_arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tex_scale = 0.33;          // doku tekrarı: metre başına
uniform vec2 cell = vec2(3.2, 3.0);      // pencere aralığı ve kat yüksekliği (m)
uniform vec2 window_size = vec2(1.45, 1.55);
uniform float sill = 0.85;               // pencerenin kattaki alt kenarı (m)
uniform float frame = 0.08;              // pencere çerçevesi (m)
uniform vec3 glass_color : source_color = vec3(0.05, 0.07, 0.09);
uniform vec3 frame_color : source_color = vec3(0.82, 0.82, 0.80);
uniform float night = 0.0;

varying vec3 tint;

void vertex() {
	tint = COLOR.rgb;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 m = UV;
	vec2 tuv = m * tex_scale;
	vec3 wall = texture(wall_albedo, tuv).rgb * tint;
	vec3 arm = texture(wall_arm, tuv).rgb;
	vec3 nrm = texture(wall_normal, tuv).rgb;

	vec2 c = mod(m, cell);
	vec2 id = floor(m / cell);
	float half_w = window_size.x * 0.5;
	float dx = abs(c.x - cell.x * 0.5);
	float y0 = sill;
	float y1 = sill + window_size.y;
	// Çerçeve dahil pencere alanı ve camın kendisi
	float outer = step(dx, half_w + frame) * step(y0 - frame, c.y) * step(c.y, y1 + frame);
	float inner = step(dx, half_w) * step(y0, c.y) * step(c.y, y1);
	// Zemin katta pencere yerine daha geniş vitrin camı
	if (id.y < 0.5) {
		outer = step(dx, cell.x * 0.42 + frame) * step(0.35 - frame, c.y) * step(c.y, 2.45 + frame);
		inner = step(dx, cell.x * 0.42) * step(0.35, c.y) * step(c.y, 2.45);
	}
	float fr = outer - inner;

	vec3 col = mix(wall, frame_color, fr);
	col = mix(col, glass_color, inner);
	ALBEDO = col;
	ROUGHNESS = mix(mix(arm.g, 0.45, fr), 0.06, inner);
	METALLIC = mix(arm.b, 0.0, outer);
	SPECULAR = mix(0.5, 0.9, inner);
	AO = mix(arm.r, 1.0, outer);
	NORMAL_MAP = mix(nrm, vec3(0.5, 0.5, 1.0), outer);

	// Gece: pencerelerin üçte biri kadarı loş, sıcak bir ışıkla yanar (her pencere kendi rastgele
	// değeriyle; parlaklık da pencereden pencereye değişir)
	float r = hash(id + floor(tint.rg * 97.0));
	float lit = step(0.66, r);
	float level = 0.25 + 0.35 * fract(r * 13.7);
	vec3 warm = mix(vec3(1.0, 0.62, 0.30), vec3(0.95, 0.85, 0.7), fract(r * 7.3));
	EMISSION = night * inner * lit * warm * level;
	ALBEDO = mix(ALBEDO, ALBEDO * 0.35, night * inner * lit);
}
