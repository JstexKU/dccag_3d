void fragment(){
 vec3 pigment=COLOR.rgb;
#ifdef CLAW_GLOVE
 pigment=glove_surface(pigment,UV,UV2);
#endif
 vec3 n=normalize(NORMAL);
 float k=dot(n,normalize(vec3(-.57,.82,.67)));
 float bounce=clamp(.5+.5*n.z,0.,1.);
 vec3 sky=mix(vec3(.23,.18,.27),vec3(.5,.53,.65),.5+.5*n.y);
 vec3 rim=vec3(.65,.78,.99)*smoothstep(.48,1.,dot(n,normalize(vec3(.87,.41,-.5))));
 vec3 c=pigment*(sky*bounce+vec3(.14,.125,.146)+vec3(.86,.734,.59)*max(0.,k)+rim);
 c+=vec3(.018,.012,.009)*pow(max(0.,dot(n,normalize(vec3(-.4,.51,1.)))),15.);
 c+=vec3(.017,.029,.045)*pow(1.-abs(n.z),4.);
 if(UV.x>.5)c=mix(c,pigment,.61);
#ifdef FOREARM
 if(sleeve_distance>=0.)c=lining_colour(sleeve_colour,sleeve_trim,sleeve_distance)*lining_light(n);
#endif
 ALBEDO=OUTPUT_IS_SRGB ? max(1.055*pow(c,vec3(1./2.4))-.055,vec3(0.)) : c;
}
