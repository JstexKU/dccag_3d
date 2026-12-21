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
struct Part{float color[6];mat4 m=mat4(1);vector<vec3> v,n;vector<unsigned> idx;};
struct Actor{float size;vector<Part> parts;};
vector<Actor> castlist(9);
int main(int argc,char**argv){
 int w=atoi(argv[1]),cols=atoi(argv[2]),rows=atoi(argv[3]),count=atoi(argv[4]),h=w*9/16,W=w*cols,H=h*rows;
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
 addshader(GL_VERTEX_SHADER,R"(#version 330 compatibility
 out vec3 norm,local;
 void main(){norm=gl_NormalMatrix*gl_Normal;local=gl_Vertex.xyz;gl_Position=gl_ModelViewProjectionMatrix*gl_Vertex;})");
 addshader(GL_FRAGMENT_SHADER,string(R"(#version 330 compatibility
 in vec3 norm,local;
 uniform vec3 rgb;
 uniform float metal,shine,finish;
 )")+code.substr(code.find("vec3 enamel"),code.find("void fragment")-code.find("vec3 enamel"))+
 R"(void main(){
 if(metal>-8.){gl_FragColor=vec4(enamel(rgb,gl_FrontFacing?-norm:norm,local,metal,shine),1.);return;}
 vec3 n=normalize(gl_FrontFacing?-norm:norm);
 float k=max(0.,dot(n,normalize(vec3(-.32,.37,.88))));
 float grain=fract(dot(floor(local*14.),vec3(.17,.43,.58)));
 gl_FragColor=vec4(rgb*(vec3(.52,.48,.56)+vec3(.63,.56,.47)*k+.09*grain+min(.6,shine)),1.);
})");
 glLinkProgram(program);glUseProgram(program);
 ifstream input("/tmp/halls24.bin",ios::binary);
 auto read=[&](void*p,size_t n){input.read((char*)p,n);assert(input.good());};
 for(auto &a:castlist){
 read(&a.size,4);int n;
 for(;;){read(&n,4);if(!n)break;assert(n>0&&n<1000000);a.parts.emplace_back();auto &p=a.parts.back();read(p.color,24);
 for(int i=0;i<4;i++)read(&p.m[i],12);
 p.v.resize(n);p.n.resize(n);read(p.v.data(),12*n);read(p.n.data(),12*n);
 read(&n,4);p.idx.resize(n);read(p.idx.data(),4*n);
 }}
 glEnableClientState(GL_VERTEX_ARRAY);glEnableClientState(GL_NORMAL_ARRAY);glEnable(GL_DEPTH_TEST);
 glClearColor(.09,.08,.165,1);
 vector<unsigned char> data(4*W*H),frame(3*W*H);
 for(int k=0;k<count;k++){
 glClear(GL_COLOR_BUFFER_BIT|GL_DEPTH_BUFFER_BIT);
 for(int i=0;i<rows*cols;i++){
 int id=atoi(argv[5+i]);if(id<0)continue;
 auto &a=castlist.at(id);float r=a.size*.5;bool closeup=getenv("DETAIL");if(closeup)r=id==72?.83:.72;
 glViewport(i%cols*w,H-(i/cols+1)*h,w,h);
 glMatrixMode(GL_PROJECTION);glLoadIdentity();glOrtho(-r*16/9,r*16/9,-r,r,-22,22);
 glMatrixMode(GL_MODELVIEW);glLoadIdentity();glRotatef(39,1,0,0);glRotatef(-3.75,0,1,0);glTranslatef(0,-1.47,-.19);
 for(auto&p:a.parts){
 if(closeup&&id>=51&&p.m[3].y<1.12&&p.m[3].y>.10&&abs(p.m[3].x)>.26)continue;
 glUniform3fv(glGetUniformLocation(program,"rgb"),1,p.color);
 glUniform1f(glGetUniformLocation(program,"metal"),p.color[3]);glUniform1f(glGetUniformLocation(program,"shine"),p.color[4]);
 glUniform1f(glGetUniformLocation(program,"finish"),p.color[5]);
 glPushMatrix();glMultMatrixf(value_ptr(p.m));
 glVertexPointer(3,GL_FLOAT,0,p.v.data());glNormalPointer(GL_FLOAT,0,p.n.data());glDrawElements(GL_TRIANGLES,p.idx.size(),GL_UNSIGNED_INT,p.idx.data());
 glPopMatrix();
 }}
 glReadPixels(0,0,W,H,GL_RGBA,GL_UNSIGNED_BYTE,data.data());
 for(int y=0;y<H;y++)for(int x=0;x<W;x++){
 int q=(H-1-y)*W+x;auto v=&data[4*q];vec3 c=vec3(v[0],v[1],v[2]);
 for(int j=0;j<3;j++)frame[(y*W+x)*3+j]=c[j];
 }
 fwrite(frame.data(),1,frame.size(),stdout);
 }
}
