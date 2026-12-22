shader_type canvas_item;
render_mode unshaded;
// What a real camera adds: crisp detail, darker corners, a trace of grain.
uniform sampler2D view : hint_screen_texture,filter_linear,repeat_disable;
uniform float sharp=.32;
uniform float corner=.24;
uniform float grain=.012;
float r(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
void fragment(){
	vec2 px=SCREEN_PIXEL_SIZE;
	vec3 c=textureLod(view,SCREEN_UV,0.).rgb;
	vec3 n=textureLod(view,SCREEN_UV+vec2(0.,-px.y),0.).rgb;
	vec3 s=textureLod(view,SCREEN_UV+vec2(0.,px.y),0.).rgb;
	vec3 e=textureLod(view,SCREEN_UV+vec2(px.x,0.),0.).rgb;
	vec3 w=textureLod(view,SCREEN_UV+vec2(-px.x,0.),0.).rgb;
	vec3 lo=min(c,min(min(n,s),min(e,w)));
	vec3 hi=max(c,max(max(n,s),max(e,w)));
	// Sharpens soft detail most and leaves hard edges alone.
	vec3 room=clamp(min(lo,1.-hi)/max(hi,vec3(.001)),0.,1.);
	vec3 k=-sqrt(room)*.2*sharp;
	c=clamp((c+(n+s+e+w)*k)/(1.+4.*k),0.,1.);
	vec2 d=SCREEN_UV-.5;
	c*=1.-corner*smoothstep(.10,.62,dot(d,d)*1.25);
	c+=(r(SCREEN_UV/px*.37+fract(TIME)*61.)-.5)*grain*(1.-.6*dot(c,vec3(.33)));
	COLOR=vec4(c,1.);
}
