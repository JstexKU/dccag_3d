shader_type spatial;
render_mode unshaded;
uniform float seconds;
uniform float light_level;
// 0 cascade, 1 lily pond, 2 wall spout, 3 bubbling bowl, 4 upper dish
uniform int source=0;
varying vec2 p;
void vertex(){p=VERTEX.xz;}
void fragment(){
 vec2 uv=p;
 float radius=length(uv);
 float t=seconds;
 float impact=length(uv-vec2(.31,-.23));
 float force=.21;
 if(source==0){
  float a=atan(uv.y,uv.x+.00001);
  float heading=round(a*1.27324)*.785398;
  impact=length(uv-1.167*vec2(cos(heading),sin(heading)));
  force=1.;
 }else if(source==2){
  impact=length(uv-vec2(0.,-.64));
  force=1.;
 }else if(source>=3){
  impact=radius;
  force=.87;
  if(source==3){
   float a=atan(uv.y,uv.x+.00001);
   float heading=round(a*.95493)*1.047198;
   impact=length(uv-.52*vec2(cos(heading),sin(heading)));
   force=.51;
  }
 }
 float detail=1.-smoothstep(.032,.15,length(fwidth(p)));
 float fade=exp(-impact*2.7)*force;
 float wave=sin(impact*33.-t*8.9)*fade;
 float swell=cos(uv.y*8.-t*1.8+1.23*sin(uv.x*6.+t))+.62*sin(uv.x*13.+uv.y*5.-t*2.);
 float glint=sin(uv.x*18.+uv.y*23.+t*2.4+swell)+.82*cos(uv.y*31.-uv.x*11.+t*2.);
 float shallows=smoothstep(.72,1.31,radius+.06*swell);
 vec3 water=mix(vec3(.067,.24,.29),vec3(.23,.48,.45),.23+shallows*.61+.11*swell);
 if(source==1)water=mix(water,vec3(.12,.31,.23),.34);
 water+=vec3(.055,.108,.13)*(wave+.33*swell);
 water+=vec3(.42,.54,.56)*detail*(.55*smoothstep(1.41,1.82,glint+.31*wave)+.49*fade*smoothstep(.33,.9,wave));
 water+=vec3(.4,.55,.57)*force*(1.-smoothstep(.02,.16,impact+.026*glint));
 water*=1.-.49*smoothstep(1.23,1.4,radius+.028*swell);
 water*=mix(vec3(.44,.62,.84),vec3(1.),light_level);
 ALBEDO=OUTPUT_IS_SRGB?water:pow(water,vec3(2.2));
}
