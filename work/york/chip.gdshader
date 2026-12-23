shader_type spatial;
// Flying bits: rubble, metal, glass and empty cartridges. INSTANCE_CUSTOM.x metallic, y roughness, z glow.
varying flat vec4 tag;
void vertex(){ tag=INSTANCE_CUSTOM; }
void fragment(){
	ALBEDO=COLOR.rgb;
	METALLIC=tag.x;
	ROUGHNESS=tag.y;
	EMISSION=vec3(2.6,.6,.08)*tag.z;
}
