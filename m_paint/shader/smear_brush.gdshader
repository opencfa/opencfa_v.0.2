shader_type canvas_item;


// Grabs the viewport's current pixels
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec2 stroke_direction = vec2(0.0);
uniform float smear_strength = 0.05;
uniform sampler2D brush_mask; 


void fragment() {
    // Offset the screen UV by the mouse direction to drag the pixels
    vec2 offset_uv = SCREEN_UV - (stroke_direction * smear_strength);
    
    // Sample the dragged background
    vec4 smeared_color = texture(screen_tex, offset_uv);
    
    // Use the brush texture as an alpha mask so it has soft edges
    float mask_alpha = texture(brush_mask, UV).a;
    
    COLOR = vec4(smeared_color.rgb, mask_alpha);
}