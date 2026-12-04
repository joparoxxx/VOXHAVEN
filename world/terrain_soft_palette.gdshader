shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;

// Keep the approved soft color and mipmaps at distance. Close surfaces use
// texel-center sampling and an original 64-cell-per-block micrograin.
uniform sampler2D terrain_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform float texture_saturation : hint_range(0.0, 1.0) = 0.91;
uniform float texture_contrast : hint_range(0.0, 1.0) = 0.94;
uniform float detail_strength : hint_range(0.0, 0.2) = 0.025;

float grain_hash(vec2 p) {
    return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
}

void fragment() {
    vec2 tex_size = vec2(textureSize(terrain_texture, 0));
    vec2 texel = UV * tex_size;
    vec2 dx = dFdx(UV);
    vec2 dy = dFdy(UV);
    float footprint = max(length(dx * tex_size), length(dy * tex_size));
    float close_weight = 1.0 - smoothstep(0.45, 1.15, footprint);
    vec2 snapped = (floor(texel) + vec2(0.5)) / tex_size;
    // Explicit gradients keep the mip level stable when UVs snap to texels.
    vec3 original = textureGrad(terrain_texture, mix(UV, snapped, close_weight), dx, dy).rgb;
    float brightness = dot(original, vec3(0.2126, 0.7152, 0.0722));
    vec3 muted = mix(vec3(brightness), original, texture_saturation);
    vec3 soft = vec3(0.5) + (muted - vec3(0.5)) * (texture_contrast + 0.07 * close_weight);
    float fine_weight = 1.0 - smoothstep(0.25, 0.55, footprint);
    float grain = grain_hash(floor(texel * 0.5)) - 0.5;
    float clusters = grain_hash(floor(texel * 0.25)) - 0.5;
    // Fine matte grains and larger pores, faded before they alias.
    float relief_color = detail_strength * (grain * fine_weight + 0.75 * clusters * close_weight);
    ALBEDO = clamp((soft + vec3(relief_color)) * COLOR.rgb, vec3(0.0), vec3(1.0));
    ROUGHNESS = 1.0;
    METALLIC = 0.0;
}
