shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_nearest;
uniform float twilight=0.;
uniform float pitch = 1.0;
uniform float strength = 0.62;
uniform vec3 undertone : source_color = vec3(0.13,0.11,0.21);
float lum(vec3 c){return dot(c,vec3(.27,.58,.15));}
void fragment(){
 vec2 d = SCREEN_PIXEL_SIZE*pitch;
 vec2 p = (floor(SCREEN_UV/d)+0.5)*d;
 vec3 src = textureLod(scene,p,0.0).rgb;
 float l = lum(src);
 float a = lum(textureLod(scene,p+vec2(d.x,0.0),0.0).rgb);
 float b = lum(textureLod(scene,p-vec2(d.x,0.0),0.0).rgb);
 float c = lum(textureLod(scene,p+vec2(0.0,d.y),0.0).rgb);
 float e = lum(textureLod(scene,p-vec2(0.0,d.y),0.0).rgb);
 float ink = smoothstep(.10,.34,max(max(a,b),max(c,e))-l);
 float rim = smoothstep(.13,.41,l-min(b,e));
 vec3 rich=mix(vec3(l),src,1.14);
 rich=mix(rich,undertone,.17*(1.0-smoothstep(.04,.44,l)));
 rich+=vec3(.046,.032,.014)*rim;
 rich=mix(rich,vec3(.073,.048,.125),ink*strength);
 float warm=smoothstep(.045,.44,src.r-src.b);
 rich*=mix(vec3(1.),vec3(.71,.81,1.04),twilight*(1.-warm));
 COLOR=vec4(clamp(mix(rich,floor(rich*25.0+.5)/25.0,.76),0.0,1.0),1.0);
}
