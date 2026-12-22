shader_type spatial;
render_mode cull_disabled;
// Street furniture and house details. UV = metallic, roughness. UV2.x = lamp kind.
// INSTANCE_CUSTOM.xy = signal phase and group (see streets.gd signal_state).
global uniform float night;
global uniform float signal_clock;
varying vec3 facing;
varying flat vec4 tag;
void vertex(){
	facing=MODELVIEW_NORMAL_MATRIX*NORMAL;
	tag=INSTANCE_CUSTOM;
}
void fragment(){
	NORMAL=normalize(facing);
	ALBEDO=COLOR.rgb;
	METALLIC=UV.x;
	ROUGHNESS=UV.y;
	int kind=int(UV2.x+.5);
	if(kind>0&&kind<4){
		float t=mod(signal_clock+tag.x+tag.y*15.,30.);
		int state=t<11.5?3:(t<14.?2:1);
		if(state==kind)EMISSION=COLOR.rgb*3.4;
		else ALBEDO=COLOR.rgb*.12;
	}
	if(kind==4)EMISSION=vec3(1.,.78,.47)*(.05+night*4.);
	if(kind==5)EMISSION=vec3(1.,.72,.40)*night*.4;
}
