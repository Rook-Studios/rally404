shader_type spatial;
render_mode blend_mix, depth_prepass_alpha, cull_back;

uniform sampler2D albedo_texture : source_color;

uniform float shake_power = 0.5;
uniform float shake_rate : hint_range(0.0, 1.0) = 0.4;
uniform float shake_speed = 5.0;
uniform float shake_block_size = 30.0;
uniform float chroma_offset = 0.004;
uniform float brightness_offset = 1.2;

uniform float glitch_alpha : hint_range(0.0, 1.0) = 0.55; // transparent when glitching
uniform float idle_alpha   : hint_range(0.0, 1.0) = 1.0;  // opaque when not glitching

varying float is_glitching;

float rand(float x) {
	return fract(sin(x * 12345.6789) * 98765.4321);
}

void vertex() {
	float t = mod(TIME, 5.0);
	is_glitching = float(rand(floor(t * shake_speed)) < shake_rate);

	float offset = (rand((floor(VERTEX.y * shake_block_size) / shake_block_size) + t) - 0.5)
		* shake_power * is_glitching;
	VERTEX.x += offset;
}

void fragment() {
	vec2 uv = UV;
	vec4 base_color = texture(albedo_texture, uv);

	if (is_glitching > 0.5) {
		vec4 r_shift = texture(albedo_texture, uv + vec2(chroma_offset, 0.0));
		vec4 b_shift = texture(albedo_texture, uv - vec2(chroma_offset, 0.0));
		vec3 glitch_color = vec3(r_shift.r, base_color.g, b_shift.b);

		ALBEDO = glitch_color;
		ALPHA = glitch_alpha * base_color.a;
	} else {
		ALBEDO = base_color.rgb * brightness_offset;
		ALPHA = idle_alpha * base_color.a;
	}
}