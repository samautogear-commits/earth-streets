shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled;
// The window of a red dot sight: clear, with a dot that always lies on the line of fire.
varying vec3 ahead;
void vertex(){ ahead=normalize(MODELVIEW_NORMAL_MATRIX*vec3(0.,0.,-1.)); }
void fragment(){
	float off=length(normalize(VERTEX)-normalize(ahead));
	float dot1=smoothstep(.0032,.0020,off);
	float ring=smoothstep(.0012,.0,abs(off-.021))*.55;
	float halo=exp(-off*260.)*.35;
	vec2 e=abs(UV-.5);
	ALBEDO=mix(vec3(.55,.75,.95),vec3(5.,.18,.10),clamp(dot1+halo+ring,0.,1.));
	ALPHA=clamp(.035+dot1+halo+ring,0.,1.);
	FOG=vec4(0.);
}
