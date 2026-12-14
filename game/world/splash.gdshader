shader_type spatial;
global uniform vec4 campus_season;
void vertex(){
 float u=fract(TIME*(1.6+INSTANCE_CUSTOM.w)+INSTANCE_CUSTOM.x);
 float v=INSTANCE_CUSTOM.y;
 VERTEX*=(1.-campus_season.w)*sin(3.14159*u)*(.36+INSTANCE_CUSTOM.z*.85);
 VERTEX+=vec3(.21*(v-.5)*u,(.28+v*.99)*u*(1.-u),-u*(.14+.83*INSTANCE_CUSTOM.z));
}
void fragment(){
 ALBEDO=vec3(.72,.91,.88);
 ROUGHNESS=.19;
 EMISSION=vec3(.14,.18,.16);
}
