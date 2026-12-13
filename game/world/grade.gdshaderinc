uniform sampler2D grade:filter_linear,repeat_disable;
float datum(vec2 p){
 return textureLod(grade,(vec2(p.x,-p.y)+vec2(704.5,128.5))/vec2(1153.,833.),0.).r;
}
