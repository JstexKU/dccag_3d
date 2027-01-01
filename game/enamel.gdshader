shader_type spatial;
render_mode cull_disabled, unshaded;
uniform vec4 dye : source_color;
uniform bool relief=false;
uniform vec4 edging : source_color;
uniform vec4 stone : source_color;
uniform float metal;
uniform float shine;
uniform bool enchanted=false;
uniform float finish=0.;
varying vec3 rest_position;
uniform int motion_kind = 0;
uniform vec4 motion;
// Spine-local depth, slope, half-width and strap tension.
uniform vec4 carry_plane = vec4(0.);
// Only heads have a lineage. The signed feature IDs also cover matching body marks.
uniform float lineage=0.;
uniform float blink=0.;
uniform vec4 features=vec4(0.);
uniform bool under_hood=false;
vec3 sculpt_face(vec3 p,vec4 f){
 float r=lineage;
 // Tuck the hair and ear bases under the lining, preserving the face and beard.
 if(under_hood){
  float tuck=1.-smoothstep(.055,.185,p.z);
  if(r==2.)tuck*=1.-smoothstep(.21,.32,abs(p.x))*smoothstep(-.19,-.08,p.z);
  if(r==5. || r==4.)tuck*=1.-smoothstep(.20,.35,p.y);
  if(r<=5.){
   p.x*=1.-.29*tuck;
   p.z*=1.-.42*tuck;
   p.y-=.088*smoothstep(.31,.53,p.y)*tuck;
  }
 }
 float side=sign(p.x);
 float x=abs(p.x);
 float front=smoothstep(.04,.18,p.z);
 float jaw=front*(1.-smoothstep(.0,.18,p.y));
 float cheek=front*smoothstep(.04,.17,x)*(1.-smoothstep(.0,.10,abs(p.y-.116)));
 float bridge=front*(1.-smoothstep(.0,.075,x))*(1.-smoothstep(.0,.13,abs(p.y-.113)));
 // Apply the same smooth displacement to skin, eyes and facial ornaments.
 // Keep the neck, hat band and the custom face controls independent.
 float eye=front*(1.-smoothstep(.04,.106,abs(x-.111)))*(1.-smoothstep(.041,.107,abs(p.y-.174)));
 if(r==1. || r==2. || r==3. || r==5.){
  p.y-=(p.y-.174)*.22*eye;
  p.z+=.017*bridge+.013*cheek-.009*eye;
 }
 if(r==1.){
  p.y-=.027*jaw;
  p.x*=1.-.058*jaw;
 }else if(r==2.){
  float ear=smoothstep(.269,.47,x);
  p.y+=.076*ear-.026*jaw;
  p.z-=.067*ear;
  p.x*=1.+.096*ear-.126*jaw;
 }else if(r==3.){
  float beard=front*smoothstep(.0,.215,-p.y);
  p.y-=.042*beard;
  p.x*=1.+.08*jaw-.12*beard;
  p.z+=.019*bridge;
 }else if(r==4.){
  float snout=smoothstep(.214,.369,p.z);
  p.z+=.048*snout;
  p.x*=1.-.091*snout+.102*cheek;
 }else if(r==5.){
  p.x*=1.-.145*jaw;
  p.y+=.24*(x-.11)*eye-.04*jaw;
 }else if(r==6.){
  float snout=smoothstep(.241,.411,p.z);
  p.z+=.076*snout;
  p.y-=.015*snout;
  p.x*=1.+.12*cheek;
 }else if(r==7.){
  p.x*=1.+.091*jaw;
  p.z+=.035*cheek-.021*eye;
 }
 if(f.y==1.){
  p.x*=1.+jaw*.185+cheek*.065;
  p.z+=cheek*.016;
 }else if(f.y==2.){
  p.x*=1.-jaw*.15;
  p.y-=.036*jaw;
  p.z+=.032*bridge;
 }else if(f.y==3.){
  p.z+=.032*cheek+.041*bridge+.021*jaw;
  p.y+=front*(.015-.034*smoothstep(.04,.225,x));
 }
 float style=abs(f.z);
 if(style==0.)return p;
 float crown=f.z<0.?0.:smoothstep(.32,.54,p.y);
 if(r==1. || r==3.){
  float back=smoothstep(.14,.37,-p.z);
  float locks=max(crown,back*(f.z<0.?.16:1.));
  float braid=r==3.?smoothstep(.02,.24,-p.y)*max(smoothstep(.06,.21,p.z),smoothstep(.16,.29,x)):0.;
  if(style==1.){
   p.x+=.115*locks;
   p.x*=1.-.235*braid;
   p.y-=.067*braid;
   p.y+=locks*(.046-.28*p.x);
  }else if(style==2.){
   p.y+=.104*crown;
   p.x*=1.+.21*back+.29*braid;
   p.z+=.036*braid;
  }else{
   p.z-=.105*locks;
   p.x-=.083*braid;
   p.y+=.044*locks*sin(9.*p.x);
  }
 }else{
  float tip=0.;
  if(r==2.)tip=smoothstep(.295,.51,x);
  if(r==4.)tip=smoothstep(.358,.61,p.y);
  if(r==5.)tip=smoothstep(.26,.465,x)*smoothstep(.23,.52,p.y);
  if(r==6.)tip=max(crown*smoothstep(.16,.65,.51-p.z),smoothstep(.277,.46,x)*smoothstep(.2,.44,p.y));
  if(r==7.)tip=smoothstep(.36,.56,p.y);
  if(style==1.){
   p.x*=1.+tip*.31;
   p.y-=.054*tip;
  }else if(style==2.){
   p.x*=1.-.22*tip;
   p.y+=.119*tip;
   p.z+=.045*tip;
  }else{
   p.z-=.154*tip;
   p.y+=tip*(.048-.13*p.x);
   if(r==7.)p.x+=.064*tip;
  }
 }
 return p;
}
vec3 markings(vec3 base,vec3 p,vec4 f){
 float r=abs(f.x);
 float m=f.w;
 float x=abs(p.x);
 vec2 uv=vec2(x+.52*p.z,p.y+.13*p.z);
 float spot=length(fract(uv*31.)-.5);
 float wave=sin(42.*uv.x+17.*sin(4.*uv.y));
 float line=sin(51.*p.y+4.*sin(21.*uv.x));
 float stripe=smoothstep(.43,.64,wave);
 if(r==4.){
  if(m==1.)return base*(1.-.53*stripe);
  if(m==2.)return mix(base,base*.29,1.-smoothstep(.21,.29,length(fract(uv*12.)-.5)));
  return mix(base,vec3(.98,.85,.67),.77*smoothstep(.16,.27,p.z+.05*line));
 }
 if(r==6.){
  float cell=abs(fract(uv.x*10.)-.5)+abs(fract(uv.y*13.)-.5);
  if(m==1.)return mix(base*.8,vec3(.99,.66,.23),.79*(1.-smoothstep(.27,.36,cell)));
  if(m==2.)return mix(base,base.brg,.7*smoothstep(.24,.56,line));
  return mix(base,vec3(.68,.96,.8),.82*(1.-smoothstep(.17,.26,spot)));
 }
 if(r==7.){
  float vein=1.-smoothstep(.02,.19,abs(sin(29.*p.y+2.*sin(11.*uv.x+2.*p.y)+.15*wave)));
  if(m==1.)return mix(base*.48,vec3(1.,.38,.14),.88*vein);
  if(m==2.)return mix(base*.43+vec3(.46,.46,.5),base*.32,vein);
  return mix(base*.49+vec3(.29,.068,.025),vec3(.95,.63,.24),.68*smoothstep(.5,.8,line));
 }
 if(r==3.){
  float streak=smoothstep(.25,.78,sin(71.*x+1.6*line));
  if(m==1.)return mix(base,vec3(.88,.81,.76),.67*streak);
  if(m==2.)return mix(base,vec3(.94,.38,.09),.71*stripe);
  return mix(base,vec3(.8,.91,1.),.86*(1.-smoothstep(-.17,.155,p.y)));
 }
 float cheek=smoothstep(.08,.14,p.z)*smoothstep(.059,.11,x)*(1.-smoothstep(.04,.09,abs(p.y-.089)));
 vec3 ink=r==1.?vec3(.47,.13,.09):(r==2.?vec3(.14,.72,.69):vec3(1.,.52,.13));
 float mark=m==1.?1.-smoothstep(.18,.26,spot):(m==2.?(r==1.? .45:smoothstep(.06,.58,line)):stripe);
 return mix(base,ink,.86*cheek*mark);
}
void vertex(){
 rest_position=VERTEX;
 if(lineage>0.){
  vec3 n=normalize(NORMAL);
  vec3 t=normalize(cross(n,abs(n.y)<.9?vec3(0.,1.,0.):vec3(1.,0.,0.)));
  vec3 b=cross(n,t);
  vec3 q=sculpt_face(VERTEX,features);
  NORMAL=normalize(cross(sculpt_face(VERTEX+.001*t,features)-q,sculpt_face(VERTEX+.001*b,features)-q));
  // Only fold the curved gaze patches. Some beard and earring highlights
  // share their material, so also restrict the displacement to the eye band.
  if(blink>0. && metal<-.5 && lineage!=7.){
   float x=abs(VERTEX.x);
   float lid=.174+.065*(x-.111);
   if(lineage==4.)lid=.202+.266*(x-.115);
   if(lineage==6.)lid=.250+.317*(x-.166);
   if(abs(VERTEX.y-lid)<.067 && x<.26 && VERTEX.z>.06){
    vec3 closed=VERTEX;
    closed.y=lid-.006;
    closed.z+=.006;
    q=mix(q,sculpt_face(closed,features),.93*blink);
   }
  }
  VERTEX=q;
 }
 if(motion_kind==1){
  float t=clamp((-VERTEX.z-.19)/1.04,0.,1.);
  float bend=.22*sin(motion.x-3.*t)+.24*motion.z*sin(motion.y-2.6*t)+.23*motion.w;
  VERTEX.x+=t*bend;
  VERTEX.y+=t*(.055*cos(motion.x-4.*t)+.048*motion.z);
  VERTEX.z+=.32*t*bend*bend;
 }else if(motion_kind==2 || motion_kind==3){
  float t=clamp((.495-VERTEX.y)/(motion_kind==2?.38:.91),0.,1.);
  if(motion_kind==2){
   // Flare only the split panels below the yoke, leaving the collar pinned.
   float split_panel=(1.-smoothstep(-.125,.16,VERTEX.y))*smoothstep(.15,.26,abs(VERTEX.x));
   VERTEX.x+=sign(VERTEX.x)*split_panel*.084;
   VERTEX.y+=split_panel*.073;
  }
  float fold=sin(motion.x-3.1*t+VERTEX.x*8.);
  float force=.035+.09*motion.z+.10*motion.w;
  VERTEX.z-=t*t*(force+.024*fold+.041*motion.z*sin(motion.y*2.-4.*t));
  VERTEX.x+=t*t*(.028*fold+.055*motion.z*sin(motion.y-2.7*t));
  VERTEX.y+=t*t*(.015+.25*force+.01*fold);
  if(carry_plane.w>0.){
   float free_edge=smoothstep(carry_plane.z,carry_plane.z+.18,abs(VERTEX.x));
   float limit=carry_plane.x+carry_plane.y*VERTEX.y;
   // Keep the outside pleats loose without folding a long triangle
   // back through the rim between two sparsely spaced vertices.
   limit-=free_edge*(.043+.014*fold);
   VERTEX.z+=max(0.,limit-VERTEX.z)*carry_plane.w;
  }
 }
}
// Shared ramp for every moving mesh. Coordinates are in view space.
vec3 enamel(vec3 base,vec3 normal_in,vec3 p,float steel,float glow){
 if(steel<-.5)return base;
 vec3 n=normalize(normal_in);
 vec3 key=normalize(vec3(-.52,.79,.47));
 float lit=dot(n,key);
 float edge=abs(n.z);
 // Soften the borders of light bands over a pixel without losing the stepped palette.
 float aa=clamp(.45*fwidth(lit),.012,.079);
 float level=smoothstep(-.30-aa,-.30+aa,lit)*.18+smoothstep(.06-aa,.06+aa,lit)*.24;
 level+=smoothstep(.44-aa,.44+aa,lit)*.24+smoothstep(.78-aa,.78+aa,lit)*.18;
 vec3 shadow=base*vec3(.39,.32,.50)+vec3(.027,.014,.057);
 vec3 sun=base*vec3(1.16,1.08,.975);
 vec3 body=mix(shadow,sun,level);
 float spec=dot(n,normalize(vec3(-.33,.58,.82)));
 float spread=clamp(.45*fwidth(spec),.012,.045);
 float gleam=smoothstep(.93-spread,.93+spread,spec);
 body+=gleam*(vec3(.037,.029,.018)+steel*vec3(.31,.28,.21));
 body+=step(.74,dot(n,normalize(vec3(.77,.63,-.18))))*vec3(.07,.10,.15);
 body+=base*.145*clamp(glow,0.,1.);
 vec3 base_light=body;
 float grain_visibility=1.-smoothstep(.012,.042,length(fwidth(p)));
 vec3 cell=floor(p*46.);
 float thread=step(4.,mod(cell.y+cell.x+cell.z,6.));
 // Grain stays fixed to the rest mesh as the joint turns.
 if(finish==1.){
  vec3 block=floor(p*vec3(57.,79.,57.));
  float flake=fract(dot(fract(block*.173),vec3(5.87,8.36,9.23)));
  float band=fract(dot(floor(p*92.),vec3(.039,.108,.054))+.09*flake);
  body*=.91+.14*step(.42,flake)+.12*step(.88,band);
  body+=vec3(.087,.113,.132)*step(.961,flake);
 }else if(finish==2.){
  float bounce=smoothstep(.03,.21,p.y)*(1.-smoothstep(.2,.34,p.y));
  body=mix(body,base*vec3(1.,.81,.76),.22*bounce+.065);
 }else if(finish==3.){
  vec2 q=floor(p.xy*102.)/5.;
  q.x+=.5*mod(floor(q.y),2.);
  float ridge=abs(fract(q.y)-.62*abs(fract(q.x)-.5));
  body*=.94+.14*step(ridge,.16);
 }else if(finish==4.){
  float strand=fract(floor(92.*p.x+19.*p.y+15.*p.z)*.37);
  body*=.949+.109*step(.61,strand);
 }else if(finish==5.){
  float bevel=step(.82,fract(dot(floor(p*95.),vec3(.11,.23,.17))));
  float reflected=dot(reflect(vec3(0.,0.,-1.),n),normalize(vec3(-.28,.82,.39)));
  float band=1.-smoothstep(.055,.155,abs(reflected-.34));
  body+=vec3(.13,.16,.19)*(bevel*.27*grain_visibility+.74*band);
  body=mix(body,body*vec3(.82,.89,1.05),.53*(1.-level));
 }else if(finish==6.){
  float fibre=sin(79.*p.x+sin(11.*p.y)*2.+26.*p.z);
  body*=.93+.09*smoothstep(-.21,.21,fibre)*grain_visibility;
 }else if(finish==7.){
  body+=vec3(.09,.17,.22)*step(.72,fract(.18*cell.x+.09*cell.y+.14*cell.z))*grain_visibility;
  body+=base*(.24*(1.-edge)+.14*gleam);
 }else if(finish==8.){
  body*=.89+.14*fract(dot(cell,vec3(.37,.269,.61)));
  body+=vec3(.057,.028,.012)*smoothstep(.58,.93,spec);
 }else if(finish==9.){
  body*=.91+.105*mod(cell.x+cell.y,2.);
 }else if(finish==10.){
  vec2 weave=abs(fract((cell.xy+cell.zz)*.113)-.5);
  body=mix(body,vec3(.93,.65,.31),.35*grain_visibility*step(abs(weave.x+weave.y-.41),.064));
 }else if(finish==11.){
  body=mix(body,base,.38)+base*.19*shine;
 }else if(finish==17.){
  // Velvet pile catches grazing light.
  body=body*.84+base*.42*(1.-edge)*(1.-edge);
 }else if(finish==18.){
  float nap=fract(dot(cell,vec3(.317,.583,.161)));
  body*=.935+.09*(nap-.5)*grain_visibility;
 }else if(finish==19.){
  float fold=abs(dot(n,normalize(vec3(.21,.88,.33))));
  body+=vec3(.09,.12,.17)*(1.-smoothstep(.03,.16,abs(fold-.66)));
 }else if(finish>=12.){
  vec3 grain=floor(p*vec3(57.,68.,53.));
  float pore=fract(dot(grain,vec3(.373,.173,.663)));
  if(finish==12.){
   body*=.935+.097*step(.38,pore);
   body+=vec3(.058,.016,.009)*step(.81,pore);
  }else if(finish==13.){
   float line=sin(28.*p.y+3.*sin(18.*p.x+8.*p.z));
   body*=.936+.088*step(-.72,line)+.04*pore;
  }else if(finish==14.){
   body+=vec3(.17,.28,.29)*(gleam*.78+step(.975,pore)*.39);
   body+=base*.2*step(edge,.43);
  }else if(finish==15.){
   body=mix(body,base,.29)+vec3(.07,.16,.22)*step(.7,sin(p.y*26.+3.*p.x));
  }else{
   body+=vec3(.18,.08,.28)*step(.63,lit)+vec3(.07,.23,.26)*step(.88,edge);
  }
 }else{body*=1.+thread*.034;}
 if(finish==4. || finish==3. || finish==8. || finish==9. || finish==12. || finish==13.){
  body=mix(base_light,body,.18+.82*grain_visibility);
 }
 if(finish==2.)body+=base*(.072+.094*(1.-level));
 float rim=clamp(.35*fwidth(edge),.015,.068);
 body=mix(vec3(.060,.037,.103),body,smoothstep(.205-rim,.205+rim,edge));
 return clamp(floor(body*31.+.5)/31.,0.,1.);
}
#ifdef HEAD_PORTS
// Finite tapered segments in head space. A union gives adjacent crystals
// a single border, including where two cuts meet on the reverse side.
uniform vec4 channels[60];
uniform int segment_count;
uniform mat4 to_head;
uniform bool faceted;
uniform bool sewn;
uniform vec3 binding : source_color;
float cut_distance(vec3 q){
 float nearest=2.;
 for(int i=0;i<segment_count;i++){
  vec4 a=channels[i*2];
  vec4 b=channels[i*2+1];
  vec3 axis=b.xyz-a.xyz;
  vec3 v=q-a.xyz;
  float t=dot(v,axis)/max(0.000001,dot(axis,axis));
  if(faceted){
   // Match the three bevel rings and the pointed end of Portrait.crystal.
   if(t<0. || t>=1.)continue;
   vec3 delta=v-t*axis;
   if(dot(delta,delta)>0.058)continue;
   float r=t<.383?mix(.829,1.,t/.383):mix(1.,.743,clamp((t-.383)/.366,0.,1.));
   r*=a.w*min(1.,(1.-t)/.251);
   vec3 x=normalize(cross(axis,vec3(1.,0.,0.)));
   vec3 z=cross(x,normalize(axis));
   vec2 f=vec2(dot(delta,x),dot(delta,z));
   vec2 line=vec2(sin(b.w),cos(b.w));
   vec2 local=abs(vec2(dot(f,line),dot(f,vec2(line.y,-line.x))));
   float edge=max(local.y,dot(local,vec2(.8660254,.5)));
   nearest=min(nearest,edge-.875*r);
  }else{
   t=clamp(t,0.,1.);
   nearest=min(nearest,length(v-t*axis)-mix(a.w,b.w,t));
  }
 }
 return nearest;
}
#endif
void fragment(){
 vec3 pigment=dye.rgb;
 if(relief){
  pigment=dye.rgb*COLOR.r+edging.rgb*COLOR.g+stone.rgb*COLOR.b;
  pigment+=dye.rgb*.23*(1.-max(COLOR.r,max(COLOR.g,COLOR.b)));
 }
#ifdef HEAD_PORTS
 vec3 q=(to_head*vec4(rest_position,1.)).xyz;
 float gap=cut_distance(q)-(faceted?.005:.009);
 if(gap<0.)discard;
 float width=faceted?.028:.038;
 if(gap<width){
  float t=gap/width;
  float gleam=smoothstep(.12,.32,t)*(1.-smoothstep(.59,.87,t));
  float thread=step(.49,fract(dot(q,vec3(16.,21.,13.))));
  vec3 edge=binding*(.22+.78*gleam);
  if(sewn)edge*=.64+.42*thread;
  pigment=mix(edge,pigment,smoothstep(.83,1.,t));
 }
#endif
 vec3 base=OUTPUT_IS_SRGB?pigment:pow(pigment,vec3(.4545));
 if(features.w>0.)base=markings(base,rest_position,features);
 vec3 rgb=enamel(base,FRONT_FACING?NORMAL:-NORMAL,rest_position,metal,shine);
 if(blink>.5 && metal<-.5 && rest_position.y>.10){
  rgb=mix(rgb,vec3(.13,.085,.17),smoothstep(.5,.91,blink));
 }
 if(relief)rgb+=COLOR.b*base*.27*(1.-rgb);
 if(enchanted){
  float pulse=.5+.5*sin(TIME*3.9-12.*rest_position.y);
  rgb+=base*(1.-rgb)*pulse*.39*shine;
 }
 ALBEDO=OUTPUT_IS_SRGB?rgb:pow(rgb,vec3(2.2));
}
