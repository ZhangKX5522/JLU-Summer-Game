shader_type spatial;
render_mode unshaded,depth_test_disabled,depth_draw_never,cull_disabled,fog_disabled,shadows_disabled;
uniform sampler2D depth_tex:hint_depth_texture,repeat_disable,filter_nearest;
uniform vec4 centres[20];
uniform vec3 spans[20];
uniform int count;
void vertex(){
	POSITION=vec4(VERTEX.xy,1.,1.);
}
void fragment(){
	float z=textureLod(depth_tex,SCREEN_UV,0.).r;
	vec4 view=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
	vec3 world=(INV_VIEW_MATRIX*vec4(view.xyz/view.w,1.)).xyz;
	vec3 mask=vec3(0.);
	for(int i=0;i<count;i++){
		vec3 p=world-centres[i].xyz;
		float c=cos(centres[i].w),s=sin(centres[i].w);
		p.xz=mat2(vec2(c,s),vec2(-s,c))*p.xz;
		if(all(lessThan(abs(p),spans[i]))){
			// Three well separated levels per channel after sRGB encoding.
			int n=i+1;
			vec3 code=vec3(float(n%3),float((n/3)%3),float(n/9));
			mask=mix(vec3(0.214),step(vec3(1.5),code),abs(code-1.));
			break;
		}
	}
	ALBEDO=mask;
	ALPHA=1.;
}
