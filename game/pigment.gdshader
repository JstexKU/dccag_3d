shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform vec4 dye : source_color;
uniform vec4 fire : source_color;
uniform int surface_kind = 0;
uniform float night=0.;
uniform float grain = 0.08;
uniform bool exterior=false;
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
// Orthographic projection on the dominant face keeps brick courses horizontal
// on façades as well as paving. Fine marks fade before they become subpixel.
vec2 plane_uv(vec3 p,vec3 axis){
 if(axis.y>max(axis.x,axis.z))return p.xz;
 return vec2(axis.x>axis.z?p.z:p.x,p.y);
}
vec3 exterior_finish(vec3 base,vec3 axis){
 vec2 uv=plane_uv(local_pos,axis);
 float footprint=max(length(dFdx(uv)),length(dFdy(uv)));
 float detail=1.-smoothstep(.034,.12,footprint);
 if(surface_kind==1){
  // The same pigments occur on awnings, banners and vertical trim.
  if(street_position.y<2.54 || axis.y<.14 || axis.y>.99)return base;
  // Lay pitched roofs in staggered courses with a worn lower lip.
  vec2 q=vec2(axis.x>axis.z?local_pos.z:local_pos.x,local_pos.y)*vec2(2.62,4.7);
  q.x+=.5*mod(floor(q.y),2.);
  vec2 f=fract(q);
  float tile=hash_at(vec3(floor(q),0.));
  float toe=f.y+.13*abs(f.x-.5);
  float joint=1.-smoothstep(.01,.13,min(min(f.x,1.-f.x),toe));
  float lip=1.-smoothstep(.0,.11,abs(toe-.17));
  return base*(1.+detail*(.14*(tile-.5)-.17*joint+.085*lip-.045*f.y));
 }
 if(surface_kind==2){
  // Long fibres bend along a plank, with a darker edge at its join.
  float bend=.045*sin(uv.x*4.+uv.y*8.)+.018*sin(uv.x*11.);
  float board=uv.y*4.2+bend;
  float fiber=hash_at(vec3(floor(uv.x*2.),floor(board*9.),1.));
  float seam=1.-smoothstep(.01,.1,fract(board));
  float tone=hash_at(vec3(floor(board),floor(uv.x*.37),2.));
  return base*vec3(.95,1.,1.02)*(.97+detail*(.23*(fiber-.5)+.19*(tone-.5)-.18*seam));
 }
 if(surface_kind==5){
  vec2 q=uv*vec2(1.64,3.35);
  q.x+=.53*mod(floor(q.y),2.);
  vec2 f=fract(q);
  float block=hash_at(vec3(floor(q),1.));
  vec2 edge=min(f,1.-f);
  float joint=1.-smoothstep(.008,.083,min(edge.x,edge.y)-.025*block);
  float bevel=1.-smoothstep(.0,.09,abs(f.y-.9));
  base*=.96+detail*(.17*(block-.5)-.24*joint+.075*bevel);
 }
 if(surface_kind==8){
  // Chalk plaster catches the sun on projecting ledges.
  base*=.91-.12*axis.y;
 }
 // Mineral staining along the base of walls and quay stones.
 float damp=1.-smoothstep(.08,.58+.13*sin(uv.x*5.),street_position.y);
 return base*mix(vec3(1.),vec3(.76,.81,.8),damp);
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
 if(exterior && (surface_kind==1 || surface_kind==2 || surface_kind==5 || surface_kind==8)){
  ALBEDO=exterior_finish(ALBEDO,abs(mat3(INV_VIEW_MATRIX)*n));
 }else if(surface_kind==1){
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
  float warmth=smoothstep(.03+.42*pane,.59+.38*pane,night);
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
