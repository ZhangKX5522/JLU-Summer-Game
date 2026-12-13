shader_type canvas_item;
uniform vec2 center;
uniform vec2 dir_right;
uniform vec2 dir_back;
uniform float span;
void fragment(){
 vec2 local=UV*2.-1.;
 vec2 uv=(center+(dir_right*local.x+dir_back*local.y)*span)/vec2(3072.,2048.);
 vec3 c=texture(TEXTURE,uv).rgb;
 float r=length(local);
 c=mix(c,vec3(.04,.065,.083),.14+.45*smoothstep(.74,1.05,r));
 COLOR=vec4(c,.94*(1.-smoothstep(.982,1.,r)));
}
