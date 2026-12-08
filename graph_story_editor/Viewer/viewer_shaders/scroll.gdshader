shader_type canvas_item;


uniform vec2 speed = vec2(0.5, 0.0);


void fragment() {
    // Offset the UV coordinates by time multiplied by our speed parameter
    vec2 moving_uv = UV + (TIME * speed);
    
    // Sample the texture at the new moving coordinates
    COLOR = texture(TEXTURE, moving_uv);
}