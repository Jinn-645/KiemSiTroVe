shader_type canvas_item;
// Dark Fantasy Pixel-Art Water Surface — Biome-Matched, Soft Horizontal Ripples, Zero Sci-Fi Stripes.

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform vec2 surface_size = vec2(256.0, 48.0);
uniform float reflection_scale = 0.72;
uniform vec4 col_deep : source_color = vec4(0.08, 0.11, 0.14, 1.0);
uniform vec4 col_mid : source_color = vec4(0.14, 0.19, 0.22, 1.0);
uniform vec4 col_shallow : source_color = vec4(0.24, 0.28, 0.30, 1.0);
uniform vec4 col_foam : source_color = vec4(0.55, 0.56, 0.52, 1.0);
uniform vec4 col_sparkle : source_color = vec4(0.76, 0.74, 0.68, 1.0);

void fragment() {
	vec2 px = floor(UV * surface_size);
	float py = px.y;
	float pxf = px.x;
	float loop_t = TIME * 1.15;

	// Calm pixel-quantized horizontal ripple (no diagonal streaks!)
	float amp = py < 3.0 ? 0.0 : (py < 18.0 ? 1.0 : 1.5);
	float wave_dx = round(amp * sin(py * 0.42 - loop_t * 1.6 + pxf * 0.03));

	vec2 screen_px = SCREEN_PIXEL_SIZE;
	float reflect_dy = (py * 1.85 + 1.0) * reflection_scale;
	vec2 ref_uv = vec2(
		SCREEN_UV.x + wave_dx * screen_px.x,
		SCREEN_UV.y - reflect_dy * screen_px.y
	);
	vec3 ref_col = vec3(0.0);
	if (ref_uv.y >= 0.0 && ref_uv.y <= 1.0) {
		ref_col = texture(screen_tex, clamp(ref_uv, vec2(0.0), vec2(1.0))).rgb;
	}

	float depth_t = clamp(py / max(surface_size.y, 1.0), 0.0, 1.0);
	vec3 base = mix(col_shallow.rgb, col_mid.rgb, smoothstep(0.0, 0.28, depth_t));
	base = mix(base, col_deep.rgb, smoothstep(0.32, 0.85, depth_t));

	// Restrained reflection toned into biome water depth
	vec3 water = mix(base, ref_col * mix(col_shallow.rgb * 1.55, col_deep.rgb * 1.4, depth_t), 0.34);

	// Soft animated water meniscus at top 2 pixel rows (natural liquid edge)
	float lap = sin(pxf * 0.22 - loop_t * 1.8) + 0.5 * sin(pxf * 0.09 + 1.4 - loop_t * 0.9);
	if (py < 1.0 || (py < 2.0 && lap > 0.25)) {
		water = mix(water, col_foam.rgb, py < 1.0 ? 0.78 : 0.45);
	}

	// Calm horizontal surface ripple glints (strictly horizontal, zero diagonal banding!)
	float hband = sin(py * 1.15 - loop_t * 1.4) * sin(pxf * 0.09 + py * 0.7 - loop_t * 0.8);
	if (py >= 3.0 && py < surface_size.y * 0.55 && hband > 0.82) {
		water = mix(water, col_sparkle.rgb, 0.28);
	}

	// Soft fade along stone bank margins & basin floor so shallow water sits seamlessly inside the stone trough
	float edge_x = min(pxf, surface_size.x - 1.0 - pxf);
	float alpha_x = smoothstep(0.0, 3.0, edge_x);
	float alpha_y = 1.0 - smoothstep(0.78, 1.0, depth_t) * 0.35;
	float base_alpha = mix(0.50, 0.70, depth_t);
	if (py < 1.0) {
		base_alpha = 0.78;
	}
	COLOR = vec4(water, base_alpha * alpha_x * alpha_y);
}
