shader_type spatial;
render_mode blend_mix,depth_draw_never,cull_disabled,shadows_disabled;
// A pool that spreads under a still body. INSTANCE_CUSTOM: birth (two parts), seconds to grow, seed.
uniform float clock=0.;
global uniform float rain_wet;
varying flat vec3 tag;
#include "res://relief.gdshaderinc"
void vertex(){
	float age=clock-(INSTANCE_CUSTOM.x*8.+INSTANCE_CUSTOM.y);
	tag=vec3(age,INSTANCE_CUSTOM.z,INSTANCE_CUSTOM.w);
	vec4 v=MODELVIEW_MATRIX*vec4(VERTEX*(age<0.?0.:1.),1.);
	v.xyz-=normalize(v.xyz)*(.032+min(.0027*length(v.xyz),.33));
	POSITION=PROJECTION_MATRIX*v;
}
float rim(vec2 p,float seed){
	// How far inside the edge: the outline follows the unevenness of the ground.
	float r=length(p);
	vec2 q=p*2.1+seed*7.3;
	float wild=(soft(q)-.5)*.62+(soft(q*2.7+3.)-.5)*.30+(soft(q*7.+9.)-.5)*.10;
	float g=1.-exp(-max(tag.x,0.)/tag.y*3.2);
	return .60*g*(1.+wild*.85)-r-smoothstep(.80,1.,r)*.5;
}
void fragment(){
	vec2 p=UV*2.-1.;
	float d=rim(p,tag.z);
	const float e=.012;
	vec2 grad=vec2(rim(p+vec2(e,0.),tag.z)-d,rim(p+vec2(0.,e),tag.z)-d)/e;
	float w=max(fwidth(d),.004);
	float cover=smoothstep(-w,w,d);
	if(cover<.01)discard;
	float age=tag.x;
	float dry=smoothstep(35.,150.,age)*(1.-rain_wet);
	float wash=clamp((age-tag.y)*rain_wet*.008,0.,1.);
	float depth=smoothstep(0.,.17,d);
	// The bulging edge catches the light, the middle lies flat like a mirror.
	float bulge=(1.-smoothstep(0.,.05,d));
	vec3 thin=mix(vec3(.026,.0022,.0017),vec3(.020,.0040,.0028),dry);
	vec3 deep=mix(vec3(.017,.0005,.0005),vec3(.011,.0014,.0011),dry);
	ALBEDO=mix(thin,deep,depth);
	ALPHA=cover*mix(.955,.99,depth)*(1.-wash*.9);
	ROUGHNESS=mix(.05,.34+.2*(soft(p*9.+tag.z)-.5),dry)+.34*(1.-smoothstep(0.,.035,d));
	// Kept low: at a flat angle the full mirror would turn blood into grey-purple sky.
	SPECULAR=mix(.24,.18,dry);
	vec2 s=-grad*bulge*.55;
	NORMAL_MAP=vec3(clamp(.5-vec2(-s.x,-s.y)*.5,0.,1.),1.);
	NORMAL_MAP_DEPTH=1.;
}
