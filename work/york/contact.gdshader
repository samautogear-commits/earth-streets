shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,shadows_disabled,cull_disabled;
// The soft dark patch under a car, where hardly any sky light reaches.
void vertex(){VERTEX.y+=.004;}
void fragment(){
	vec2 q=abs(UV-.5)*2.;
	float x=1.-smoothstep(.52,1.,q.x);
	float z=1.-smoothstep(.72,1.,q.y);
	ALBEDO=vec3(0.);
	ALPHA=x*z*.80;
}
