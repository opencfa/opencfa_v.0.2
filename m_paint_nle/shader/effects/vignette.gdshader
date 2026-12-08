shader_type canvas_item;


uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float vignette_intensity : hint_range(0.0, 5.0) = 2.0;
uniform float vignette_softness : hint_range(0.0, 1.0) = 0.5;
uniform vec4 vignette_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);


void fragment() {
    // 1. Grab the raw screen color
    vec4 base_color = texture(screen_tex, SCREEN_UV);
    
    // 2. Calculate pixel distance from the center
    vec2 center = vec2(0.5, 0.5);
    float dist = distance(SCREEN_UV, center);
    
    // 3. Create a smooth gradient mask
    // smoothstep(inner_edge, outer_edge, value)
    float inner_edge = 0.5 - vignette_softness;
    float outer_edge = 0.5 + vignette_softness;
    float mask = smoothstep(inner_edge, outer_edge, dist * vignette_intensity);
    
    // 4. Mix the screen color with the vignette color using the calculated mask
    COLOR = mix(base_color, vignette_color, mask);
}

