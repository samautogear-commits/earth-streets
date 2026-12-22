shader_type spatial;
render_mode cull_disabled;
uniform sampler2D foliage : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 world;
varying vec3 norms;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	norms=NORMAL;
}
void fragment(){
	vec3 weights=abs(norms);
	weights*=weights;
	vec3 sample1=texture(foliage,world.yz*.66).rgb*weights.x+texture(foliage,world.xz*.66).rgb*weights.y+texture(foliage,world.xy*.66).rgb*weights.z;
	float n=clamp(sample1.g*2.83,.25,1.34);
	vec3 bark=COLOR.rgb*(.51+n*.48);
	vec3 leaf=COLOR.rgb*(.65+n*.71)*(.69+.31*norms.y);
	ALBEDO=COLOR.g>COLOR.r?leaf:bark;
	EMISSION=ALBEDO*.12;
	ROUGHNESS=.89;
}
