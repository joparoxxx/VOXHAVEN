shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_lambert, specular_disabled;

// BL-R5: a single shared visual-only water material for the chunk water pass.
// World coordinates keep ripples continuous across chunks and camera movement.
uniform vec4 deep_color : source_color = vec4(0.27, 0.48, 0.61, 1.0);
uniform vec4 light_color : source_color = vec4(0.43, 0.66, 0.73, 1.0);
uniform vec4 shore_color : source_color = vec4(0.59, 0.74, 0.72, 1.0);
uniform float ripple_speed : hint_range(0.0, 2.0) = 0.35;
uniform float detail_strength : hint_range(0.0,1.0) = 1.0;
varying vec3 water_position;
varying float shore_weight;
varying float surface_face;

void vertex() {
    water_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    shore_weight = COLOR.r;
    surface_face = max(NORMAL.y, 0.0);
}

void fragment() {
    // Two broad waves, no screen/depth texture, normal map or vertex displacement.
    float phase = TIME * ripple_speed;
    // Broad voxel-shaped ripples, continuous across world chunk boundaries.
    vec2 cells = floor(water_position.xz * 8.0) / 8.0;
    vec2 ripple_pos = mix(cells, water_position.xz, 0.35);
    float a = sin(dot(ripple_pos, vec2(1.7, 3.1)) + phase);
    float b = sin(dot(ripple_pos, vec2(-2.4, 0.8)) - phase * 0.7);
    float ripple = smoothstep(0.58, 0.95, a * 0.65 + b * 0.35);
    float shore = smoothstep(0.12, 1.0, shore_weight) * surface_face;
    vec3 water = mix(deep_color.rgb, light_color.rgb, 0.20 + 0.30 * ripple * surface_face);
    // Animated shoreline foam is masked to existing solid-neighbor data.
    // No screen texture, extra geometry or depth-buffer read.
    float c = sin(dot(water_position.xz, vec2(5.8,-4.2)) - phase*1.9);
    float foam = smoothstep(0.68,0.93,a*0.48+b*0.26+c*0.26);
    foam *= shore * detail_strength;
    vec3 shallow = mix(water, shore_color.rgb, shore * 0.43);
    ALBEDO = mix(shallow, vec3(0.84,0.91,0.87), foam * 0.62);
    ALPHA = mix(0.63, 0.48, shore) + foam*0.15;
    ROUGHNESS = 0.65;
    METALLIC = 0.0;
}
