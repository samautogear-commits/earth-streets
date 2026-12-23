shader_type spatial;
render_mode depth_draw_never,cull_disabled,shadows_disabled;
// Bullet holes, scorch marks and tyre marks. INSTANCE_CUSTOM.x: 0 hole, 1 scorch, 2 rubber; y seed; z strength.
#include "res://relief.gdshaderinc"
varying flat vec4 tag;
void vertex(){ tag=INSTANCE_CUSTOM; }
void fragment(){
	vec2 u=UV*2.-1.;
	float d=length(u);
	float a=atan(u.y,u.x);
	int kind=int(tag.x+.5);
	if(kind==0){
		float rag=.16*soft(vec2(a*3.+tag.y*9.,tag.y*31.))+.07*soft(vec2(a*9.,tag.y*7.));
		float hole=smoothstep(.27+rag*.5,.20+rag*.5,d);
		float chip=smoothstep(.62+rag*1.6,.45+rag*1.4,d);
		ALBEDO=mix(vec3(.50,.47,.43),vec3(.012),hole);
		NORMAL=normalize(NORMAL+vec3(u.x,-u.y,0.)*(1.-hole)*1.1);
		ALPHA=max(hole,chip*.75)*tag.z;
		ROUGHNESS=.95;
	}else if(kind==1){
		float n=soft(u*3.+tag.y*20.)*.6+soft(u*9.+tag.y*7.)*.4;
		ALPHA=smoothstep(1.,.15,d+(.5-n)*.7)*.88*tag.z;
		ALBEDO=mix(vec3(.010,.009,.008),vec3(.07,.06,.05),smoothstep(.3,.9,d));
		ROUGHNESS=.98;
	}else{
		float side1=smoothstep(1.,.72,abs(u.x));
		float tread=.72+.28*smoothstep(.2,.5,abs(fract(u.x*2.5)-.5)*2.);
		ALPHA=side1*tread*.62*tag.z;
		ALBEDO=vec3(.012);
		ROUGHNESS=.75;
	}
	SPECULAR=.2;
}
