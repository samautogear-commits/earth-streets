shader_type spatial;
render_mode cull_disabled;
#include "res://relief.gdshaderinc"
uniform sampler2D brick : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D relief : hint_default_black,filter_linear_mipmap_anisotropic,repeat_enable;
global uniform float rain_wet;
varying vec3 facing;
varying vec3 at;
varying float foot;
void vertex(){facing=MODELVIEW_NORMAL_MATRIX*NORMAL;at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;foot=99.;}
#include "res://cuts.gdshaderinc"
void fragment(){
 if(excavated(at-normalize((INV_VIEW_MATRIX*vec4(facing,0.)).xyz)*.5)) discard;
	vec3 N=normalize(facing+vec3(0.,0.,.00001));
	vec2 uv=UV*1.92;
	vec3 t;vec3 b;
	across(VERTEX,uv,N,t,b);
	vec4 r=texture(relief,uv);
	vec2 s=slope(r);
	NORMAL=normalize(N+(t*s.x+b*s.y)*1.25);
	// Bricks from different batches, soot under the sills and streaks where rain runs down.
	vec2 m=vec2(at.x+at.z,at.y);
	float age=soft(m*vec2(.10,.07))*.55+soft(m*vec2(.55,.16)+7.)*.45;
	float streak=soft(m*vec2(2.3,.11)+3.);
	vec3 c=texture(brick,uv).rgb*COLOR.rgb;
	c=mix(vec3(dot(c,vec3(.3,.59,.11))),c,.72);
	c*=mix(.70,1.18,age)*mix(.84,1.05,streak);
	// Damp and splashed dirt near the ground, paler lime bloom in patches.
	float bloom=smoothstep(.70,.92,soft(m*vec2(.23,.31)+19.))*.07;
	c=mix(c,vec3(.52,.47,.43),bloom);
	// Single bricks from another batch, burnt dark or replaced pale.
	vec2 one=vec2(floor(uv.x*4.+.5*mod(floor(uv.y*12.),2.)),floor(uv.y*12.));
	float odd=rnd(one+3.);
	c*=mix(1.,step(odd,.07)*-.42+1.+step(.955,odd)*.30,1.-smoothstep(25.,60.,length(VERTEX)));
	c=aged(c,m,foot,.62);
	c*=mix(1.,.74,rain_wet);
	ALBEDO=c*1.02;
	AO=mix(1.,.55+.45*smoothstep(.15,.6,r.a),.8);
	AO_LIGHT_AFFECT=.35;
	ROUGHNESS=mix(r.b,r.b*.7,rain_wet);
	SPECULAR=.28;
}
