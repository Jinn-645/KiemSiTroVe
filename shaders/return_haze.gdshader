shader_type canvas_item;
render_mode unshaded;
uniform vec4 fog : source_color;
uniform float strength;
void fragment(){
	vec4 tex = texture(TEXTURE, UV);
	float v=SCREEN_UV.y;
	float lum=dot(tex.rgb,vec3(0.24,0.60,0.16));
	vec3 sky=mix(tex.rgb,vec3(lum),0.24);
	// Lower contrast near the play plane. Leave skyline highlights intact.
	sky=mix(sky*vec3(0.88,0.84,0.89),fog.rgb,(0.10+smoothstep(0.16,0.81,v))*strength);
	sky+=vec3(0.16,0.10,0.05)*smoothstep(0.68,1.0,lum);
	sky*=COLOR.rgb;
	COLOR=vec4(sky,tex.a*COLOR.a);
}
