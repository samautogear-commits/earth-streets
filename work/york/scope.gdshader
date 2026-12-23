shader_type canvas_item;
// Looking through a telescopic sight: clear glass, a dark tube round it and a fine reticle.
uniform float ratio=1.78;
uniform float kick=0.;
void fragment(){
	vec2 u=(UV-.5)*vec2(ratio,1.)*2.;
	float d=length(u+vec2(0.,kick*2.));
	float px=2./(1./SCREEN_PIXEL_SIZE.y);
	float R=.90;
	float tube=smoothstep(R-.012,R+.004,d);
	float shade=smoothstep(R-.34,R,d)*.80;
	float a=max(tube,shade*shade);
	vec3 c=vec3(0.);
	// A thin bright rim where the light catches the ring
	float rim=smoothstep(.010,.0,abs(d-R-.012));
	c+=vec3(.045,.05,.055)*rim;
	if(d<R){
		float thick=smoothstep(.36,.37,max(abs(u.x),abs(u.y)))*(1.-step(u.y,-.36)*step(abs(u.x),.2));
		float w=mix(1.1*px,5.5*px,thick);
		float line=max(smoothstep(w,w*.4,abs(u.x))*step(-.36,u.y),smoothstep(w,w*.4,abs(u.y)));
		for(int i=1;i<7;i++){
			float s=float(i)*.055;
			float half1=mod(float(i),2.)<.5?.020:.011;
			line=max(line,step(abs(abs(u.x)-s),px*.7)*step(abs(u.y),half1));
			line=max(line,step(abs(u.y-s),px*.7)*step(abs(u.x),half1));
		}
		// Gap in the middle with a lit point
		line*=smoothstep(.010,.014,length(u));
		a=max(a,line*.94);
		float dot1=smoothstep(3.2*px,1.6*px,length(u));
		c=mix(c,vec3(1.,.10,.06),dot1);
		a=max(a,dot1);
	}
	COLOR=vec4(c,a);
}
