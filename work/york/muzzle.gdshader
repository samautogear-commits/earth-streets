shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,shadows_disabled;
// Muzzle flash: a hot core and ragged tongues of burning gas.
void fragment(){
	vec2 u=UV*2.-1.;
	float d=length(u);
	float a=atan(u.y,u.x);
	float star=.34+.30*pow(abs(cos(a*2.5)),5.)+.12*sin(a*7.+1.3)+.08*sin(a*13.);
	float f=smoothstep(star,star*.15,d);
	float core=smoothstep(.22,.0,d);
	ALBEDO=vec3(5.5,2.1,.55)*f*f+vec3(9.,7.5,5.)*core;
	ALPHA=clamp(f+core,0.,1.);
	FOG=vec4(0.);
}
