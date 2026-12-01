// Original VOXHAVEN upgrade glint. Apply as a ShaderMaterial overlay to the
// tool mesh only for ranked tools. One shared material per rank is sufficient.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back;

uniform vec4 glint_color : source_color = vec4(0.55, 0.72, 1.0, 1.0);
uniform float rank : hint_range(1.0, 10.0, 1.0) = 1.0;
uniform float speed : hint_range(0.0, 2.0, 0.01) = 0.30;
uniform float opacity : hint_range(0.0, 1.0, 0.01) = 0.35;
varying vec3 tool_position;

void vertex() {
	tool_position = VERTEX;
}

void fragment() {
	// A smooth diagonal light band moves in local space; no texture is needed.
	float phase = fract(tool_position.x * 1.8 + tool_position.y * 1.3 - TIME * speed);
	float band = 1.0 - smoothstep(0.02, 0.15, abs(phase - 0.5));
	float rank_strength = mix(0.35, 1.0, clamp((rank - 1.0) / 9.0, 0.0, 1.0));
	ALBEDO = glint_color.rgb;
	ALPHA = band * opacity * rank_strength * glint_color.a;
}
