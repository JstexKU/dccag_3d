shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec4 leather;
uniform vec4 facing;
uniform vec4 trim;
uniform bool plated;
uniform float opening;

// The cut is defined on the open hand. Both the free-hand skeleton and
// the pre-bent grips keep these coordinates when the fingers close.
float gauntlet(vec2 p){
 float side=abs(p.x+.014);
 float upper=.24+.57*side;
 float lower=1.04-.35*side;
 return min(min(p.y-upper,lower-p.y),.342-.19*abs(p.y-.79)-side);
}
void vertex(){
 // Reserve the entire contact side of the palm and every finger pad.
 float back=smoothstep(.72,.99,-UV.x);
 float shell=smoothstep(-.02,.08,gauntlet(UV2));
 float spine=1.-smoothstep(.0,.24,abs(UV2.x+.014));
 VERTEX+=NORMAL*back*shell*(plated?.005+.005*spine:.0025);
}

vec3 glove_surface(vec3 skin,vec2 fit,vec2 p){
 float back=smoothstep(.35,.8,-fit.x);
 float end=fit.y-opening;
 float ridge=gauntlet(p);
 float seam=abs(p.x+.014);
 float chevron=p.y+.33*seam;
 float joint=abs(chevron-.68);
 vec3 hide=leather.rgb;
 vec3 cover=facing.rgb;
 if(plated){
  // Two overlapping dorsal plates with rolled edges and a knuckle guard.
  cover*=mix(.49,1.,smoothstep(.0,.09,ridge));
  cover*=1.-.24*smoothstep(-.012,.012,p.x+.014);
  float keel=abs(p.y-.65)+seam*3.4;
  cover=mix(cover,trim.rgb,1.-smoothstep(.17,.21,keel));
  cover=mix(cover,trim.rgb,1.-smoothstep(.009,.024,min(ridge,joint)));
  cover*=mix(.48,1.,smoothstep(.0,.02,joint));
  // Round each small plate towards the tendons. Its lateral edges end
  // before the finger pads and the first bending crease.
  float crown=smoothstep(.61,.96,-fit.x);
  float rim=abs(fit.y-.175)-.14*crown;
  float knuckle=(1.-smoothstep(.0,.034,rim))*crown;
  hide=mix(hide,facing.rgb*(.43+.58*crown),knuckle);
 }else{
  // Reinforced hide, a narrow seam and two rows of stitching.
  cover*=.77+.23*smoothstep(.0,.065,ridge);
  float stitch=step(.51,fract((p.y+seam)*14.));
  float thread=1.-smoothstep(.004,.012,abs(ridge-.038));
  cover=mix(cover,trim.rgb,thread*stitch*.69);
 }
 hide=mix(hide,cover,back*smoothstep(-.016,.005,ridge));
 float strap=1.-smoothstep(.039,.052,abs(p.y-.155));
 hide=mix(hide,leather.rgb*.47,strap);
 float binding=smoothstep(-.107,-.084,end)*(1.-smoothstep(-.035,-.013,end));
 hide=mix(hide,trim.rgb,binding*(plated?.36:.51));
 return mix(hide,skin,smoothstep(-.015,.009,end));
}
#define CLAW_GLOVE
#include "res://anatomy/skin_light.gdshaderinc"
