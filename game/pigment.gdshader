shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform vec4 dye : source_color;
uniform vec4 fire : source_color;
uniform int surface_kind = 0;
uniform float night=0.;
uniform float grain = 0.08;
uniform bool street_view=false;
uniform vec2 walkers[5];
varying vec3 street_position;
varying vec3 local_pos;
void vertex(){
 street_position=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 local_pos=VERTEX;
 if(surface_kind==6 && length(VERTEX.xz)<.72){
  float t=max(VERTEX.y-.25,0.);
  VERTEX.xz+=t*t*vec2(.12*sin(TIME*5.2+t*3.),.08*cos(TIME*4.1+t*3.));
  VERTEX.y+=t*.14*sin(TIME*7.+local_pos.x*11.+local_pos.z*5.);
 }
}
float hash_at(vec3 p){
 p=fract(p*vec3(.1031,.103,.0973));
 p+=dot(p,p.yzx+33.33);
 return fract((p.x+p.y)*p.z);
}
void fragment(){
 // Project along the orthographic street camera onto the party at chest height.
 if(street_view && street_position.y>.46){
  vec2 foot=street_position.xz-(street_position.y-1.)*vec2(8.,23.)/43.;
  float clearance=9.;
  for(int i=0;i<5;i++){
   vec2 offset=foot-walkers[i];
   clearance=min(clearance,dot(offset,offset));
  }
  float screen_grain=fract(dot(floor(FRAGCOORD.xy*.5),vec2(.375,.625)));
  if(clearance<1.14+screen_grain*.94){discard;}
 }
 vec3 n=FRONT_FACING?NORMAL:-NORMAL;
 float broad=hash_at(floor(local_pos*vec3(3.,7.,3.)));
 float fine=hash_at(floor(local_pos*vec3(19.,23.,19.)));
 float fibers=step(.73,fine)*.6+floor(broad*4.)*.36-.65;
 float rim=1.-smoothstep(.06,.27,abs(dot(n,VIEW)));
 ALBEDO=mix(dye.rgb*(1.+grain*fibers),vec3(.034,.021,.055),.57*rim);
 ROUGHNESS=1.;
 if(surface_kind==1){
  vec2 q=vec2(local_pos.x*2.9,local_pos.y*4.);
  q.x+=.5*mod(floor(q.y),2.);
  float seam=min(fract(q.x),fract(q.y));
  float width=min(.17,max(.018,length(fwidth(q))*.45));
  float grout=1.-smoothstep(.028,.028+width,seam);
  float tile=hash_at(vec3(floor(q),0.));
  ALBEDO*=1.+tile*.19-.31*grout;
 }else if(surface_kind==2){
  vec3 p=floor(local_pos*vec3(3.,16.,16.));
  ALBEDO*=.85+.22*hash_at(p)+.1*step(.74,broad);
 }else if(surface_kind==3){
  float clusters=hash_at(floor(local_pos*6.));
  ALBEDO*=.75+.23*step(.3,clusters)+.2*step(.8,fine);
 }else if(surface_kind==4){
  vec2 p=floor(local_pos.xz*16.)/16.;
  float wave=sin(p.x*7.+p.y*12.+TIME*2.4)+cos(p.x*3.-p.y*18.-TIME*1.6);
  ALBEDO*=.83+.24*step(.05,wave);
  ALBEDO+=vec3(.17,.28,.32)*step(1.81,wave);
 }else if(surface_kind==5){
  vec2 p=local_pos.xz*vec2(1.8,3.8);
  p.x+=.5*mod(floor(p.y),2.);
  float mortar=step(.055,min(fract(p.x),fract(p.y)));
  ALBEDO*=.78+.17*mortar+.12*hash_at(vec3(floor(p),0.));
 }
 EMISSION=fire.rgb*(.62+night*1.28);
 if(surface_kind==7){
  float pane=hash_at(floor(local_pos*vec3(.21,.32,.21)));
  float warmth=smoothstep(.04,.96,night);
  ALBEDO=mix(vec3(.12,.23,.32),dye.rgb,warmth);
  EMISSION=vec3(1.,.51,.135)*warmth*(.54+.86*pane);
 }
 if(surface_kind==6 && length(local_pos.xz)<.72){
  EMISSION=dye.rgb*(1.9+.38*sin(TIME*7.+local_pos.y*6.));
 }
 NORMAL=n;
}
void light(){
 float falloff=max(0.,dot(NORMAL,LIGHT));
 float tone=floor(falloff*4.+.55)*.25;
 DIFFUSE_LIGHT+=ALBEDO*LIGHT_COLOR*ATTENUATION*mix(falloff,tone,.83)/PI;
}
