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
	vec3 hue=pow(COLOR.rgb,vec3(1.45))*1.12;
	if(COLOR.a>.5){
		vec4 t=texture(leaves,UV);
		vec2 px=fwidth(UV)*vec2(1024.,512.);
		// Smaller mips lose coverage, so far leaves are widened to keep crowns full.
		float lod=clamp(log2(max(px.x,px.y)),0.,6.);
		if(t.a*(1.+lod*.2)<.45)discard;
		// Clusters seen edge-on would show as spikes.
		vec3 flat_normal=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
		if(abs(dot(flat_normal,normalize(VERTEX)))<.24)discard;
		ALBEDO=mix(vec3(dot(hue,vec3(.3,.59,.11))),hue,.88)*(.08+t.rgb*.9);
		ALBEDO=mix(ALBEDO*mix(1.,.8,rain_wet),vec3(.76,.81,.88)*(.4+t.rgb*.6),snow_cover*smoothstep(-.1,.55,lit_top)*.8);
		// Sunlight glowing through thin leaves.
		BACKLIGHT=ALBEDO*vec3(.13,.18,.05);
	}else{
		ALBEDO=COLOR.rgb*COLOR.rgb*1.3*(.8+.2*sin(UV.x*40.+sin(UV.y*55.)*1.6));
	}
}
