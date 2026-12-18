shader_type canvas_item;
render_mode unshaded;
uniform vec4 tint : source_color;
uniform float sun;
void fragment() {
	vec2 p=UV;
	float t=TIME*0.06;
	float a=p.x*31.0+p.y*1.2;
	float b=p.y*23.0+p.x*4.0;
	float drift=sin(a+t)*0.06+sin(a*2.7+1.4*t)*0.03;
	float mist=smoothstep(0.34,0.87,p.y+drift)*(0.78+0.10*sin(b+t)+0.09*sin(4.0*b+a*1.2-t));
	float rays=pow(0.5+0.5*cos(2.1*a+p.y*8.0+t),5.0)*sun;
	float streak=pow(0.5+0.5*cos(5.7*a+19.0*p.y+t*0.3),4.0);
	float k=mist*0.48+(rays+0.24*streak*sun)*(1.0-smoothstep(0.06,0.90,p.y))*0.09;
	COLOR=vec4(tint.rgb,k);
}
