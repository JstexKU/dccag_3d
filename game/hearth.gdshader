shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float clock;
uniform float power=1.;
uniform vec3 tint : source_color;
uniform float wind;
uniform int particles;
uniform float smoke;
uniform int mode;
uniform float burst;
uniform float width=1.;
uniform float flicker=1.;

float hash(float n){return fract(sin(n*43.23)*451.39);}
void fragment(){
 vec2 p=vec2(UV.x-.5,.82-UV.y);
 float t=clock;
 float y=max(0.,p.y);
 vec3 col=tint;
 float a=0.;
 if(mode==0){
  float fire=0.;
  float heart=0.;
  float drift=wind+.08*sin(t*3.1)+.055*cos(t*5.7);
  for(int j=-1;j<=1;j++){
   float b=float(j);
   float phase=t+b*2.39;
   float h=(.53-.15*abs(b))*(1.+.18*sin(phase*4.3*flicker)+.11*sin(phase*7.37));
   float v=y/h;
   float bend=drift+.145*sin(phase*5.3-y*12.)+.09*cos(phase*3.7-y*19.);
   float x=p.x/width-.125*b-y*bend;
   float taper=max(.006,.12*(1.-v*v)+.018*sin(v*6.+phase*6.));
   float edge=abs(x)/taper;
   float tongue=(1.-smoothstep(.42,1.22,edge))*(1.-smoothstep(.66,1.,v));
   fire=max(fire,tongue);
   heart=max(heart,tongue*(1.-smoothstep(.08,.61,v)));
  }
  float glow=1.-smoothstep(.01,.46,length(p*vec2(1.,.79)));
  a=fire*smoothstep(-.04,.01,p.y)+.27*glow*(1.-fire);
  col=mix(tint,vec3(1.,.92,.59),heart*.94);
  if(smoke>0.){
   float curl=p.x-y*drift-.08*sin(13.*y-1.6*t)-.04*sin(23.*y-2.6*t);
   float veil=smoke*(1.-smoothstep(.01,.19,abs(curl)))*smoothstep(.23,.44,y)*(1.-smoothstep(.51,.81,y));
   veil*=1.+.42*sin(y*25.-t*3.);
   col=mix(col,vec3(.54,.51,.51),veil/(a+veil+.001));
   a+=veil*(1.-a);
  }
 }else if(mode==1){
  vec2 q=UV*2.-1.;
  float r=length(q);
  float angle=atan(q.y,q.x);
  float ripple=sin(17.*r-t*2.+3.*sin(3.*angle+t+5.*r));
  float rim=1.-smoothstep(.0,.18,abs(r-.82-.032*ripple));
  float runes=step(.73,cos(18.*angle+t))*step(.86,r);
  float eddy=sin(26.*r+2.*angle+2.6*t+1.9*ripple);
  rim+=.29*smoothstep(.72,1.,eddy)*smoothstep(.18,.67,r);
  col=mix(vec3(.045,.109,.22),tint,clamp(.19+.15*ripple+.62*rim+.42*runes,0.,1.));
  a=(1.-smoothstep(.94,1.,r))*.88;
 }else if(mode==2){
  a=.33*(1.-smoothstep(.0,.5,length(UV-.5)));
 }else if(mode==3){
  float x=p.x-.06*sin(12.*y-1.7*t)-.05*sin(25.*y-2.27*t);
  float pulse=.68+.29*sin(19.*y-2.*t);
  a=.34*pulse*(1.-smoothstep(0.,.07+.19*y,abs(x)))*smoothstep(0.,.23,y)*(1.-smoothstep(.27,.79,y));
 }
 if(mode==9){
  vec2 q=UV-.5;
  q.x+=q.y*.28;
  float bar=smoothstep(.02,.12,abs(fract(q.x*5.+.5)-.5));
  float pane=sin(31.*q.x+q.y*2.);
  col=mix(tint,vec3(.97,.72,.42),.31+.3*pane);
  a=.37*bar*(1.-smoothstep(.19,.49,length(q)));
 }else if(mode==10){
  a=.31*(1.-smoothstep(.03,.5,length(UV-.5)));
 }else if(mode==11){
  float r=length(UV-.5);
  a=.31*pow(max(0.,1.-2.*r),2.);
 }else if(mode>=6 && mode<=8){
  // Healing ripples, cleansing spiral and rising pillar share a single quad.
  float r=length(p*vec2(1.,2.8));
  float wave=abs(r-.28*fract(t*1.76));
  a=.26*(1.-smoothstep(.0,.21,length(p)));
  if(mode==6)a+=.48*(1.-smoothstep(.003,.018,wave));
  if(mode==7)a+=.32*(1.-smoothstep(.0,.031,abs(p.x-.15*sin(t*9.+y*14.))))*smoothstep(.0,.05,p.y)*(1.-smoothstep(.22,.6,y));
  if(mode==8)a+=.45*(1.-smoothstep(.0,.07,abs(p.x)))*(1.-smoothstep(.06,.68,y))*smoothstep(-.05,.01,p.y);
 }
 for(int i=0;i<particles;i++){
  float id=float(i)+1.;
  float f=fract(t*(.36+.36*hash(id))+hash(id+7.));
  vec2 point=vec2((hash(id+9.)-.5)*(.21+.36*f)+.072*sin(t*2.+id)+wind*f*.33,.72*f);
  if(mode==4)point=vec2((hash(id+3.)-.5)*burst*.85,burst*(1.-burst)*hash(id)*2.);
  if(mode==1){
   float angle=id*2.4+t*.61;
   point=vec2(0.,.32)+(.42-.31*f)*vec2(cos(angle),sin(angle));
  }
  vec2 delta=p-point;
  float radius=length(delta);
  if(mode==0 || mode==4)radius=length(delta*vec2(1.63,.69));
  if(mode==5)radius=abs(radius-.013*(1.+f));
  float spark=(1.-smoothstep(.002,mode==5?.009:.016,radius))*sin(f*3.14159);
  col=mix(col,tint*1.35,spark);
  a+=spark;
 }
 ALBEDO=col;
 ALPHA=clamp(a*power,0.,1.);
}
