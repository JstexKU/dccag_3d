shader_type spatial;
render_mode unshaded, cull_disabled;

// Keep the outline readable in the orthographic arena. The nock, tip
// and longitudinal proportions stay fixed at every camera distance.
void vertex(){
 float projected=abs(PROJECTION_MATRIX[1][1])*length(MODEL_MATRIX[1].xyz);
 float distant=1.-smoothstep(.33,.86,projected);
 VERTEX.xy*=1.+.52*distant*smoothstep(.01,.08,VERTEX.z);
}
void fragment(){
 vec3 n=normalize(NORMAL);
 float light=dot(n,normalize(vec3(-.52,.79,.64)));
 vec3 c=COLOR.rgb*(.47+.86*max(light,0.));
 ALBEDO=OUTPUT_IS_SRGB ? max(1.055*pow(c,vec3(1./2.4))-.055,vec3(0.)) : c;
}
