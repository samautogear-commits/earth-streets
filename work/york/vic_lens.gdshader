shader_type spatial;
render_mode cull_back,depth_draw_never;
// Clear and red plastic lamp covers. COLOR tints them.
uniform float brake=0.;
global uniform float night;
varying vec3 p;
void vertex(){ p=VERTEX; }
void fragment(){
	float f=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),4.);
	bool red=COLOR.g<.5;
	ALBEDO=red?vec3(.150,.002,.003):vec3(.55,.57,.58);
	ALPHA=red?mix(.70,.95,f):mix(.055,.75,f);
	// Moulded flutes on the outer corner of the headlamp
	if(!red&&abs(p.x)>.84)NORMAL=normalize(NORMAL+vec3(sin((p.z+p.x)*420.)*.22,0.,0.));
	ROUGHNESS=.03;
	SPECULAR=.7;
	if(red)EMISSION=vec3(1.,.02,.01)*(night*.25+brake*1.3);
}
