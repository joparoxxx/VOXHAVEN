shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform float wind_strength : hint_range(0.0,0.1) = 0.035;
uniform bool small_plant = false;
void vertex() {
    if (wind_strength > 0.0) {
    vec3 world_pos = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
    float anchor = small_plant ? COLOR.r : smoothstep(0.7,3.0,VERTEX.y);
    float wave = sin(TIME*1.6+world_pos.x*0.55+world_pos.z*0.37);
    VERTEX.x += wave*anchor*wind_strength;
    VERTEX.z += cos(TIME*1.1+world_pos.x*0.31)*anchor*wind_strength*0.45;
    }
}
void fragment() {
    vec3 base = texture(atlas,UV).rgb;
    float luma = dot(base,vec3(0.2126,0.7152,0.0722));
    ALBEDO = mix(vec3(luma),base,0.88);
    ROUGHNESS = 1.0;
    METALLIC = 0.0;
}
