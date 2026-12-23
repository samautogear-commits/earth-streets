shader_type spatial;
// Leaf edges are smoothed together with the rest of the picture.
render_mode cull_disabled,alpha_to_coverage;
// COLOR.a separates bark (0) from leaves (1). Leaf normals point out from the crown.
uniform sampler2D leaves : source_color,filter_linear_mipmap,repeat_disable;
// Trees outside this distance range collapse to nothing, so near and far models never overlap.
uniform sampler2D bark : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D bark_relief : hint_default_black,filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec2 span=vec2(0.,99999.);
uniform float still=1.;
global uniform vec3 eye;
global uniform float rain_wet;
global uniform float snow_cover;
varying float lit_top;
varying vec3 crown;
#include "res://relief.gdshaderinc"
void vertex(){
	vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float sway=smoothstep(.2,1.,VERTEX.y)*.011*still;
	VERTEX.x+=sin(TIME*1.15+world.x*.21+world.z*.13)*sway;
	VERTEX.z+=cos(TIME*.93+world.z*.24)*sway;
	VERTEX+=COLOR.a*sin(TIME*2.7+world.yzx*1.9)*.0022;
	float away=distance(MODEL_MATRIX[3].xyz,eye);
	if(away<span.x||away>=span.y)VERTEX=vec3(0.);
	crown=MODELVIEW_NORMAL_MATRIX*NORMAL;
	lit_top=NORMAL.y;
}
void fragment(){
	NORMAL=normalize(crown+vec3(0.,0.,.00001));
	ROUGHNESS=.86;
	SPECULAR=.08;
	vec3 hue=pow(COLOR.rgb,vec3(1.55))*vec3(.96,1.0,.80);
	if(COLOR.a>.5){
		vec4 t=texture(leaves,UV);
		vec2 px=fwidth(UV)*vec2(2048.,1024.);
		float lod=clamp(log2(max(px.x,px.y)),0.,7.);
		ALPHA=t.a*(1.+max(lod-3.,0.)*.10);
		ALPHA_SCISSOR_THRESHOLD=.5;
		ALPHA_ANTIALIASING_EDGE=.3;
		ALPHA_TEXTURE_COORDINATE=UV*vec2(2048.,1024.);
		// Clusters seen edge-on would show as spikes.
		vec3 flat_normal=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
		if(abs(dot(flat_normal,normalize(VERTEX)))<.24)discard;
		ALBEDO=mix(vec3(dot(hue,vec3(.3,.59,.11))),hue*vec3(.92,1.04,.86),.86)*(.05+t.rgb*1.02);
		ROUGHNESS=mix(.80,.45,rain_wet);
		SPECULAR=mix(.06,.25,rain_wet);
		// Leaves deep in the crown and on its underside get less sky.
		AO=clamp(.74+lit_top*.36,.42,1.);
		AO_LIGHT_AFFECT=.25;
		ALBEDO=mix(ALBEDO*mix(1.,.8,rain_wet),vec3(.76,.81,.88)*(.4+t.rgb*.6),snow_cover*smoothstep(-.1,.55,lit_top)*.8);
		// Sunlight glowing through thin leaves.
		BACKLIGHT=ALBEDO*vec3(.70,.95,.26);
	}else{
		ALPHA=1.;
		ALPHA_SCISSOR_THRESHOLD=.5;
		ALPHA_ANTIALIASING_EDGE=.3;
		ALPHA_TEXTURE_COORDINATE=vec2(0.);
		// Scanned bark, tinted by the kind of tree, with a little moss left in.
		vec2 q=vec2(UV.x*2.,UV.y*1.3);
		vec4 r=texture(bark_relief,q);
		vec3 skin=texture(bark,q).rgb;
		skin=mix(vec3(dot(skin,vec3(.3,.59,.11))),skin,.45);
		ALBEDO=skin*mix(vec3(.5),COLOR.rgb,.75)*vec3(.92,.86,.80)*mix(.35,1.05,smoothstep(.1,.7,r.a))*mix(1.,.62,rain_wet);
		vec3 t;vec3 b;
		across(VERTEX,q,NORMAL,t,b);
		vec2 s=slope(r);
		NORMAL=normalize(NORMAL+(t*s.x+b*s.y)*1.3);
		AO=.4+.6*smoothstep(.05,.6,r.a);
		AO_LIGHT_AFFECT=.35;
		ROUGHNESS=mix(.94,.6,rain_wet);
	}
}
