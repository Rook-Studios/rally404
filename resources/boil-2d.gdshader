shader_type canvas_item;

uniform float time_speed : hint_range(0.0, 5.0) = 1.0;  // Speed of distortion
uniform float distortion_amount : hint_range(0.0, 5.0) = 1.0;  // Strength of distortion
uniform float chop_frequency : hint_range(0.1, 1.0) = 0.2;  // How often the distortion "flips" (in seconds)

void fragment() {
    // Quantize the time to create discrete steps
    float quantized_time = floor(TIME / chop_frequency) * chop_frequency;

    // Use the quantized time to calculate the distortion
    vec2 noise = vec2(
        sin(quantized_time * time_speed + UV.x * 10.0) * distortion_amount,
        cos(quantized_time * time_speed + UV.y * 10.0) * distortion_amount
    );
    
    // Apply the distortion to the UV coordinates
    vec2 distorted_uv = UV + noise * 0.01;
    COLOR = texture(TEXTURE, distorted_uv);
}
