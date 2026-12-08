shader_type canvas_item;


uniform sampler2D flow_map : hint_default_black;
uniform float flow_scale : hint_range(0.0, 0.5) = 0.15;
uniform float cycle_speed : hint_range(0.1, 5.0) = 0.8;


void fragment() {
    vec4 flow_sample = texture(flow_map, UV);
    float speed_mask = flow_sample.b;


    // HARDWARE DEADZONE: Fixes rounding errors and prevents baseline color drift
    if (speed_mask < 0.02) {
        COLOR = texture(TEXTURE, UV);
    } else {
        vec2 flow_dir = (flow_sample.rg - vec2(0.5)) * 2.0;


        float t1 = fract(TIME * cycle_speed);
        float t2 = fract(TIME * cycle_speed + 0.5);


        vec2 uv1 = UV - flow_dir * speed_mask * flow_scale * t1;
        vec2 uv2 = UV - flow_dir * speed_mask * flow_scale * t2;


        vec4 col1 = texture(TEXTURE, uv1);
        vec4 col2 = texture(TEXTURE, uv2);


        float blend = abs((t1 - 0.5) * 2.0);
        COLOR = mix(col1, col2, blend);
    }
}

