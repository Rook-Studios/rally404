/*
	Glitch Effect Shader by Yui Kinomoto @arlez80

	MIT License
*/

shader_type canvas_item;

// 振動の強さ
uniform float shake_power = 0.03;
// 振動率
uniform float shake_rate : hint_range( 0.0, 1.0 ) = 0.2;
// 振動速度
uniform float shake_speed = 5.0;
// 振動ブロックサイズ
uniform float shake_block_size = 30.5;
// 色の分離率
uniform float shake_color_rate : hint_range( 0.0, 1.0 ) = 0.01;
// スクリーン
uniform sampler2D screen_texture : hint_screen_texture;

float random( float seed )
{
	return fract( 543.2543 * sin( dot( vec2( seed, seed ), vec2( 3525.46, -54.3415 ) ) ) );
}

void fragment() {
	// Start with the original UI texture
	vec4 ui_color = texture(TEXTURE, UV);

	// Setup glitch sampling from the screen
	float enable_shift = float(random(trunc(TIME * shake_speed)) < shake_rate);
	vec2 fixed_uv = SCREEN_UV;

	fixed_uv.x += (
		random((trunc(SCREEN_UV.y * shake_block_size) / shake_block_size) + TIME) - 0.5
	) * shake_power * enable_shift;

	vec4 screen_color = textureLod(screen_texture, fixed_uv, 0.0);

	// Add RGB separation
	screen_color.r = mix(
		screen_color.r,
		textureLod(screen_texture, fixed_uv + vec2(shake_color_rate, 0.0), 0.0).r,
		enable_shift
	);
	screen_color.b = mix(
		screen_color.b,
		textureLod(screen_texture, fixed_uv + vec2(-shake_color_rate, 0.0), 0.0).b,
		enable_shift
	);

	// Mix the UI texture with the glitch (adjust blend factor as needed)
	COLOR = mix(ui_color, screen_color, enable_shift * 0.6);
}

