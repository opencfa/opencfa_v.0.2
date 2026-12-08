//### 1. VHS Glitch Shader (vhs_glitch.gdshader)
//This shader adds classic analog CRT distortion, including wavy horizontal tracking lines, randomized screen tearing, /scanlines, /and slight color separation.


shader_type canvas_item;


uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float glitch_intensity : hint_range(0.0, 1.0) = 0.03;
uniform float scanline_intensity : hint_range(0.0, 1.0) = 0.15;


// Pseudo-random generator
float rand(vec2 co) {
    return fract(sin(dot(co.xy ,vec2(12.9898,78.233))) * 43758.5453);
}


void fragment() {
    vec2 uv = SCREEN_UV;
    
    // 1. Wavy horizontal displacement (Tracking error)
    float displacement = sin(uv.y * 20.0 + TIME * 15.0) * glitch_intensity * 0.2;
    
    // 2. Random horizontal tearing
    float tear = (rand(vec2(TIME, uv.y)) - 0.5) * glitch_intensity;
    // Only apply tearing to thin, randomized horizontal bands
    if (rand(vec2(TIME * 0.1, uv.y)) > 0.95) {
        uv.x += tear;
    } else {
        uv.x += displacement;
    }
    
    // 3. Chromatic split (RGB separation based on the glitch intensity)
    vec2 r_offset = vec2(glitch_intensity * 0.05, 0.0);
    vec2 b_offset = vec2(-glitch_intensity * 0.05, 0.0);
    
    float r = texture(screen_tex, uv + r_offset).r;
    float g = texture(screen_tex, uv).g;
    float b = texture(screen_tex, uv + b_offset).b;
    float a = texture(screen_tex, uv).a;
    
    // 4. CRT Scanlines
    // Multiply by the screen resolution height for dense lines (assume ~1080p here, so 800-1000)
    float scanline = sin(uv.y * 800.0) * scanline_intensity;
    
    vec3 final_color = vec3(r, g, b) - scanline;
    COLOR = vec4(final_color, a);
}
