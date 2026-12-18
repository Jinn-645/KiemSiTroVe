shader_type canvas_item;
render_mode unshaded,blend_add;
uniform vec4 lamp : source_color;
uniform float flicker;
void fragment() {
	float r=length(UV*2.0-1.0);
	float f=TIME*3.3+flicker;
	float l=0.95+0.051*sin(2.5*f)+0.043*sin(f*5.3);
	float fall=pow(max(0.0,1.0-r),2.5)+0.45*exp(-r*23.0);
	COLOR=vec4(lamp.rgb,lamp.a*l*fall*COLOR.a);
}
