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
vector<Actor> castlist(253);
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
 addshader(GL_VERTEX_SHADER,R"(#version 330 compatibility
 out vec3 norm,local;
 void main(){norm=gl_NormalMatrix*gl_Normal;local=gl_Vertex.xyz;gl_Position=gl_ModelViewProjectionMatrix*gl_Vertex;})");
 addshader(GL_FRAGMENT_SHADER,string(R"(#version 330 compatibility
 in vec3 norm,local;
 uniform vec3 rgb;
 uniform float metal,shine,finish;
 )")+code.substr(code.find("vec3 enamel"),code.find("void fragment")-code.find("vec3 enamel"))+
 "void main(){gl_FragColor=vec4(enamel(rgb,gl_FrontFacing?-norm:norm,local,metal,shine),1.);}");
 glLinkProgram(program);glUseProgram(program);
 ifstream input("/tmp/dccag23.bin",ios::binary);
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
 auto &a=castlist.at(id);float r=a.size*.5;bool closeup=getenv("DETAIL");if(closeup)r=id>=185?.87:id==72?.83:.72;
 glViewport(i%cols*w,H-(i/cols+1)*w,w,w);
 glMatrixMode(GL_PROJECTION);glLoadIdentity();glOrtho(-r,r,-r,r,-12,12);
 glMatrixMode(GL_MODELVIEW);glLoadIdentity();glTranslatef(0,closeup?(id>=185?-1.83:id==72?-1.77:-1.678):-(id<7?1.05:1.04),0);
 glRotatef(closeup?4:12,1,0,0);glRotatef((getenv("YAW")?atof(getenv("YAW")):(id<7?19:-28))+k*360.f/count,0,1,0);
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
 if(v[0]==23&&v[1]==20&&v[2]==42){
 float l=float(y%w)/w,dx=float(x%w)/w-.5f;
 c=mix(vec3(16,14,34),vec3(64,58,88),l);
 if(atoi(argv[5+y/w*cols+x/w])>=0&&dx*dx*12+(l-.863)*(l-.863)*490<1)c*=.56;
 for(int n:{q-1,q+1,q-W,q+W})if(n>=0&&n<W*H&&data[n*4]!=23)c=vec3(16,12,25);
 }
 for(int j=0;j<3;j++)frame[(y*W+x)*3+j]=c[j];
 }
 fwrite(frame.data(),1,frame.size(),stdout);
 }
}
