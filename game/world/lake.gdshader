shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
#include "res://world/basin.gdshaderinc"
void vertex(){
 vec2 w=VERTEX.xz;
 VERTEX.y+=(1.-campus_season.w)*(.012*sin(dot(w,vec2(2.17,3.58))+TIME*2.2)+.009*sin(dot(w,vec2(1.18,-2.49))+TIME*1.93));
 loc=VERTEX;
}
void fragment(){
 sample_lake(CAMERA_POSITION_WORLD,VIEW_MATRIX,ALBEDO,EMISSION,NORMAL,ROUGHNESS);
 METALLIC=.015;
 SPECULAR=.073;
}
