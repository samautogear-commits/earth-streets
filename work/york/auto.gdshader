shader_type spatial;
render_mode cull_disabled;
#include "res://relief.gdshaderinc"
// COLOR.a = 1 marks painted panels. UV = metallic, roughness. UV2.x = lamp kind.
uniform vec3 paint : source_color = vec3(.5,.1,.1);
uniform bool batch=false;
global uniform float night;
global uniform float rain_wet;
varying vec3 coat;
varying vec3 p;
void vertex(){
	coat=batch?INSTANCE_CUSTOM.rgb:paint;
	p=VERTEX;
}
void fragment(){
	float body=step(.5,COLOR.a);
	vec3 c=mix(COLOR.rgb,coat*COLOR.rgb,body);
	METALLIC=UV.x;
	ROUGHNESS=UV.y;
	SPECULAR=.5;
	if(!FRONT_FACING){
		c=vec3(.012,.0125,.014);
		METALLIC=0.;
		ROUGHNESS=.95;
		SPECULAR=.1;
	}else if(body>.5){
		// Car paint: coloured base with fine metal flake under a glossy clear coat, dusty near the road.
		float close=1.-smoothstep(3.,11.,length(VERTEX));
		float flake=rnd(floor(p.xy*420.)+floor(p.z*420.)*7.);
		float dust=smoothstep(.62,.18,p.y)*(.35+.65*soft(p.zy*vec2(3.,7.)))*(1.-rain_wet*.8);
		c*=.97+flake*.06*close;
		c=mix(c,vec3(.15,.135,.115),dust*.42);
		METALLIC=mix(.22,0.,dust);
		ROUGHNESS=mix(.42,.8,dust);
		CLEARCOAT=1.-dust*.85;
		CLEARCOAT_ROUGHNESS=mix(.03,.35,dust);
	}
	ALBEDO=c;
	int kind=int(UV2.x+.5);
	if(kind==1)EMISSION=vec3(1.,.95,.84)*(.12+night*5.);
	if(kind==2)EMISSION=vec3(1.,.04,.02)*(.06+night*2.2);
	if(kind==3)EMISSION=vec3(.25,.55,.75)*(.25+night*.4);
}
