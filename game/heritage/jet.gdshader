shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
global uniform vec4 campus_sun;
global uniform vec4 campus_air;
global uniform vec4 campus_season;
uniform int mode;
varying vec3 radiance;
varying float opacity;

void vertex(){
	float angle=INSTANCE_CUSTOM.x;
	float tier=INSTANCE_CUSTOM.y;
	float a=INSTANCE_CUSTOM.z;
	float seed=INSTANCE_CUSTOM.w;
	float timer=TIME;
	float source=tier<.5?0.:(tier<1.5?1.8:(tier<2.5?5.49:10.16));
	float head=tier<.5?10.2:(tier<1.5?5.82:(tier<2.5?3.97:1.51));
	float reach=tier<.5?.82:(tier<1.5?.95:(tier<2.5?.45:-2.77));
	float rhythm=.76+.17*cos(timer*.79+tier*1.25)+.067*sin(timer*1.78-angle*3.);
	float crown=head*rhythm;
	// A constant nominal flight time avoids phase resets as pump pressure changes.
	float travel=sqrt(8.*head*.78/9.81);
	float elapsed=timer/travel;
	float t=mode==0?UV.y:fract(seed+elapsed);
	float lift=4.*t*(1.-t);
	float width=(tier<.5?.06:(tier<2.5?.034:.021));
	vec2 dir=vec2(cos(angle),-sin(angle));
	vec2 off=vec2(-dir.y,dir.x);
	vec2 current=dir*(source+reach*t)+t*t*vec2(-.33,.13);
	float breakup=smoothstep(.24,.83,t);
	float y=crown*lift;
	vec3 sun=normalize(campus_sun.xyz);
	vec3 eye=normalize(CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz);
	float glow=pow(max(0.,dot(-eye,sun)),4.);
	vec3 warm=mix(vec3(.89,.91,.965),vec3(1.65,1.22,.78),glow);
	vec2 st=UV*2.-1.;
	vec2 size=vec2(width);
	float phase=t*34.-timer*7.6+a*17.;
	if(mode==0){
		current+=off*(.036*sin(phase*.37)+.073*(a-.5))*lift;
		size.x*=1.+1.24*lift+.15*sin(phase*2.6);
		size.y=0.;
		opacity=(.7-.61*breakup)*(.79+.16*sin(phase*1.741));
		radiance=warm*(.67+.42*sin(phase*2.18));
	}else if(mode==1){
		float spread=(.069+.77*breakup)*(.68+a*.59);
		current+=(off*sin(a*182.12)+dir*cos(seed*117.))*spread*min(1.,t*3.);
		y*=.84+.25*a;
		size.x=.011+.027*seed;
		size.y=size.x*(1.+1.63*abs(1.-2.*t));
		opacity=.56*smoothstep(.083,.51,t);
		radiance=warm*(.61+1.43*pow(max(0.,cos(phase*1.51)),11.));
	}else{
		t=fract(timer*.43+seed);
		current=dir*(source+reach+.38*sin(a*117.))+off*(seed-.5)*1.45+vec2(-1.,.45)*t;
		y=.14+t*.76;
		size=vec2(1.27+t*.93,.63+t*.95)*(.71+.58*a);
		opacity=.161*sin(t*PI);
		radiance=warm*.78;
	}
	vec3 p=vec3(current.x,y+.249,current.y);
	vec4 cam=MODELVIEW_MATRIX*vec4(p,1.);
	cam.xy+=size*st;
	POSITION=PROJECTION_MATRIX*cam;
	opacity*=1.-smoothstep(mode==1?54.:102.,mode==1?84.:221.,-cam.z);
}
void fragment(){
	vec2 st=UV*2.-1.;
	float alpha;
	if(mode==0){
		alpha=1.-smoothstep(.22,1.,abs(st.x));
		ALBEDO=radiance+vec3(.42,.39,.36)*pow(max(0.,1.-abs(st.x-.39)),6.);
	}else{
		float d=dot(st,st);
		alpha=mode==1?1.-smoothstep(.16,1.,d):pow(max(0.,1.-d),2.);
		ALBEDO=radiance;
	}
	ALBEDO*=mix(vec3(1.),vec3(.124,.185,.287),campus_air.z);
 ALPHA=alpha*opacity*(1.-smoothstep(.0,.56,campus_season.w));
}
