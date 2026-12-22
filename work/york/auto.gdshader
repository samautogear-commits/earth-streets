shader_type spatial;
render_mode cull_disabled;
// COLOR.a = 1 marks painted panels. UV = metallic, roughness. UV2.x = lamp kind.
uniform vec3 paint : source_color = vec3(.5,.1,.1);
uniform bool batch=false;
global uniform float night;
varying vec3 coat;
void vertex(){
	coat=batch?INSTANCE_CUSTOM.rgb:paint;
}
void fragment(){
	vec3 c=mix(COLOR.rgb,coat*COLOR.rgb,step(.5,COLOR.a));
	METALLIC=UV.x;
	ROUGHNESS=UV.y;
	SPECULAR=.5;
	if(!FRONT_FACING){
		c=vec3(.035,.036,.04);
		METALLIC=0.;
		ROUGHNESS=.95;
	}
	ALBEDO=c;
	int kind=int(UV2.x+.5);
	if(kind==1)EMISSION=vec3(1.,.95,.84)*(.12+night*2.6);
	if(kind==2)EMISSION=vec3(1.,.05,.03)*(.10+night*1.3);
	if(kind==3)EMISSION=vec3(.25,.55,.75)*(.25+night*.4);
}
