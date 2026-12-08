shader_type canvas_item;


uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float offset_strength : hint_range(0.0, 0.1) = 0.02;


void fragment() {
    vec2 uv = SCREEN_UV;
    
    // Calculate distance from the center of the screen (0.5, 0.5)
    vec2 center = vec2(0.5, 0.5);
    vec2 dist_from_center = uv - center;
    
    // 1. Scale the RGB offset based on how far the pixel is from the center.
    // The center stays perfectly crisp, while the edges bleed heavily.
    vec2 r_offset = dist_from_center * offset_strength;
    vec2 b_offset = dist_from_center * -offset_strength; // Opposite direction
    
    // 2. Sample the screen texture at the shifted UVs
    float r = texture(screen_tex, uv + r_offset).r;
    float g = texture(screen_tex, uv).g; // Green stays anchored
    float b = texture(screen_tex, uv + b_offset).b;
    float a = texture(screen_tex, uv).a;
    
    COLOR = vec4(r, g, b, a);
}
