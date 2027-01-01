shader_type spatial;
render_mode unshaded, cull_disabled;

// A second pass on the actual skin triangles keeps the garment aligned
// during joint rotation. Leave the neck clear above the neckline.
uniform vec3 fabric : source_color;
uniform vec3 piping : source_color;
uniform float hem;
uniform bool torso;
uniform bool fitted_shin=false;
uniform bool belt = false;
uniform float neck = 0.;
uniform float span = .16;
varying float height;
varying float neckline;
#include "res://anatomy/carpus.gdshaderinc"
void vertex(){
 height=VERTEX.y;
 bend_wrist(VERTEX,NORMAL);
 neckline=hem-neck*max(0.,1.-1.65*abs(VERTEX.x)/span)*step(0.,VERTEX.z);
 if(!fitted_shin){
  VERTEX.xz*=1.045;
  VERTEX.y+=.002;
 }
}
void fragment(){
 if(torso && height>neckline)discard;
 if(length_arm>0. && height<hem)discard;
 float edge=1.-smoothstep(.004,.008,abs(height-neckline+.009));
 float light=.48+.62*max(0.,dot(normalize(NORMAL),normalize(vec3(-.54,.8,.58))));
 vec3 c=mix(fabric,piping,edge)*light;
 if(belt){
  float waist=abs(height-.084);
  if(waist<.027)c=mix(vec3(.07,.032,.019),piping,smoothstep(.021,.027,waist))*light;
 }
 ALBEDO=OUTPUT_IS_SRGB ? max(1.055*pow(c,vec3(1./2.4))-.055,vec3(0.)) : c;
}
