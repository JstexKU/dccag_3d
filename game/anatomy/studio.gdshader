shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float blink=0.;
uniform vec4 motion;
uniform bool tail=false;
void vertex(){
 if(UV.x>.5)VERTEX.y=mix(VERTEX.y,UV.y,blink*.97);
 if(UV.x>1.5)VERTEX.z+=.014*blink;
 if(tail){
  float w=smoothstep(.04,1.,-VERTEX.z);
  VERTEX.x+=w*(.18*sin(motion.x-2.8*w)+.17*motion.z*sin(motion.y-3.*w));
  VERTEX.y+=w*.038*cos(motion.x-3.*w);
 }
}
void fragment(){
 vec3 n=normalize(NORMAL);
 float k=dot(n,normalize(vec3(-.57,.82,.67)));
 float bounce=clamp(.5+.5*n.z,0.,1.);
 vec3 sky=mix(vec3(.23,.18,.27),vec3(.5,.53,.65),.5+.5*n.y);
 vec3 rim=vec3(.65,.78,.99)*smoothstep(.48,1.,dot(n,normalize(vec3(.87,.41,-.5))));
 vec3 c=COLOR.rgb*(sky*bounce+vec3(.14,.125,.146)+vec3(.86,.734,.59)*max(0.,k)+rim);
 c+=vec3(.018,.012,.009)*pow(max(0.,dot(n,normalize(vec3(-.4,.51,1.)))),15.);
 c+=vec3(.017,.029,.045)*pow(1.-abs(n.z),4.);
 if(UV.x>.5)c=mix(c,COLOR.rgb,.61);
 ALBEDO=OUTPUT_IS_SRGB ? max(1.055*pow(c,vec3(1./2.4))-.055,vec3(0.)) : c;
}
