shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,blend_premul_alpha,shadows_disabled;
// Smoke, fire, dust, sparks and flashes on cards. INSTANCE_CUSTOM = kind, age 0..1, seed, heat.
#include "res://relief.gdshaderinc"
global uniform float night;
varying vec4 tag;
varying vec3 tint;
void vertex(){
	tag=INSTANCE_CUSTOM;
	tint=COLOR.rgb;
	if(tag.x<2.5||tag.x>3.5){
		// Smoke and fire always face the camera and turn slowly.
		float a=tag.z*6.28+tag.y*(tag.z-.5)*1.6;
		float s=length(MODEL_MATRIX[0].xyz);
		mat2 r=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
		vec2 q=r*VERTEX.xy*s;
		VERTEX=(inverse(MODEL_MATRIX)*vec4(MODEL_MATRIX[3].xyz+INV_VIEW_MATRIX[0].xyz*q.x+INV_VIEW_MATRIX[1].xyz*q.y,1.)).xyz;
	}
}
void fragment(){
	vec2 u=UV*2.-1.;
	float d=length(u);
	int kind=int(tag.x+.5);
	float age=tag.y;
	vec2 at=u*1.5+tag.z*41.;
	float n=soft(at*1.4+vec2(0.,age*.8))*.6+soft(at*3.4-age)*.28+soft(at*8.)*.12;
	float edge=smoothstep(1.,.25,d+(.5-n)*1.1);
	float light=mix(1.,.16,night);
	vec3 c=vec3(0.);
	float a=0.;
	if(kind==0||kind==4){
		// Smoke (0) and dust (4): lit from above, thinner as it ages.
		a=edge*smoothstep(1.,.35,age)*smoothstep(0.,.06,age)*(kind==0?.82:.62);
		float shade=.55+.6*clamp(-u.y*.5+.5+(n-.5)*.9,0.,1.);
		c=tint*shade*light;
		// The young smoke of a blast glows from inside.
		c+=vec3(2.6,.75,.12)*tag.w*smoothstep(.45,.75,n)*smoothstep(.45,.0,age);
	}else if(kind==1){
		// Fire
		float core=clamp(edge*(1.35-age)*(.45+n),0.,1.);
		vec3 hot=mix(vec3(1.5,.16,.01),mix(vec3(4.,1.25,.14),vec3(7.,4.6,1.8),smoothstep(.55,.95,core)),smoothstep(.2,.55,core));
		a=core*.55*smoothstep(1.,.7,age);
		c=hot*core*smoothstep(1.,.6,age);
	}else if(kind==2){
		// Flash
		float f=pow(max(0.,1.-d),2.)*(1.-age);
		c=tint*f*14.;
		a=0.;
	}else if(kind==3){
		// Spark: a thin hot streak
		float f=smoothstep(1.,.2,abs(u.x))*smoothstep(1.,.0,abs(u.y));
		c=mix(vec3(6.,1.6,.2),vec3(9.,6.,3.),1.-age)*f*(1.-age*.7);
		a=0.;
	}
	if(kind<3||kind==4){
		// Soft where it meets the ground: fade close to the camera.
		float near=smoothstep(.4,1.6,-VERTEX.z);
		a*=near; c*=mix(1.,near,step(.5,float(kind!=2)));
	}
	ALBEDO=kind==0||kind==4?c*a:c;
	ALPHA=a;
	FOG=vec4(0.);
}
