shader_type sky;
render_mode use_half_res_pass;
// Blue-sky gradient, warm horizon at sunrise and sunset, two cloud layers, stars and moon.
uniform float day=1.;
uniform float warm=0.;
uniform float drift=0.;
// 0 clear, .35 fair, 1 fully overcast.
uniform float cloudy=.3;
uniform float flash=0.;
float h(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
vec2 way(vec2 i){float a=h(i)*6.2831853;return vec2(cos(a),sin(a));}
float n(vec2 p){
	// Gradient noise: no creases along the grid, unlike plain value noise.
	vec2 i=floor(p);vec2 f=p-i;vec2 u=f*f*f*(f*(f*6.-15.)+10.);
	float g=mix(mix(dot(way(i),f),dot(way(i+vec2(1.,0.)),f-vec2(1.,0.)),u.x),mix(dot(way(i+vec2(0.,1.)),f-vec2(0.,1.)),dot(way(i+vec2(1.)),f-vec2(1.)),u.x),u.y);
	return .5+.85*g;
}
float fbm(vec2 p){
	float a=.5;float s=0.;
	for(int i=0;i<6;i++){s+=a*n(p);p=mat2(vec2(1.6,1.2),vec2(-1.2,1.6))*p+3.1;a*=.5;}
	return s;
}
void sky(){
	if(AT_HALF_RES_PASS){
		float y=EYEDIR.y;
		vec4 c=vec4(0.);
		if(y>.015){
			vec2 p=EYEDIR.xz/(y+.09)*1.15+vec2(drift*6.,drift*2.);
			float d=fbm(p);
			float cover=smoothstep(mix(.60,.10,cloudy),mix(.80,.42,cloudy),d);
			vec2 toward=LIGHT0_ENABLED?normalize(LIGHT0_DIRECTION.xz+vec2(.001))*.16:vec2(.1);
			float thick=clamp((fbm(p+toward)-.42)*2.6,0.,1.);
			float wisp=smoothstep(.45,.95,fbm(p*vec2(.5,2.1)+9.))*.35;
			c.a=clamp(max(cover,wisp*(1.-cover)),0.,1.)*smoothstep(.015,.16,y);
			c.rgb=vec3(mix(1.05,.52,thick*cover))*mix(1.,.62,smoothstep(.45,1.,cloudy))*(.86+.28*d);
		}
		COLOR=c.rgb;
		ALPHA=c.a;
	}else{
		float y=max(EYEDIR.y,0.);
		vec3 zenith=mix(vec3(.010,.016,.038),vec3(.085,.225,.56),day);
		vec3 rim=mix(vec3(.040,.050,.078),vec3(.52,.68,.88),day);
		float sun=LIGHT0_ENABLED?clamp(dot(EYEDIR,LIGHT0_DIRECTION),0.,.99999):0.;
		rim=mix(rim,mix(vec3(.62,.38,.32),vec3(1.25,.55,.2),pow(sun,3.)),warm*.85*max(day,.15));
		vec3 c=mix(rim,zenith,pow(y,.42));
		c=mix(c,rim*.55,smoothstep(0.,-.25,EYEDIR.y));
		if(day<.6&&y>.02){
			vec2 g=EYEDIR.xz/(1.+y)*420.;
			float star=step(.9975,h(floor(g)))*smoothstep(.4,.0,length(fract(g)-.5))*(.3+.7*h(floor(g)+3.));
			c+=vec3(.8,.85,1.)*star*(1.-day/.6)*.7;
			float moon=smoothstep(.99965,.99975,dot(EYEDIR,normalize(vec3(.45,.55,-.7))));
			c+=vec3(.9,.92,.85)*moon*(1.-day/.6);
		}
		vec4 cloud=HALF_RES_COLOR;
		vec3 glow=mix(vec3(.02,.025,.035),mix(vec3(1.),vec3(1.2,.62,.42),warm),day);
		float grey=smoothstep(.45,1.,cloudy);
		c=mix(c,vec3(dot(c,vec3(.3,.5,.2)))*vec3(.78,.84,.92),grey*.8);
		c=mix(c,cloud.rgb*glow,cloud.a*.92);
		c+=vec3(.55,.62,.85)*flash*(.35+cloud.a);
		if(LIGHT0_ENABLED){
			vec3 tint=mix(vec3(1.,.93,.80),vec3(1.,.5,.2),warm);
			c+=tint*(pow(sun,900.)*.9+pow(sun,18.)*.10+smoothstep(.99985,.9999,sun)*12.)*(1.-cloud.a*.85)*(1.-grey*.97)*step(0.,EYEDIR.y);
		}
		COLOR=clamp(c,vec3(0.),vec3(9.));
	}
}