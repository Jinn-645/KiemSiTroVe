shader_type canvas_item;
// Pixel-Quantized Abyssal Spirit & Core Mist Shader for Hazard Chasms (2A, 2B, 2E, 3B).
// Branchless GLSL math (mix / smoothstep / step) and source_color uniforms per godot-shaders-basics.

uniform vec2 surface_size = vec2(256.0, 44.0);
uniform float speed_scale : hint_range(0.1, 4.0) = 1.15;
uniform vec4 col_core : source_color = vec4(0.68, 0.16, 0.28, 0.88);
uniform vec4 col_glow : source_color = vec4(1.0, 0.44, 0.52, 0.95);
uniform vec4 col_crest : source_color = vec4(1.0, 0.80, 0.58, 1.0);

void fragment() {
	vec2 px = floor(UV * max(surface_size, vec2(1.0)));
	float t = TIME * speed_scale;
	float ny = clamp(px.y / max(surface_size.y, 1.0), 0.0, 1.0);

	// Dual-harmonic pixel-quantized billowing mist waves
	float wave_a = sin(px.x * 0.055 - t * 1.35) * 0.55 + sin(px.x * 0.13 + t * 0.85) * 0.45;
	float crest_y = 0.22 + 0.11 * wave_a;
	float body_mask = smoothstep(crest_y - 0.14, crest_y + 0.24, ny);

	// Rising internal heat / spirit filaments (branchless)
	float plume = sin(px.x * 0.18 + ny * 5.2 - t * 2.1) * cos(px.x * 0.07 - ny * 3.4 - t * 1.2);
	float hot_band = smoothstep(0.32, 0.86, plume) * (1.0 - smoothstep(0.15, 0.92, ny));
	float rim_mask = (1.0 - smoothstep(0.0, 0.11, abs(ny - crest_y))) * smoothstep(0.05, 0.95, 0.5 + 0.5 * wave_a);

	vec3 rgb = mix(col_glow.rgb, col_core.rgb, smoothstep(0.18, 0.88, ny));
	rgb = mix(rgb, col_crest.rgb, clamp(hot_band * 0.45 + rim_mask * 0.62, 0.0, 1.0));

	float edge_x = min(px.x, max(surface_size.x - 1.0 - px.x, 0.0));
	float fade_x = smoothstep(0.0, 8.0, edge_x);
	float alpha = body_mask * fade_x * mix(0.42, col_core.a, smoothstep(0.15, 0.85, ny));
	COLOR = vec4(rgb, alpha);
}
