shader_type canvas_item;

// Screen texture setup for Godot 4
uniform sampler2D screen_texture : hint_screen_texture;

// Pixelation effect
uniform float pixel_size : hint_range(1.0, 8.0) = 3.0; // Controls pixelation strength
uniform float color_steps : hint_range(1.0, 64.0) = 32.0; // Controls color depth
uniform bool dithering_enabled = true; // Enables dithering

// Bayer Matrix for dithering (4x4)
const mat4 bayer_matrix = mat4(
    vec4( 0.0,  8.0,  2.0, 10.0) / 16.0,
    vec4(12.0,  4.0, 14.0,  6.0) / 16.0,
    vec4( 3.0, 11.0,  1.0,  9.0) / 16.0,
    vec4(15.0,  7.0, 13.0,  5.0) / 16.0
);

void fragment() {
    // Get pixelized UV coordinates
    vec2 screen_uv = SCREEN_UV;
    vec2 pixel_uv = floor(screen_uv * vec2(textureSize(screen_texture, 0)) / pixel_size) * pixel_size / vec2(textureSize(screen_texture, 0));

    // Sample color from screen texture
    vec4 color = texture(screen_texture, pixel_uv);

    // Apply color quantization
    color.rgb = floor(color.rgb * color_steps) / color_steps;

    // Apply dithering effect
    if (dithering_enabled) {
        vec2 dither_pos = mod(FRAGCOORD.xy, 4.0);
        float dither_value = bayer_matrix[int(dither_pos.x)][int(dither_pos.y)];
        color.rgb += dither_value / color_steps;
    }

    COLOR = color;
}
