shader_type spatial;
render_mode cull_disabled;
// COLOR.a separates bark (0) from leaves (1). Leaf normals point out from the crown.
uniform sampler2D leaves : source_color,filter_linear_mipmap,repeat_disable;
varying vec3 crown;
void vertex(){
	vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float sway=smoothstep(.2,1.,VERTEX.y)*.011;
	VERTEX.x+=sin(TIME*1.15+world.x*.21+world.z*.13)*sway;
	VERTEX.z+=cos(TIME*.93+world.z*.24)*sway;
	VERTEX+=COLOR.a*sin(TIME*2.7+world.yzx*1.9)*.0022;
	crown=MODELVIEW_NORMAL_MATRIX*NORMAL;
}
void fragment(){
	NORMAL=normalize(crown);
	ROUGHNESS=.86;
	SPECULAR=.22;
	if(COLOR.a>.5){
		vec4 t=texture(leaves,UV);
		vec2 px=fwidth(UV)*vec2(1024.,512.);
		// Smaller mips lose coverage, so far leaves are widened to keep crowns full.
		float lod=clamp(log2(max(px.x,px.y)),0.,6.);
		if(t.a*(1.+lod*.2)<.45)discard;
		// Clusters seen edge-on would show as spikes.
		vec3 flat_normal=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
		if(abs(dot(flat_normal,normalize(VERTEX)))<.24)discard;
		ALBEDO=mix(vec3(dot(COLOR.rgb,vec3(.3,.59,.11))),COLOR.rgb,.86)*(.12+t.rgb*1.5);
		EMISSION=ALBEDO*.1;
	}else{
		ALBEDO=COLOR.rgb*(.8+.2*sin(UV.x*40.+sin(UV.y*55.)*1.6));
	}
}
