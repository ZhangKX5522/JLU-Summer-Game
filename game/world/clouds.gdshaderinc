// x retained surface moisture, y direct sun, z mist, w late-night occupancy.
global uniform vec4 campus_local;
float cloud_light(vec3 p){
 if(campus_local.y<=0.)return 1.;
 vec2 uv=(p.xz+vec2(.29,.16)*p.y)*.018+TIME*vec2(.028,-.014);
 float band=sin(uv.x+.73*sin(uv.y*2.61))+.75*sin(1.7*uv.y-uv.x*.47)+.29*sin(uv.x*3.62+uv.y*2.83);
 float cloud_cover=smoothstep(.27,1.87,band);
 return 1.-.226*cloud_cover*campus_local.y;
}
