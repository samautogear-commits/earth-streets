shader_type spatial;
render_mode cull_disabled;
uniform sampler2D art : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
global uniform float night;
varying float kind;
void vertex(){ kind=UV2.x; }
void fragment(){
	vec4 t=texture(art,UV);
	ALPHA=t.a;
	ALBEDO=t.rgb;
	ROUGHNESS=kind>.5?.12:.22;
	METALLIC=kind>.5?0.:.35;
	if(!FRONT_FACING)NORMAL=-NORMAL;
	if(kind>1.5)EMISSION=t.rgb*(.55+night*.35);
	else if(kind>.5)EMISSION=t.rgb*(.05+night*.55);
}
