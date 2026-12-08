shader_type canvas_item;


// We will feed the 2:1 SubViewport directly into this uniform
uniform sampler2D source_texture : filter_linear_mipmap; 
uniform float rotation_degrees = -90.0;
uniform float zoom : hint_range(0.5, 2.0) = 1.0;


void fragment() {
    // 1. Maintain a perfect circle projector lens regardless of window stretch
    float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
    vec2 centered_uv = UV - vec2(0.5);
    centered_uv.x *= aspect; 
    
    // 2. Calculate true circular radius
    float radius = length(centered_uv) * 2.0 / zoom;
    
    if (radius > 1.0) {
        COLOR = vec4(0.0, 0.0, 0.0, 1.0); // Absolute black outside projector range
    } else {
        float theta = atan(centered_uv.y, centered_uv.x) + radians(rotation_degrees);
        
        vec2 polar_uv;
        // X maps the angle to Equirectangular Longitude (0.0 to 1.0)
        polar_uv.x = fract((theta / (2.0 * PI)) + 0.5); 
        
        // Y maps the radius to Latitude (0.0 = Zenith/Center, 1.0 = Horizon/Edge)
        polar_uv.y = radius;
        
        // 3. Seam Fix: Clamp Y so the bottom edge doesn't wrap back to the top
        polar_uv.y = clamp(polar_uv.y, 0.001, 0.999);
        
        vec4 dome_color = texture(source_texture, polar_uv);
        
        // 4. Edge Fix: Smooth the outer rim to prevent jagged pixels
        float edge_mask = smoothstep(1.0, 0.995, radius);
        COLOR = vec4(dome_color.rgb * edge_mask, dome_color.a * edge_mask);
    }
}




//shader_type canvas_item;
//
//
//// Reads the raw output of the screen behind this node
//uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
//
//
//// Dome Configuration
//uniform float rotation_degrees = -90.0; // Rotates the starting point of the wrap
//uniform float vertical_stretch : hint_range(0.1, 2.0) = 1.0;
//uniform float edge_softness : hint_range(0.0, 0.5) = 0.02;
//
//
//void fragment() {
    //// 1. Shift UVs so (0,0) is exactly in the center of the screen
    //vec2 centered_uv = UV - vec2(0.5);
    //
    //// 2. Calculate the distance from the center (Radius) 
    //// Multiply by 2.0 so the edge of the circle touches the edges of a square UV space
    //float radius = length(centered_uv) * 2.0;
    //
    //// 3. Mask out the corners to create a perfect circle for the projector
    //if (radius > 1.0) {
        //COLOR = vec4(0.0, 0.0, 0.0, 1.0); // Absolute black outside the dome
    //} else {
        //// 4. Calculate the Polar Angle (Theta)
        //float theta = atan(centered_uv.y, centered_uv.x) + radians(rotation_degrees);
        //
        //// 5. Map Polar Coordinates back to the flat screen texture
        //vec2 polar_uv;
        //
        //// Map the angle (-PI to PI) to the X axis (0.0 to 1.0)
        //polar_uv.x = fract((theta / (2.0 * PI)) + 0.5); 
        //
        //// Map the radius to the Y axis
        //polar_uv.y = radius * vertical_stretch;
        //
        //// Sample the screen using the warped polar coordinates
        //vec4 dome_color = texture(screen_texture, polar_uv);
        //
        //// Optional: Soften the hard edge of the projector circle
        //float edge_fade = smoothstep(1.0, 1.0 - edge_softness, radius);
        //dome_color.rgb *= edge_fade;
        //
        //COLOR = dome_color;
    //}
//}