// Compiles, links and draws once with every program, on the OpenGL ES of iOS (simulator).
#import <Foundation/Foundation.h>
#import <OpenGLES/EAGL.h>
#import <OpenGLES/ES3/gl.h>
static NSString *note(GLuint o,int prog){GLint n=0;char b[2000]={0};if(prog)glGetProgramInfoLog(o,1999,&n,b);else glGetShaderInfoLog(o,1999,&n,b);return [NSString stringWithUTF8String:b];}
int main(int c,char**v){@autoreleasepool{
 EAGLContext*x=[[EAGLContext alloc]initWithAPI:kEAGLRenderingAPIOpenGLES3];
 if(!x||![EAGLContext setCurrentContext:x]){printf("NO CONTEXT\n");return 2;}
 GLint a=0,b=0,u=0,k=0;glGetIntegerv(GL_MAX_VARYING_VECTORS,&a);glGetIntegerv(GL_MAX_VARYING_COMPONENTS,&b);glGetIntegerv(GL_MAX_VERTEX_UNIFORM_VECTORS,&u);glGetIntegerv(GL_MAX_VERTEX_OUTPUT_COMPONENTS,&k);
 printf("GLES %s / %s varying vectors %d components %d vertex out %d uniforms %d\n",glGetString(GL_RENDERER),glGetString(GL_VERSION),a,b,k,u);
 GLuint t,f,va;glGenTextures(1,&t);glBindTexture(GL_TEXTURE_2D,t);glTexStorage2D(GL_TEXTURE_2D,1,GL_RGBA8,16,16);glGenFramebuffers(1,&f);glBindFramebuffer(GL_FRAMEBUFFER,f);glFramebufferTexture2D(GL_FRAMEBUFFER,GL_COLOR_ATTACHMENT0,GL_TEXTURE_2D,t,0);glGenVertexArrays(1,&va);glBindVertexArray(va);glBindTexture(GL_TEXTURE_2D,0);
 NSString*d=[NSString stringWithUTF8String:v[1]];int ok=0,bad=0;
 for(NSString*n in [[[NSFileManager defaultManager]contentsOfDirectoryAtPath:d error:nil]sortedArrayUsingSelector:@selector(compare:)]){
  if(![n hasSuffix:@".vert"])continue;NSString*w=nil;NSString*base=[n stringByDeletingPathExtension];GLuint p=glCreateProgram();
  for(int i=0;i<2;i++){NSString*s=[NSString stringWithContentsOfFile:[NSString stringWithFormat:@"%@/%@.%@",d,base,i?@"frag":@"vert"] encoding:NSUTF8StringEncoding error:nil];
   const char*q=s.UTF8String;GLuint h=glCreateShader(i?GL_FRAGMENT_SHADER:GL_VERTEX_SHADER);glShaderSource(h,1,&q,0);glCompileShader(h);GLint y=0;glGetShaderiv(h,GL_COMPILE_STATUS,&y);if(!y&&!w)w=[@"COMPILE " stringByAppendingString:note(h,0)];glAttachShader(p,h);}
  if(!w){glLinkProgram(p);GLint y=0;glGetProgramiv(p,GL_LINK_STATUS,&y);if(!y)w=[@"LINK " stringByAppendingString:note(p,1)];}
  if(!w){while(glGetError());glUseProgram(p);glDrawArrays(GL_TRIANGLES,0,3);glFinish();GLenum e=glGetError();if(e&&[base hasPrefix:@"house"])printf("draw %s error 0x%x\n",base.UTF8String,e);}
  if(w){bad++;printf("BAD %s %s\n",base.UTF8String,[w substringToIndex:MIN(w.length,500)].UTF8String);}else{ok++;if([base hasPrefix:@"house"])printf("fine %s\n",base.UTF8String);}
  glDeleteProgram(p);}
 printf("LINKED %d BAD=%d\n",ok,bad);return bad?1:0;}}
