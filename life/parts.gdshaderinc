// What has come off one of the dead (life/parts.gd): code says which, below nought only that part is
// drawn, for it lies somewhere by itself. Everything past the cut is drawn together to one point in
// the middle of it, which closes the wound; rest.y goes below nought there, and that is how the
// fragment knows it.
bool gone_(int code,int a,vec3 p,out vec3 mid){
	float s=sign(p.x);
	mid=vec3(0.);
	if((a==2||a==14)&&p.y>1.5){mid=vec3(0.,1.5,.01);return code>=36;}
	if(a==2){mid=vec3(0.,1.5,.01);return code>=36;}
	int arm=a==5||a==15?1:(a==6||a==16?2:0);
	if(arm>0&&p.y<1.09){
		mid=vec3(arm==1?-.212:.212,1.09,.015);
		return (arm==1?(code/12)%3:(code/4)%3)==2;
	}
	int leg=a==9||a==11?1:(a==10||a==12?2:0);
	if(leg>0&&p.y<.4){
		mid=vec3(leg==1?-.097:.097,.4,-.004);
		return leg==1?(code/2)%2==1:code%2==1;
	}
	return false;
}
// The middle of what lies by itself.
vec3 stump_(int code){
	if(code>=36)return vec3(0.,1.5,.01);
	if((code/12)%3==2)return vec3(-.212,1.09,.015);
	if((code/4)%3==2)return vec3(.212,1.09,.015);
	return vec3((code/2)%2==1?-.097:.097,.4,-.004);
}
int joint_of(int code){return code>=36?2:((code/12)%3==2?5:((code/4)%3==2?6:((code/2)%2==1?9:10)));}
// An arm that hangs goes with the chest.
int hung(int code,int a){
	if((a==3||a==5||a==15)&&(code/12)%3==1)return 1;
	if((a==4||a==6||a==16)&&(code/4)%3==1)return 1;
	return a;
}
// Changes the point and its joints; says whether it was drawn into the cut.
bool part_off(float told,inout vec3 p,inout int a,inout int b,inout float share){
	int code=int(floor(abs(told)+.001));
	if(code==0)return false;
	vec3 mid;
	bool out_=gone_(code,a,p,mid);
	if(told<0.){
		if(out_)return false;
		p=stump_(code);a=joint_of(code);b=a;share=1.;
		return true;
	}
	if(out_){
		p=mid;b=a;share=1.;
		return true;
	}
	a=hung(code,a);b=hung(code,b);
	return false;
}
