shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://anatomy/carpus.gdshaderinc"
varying float weight;
void vertex(){
 weight=smoothstep(.65,1.06,-VERTEX.y/length_arm);
 bend_wrist(VERTEX,NORMAL);
}
void fragment(){
 ALBEDO=mix(vec3(.08,.31,.72),vec3(.98,.48,.12),weight)*(.65+.35*abs(NORMAL.z));
}
