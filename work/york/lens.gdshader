shader_type canvas_item;
render_mode unshaded;
// What a real film camera adds: crisp detail, light shafts, a trace of blur at speed, darker corners, fine grain.
uniform sampler2D view : hint_screen_texture,filter_linear,repeat_disable;
uniform float sharp=.32;
uniform float corner=.24;
uniform float grain=.012;
// Sun on the screen, and how strong its shafts are (0 = behind the camera or hidden).
uniform vec2 sun_at=vec2(.5);
uniform vec3 shaft=vec3(0.);
// Camera movement since the last picture: sideways, up and down, and forward.
uniform vec3 swing=vec3(0.);
// Menus: the world falls out of focus behind the page.
uniform float soft=0.;
// 1 = the wide lens of a camera worn on the chest: curved edges, colour fringes, hard light and a plain, tired colour.
uniform float worn=1.;
float r(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
void fragment(){
	vec2 px=SCREEN_PIXEL_SIZE;
	if(soft>.01){
		vec3 sum=vec3(0.);
		float all=0.;
		float a0=r(SCREEN_UV/px*.37)*6.283;
		for(int i=0;i<40;i++){
			float t=(float(i)+.5)/40.;
			float an=a0+float(i)*2.39996;
			vec3 s=textureLod(view,clamp(SCREEN_UV+vec2(cos(an),sin(an))*sqrt(t)*17.*soft*px*(1./(px.y*1080.)),vec2(.001),vec2(.999)),0.).rgb;
			float w=.4+dot(s,s);
			sum+=s*w;
			all+=w;
		}
		COLOR=vec4(sum/all,1.);
	}else{
	// A wide lens squeezes the edges of the picture towards the middle.
	vec2 at=SCREEN_UV-.5;
	vec2 wide=vec2(px.y/px.x,1.);
	float far2=dot(at*wide,at*wide);
	const float BEND=.20;
	float bend=(1.+BEND*far2)/(1.+BEND*(wide.x*wide.x+1.)*.25);
	vec2 uv=mix(SCREEN_UV,.5+at*bend,worn);
	vec3 c=textureLod(view,uv,0.).rgb;
	vec3 n=textureLod(view,uv+vec2(0.,-px.y),0.).rgb;
	vec3 s=textureLod(view,uv+vec2(0.,px.y),0.).rgb;
	vec3 e=textureLod(view,uv+vec2(px.x,0.),0.).rgb;
	vec3 w=textureLod(view,uv+vec2(-px.x,0.),0.).rgb;
	// A lone dark speck, one or two pixels wide, is a hairline gap in the ground and not part of the picture.
	float lit=min(dot(n,vec3(.33)),dot(s,vec3(.33)));
	if(dot(c,vec3(.33))<lit*.30&&lit>.16){
		vec3 l3=textureLod(view,uv-vec2(px.x*3.,0.),0.).rgb;
		vec3 r3=textureLod(view,uv+vec2(px.x*3.,0.),0.).rgb;
		if(min(dot(l3,vec3(.33)),dot(r3,vec3(.33)))>lit*.55){ c=(n+s)*.5; e=c; w=c; }
	}
	vec3 lo=min(c,min(min(n,s),min(e,w)));
	vec3 hi=max(c,max(max(n,s),max(e,w)));
	// Sharpens soft detail most and leaves hard edges alone.
	vec3 room=clamp(min(lo,1.-hi)/max(hi,vec3(.001)),0.,1.);
	vec3 k=-sqrt(room)*.2*sharp;
	c=clamp((c+(n+s+e+w)*k)/(1.+4.*k),0.,1.);
	if(worn>.01){
		vec2 split=at*far2*.0052*worn;
		c.r=mix(c.r,textureLod(view,uv+split,0.).r,smoothstep(.02,.12,far2));
		c.b=mix(c.b,textureLod(view,uv-split,0.).b,smoothstep(.02,.12,far2));
	}
	float dither=r(SCREEN_UV/px*.37+fract(TIME)*61.);
	vec2 d=SCREEN_UV-.5;
	// Only the edges of the picture smear; what you look at stays sharp.
	vec2 go=(swing.xy+d*swing.z)*smoothstep(.16,.62,length(d));
	if(dot(go,go)>.0000016){
		vec3 sum=c;
		for(int i=0;i<5;i++)sum+=textureLod(view,uv-go*(float(i)+dither)*.2,0.).rgb;
		c=sum/6.;
	}
	if(shaft.r>.004){
		// Bright sky seen past roofs and leaves is drawn out away from the sun.
		vec2 step_uv=(sun_at-SCREEN_UV)/14.*.86;
		float gathered=0.;
		float weight=1.;
		vec2 q=SCREEN_UV+step_uv*dither;
		float ratio=px.y/px.x;
		for(int i=0;i<14;i++){
			vec3 v=textureLod(view,clamp(q,vec2(.001),vec2(.999)),0.).rgb;
			vec2 from=(q-sun_at)*vec2(ratio,1.);
			gathered+=smoothstep(.62,.98,min(v.r,v.g*1.06))*smoothstep(.42,.0,length(from))*weight;
			weight*=.95;
			q+=step_uv;
		}
		c=1.-(1.-c)*(1.-clamp(shaft*gathered/10.,0.,.75));
	}
	if(worn>.01){
		// Small sensor: greys take over, darks close up, bright parts run together, a breath of green in the shade.
		float l=dot(c,vec3(.27,.62,.11));
		vec3 k=mix(vec3(l),c,.76);
		k=mix(k,k*k*(3.-2.*k),.30);
		k*=mix(vec3(.95,1.01,.98),vec3(1.03,1.,.965),smoothstep(.12,.75,l));
		k+=vec3(.10,.10,.095)*smoothstep(.62,1.,l);
		k=max(k-.008,0.)*1.02+.006;
		c=mix(c,k,worn);
		float rim=length(at*vec2(1.02,1.10));
		c*=1.-worn*.50*smoothstep(.40,.74,rim);
	}
	c*=1.-corner*smoothstep(.10,.62,dot(d,d)*1.25);
	c+=(dither-.5)*grain*(1.-.6*dot(c,vec3(.33)));
	COLOR=vec4(c,1.);
	}
}
