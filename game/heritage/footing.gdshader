shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;
uniform bool plinth;
varying vec2 offset;
void vertex(){
	offset=VERTEX.xz;
}
void fragment(){
	vec2 d=abs(offset)-vec2(8.13,1.80);
	float rect=length(max(d,vec2(0.)))+min(0.,max(d.x,d.y));
	float oval=(length(pow(abs(offset/vec2(3.97,1.087)),vec2(2.65)))-1.)*.39;
	float sdf=max(0.,plinth?rect:oval);
	ALBEDO=vec3(.006,.008,.011);
	ALPHA=(.31*exp(-sdf*9.4)+.29*exp(-sdf*3.9))*(1.-smoothstep(40.,91.,length(VERTEX)));
}
