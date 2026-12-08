shader_type canvas_item;


uniform sampler2D flowmap;
uniform float strength = 0.1;
uniform float speed = 1.0;


void fragment() {
    // Read directional data from the flowmap (convert 0..1 to -1..1)
    vec2 flow = texture(flowmap, UV).rg * 2.0 - 1.0;
    
    // Create two time phases that loop from 0.0 to 1.0
    float phase1 = fract(TIME * speed);
    float phase2 = fract(TIME * speed + 0.5);
    
    // Distort the UVs along the flow vectors
    vec2 uv1 = UV - flow * phase1 * strength;
    vec2 uv2 = UV - flow * phase2 * strength;
    
    // Sample the base texture twice
    vec4 tex1 = texture(TEXTURE, uv1);
    vec4 tex2 = texture(TEXTURE, uv2);
    
    // Blend between the two phases to hide the resetting loop
    float blend = abs(phase1 - 0.5) * 2.0; 
    COLOR = mix(tex1, tex2, blend);
}