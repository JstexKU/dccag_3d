#define GL_GLEXT_PROTOTYPES 1
#include <EGL/egl.h>
#include <GL/gl.h>
#include <glm/glm.hpp>
#include <glm/gtc/matrix_transform.hpp>
#include <glm/gtc/type_ptr.hpp>
#include <bits/stdc++.h>
using namespace std;
using namespace glm;
int program;
void addshader(int k,string s){
 auto h=glCreateShader(k);const char* p=s.c_str();glShaderSource(h,1,&p,nullptr);glCompileShader(h);
 int ok;glGetShaderiv(h,GL_COMPILE_STATUS,&ok);if(!ok){char msg[4096];glGetShaderInfoLog(h,4096,NULL,msg);cerr<<msg;exit(1);}glAttachShader(program,h);
}
struct Part{float color[5];mat4 m=mat4(1);vector<vec3> v,n;vector<unsigned> idx;};
struct Actor{float size;vector<Part> parts;};
vector<Actor> castlist(51);
int main(int argc,char**argv){
 int w=atoi(argv[1]),cols=atoi(argv[2]),rows=atoi(argv[3]),count=atoi(argv[4]),W=w*cols,H=w*rows;
 EGLDisplay display=eglGetDisplay(EGL_DEFAULT_DISPLAY);
 assert(eglInitialize(display,nullptr,nullptr));
 eglBindAPI(EGL_OPENGL_API);
 EGLint att[]={EGL_SURFACE_TYPE,EGL_PBUFFER_BIT,EGL_RENDERABLE_TYPE,EGL_OPENGL_BIT,EGL_RED_SIZE,8,EGL_GREEN_SIZE,8,EGL_BLUE_SIZE,8,EGL_DEPTH_SIZE,24,EGL_NONE};
 EGLConfig config;int num;eglChooseConfig(display,att,&config,1,&num);assert(num);
 EGLint dims[]={EGL_WIDTH,W,EGL_HEIGHT,H,EGL_NONE};
 auto pb=eglCreatePbufferSurface(display,config,dims);auto ctx=eglCreateContext(display,config,EGL_NO_CONTEXT,nullptr);
 assert(eglMakeCurrent(display,pb,pb,ctx));cerr<<glGetString(GL_RENDERER)<<endl;
 program=glCreateProgram();
 ifstream shader("game/enamel.gdshader");string code((istreambuf_iterator<char>(shader)),{});
 auto start=code.find("uniform int motion_kind");
 auto vs=code.substr(start,code.find("// Shared")-start);
 ifstream pool("game/pool.gdshader");string water((istreambuf_iterator<char>(pool)),{});
 water=water.substr(water.find(" vec2 uv="),water.find(" ALBEDO=")-water.find(" vec2 uv="));
 addshader(GL_VERTEX_SHADER,string(R"(#version 330 compatibility
 out vec3 norm,local,pos;
 vec3 VERTEX,rest_position;
 uniform mat4 world;
 )")+vs+R"(
 void main(){
 VERTEX=gl_Vertex.xyz;vertex();local=rest_position;pos=(world*vec4(VERTEX,1)).xyz;
 norm=mat3(world)*gl_Normal;gl_Position=gl_ModelViewProjectionMatrix*vec4(pos,1);})");
 addshader(GL_FRAGMENT_SHADER,string(R"(#version 330 compatibility
 in vec3 norm,local,pos;
 uniform vec3 rgb,sky,beam;
 uniform int motion_kind;
 uniform float seconds,light_level,alpha;
 const float finish=0.;
 )")+code.substr(code.find("vec3 enamel"),code.find("void fragment")-code.find("vec3 enamel"))+R"(
 void main(){
 vec3 n=normalize(norm);
 vec3 c=rgb;
 if(motion_kind<10){
 c=enamel(c,vec3(n.x,.84*n.y-.54*n.z,.54*n.y+.84*n.z),local,.12,0.);
 }else if(motion_kind==12){
 vec2 p=local.xz;
 )"+water+R"(
 c=water;
 }else if(motion_kind==13){
 c=mix(vec3(.35,.78,.96),vec3(.96,1.,1.),alpha);
 }else{
 float d=distance(pos,vec3(26.5,2.,6.33));
 vec3 base=vec3(.17,.24,.46)+vec3(.29,.26,.12)*light_level;
 c*=base+sky*(.09+.35*abs(dot(n,beam)))+vec3(.09,.54,.73)*max(0.,1.-d/5.)*(1.-light_level);
 if(pos.y<.09){float d2=distance(pos.xz,vec2(26.5,6.33));c*=.59+.41*smoothstep(1.38,1.98,d2);for(int i=0;i<3;i++){vec2 off=(pos.xz-vec2(24.+seconds*1.28-float(i)*1.6,9.12))*vec2(1.,1.43);c*=.48+.52*smoothstep(.22,.74,length(off));}}
 if(motion_kind==11)c=vec3(1.,.73,.34);
 }
 gl_FragColor=vec4(c,motion_kind==13?alpha:1.);
 })");
 glLinkProgram(program);glUseProgram(program);
 ifstream f("/tmp/dccag17.motion",ios::binary);
 auto read=[&](void*p,size_t n){f.read((char*)p,n);assert(f.good());};
 auto num32=[&](){int i;read(&i,4);return i;};
 auto scalar=[&](){float a;read(&a,4);return a;};
 auto loc=[&](const char*s){return glGetUniformLocation(program,s);};
 vector<Part> parts;
 while(true){
 int kind=num32();if(kind==99)break;
 parts.emplace_back();auto &p=parts.back();p.color[3]=kind;read(p.color,12);
 int n=num32();p.v.resize(n);p.n.resize(n);read(p.v.data(),12*n);read(p.n.data(),12*n);
 n=num32();p.idx.resize(n);read(p.idx.data(),4*n);
 }
 glEnableClientState(GL_VERTEX_ARRAY);glEnableClientState(GL_NORMAL_ARRAY);glEnable(GL_DEPTH_TEST);
 glEnable(GL_BLEND);glBlendFunc(GL_SRC_ALPHA,GL_ONE_MINUS_SRC_ALPHA);
 glViewport(0,0,W,H);glClearColor(.1,.12,.17,1.);
 vector<unsigned char> data(3*W*H);
 for(int k=0;k<count;k++){
 glClear(GL_COLOR_BUFFER_BIT|GL_DEPTH_BUFFER_BIT);
 float h=scalar(),t=scalar();
 float day=glm::smoothstep(-.18f,.27f,sin((h-6)*3.14159265f/12));
 vec3 beam,sky;read(&beam,12);read(&sky,12);
 glUniform1f(loc("seconds"),t);glUniform1f(loc("light_level"),day);
 glUniform3fv(loc("beam"),1,value_ptr(beam));glUniform3fv(loc("sky"),1,value_ptr(sky));
 vec3 target(26.5,.7,7.77);
 bool studio=getenv("STUDIO");
 float z=studio?1.59:3.36;
 if(studio)target=vec3(0,1.08,0);
 mat4 proj=ortho(-z*W/H,z*W/H,-z,z,.1f,100.f);
 mat4 view=lookAt(target+(studio?vec3(0,2.1,14):vec3(3.,10.,14.)),target,vec3(0,1,0));
 glMatrixMode(GL_PROJECTION);glLoadMatrixf(value_ptr(proj));glMatrixMode(GL_MODELVIEW);glLoadMatrixf(value_ptr(view));
 if(studio){
 glUseProgram(0);
 for(int j=-1;j<=1;j++){
 glBegin(GL_TRIANGLE_FAN);glColor3f(.04,.03,.075);
 glVertex3f(j*2.9,0,0);
 for(int a=0;a<=48;a++){
 glColor3f(.1,.12,.17);
 glVertex3f(j*2.9+.9*cos(a*.1308997),0,.68*sin(a*.1308997));
 }
 glEnd();}
 glUseProgram(program);
 }
 int actor=-1;
 float previous=-100.;
 for(auto &p:parts){
 int kind=p.color[3];
 glUniform1i(loc("motion_kind"),kind);glUniform3fv(loc("rgb"),1,p.color);
 glVertexPointer(3,GL_FLOAT,0,p.v.data());glNormalPointer(GL_FLOAT,0,p.n.data());
 int num=kind==13?num32():1;
 for(int l=0;l<num;l++){
 for(int i=0;i<4;i++)read(&p.m[i],12);
 glUniformMatrix4fv(loc("world"),1,GL_FALSE,value_ptr(p.m));
 if(kind==13)glUniform1f(loc("alpha"),scalar());
 if(kind<10){vec4 motion;read(&motion,16);glUniform4fv(loc("motion"),1,value_ptr(motion));}
 if(studio){
 if(kind>=10)continue;
 vec4 m;glGetUniformfv(program,loc("motion"),value_ptr(m));
 if(abs(previous-m.x)>.5)actor++;
 previous=m.x;
 vec3 origin(24.+k*1.28/24.-1.6*actor,0,9.12);
 mat4 model=translate(mat4(1),vec3((actor-1)*2.9,0,0))*rotate(mat4(1),float(-1.16+6.283185*k/144.),vec3(0,1,0))*translate(mat4(1),-origin)*p.m;
 glUniformMatrix4fv(loc("world"),1,GL_FALSE,value_ptr(model));}
 glDrawElements(GL_TRIANGLES,p.idx.size(),GL_UNSIGNED_INT,p.idx.data());
 }
 }
 glReadPixels(0,0,W,H,GL_RGB,GL_UNSIGNED_BYTE,data.data());
 for(int row=H-1;row>=0;row--)fwrite(&data[row*3*W],1,W*3,stdout);
 }
}
