shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_nearest;
uniform float twilight=0.;
uniform float pitch=1.;
uniform float strength=.62;
uniform float crypt=0.;
uniform float vigil=0.;
uniform float crisis=0.;
uniform float clock=0.;
uniform vec3 heat=vec3(0.);

float lum(vec3 c){return dot(c,vec3(.255,.65,.095));}
float paper(vec2 p){
 vec3 q=fract(p.xyx*vec3(.1031,.103,.0973));
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
void fragment(){
 vec2 d=SCREEN_PIXEL_SIZE*pitch;
 vec2 p=(floor(SCREEN_UV/d)+.5)*d;
 if(heat.z>0.){
  vec2 rel=(p-heat.xy)*vec2(1.78,1.);
  float mask=1.-smoothstep(.01,.079,length(rel));
  p.x+=d.x*mask*heat.z*sin(p.y*160.+clock*7.+sin(clock*3.1));
 }
 vec3 src=textureLod(scene,p,0.).rgb;
 vec3 top=textureLod(scene,p-vec2(0.,d.y),0.).rgb;
 vec3 left=textureLod(scene,p-vec2(d.x,0.),0.).rgb;
 vec3 right=textureLod(scene,p+vec2(d.x,0.),0.).rgb;
 vec3 bottom=textureLod(scene,p+vec2(0.,d.y),0.).rgb;
 float l=lum(src);
 float ink=smoothstep(.15,.43,lum(max(max(left,right),max(top,bottom)))-l);
 float rim=smoothstep(.16,.55,l-lum(min(top,left)));
 float fire=smoothstep(.08,.57,src.r-src.b)*smoothstep(.2,.82,l);
 vec3 base=mix(vec3(l),src,.67+fire*.17);
 float cool=1.-smoothstep(.04,.51,l);
 base*=mix(vec3(1.,.98,.93),vec3(.72,.86,1.04),cool);
 base*=mix(vec3(1.),vec3(.81,.87,.97),twilight*(1.-fire));
 base*=mix(1.,.79,crypt*(1.-fire));
 base+=vec3(.017,.039,.045)*cool;
 base+=vec3(.053,.039,.021)*rim;
 base=mix(base,vec3(.016,.017,.024),ink*strength*.69);
 vec2 focus=vec2(.5-.26*vigil,.49);
 vec2 delta=p-focus;
 float dark=smoothstep(.215,.695,length(delta*vec2(1.02,1.)));
 base*=1.-dark*(.5+.2*crypt);
 base+=vec3(.25,.008,.0)*crisis*dark;
 // Thin layers of dust move with simulation time, including pause.
 vec2 q=vec2(p.x*3.1+clock*.041,p.y*7.9);
 float mist=sin(q.x*1.49+sin(q.y*1.41))+sin(q.y*1.7+q.x*.8-clock*.07);
 base+=vec3(.031,.050,.054)*cool*(.3+.7*crypt)*(.55+.25*mist);
 float grain=paper(floor(p/d))-.5;
 float beam = sin((p.x+.53*p.y)*21.+.23*clock)+.44*sin((p.x+.54*p.y)*39.-.18*clock);
 float smoke = smoothstep(.08,.98,p.y)*smoothstep(.38,1.66,mist);
 base += crypt*(vec3(.039,.071,.091)*smoke + vec3(.034,.059,.073)*smoothstep(.74,1.36,beam)*max(0.,.78-p.y));
 base *= 1.-crypt*.14*smoothstep(.25,.5,abs(p.x-.5))*(1.-fire);
 base+=grain*.018;
 COLOR=vec4(clamp(base,0.,1.),1.);
}
