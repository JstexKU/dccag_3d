shader_type spatial;
render_mode specular_disabled;
uniform vec3 dye : source_color;
uniform vec2 courses;
varying vec2 world;
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
float seed(vec2 p){
 vec3 q=fract(p.xyx*vec3(.1031,.103,.0973));
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
void fragment(){
 if(courses.x==0.){
  float patches=.51*sin(world.x*.82+sin(world.y))+.35*cos(world.y*1.52+sin(world.x*1.74));
  float tufts=seed(floor(world*5.))-.5;
  ALBEDO=mix(vec3(.13,.185,.107),vec3(.292,.327,.16),.45+.36*patches+.31*tufts);
  ROUGHNESS=1.;
 }else{
  vec2 uv=world*courses;
  float detail=1.-smoothstep(.15,.55,length(fwidth(uv)));
  float grit=seed(floor(world*21.));
  uv.x+=.5*mod(floor(uv.y),2.);
  uv+=.026*(grit-.5);
  vec2 id=floor(uv);
  float stone=seed(id);
  vec2 local=abs(fract(uv)-.5);
  float edge=max(local.x,local.y)+.24*max(0.,local.x+local.y-.75);
  float seam=smoothstep(.437,.501,edge);
  float damp=smoothstep(.61,.93,.5+.28*sin(world.x*1.93+world.y)+.25*cos(world.y*3.1-world.x*.51));
  float crack=step(.93,stone)*(1.-smoothstep(.001,.025,abs(local.y-.56*local.x+.028*sin(uv.x*41.))))*step(.22,local.x);
  float wear=(stone-.5)*.24+detail*((grit-.5)*.12-.29*seam-.25*crack);
  // A chipped sunward edge distinguishes the slab from its mortar.
  float bevel=(1.-smoothstep(.0,.072,abs(edge-.396)))*detail;
  float facing=dot(fract(uv)-.5,vec2(-.49,-.87));
  float inset=bevel*facing*.18;
  float chalk=smoothstep(.43,.64,dye.r);
  vec3 surface=dye*(.685-.045*chalk+wear*.88+inset-.096*damp);
  ALBEDO=mix(surface,vec3(.13,.185,.105),.37*damp*seam*detail);
  ROUGHNESS=.95-.17*damp;
 }
}
