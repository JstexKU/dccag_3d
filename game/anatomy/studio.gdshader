shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float blink=0.;
uniform vec4 motion;
uniform bool tail=false;
uniform float ankle_y=0.;
uniform mat3 ankle_basis;
void vertex(){
 if(ankle_y!=0.){
  vec3 pivot=vec3(0.,ankle_y,0.);
  VERTEX=pivot+ankle_basis*(VERTEX-pivot);
  NORMAL=normalize(transpose(inverse(ankle_basis))*NORMAL);
 }
 if(UV.x>.5)VERTEX.y=mix(VERTEX.y,UV.y,blink*.97);
 if(UV.x>1.5)VERTEX.z+=.014*blink;
 if(tail){
  float w=UV.x<-.5 ? UV.y : smoothstep(.04,1.,-VERTEX.z);
  VERTEX.x+=w*(.18*sin(motion.x-2.8*w)+.17*motion.z*sin(motion.y-3.*w));
  VERTEX.y+=w*.038*cos(motion.x-3.*w);
 }
}
#include "res://anatomy/skin_light.gdshaderinc"
