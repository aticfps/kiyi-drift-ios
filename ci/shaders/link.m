// Compiles, links and draws once with every program, on the OpenGL ES of iOS (simulator).
// A driver that crashes on a program is caught: the program is named, and the next one tried.
#import <Foundation/Foundation.h>
#import <OpenGLES/EAGL.h>
#import <OpenGLES/ES3/gl.h>
#include <setjmp.h>
#include <signal.h>
static sigjmp_buf back;
static const char *stage="start";
static void crashed(int s){siglongjmp(back,s);}
static void say(const char *kind,NSString *base,NSString *what){printf("%s %s %s\n",kind,base.UTF8String,what?[what substringToIndex:MIN(what.length,500)].UTF8String:"");}
static NSString *note(GLuint o,int prog){
	GLint n=0;char b[2000]={0};
	if(prog)glGetProgramInfoLog(o,1999,&n,b);else glGetShaderInfoLog(o,1999,&n,b);
	NSString *s=[NSString stringWithUTF8String:b];
	return s?s:@"(no text)";
}
static int number(GLenum what){GLint n=0;glGetIntegerv(what,&n);return n;}
static NSString *build(NSString *path,GLuint p){
	for(int i=0;i<2;i++){
		stage=i?"compile fragment":"compile vertex";
		NSString *s=[NSString stringWithContentsOfFile:[path stringByAppendingString:i?@".frag":@".vert"] encoding:NSUTF8StringEncoding error:nil];
		const char *q=s.UTF8String;
		if(!q)return @"NO SOURCE";
		GLuint h=glCreateShader(i?GL_FRAGMENT_SHADER:GL_VERTEX_SHADER);
		glShaderSource(h,1,&q,0);glCompileShader(h);
		GLint y=0;glGetShaderiv(h,GL_COMPILE_STATUS,&y);
		if(!y)return [@"COMPILE " stringByAppendingString:note(h,0)];
		glAttachShader(p,h);
	}
	stage="link";
	glLinkProgram(p);
	GLint y=0;glGetProgramiv(p,GL_LINK_STATUS,&y);
	return y?nil:[@"LINK " stringByAppendingString:note(p,1)];
}
int main(int c,char **v){@autoreleasepool{
	setbuf(stdout,NULL);
	signal(SIGSEGV,crashed);signal(SIGBUS,crashed);signal(SIGABRT,crashed);signal(SIGILL,crashed);signal(SIGTRAP,crashed);
	if(sigsetjmp(back,1)){printf("CRASHED at %s\n",stage);return 3;}
	stage="context";
	EAGLContext *x=[[EAGLContext alloc]initWithAPI:kEAGLRenderingAPIOpenGLES3];
	if(!x||![EAGLContext setCurrentContext:x]){printf("NO CONTEXT\n");return 2;}
	stage="limits";
	const char *r=(const char *)glGetString(GL_RENDERER),*w=(const char *)glGetString(GL_VERSION);
	printf("GLES %s / %s\n",r?r:"?",w?w:"?");
	printf("LIMITS varying vectors %d components %d vertex out %d fragment in %d vertex uniforms %d fragment uniforms %d samplers %d blocks %d\n",number(GL_MAX_VARYING_VECTORS),number(GL_MAX_VARYING_COMPONENTS),number(GL_MAX_VERTEX_OUTPUT_COMPONENTS),number(GL_MAX_FRAGMENT_INPUT_COMPONENTS),number(GL_MAX_VERTEX_UNIFORM_VECTORS),number(GL_MAX_FRAGMENT_UNIFORM_VECTORS),number(GL_MAX_TEXTURE_IMAGE_UNITS),number(GL_MAX_COMBINED_UNIFORM_BLOCKS));
	stage="target";
	GLuint t,f,va;
	glGenTextures(1,&t);glBindTexture(GL_TEXTURE_2D,t);glTexStorage2D(GL_TEXTURE_2D,1,GL_RGBA8,16,16);
	glGenFramebuffers(1,&f);glBindFramebuffer(GL_FRAMEBUFFER,f);glFramebufferTexture2D(GL_FRAMEBUFFER,GL_COLOR_ATTACHMENT0,GL_TEXTURE_2D,t,0);
	glGenVertexArrays(1,&va);glBindVertexArray(va);glBindTexture(GL_TEXTURE_2D,0);
	NSString *d=[NSString stringWithUTF8String:v[1]];
	static int ok=0,bad=0,fell=0;
	for(NSString *n in [[[NSFileManager defaultManager]contentsOfDirectoryAtPath:d error:nil]sortedArrayUsingSelector:@selector(compare:)]){
		if(![n hasSuffix:@".vert"])continue;
		NSString *base=[n stringByDeletingPathExtension];
		BOOL house=[base hasPrefix:@"house"];
		if(sigsetjmp(back,1)){
			fell++;
			say("FELL",base,[NSString stringWithUTF8String:stage]);
			if(fell>12)break;
			continue;
		}
		GLuint p=glCreateProgram();
		NSString *why=build([d stringByAppendingPathComponent:base],p);
		if(why){bad++;say("BAD",base,why);continue;}
		ok++;
		if(house)say("fine",base,nil);
		stage="draw";
		while(glGetError()){}
		glUseProgram(p);glDrawArrays(GL_TRIANGLES,0,3);glFinish();
		GLenum e=glGetError();
		if(e&&house)say("draw",base,[NSString stringWithFormat:@"error 0x%x",e]);
		glDeleteProgram(p);
	}
	printf("LINKED %d BAD=%d FELL=%d\n",ok,bad,fell);
	return bad?1:0;
}}
