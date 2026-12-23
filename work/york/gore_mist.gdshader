shader_type spatial;
render_mode skip_vertex_transform,blend_mix,depth_draw_never,cull_disabled,shadows_disabled;
// A short-lived red haze at the moment of impact.
uniform float clock=0.;
varying flat vec2 tag;
#include "res://relief.gdshaderinc"
void vertex(){
	vec3 a=MODEL_MATRIX[0].xyz;
	float t=clock-a.y;
	float k=clamp(t/a.z,0.,1.);
	vec3 v0=INSTANCE_CUSTOM.xyz;
	// Air stops the haze almost at once.
	vec3 p=MODEL_MATRIX[3].xyz+v0*.30*(1.-exp(-t/.30))-vec3(0.,.35*t*t,0.);
	float s=(t<0.||k>=1.)?0.:a.x*(.35+.65*sqrt(k));
	vec4 q=VIEW_MATRIX*vec4(p,1.);
	q.xy+=VERTEX.xy*s;
	tag=vec2(k,INSTANCE_CUSTOM.w);
	NORMAL=normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz+vec3(0.,0.,.4));
	VERTEX=q.xyz;
	POSITION=PROJECTION_MATRIX*q;
}
void fragment(){
	vec2 p=UV*2.-1.;
	float n=soft(p*2.2+tag.y*9.)*.6+soft(p*6.+tag.y*5.)*.4;
	float a=(1.-smoothstep(.15,1.,length(p)+(n-.5)*.7))*smoothstep(.18,.75,n);
	// Fine grains rather than smoke.
	a*=.55+.9*step(.62,soft(p*34.+tag.y*3.));
	ALBEDO=vec3(.10,.0042,.0036);
	ROUGHNESS=1.;
	SPECULAR=0.;
	ALPHA=clamp(a*.42*(1.-tag.x)*(1.-tag.x),0.,1.);
}
