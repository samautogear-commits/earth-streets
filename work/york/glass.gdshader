shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled;
// The window of a red dot sight: clear, with a dot that always lies on the line of fire.
uniform int mark=0; // 0 dot, 1 ring with dot, 2 triangle, 3 cross in a circle
varying vec3 ahead;
void vertex(){ ahead=normalize(MODELVIEW_NORMAL_MATRIX*vec3(0.,0.,-1.)); }
void fragment(){
	float off=length(normalize(VERTEX)-normalize(ahead));
	vec2 q=(normalize(VERTEX)-normalize(ahead)).xy;
	float dot1=smoothstep(.0032,.0020,off);
	float ring=0.;
	float halo=exp(-off*260.)*.35;
	if(mark==1){
		dot1=smoothstep(.0020,.0010,off);
		ring=smoothstep(.0013,.0004,abs(off-.021))*.9;
		ring=max(ring,smoothstep(.0011,.0003,min(abs(q.x),abs(q.y)))*step(.020,off)*step(off,.0265)*.9);
	}else if(mark==2){
		float t=max(q.y,abs(q.x)*1.6-q.y-.0095);
		dot1=smoothstep(.0,-.0012,t)*smoothstep(-.0050,-.0036,t);halo*=.4;
	}else if(mark==3){
		dot1=smoothstep(.0009,.0003,min(abs(q.x),abs(q.y)))*step(off,.019)*step(.003,off);
		ring=smoothstep(.0010,.0003,abs(off-.012));halo*=.2;
	}
	vec2 e=abs(UV-.5);
	ALBEDO=mix(vec3(.55,.75,.95),vec3(5.,.18,.10),clamp(dot1+halo+ring,0.,1.));
	ALPHA=clamp(.035+dot1+halo+ring,0.,1.);
	FOG=vec4(0.);
}
