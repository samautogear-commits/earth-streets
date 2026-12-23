shader_type spatial;
render_mode cull_disabled,alpha_to_coverage;
// Hair: a solid cap under loose ribbons of strands. UV on ribbons = across, along.
#include "res://person.gdshaderinc"
varying flat float ribbon;
void vertex(){
	rest=CUSTOM0.xyz;
	extra=CUSTOM0.w;
	second=CUSTOM1.rgb;
	pick=CUSTOM2;
	ribbon=UV2.x>8.?1.:0.;
	bone=int(UV2.y+.5);
	// Pressed flat under a cap
	if(pick.y>.5)VERTEX-=NORMAL*.016*smoothstep(1.680,1.705,rest.y-rest.z*.10);
	if(torn(UV2))VERTEX=vec3(0.);
}
void fragment(){
	mat3 R=turn(VERTEX);
	// The outline of the head decides the shading, not which side of a ribbon shows
	vec3 N=normalize(NORMAL)*(FRONT_FACING?1.:-1.);
	vec3 n=normalize(transpose(R)*N);
	float ao=ribbon>.5?1.:clamp((fract(UV2.x+.01)-.01)/.98,0.,1.);
	vec4 t;
	vec3 along_;
	float a=1.;
	vec3 side=vec3(0.);
	int st=int(COLOR.a*10.+.5);
	if(ribbon>.5){
		t=texture(cloth,vec3(UV.x*.95,UV.y*.30+UV.x*.05,6.));
		float e=abs(extra);
		// Every strand starts and ends at its own place
		vec4 one=texture(cloth,vec3(UV.x*.95,.13,6.)),two=texture(cloth,vec3(UV.x*.95+.37,.61,6.));
		float from=.22*one.b,to=mix(.50,1.02,two.b*.6+one.r*.4);
		float keep=.30+.22*smoothstep(.45,1.,e)+.45*smoothstep(from+.10,from,UV.y)+.45*smoothstep(to-.22,to,UV.y);
		a=smoothstep(keep-.10,keep+.10,t.a+.05);
		// Too small to see single strands: solid, or it would sparkle
		float tiny=smoothstep(.016,.05,fwidth(UV.x));
		float point_=1.25-1.25*UV.y*UV.y-.9*smoothstep(.22,.0,UV.y)+(t.a-.5)*.5;
		a=mix(a,smoothstep(-.12,.12,point_-e),tiny);
		vec3 px=dFdx(rest),py=dFdy(rest);
		float vx=dFdx(UV.y),vy=dFdy(UV.y);
		along_=normalize(px*vx+py*vy+1e-9);
		side=normalize(cross(along_,n)+1e-9);
	}else{
		// The cap: strands fall from the crown
		vec3 d=rest-vec3(.012,1.76,.045);
		float ang=atan(d.x,d.z);
		float fall=length(d.xz)+max(1.72-rest.y,0.);
		vec2 q=vec2(ang*(st>=6?.55:.75),fall*3.2);
		if(st==5&&rest.y<1.62||st==4&&rest.y<1.62)q=vec2(ang*.75,rest.y*-3.2);
		vec2 dx=dFdx(q),dy=dFdy(q);
		if(max(abs(dx.x),abs(dy.x))>.5){dx.x=0.;dy.x=0.;}
		t=textureGrad(cloth,vec3(q,6.),dx,dy);
		along_=normalize(mix(vec3(d.x,-.03,d.z),vec3(0.,-1.,0.),smoothstep(1.73,1.68,rest.y)));
		if(st==3){t=vec4(.5,.5,.5+.6*(lump(rest*170.)-.5),lump(rest*260.));along_=normalize(vec3(sin(rest.y*400.),cos(rest.x*380.),sin(rest.z*350.)));}
		side=normalize(cross(along_,n)+1e-9);
		// Thins out to single strands at the hairline
		a=smoothstep(-.001,.007,UV.x+(mix(t.a,.55,smoothstep(.02,.07,fwidth(q.x)))-.55)*.026);
	}
	vec3 g=side*(t.r-.5)*2.2;
	n=normalize(n-(g-n*dot(g,n)));
	NORMAL=normalize(R*n);
	if(any(isnan(NORMAL)))NORMAL=N;
	strand=normalize(R*normalize(along_-n*dot(along_,n)+n*(t.b-.5)*.25)+1e-9);
	vec3 c=COLOR.rgb*(.50+1.0*t.b)+.0025*t.b;
	// Darker near the roots and between locks, sun-bleached at the ends
	c*=ribbon>.5?mix(.80,1.06,UV.y):.88;
	c*=mix(.40,1.,ao);
	c*=mix(1.,.6,rain_wet);
	c=mix(c,vec3(.8,.84,.9),smoothstep(.7,.95,(transpose(mat3(VIEW_MATRIX))*N).y)*snow_cover*.5);
	float wet=rain_wet;
	if(wounded()){
		vec3 h=wounds();
		c=mix(c,vec3(.10,.003,.003)+c*vec3(.3,.02,.02),max(h.z,h.x)*.95);
		wet=max(wet,h.z);
	}
	ALBEDO=c;
	ROUGHNESS=mix(.68,.30,wet);
	SPECULAR=.12;
	AO=mix(.4,1.,ao);
	lit=vec4(COLOR.rgb,wet);
	// Nothing shows through a cap
	if(pick.y>.5&&rest.y>1.696+rest.z*.10)a=0.;
	ALPHA=a;
	ALPHA_SCISSOR_THRESHOLD=.42;
	ALPHA_ANTIALIASING_EDGE=.30;
	ALPHA_TEXTURE_COORDINATE=UV*vec2(512.);
}
void light(){
	float nl=dot(NORMAL,LIGHT);
	vec3 h=normalize(LIGHT+VIEW);
	float d=max(0.,nl*.85+.15)*smoothstep(-.12,.22,nl);
	DIFFUSE_LIGHT+=d*ATTENUATION*LIGHT_COLOR/PI;
	// Two bands of shine across the strands: a clear one near the root, a coloured one further down
	vec3 t1=normalize(strand+NORMAL*.10),t2=normalize(strand-NORMAL*.16);
	float a=dot(t1,h),b=dot(t2,h);
	float s1=pow(max(1.-a*a,0.),mix(70.,140.,lit.w)),s2=pow(max(1.-b*b,0.),22.);
	float edge=smoothstep(-.02,.35,nl);
	SPECULAR_LIGHT+=(s1*(.006+.05*lit.w)+s2*lit.rgb*.26)*edge*ATTENUATION*LIGHT_COLOR;
}
