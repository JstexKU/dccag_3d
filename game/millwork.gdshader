shader_type spatial;
// Grain follows the long axis of each board, even on a rotated cabinet.
varying vec2 board;
varying float wood;
void vertex(){
 vec3 size=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
 vec3 p=VERTEX*size;
 board=vec2(p.x,p.y+p.z);
 if(size.y>max(size.x,size.z))board=vec2(p.y,p.x+p.z);
 if(size.z>max(size.x,size.y))board=vec2(p.z,p.x+p.y);
 wood=step(.094,COLOR.r-COLOR.b)*step(.035,COLOR.g-COLOR.b);
 board+=MODEL_MATRIX[3].xz;
}
void fragment(){
 vec2 uv=board;
 float edge=min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y));
 float grain=sin(uv.y*117.+sin(uv.x*4.+uv.y*12.)*2.+sin(uv.y*37.));
 float flecks=sin(uv.x*49.+uv.y*9.)*sin(uv.y*64.-sin(uv.x*29.));
 float pigment=mix(.031*flecks,.034*grain+.015*flecks,wood);
 float wear=1.-smoothstep(.0,.043,edge);
 ALBEDO=COLOR.rgb*(.92+pigment)+vec3(.039,.032,.024)*wear;
 ROUGHNESS=.89;
}
