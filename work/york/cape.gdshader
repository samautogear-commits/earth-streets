shader_type spatial;
render_mode cull_disabled,diffuse_burley;
// A cloth cape. The game moves three cords of nine joints like real cloth (avatar.gd, flutter);
// here the cloth is stretched over them, with pleats that open downwards and ripples that run with the wind.
uniform vec4 tint : source_color=vec4(.5,.02,.03,1.);
uniform vec3 cord[27];
instance uniform float wind=.1;
varying float down;
varying float fold1;
vec3 rope(int i,float f){
	int j=clamp(int(f),0,7);
	float k=f-float(j);
	vec3 a=cord[i*9+max(j-1,0)],b=cord[i*9+j],c=cord[i*9+j+1],d=cord[i*9+min(j+2,8)];
	return .5*(2.*b+(c-a)*k+(2.*a-5.*b+4.*c-d)*k*k+(3.*b-a-3.*c+d)*k*k*k);
}
vec3 sheet(float x,float t){
	float f=t*8.;
	return rope(0,f)*x*(x-1.)*.5+rope(1,f)*(1.-x*x)+rope(2,f)*x*(x+1.)*.5;
}
float pleat(float x,float t){
	float open=smoothstep(.02,.5,t);
	float p=sin(x*10.5+sin(t*2.3+TIME*.4)*.7)*.5+sin(x*17.+t*3.+1.3)*.22;
	float run=sin(t*10.-TIME*(2.2+wind*13.)+x*2.4)*.6+sin(t*17.-TIME*(3.1+wind*19.)-x*3.1)*.4;
	return p*.026*open+run*t*mix(.004,.030,wind);
}
void vertex(){
	float x=UV.x*2.-1.;
	float t=UV.y;
	float e=.012;
	vec3 p=sheet(x,t);
	vec3 px=sheet(x+e,t);
	vec3 pt=sheet(x,t+(t>.98?-e:e));
	float s=t>.98?-1.:1.;
	vec3 n=normalize(cross((pt-p)*s,px-p)+vec3(0.,0.,1e-6));
	float d=pleat(x,t);
	vec3 a=px+n*pleat(x+e,t)-p-n*d;
	vec3 b=(pt+n*pleat(x,t+s*e)-p-n*d)*s;
	VERTEX=p+n*d;
	NORMAL=normalize(cross(b,a)+n*1e-6);
	down=t;
	fold1=d;
}
void fragment(){
	if(!FRONT_FACING)NORMAL=-NORMAL;
	float weave=.94+.06*sin(UV.x*900.)*sin(UV.y*1400.);
	float hem=smoothstep(.972,.978,UV.y)+smoothstep(.985,.989,abs(UV.x*2.-1.));
	vec3 c=tint.rgb*weave*(FRONT_FACING?1.:.5)*(1.-.25*min(hem,1.));
	// Cloth is darker down in the folds and catches light along its edges.
	c*=mix(.72,1.12,smoothstep(-.022,.022,FRONT_FACING?fold1:-fold1));
	float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	ALBEDO=c+tint.rgb*edge*.35;
	ROUGHNESS=.58;
	SPECULAR=.38;
	BACKLIGHT=tint.rgb*.12;
}
