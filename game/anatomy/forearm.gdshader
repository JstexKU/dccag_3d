shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://anatomy/carpus.gdshaderinc"
// The hand material stores sRGB dye. Carpus supplies linear vertex colour.
uniform vec4 glove;
void vertex(){
 float edge=smoothstep(.835,.864,-VERTEX.y/length_arm);
 bool shell=UV.x<-.5;
 if(!shell)COLOR.rgb=mix(COLOR.rgb,glove.rgb,glove.a*edge);
 transport_wrist(VERTEX,NORMAL,shell);
}
#include "res://anatomy/skin_light.gdshaderinc"
