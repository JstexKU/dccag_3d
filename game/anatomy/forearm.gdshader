shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://anatomy/carpus.gdshaderinc"
// The hand material stores sRGB dye. Carpus supplies linear vertex colour.
uniform vec4 glove;
// Use the original arm triangles for a fitted sleeve. The separate
// bracer shares this material and must retain its own vertex colours.
#define FOREARM
#include "res://lining_light.gdshaderinc"
uniform float sleeve_hem=1.;
uniform vec3 sleeve_colour : source_color;
uniform vec3 sleeve_trim : source_color;
varying float sleeve_distance;
void vertex(){
 float edge=smoothstep(.835,.864,-VERTEX.y/length_arm);
 bool shell=UV.x<-.5;
 sleeve_distance=shell ? -1. : VERTEX.y-sleeve_hem;
 if(!shell)COLOR.rgb=mix(COLOR.rgb,glove.rgb,glove.a*edge);
 transport_wrist(VERTEX,NORMAL,shell);
}
#include "res://anatomy/skin_light.gdshaderinc"
