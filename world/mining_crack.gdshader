shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back;
uniform float progress : hint_range(0.0,1.0) = 0.5;
varying vec3 local_pos;
varying vec3 local_normal;

void vertex() {
    local_pos = VERTEX;
    local_normal = NORMAL;
}

float line_distance(vec2 p, vec2 a, vec2 b) {
    vec2 v = b-a;
    return length(p-a-v*clamp(dot(p-a,v)/max(dot(v,v),0.0001),0.0,1.0));
}

void fragment() {
    vec3 n = abs(local_normal);
    vec2 p = (n.y > 0.5 ? local_pos.xz : (n.x > 0.5 ? local_pos.zy : local_pos.xy)) + vec2(0.5);
    p = (floor(p*32.0)+0.5)/32.0;
    float d = line_distance(p,vec2(0.48,0.53),vec2(0.48,0.53)+vec2(-0.28,-0.33)*progress);
    d = min(d,line_distance(p,vec2(0.48,0.53),vec2(0.48,0.53)+vec2(0.35,0.16)*progress));
    if (progress > 0.3) {
        d = min(d,line_distance(p,vec2(0.48,0.53),vec2(0.48,0.53)+vec2(0.13,-0.48)*progress));
        d = min(d,line_distance(p,vec2(0.48,0.53),vec2(0.48,0.53)+vec2(-0.22,0.46)*progress));
    }
    if (progress > 0.65) {
        d = min(d,line_distance(p,vec2(0.27,0.28),vec2(0.06,0.31)));
        d = min(d,line_distance(p,vec2(0.72,0.64),vec2(0.89,0.91)));
    }
    float mask = 1.0-smoothstep(0.014,0.029,d);
    if (mask < 0.03 || progress <= 0.0) { discard; }
    ALBEDO = vec3(0.095,0.072,0.057);
    ALPHA = mask*0.78;
}
