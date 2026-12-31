shader_type spatial;
render_mode unshaded;
uniform float seconds;
uniform float daylight;
uniform float lanterns;
uniform float posts[14];
varying vec2 river;
void vertex(){
 // A continuous cross-section at every bend, from north (0) to south (1).
 river=vec2((MODEL_MATRIX*vec4(VERTEX,1.)).x,UV.y*4.35);
}
void fragment(){
 vec2 p=river;
 float t=seconds;
 float edge=min(p.y,4.35-p.y);
 float detail=1.-smoothstep(.06,.19,length(fwidth(p)));
 // Bounded shear keeps the current coherent even after hours of play.
 float drift=p.x-t*.63+.22*sin(p.x*1.1-t*.58+p.y*2.7)+.13*cos(p.y*4.6-t*.9);
 float swell=sin(p.x*1.7+p.y*3.1-t*.88)+.62*cos(p.x*1.23-p.y*4.8-t*.71);
 float wave=sin(drift*4.7+p.y*13.+.81*swell)+.64*cos(drift*3.13-p.y*21.+swell);
 float chop=sin(drift*7.7+p.y*32.+1.47*wave)*detail;
 float shore=1.-smoothstep(.04,1.12,edge+.047*wave);
 float streak=sin(p.y*8.6+.64*swell+wave*.21);
 vec3 water=mix(vec3(.085,.218,.289),vec3(.237,.426,.405),shore);
 water+=vec3(.024,.043,.049)*(.65*swell+.54*wave+.33*chop+.39*streak);
 // Break the reflected bank and sky into elongated patches of light.
 float glint=smoothstep(1.38,2.2,wave+.46*chop+.35*streak)*(.66+.26*swell);
 water+=vec3(.25,.32,.32)*glint*(.38+.62*detail);
 float shadow=1.-smoothstep(.1,.77,edge+.087*wave);
 water*=1.-.39*shadow;
 float pier=min(abs(p.x-10.5),min(abs(p.x-23.5),abs(p.x-67.)));
 float wood=(1.-smoothstep(1.5,1.98,pier+.08*wave))*(1.-smoothstep(1.63,2.17,p.y+.09*wave));
 water*=1.-.43*wood;
 float wild=smoothstep(7.,16.,abs(p.x-45.)-45.);
 water=mix(water,water*vec3(.69,.94,.71),wild*shore);
 float wall=min(abs(p.x+7.3),abs(p.x-97.3));
 float along=48.325+p.y;
 float timber=abs(abs(p.x-45.)-56.2-1.72*sin(along*.097)-.58*cos(along*.27));
 water*=.58+.42*smoothstep(.48,1.83,min(wall,timber)+.09*wave);
 // Bridge mouths shade the water; current breaks around the abutments.
 float x=p.x+.055*wave;
 float crossing=min(min(abs(x-4.5),abs(x-16.5)),min(abs(x-74.5),abs(x-84.5)));
 crossing=min(crossing,min(abs(x-30.5),min(abs(x-45.5),abs(x-59.5)))-.13);
 water*=.49+.51*smoothstep(.94,2.06,crossing);
 float foam=(1.-smoothstep(.0,.32,abs(crossing-1.42-.37*edge+.069*wave)))*(1.-smoothstep(.09,1.24,edge));
 water+=vec3(.4,.55,.52)*foam*smoothstep(-.55,.65,wave+chop)*detail;
 water*=mix(vec3(.39,.55,.72),vec3(1.),daylight);
 float reflection=0.;
 if(lanterns>.001 && p.x>0. && p.x<90.){
  float depth=p.y;
  float u=p.x+.15*wave+.055*chop;
  float dist=10.;
  for(int j=0;j<14;j++){dist=min(dist,abs(u-posts[j]-(mod(float(j),2.)-.5)*.49));}
  reflection=(1.-smoothstep(.02,.31+.15*depth,dist))*(1.-smoothstep(.12,2.84,depth));
  reflection*=.37+.53*smoothstep(-.31,.69,wave+.37*chop);
 }
 ALBEDO=water+lanterns*reflection*vec3(1.37,.79,.29);
}
