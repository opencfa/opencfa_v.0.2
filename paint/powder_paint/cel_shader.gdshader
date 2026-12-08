//shader_type canvas_item;
//
//
//// Adjust the number of color bands. Lower = more "toon" looking.
//uniform float color_bands : hint_range(2.0, 16.0) = 5.0;
//
//
//void fragment() {
    //vec4 tex_color = texture(TEXTURE, UV);
    //
    //// Only apply shading where the user has drawn (ignore transparent background)
    //if (tex_color.a > 0.0) {
        //// Posterize the RGB values
       //// tex_color.rgb = floor(tex_color.rgb * color_bands + 0.5) / color_bands;
    //}
    //
    //COLOR = tex_color;
//}