shader_type canvas_item;
// CSC13007 Part 4.4 — 2D Dissolve Shader (Simple Value Noise + Step + Glowing Ember/Jade Edge)
// Branchless GL Compatibility canvas_item shader (uses step/smoothstep/mix per godot-shaders-basics).

uniform float dissolve_amount : hint_range(0.0, 1.0) = 0.0;
uniform float edge_width : hint_range(0.01, 0.25) = 0.09;
uniform vec4 edge_color : source_color = vec4(1.0, 0.44, 0.16, 1.0);
uniform float noise_scale : hint_range(6.0, 64.0) = 24.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 uv) {
	vec2 i = floor(uv);
	vec2 f = fract(uv);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV) * COLOR;
	// Layered 2-octave procedural value noise (pixel-snapped to match crisp 2D sprite aesthetic)
	vec2 p = floor(UV * noise_scale * 2.0) * 0.5;
	float n = value_noise(p) * 0.72 + value_noise(p * 2.0 + vec2(11.7, 5.3)) * 0.28;

	// Threshold sweep across [0..1] with soft glowing burn rim and clean alpha cutout
	float thresh = dissolve_amount * (1.0 + edge_width);
	float keep_mask = step(thresh, n + 0.001);
	float edge_mask = step(thresh - edge_width, n) * (1.0 - keep_mask);
	float visible_mask = clamp(keep_mask + edge_mask, 0.0, 1.0);

	// Blend sprite pigment into bright glowing ember/soul-flame rim along dissolve border
	vec3 final_rgb = mix(tex.rgb, edge_color.rgb * 1.45, edge_mask);
	float out_alpha = tex.a * mix(1.0, visible_mask, step(0.001, dissolve_amount));
	COLOR = vec4(final_rgb, out_alpha);
}
