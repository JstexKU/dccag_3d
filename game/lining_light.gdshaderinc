float lining_light(vec3 normal){
 return .48+.62*max(0.,dot(normalize(normal),normalize(vec3(-.54,.8,.58))));
}

vec3 lining_colour(vec3 fabric_tone,vec3 trim_tone,float distance_to_hem){
 float edge=1.-smoothstep(.004,.008,abs(distance_to_hem+.009));
 return mix(fabric_tone,trim_tone,edge);
}
