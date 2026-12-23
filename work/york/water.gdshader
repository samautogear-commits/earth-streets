shader_type spatial;
render_mode blend_mix,depth_draw_opaque,cull_disabled,diffuse_burley,specular_schlick_ggx;
// Rivers, lakes and the sea. UV.x is how deep the water is here.
global uniform float rain_wet;
varying vec3 at;
varying float deep;
#include "res://relief.gdshaderinc"
vec2 ripple(vec2 p,float t){
	vec2 s=vec2(0.);
	vec2 d=vec2(.80,.60);
	float k=.21;
	float a=.055;
	for(int i=0;i<7;i++){
		s+=d*cos(dot(d,p)*k+t*sqrt(9.8*k)*.55)*a;
		d=mat2(vec2(-.42,.907),vec2(-.907,-.42))*d;
		k*=1.73;
		a*=.86;
	}
	return s;
}
void vertex(){
	at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	deep=UV.x;
	float t=TIME;
	VERTEX.y+=(sin(at.x*.11+t*.9)+sin(at.z*.13-t*.8+at.x*.05))*.035*smoothstep(.6,3.,deep);
}
void fragment(){
	if(deep<.004)discard;
	float t=TIME;
	float away=length(VERTEX);
	float calm=1./(1.+away*.010);
	vec2 slope=ripple(at.xz,t)*(.25+.75*calm)*smoothstep(.0,1.2,deep+.35);
	slope+=(vec2(soft(at.xz*1.9+t*.7),soft(at.xz*1.9-t*.6+9.))-.5)*.10*calm;
	slope+=(vec2(soft(at.xz*6.+t*2.),soft(at.xz*6.-t*2.+4.))-.5)*.16*calm*rain_wet;
	vec3 n=normalize(vec3(-slope.x,1.,-slope.y));
	bool below=!FRONT_FACING;
	NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz)*(below?-1.:1.);
	float face_on=max(dot(NORMAL,VIEW),.04);
	// The further light travels through the water, the less of the bed can be seen.
	float path=deep*(1.+.55/face_on);
	float clear=exp(-path*.34);
	vec3 body=mix(vec3(.030,.052,.038),vec3(.006,.022,.027),smoothstep(.5,4.5,deep));
	body*=.82+.36*soft(at.xz*.02);
	// Foam where it laps the bank, and on the steepest crests.
	float lap=.5+.5*sin(t*.9+soft(at.xz*.25)*9.);
	float edge=1.-smoothstep(.02,.26+.12*lap,deep);
	float froth=soft(at.xz*2.3+vec2(t*.22,-t*.17))*.6+soft(at.xz*7.-t*.4)*.4;
	float foam=edge*smoothstep(.40,.66,froth)*.85+smoothstep(.19,.26,length(slope))*.30*calm*smoothstep(1.,3.,deep);
	ALBEDO=mix(body,vec3(.80,.85,.86),clamp(foam,0.,.9));
	ALPHA=clamp(max(1.-clear,foam)+pow(clamp(1.-face_on,0.,1.),4.)*.75,.10,.985)*smoothstep(.0,.05,deep);
	if(below){ALBEDO=vec3(.05,.15,.16);ALPHA=.66;}
	ROUGHNESS=mix(.045+.10*(1.-calm),.6,clamp(foam,0.,1.));
	SPECULAR=.70;
}
