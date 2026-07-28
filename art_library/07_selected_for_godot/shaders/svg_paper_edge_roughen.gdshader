shader_type canvas_item;

uniform float paper_strength : hint_range(0.0, 0.4) = 0.10;
uniform float edge_roughness : hint_range(0.0, 0.35) = 0.08;
uniform float grain_scale : hint_range(8.0, 220.0) = 96.0;
uniform vec4 cool_shadow_tint : source_color = vec4(0.06, 0.10, 0.14, 1.0);

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 345.45));
    p += dot(p, p + 34.345);
    return fract(p.x * p.y);
}

void fragment() {
    vec4 tex = texture(TEXTURE, UV);
    if (tex.a <= 0.001) {
        COLOR = tex;
        return;
    }

    float n = hash21(floor(UV * grain_scale));
    float paper = mix(1.0 - paper_strength, 1.0 + paper_strength, n);
    tex.rgb *= paper;

    float edge = 1.0 - smoothstep(0.35, 1.0, tex.a);
    tex.a *= 1.0 - edge * edge_roughness * n;
    tex.rgb = mix(tex.rgb, cool_shadow_tint.rgb, edge * edge_roughness * 0.35);

    COLOR = tex;
}
