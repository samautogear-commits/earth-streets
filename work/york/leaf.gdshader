shader_type spatial;
render_mode cull_disabled;
// COLOR.a separates bark (0) from leaves (1). Leaf normals point out from the crown.
uniform sampler2D leaves : source_color,filter_linear_mipmap,repeat_disable;
// Trees outside this distance range collapse to nothing, so near and far models never overlap.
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
	NORMAL=normalize(crown);
	ROUGHNESS=.86;
	SPECULAR=.08;
	vec3 hue=pow(COLOR.rgb,vec3(1.55))*vec3(.96,1.0,.80);
	if(COLOR.a>.5){
		vec4 t=texture(leaves,UV);
		vec2 px=fwidth(UV)*vec2(1024.,512.);
		// Smaller mips lose coverage, so far leaves are widened to keep crowns full.
		float lod=clamp(log2(max(px.x,px.y)),0.,6.);
		if(t.a*(1.+lod*.2)<.45)discard;
		// Clusters seen edge-on would show as spikes.
		vec3 flat_normal=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
		if(abs(dot(flat_normal,normalize(VERTEX)))<.24)discard;
		ALBEDO=mix(vec3(dot(hue,vec3(.3,.59,.11))),hue,.80)*(.06+t.rgb*.84);
		ROUGHNESS=mix(.80,.45,rain_wet);
		SPECULAR=mix(.06,.25,rain_wet);
		// Leaves deep in the crown and on its underside get less sky.
		AO=clamp(.62+lit_top*.42,.25,1.);
		AO_LIGHT_AFFECT=.25;
		ALBEDO=mix(ALBEDO*mix(1.,.8,rain_wet),vec3(.76,.81,.88)*(.4+t.rgb*.6),snow_cover*smoothstep(-.1,.55,lit_top)*.8);
		// Sunlight glowing through thin leaves.
		BACKLIGHT=ALBEDO*vec3(.62,.72,.18);
	}else{
		// Furrowed bark: long ridges, darker cracks, a little moss low down.
		vec2 q=vec2(UV.x*24.,UV.y*15.);
		float ridge=soft(q+soft(q*.5)*2.)*.6+soft(q*vec2(2.7,2.1)+5.)*.4;
		ALBEDO=COLOR.rgb*COLOR.rgb*vec3(.86,.80,.74)*mix(.34,1.10,smoothstep(.22,.74,ridge))*mix(1.,.65,rain_wet);
		NORMAL=normalize(NORMAL+vec3((ridge-.5)*.7,0.,0.));
		ROUGHNESS=.94;
	}
}
