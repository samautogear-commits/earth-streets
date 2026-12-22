shader_type spatial;
render_mode cull_disabled;
#include "res://relief.gdshaderinc"
uniform sampler2D brick : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D relief : hint_default_black,filter_linear_mipmap_anisotropic,repeat_enable;
global uniform float rain_wet;
varying vec3 facing;
varying vec3 at;
void vertex(){facing=MODELVIEW_NORMAL_MATRIX*NORMAL;at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec3 N=normalize(facing);
	vec2 uv=UV*1.6;
	vec3 t;vec3 b;
	across(VERTEX,uv,N,t,b);
	vec4 r=texture(relief,uv);
	vec2 s=slope(r);
	NORMAL=normalize(N+(t*s.x+b*s.y)*.9);
	// Bricks from different batches, soot under the sills and streaks where rain runs down.
	vec2 m=vec2(at.x+at.z,at.y);
	float age=soft(m*vec2(.10,.07))*.55+soft(m*vec2(.55,.16)+7.)*.45;
	float streak=soft(m*vec2(2.3,.11)+3.);
	vec3 c=texture(brick,uv).rgb*COLOR.rgb;
	c=mix(vec3(dot(c,vec3(.3,.59,.11))),c,.80);
	c*=mix(.80,1.14,age)*mix(.90,1.03,streak);
	c*=mix(1.,.74,rain_wet);
	ALBEDO=c*1.02;
	AO=mix(1.,.55+.45*smoothstep(.15,.6,r.a),.8);
	AO_LIGHT_AFFECT=.35;
	ROUGHNESS=mix(r.b,r.b*.7,rain_wet);
	SPECULAR=.28;
}
