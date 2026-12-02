shader_type sky;
// Original screen-space voxel diorama backdrop, not a physically based sky.
// Only background pixels receive clouds, celestial bodies or lightning.
uniform vec4 zenith : source_color = vec4(0.30,0.49,0.68,1.0);
uniform vec4 horizon : source_color = vec4(0.72,0.83,0.85,1.0);
uniform float day = 1.0;
uniform float hour = 12.0;
uniform float cloud_phase = 0.0;
uniform float cloud_enabled = 1.0;
uniform float overcast = 0.0;
uniform float flash = 0.0;
uniform vec2 viewport_size = vec2(1280.0,720.0);

float hash_cell(vec2 p) {
    return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}

float square_disc(vec2 p, float radius) {
    return 1.0-step(radius,max(abs(p.x),abs(p.y)));
}

void sky() {
    if (AT_CUBEMAP_PASS) {
        COLOR = mix(horizon.rgb,zenith.rgb,smoothstep(0.0,1.0,EYEDIR.y));
    } else {
        vec2 uv = SCREEN_UV;
        // Godot 4.5.1 GLES3 sky.glsl passes raw gl_FragCoord.xy here,
        // unlike the normalized UV on RD. See upstream issue #121522.
        #if CURRENT_RENDERER == RENDERER_COMPATIBILITY
            uv = uv / max(viewport_size,vec2(1.0));
            uv.y = 1.0 - uv.y;
        #endif
        uv = clamp(uv,vec2(0.0),vec2(1.0));
        vec3 col = mix(zenith.rgb,horizon.rgb,smoothstep(0.05,0.95,uv.y));
        float night = 1.0-smoothstep(0.06,0.50,day);
        vec2 grid = uv*vec2(96.0,54.0);
        vec2 star_cell = floor(grid);
        float h = hash_cell(star_cell);
        float star = step(0.973,h)*square_disc(fract(grid)-0.5,0.15);
        col += vec3(0.64,0.73,0.88)*star*night*(1.0-overcast);
        float sun_t = clamp((hour-5.0)/14.0,0.0,1.0);
        vec2 sun_center = vec2(mix(0.18,0.82,sun_t),0.39-0.24*sin(sun_t*3.14159));
        vec2 sp = (uv-sun_center)*vec2(1.7778,1.0);
        float sun_visible = smoothstep(4.8,5.8,hour)*(1.0-smoothstep(18.2,19.4,hour));
        float sun_disc = square_disc(floor(sp*180.0)/180.0,0.042);
        col = mix(col,vec3(1.0,0.83,0.54),sun_disc*sun_visible*(1.0-overcast*0.86));
        float moon_t = mod(hour+5.0,24.0)/10.0;
        vec2 mp = (uv-vec2(mix(0.20,0.77,clamp(moon_t,0.0,1.0)),0.19))*vec2(1.7778,1.0);
        mp = floor(mp*220.0)/220.0;
        float moon = square_disc(mp,0.032)*(1.0-square_disc(mp-vec2(0.018,-0.009),0.027));
        col = mix(col,vec3(0.76,0.86,0.98),moon*night*(1.0-overcast*0.8));
        // Clustered, stepped cloud silhouettes. One bounded shader layer;
        // no transparent geometry over the colony or extra draw calls.
        if (cloud_enabled > 0.5) {
            vec2 cp = vec2(uv.x*28.0+cloud_phase,uv.y*18.0);
            vec2 cell = floor(cp);
            float cluster = hash_cell(floor(cell/vec2(5.0,2.0)));
            float shape = step(0.33-overcast*0.19,cluster);
            shape *= step(0.13,uv.y)*(1.0-step(0.48,uv.y));
            shape *= step(0.18,hash_cell(vec2(floor(cell.x/2.0),floor(cell.y/2.0))));
            vec3 cloud = mix(vec3(0.22,0.29,0.39),vec3(0.90,0.92,0.90),day);
            cloud = mix(cloud,vec3(0.35,0.40,0.47),overcast);
            col = mix(col,cloud,shape*0.72);
        }
        // Small, low-contrast lightning silhouette and soft flash, no strobe.
        if (flash > 0.001) {
            float bolt_x = 0.76 + floor(uv.y*24.0)*0.003 - mod(floor(uv.y*24.0),3.0)*0.009;
            float bolt = (1.0-step(0.004,abs(uv.x-bolt_x)))*step(0.23,uv.y)*(1.0-step(0.62,uv.y));
            col += vec3(0.67,0.77,0.94)*bolt*flash*1.7;
            col = mix(col,vec3(0.79,0.85,0.93),flash*0.28);
        }
        COLOR = clamp(col,vec3(0.0),vec3(1.0));
    }
}
