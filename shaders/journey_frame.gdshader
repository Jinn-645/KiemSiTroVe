shader_type canvas_item;
render_mode unshaded;
void fragment(){
	vec2 p=abs(SCREEN_UV*2.0-1.0);
	float edge=smoothstep(0.45,1.52,length(p));
	float under=smoothstep(0.82,1.03,SCREEN_UV.y);
	float top=1.0-smoothstep(0.0,0.25,SCREEN_UV.y);
	COLOR=vec4(vec3(.035,.027,.070),min(.91,.50*edge+.60*under+.24*top));
}
