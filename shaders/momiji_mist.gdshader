shader_type canvas_item;
render_mode unshaded;
uniform float haze : hint_range(0.,1.) = 1.;
// Recede the middle-distance pines into cool lake mist.
void fragment() {
	vec4 pine = texture(TEXTURE, UV);
	vec3 jade = vec3(0.16, 0.38, 0.40) + pine.rgb * vec3(0.35, 0.42, 0.36);
	vec3 far_color = mix(jade, vec3(0.75,0.86,0.80), 0.56);
	COLOR = vec4(mix(pine.rgb, far_color, haze), pine.a * (1.0 - 0.21 * haze));
}
