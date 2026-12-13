shader_type spatial;
render_mode cull_disabled,unshaded;
void vertex(){
 float phase=INSTANCE_CUSTOM.x;
 float t=TIME*(.13+INSTANCE_CUSTOM.y*.05)+phase;
 float flap=sin(TIME*23.2+phase*23.)*(.5+.5*sin(TIME*1.65+phase*1.51));
 float a=abs(VERTEX.x);
 VERTEX.y+=a*(flap*.86+.17) - max(0.,a-.14)*.55;
 VERTEX.z+=a*.046*flap;
 VERTEX.xy=mat2(vec2(.97,.245),vec2(-.245,.97))*VERTEX.xy;
 VERTEX.xz=mat2(vec2(cos(t),sin(t)),vec2(-sin(t),cos(t)))*VERTEX.xz;
 VERTEX+=vec3((33.+INSTANCE_CUSTOM.z*13.)*cos(t),sin(t*3.)*2.7+INSTANCE_CUSTOM.w*7.,(25.+INSTANCE_CUSTOM.z*11.)*sin(t));
}
void fragment(){ALBEDO=vec3(.052,.061,.072);}
