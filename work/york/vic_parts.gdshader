shader_type spatial;
render_mode cull_disabled;
// Everything bolted to the car. UV = metallic, roughness. UV2 = kind, extra.
uniform vec4 strobe=vec4(0.);   // red, blue, white left, white right
uniform float brake=0.;
uniform float reverse=0.;
uniform float beams=0.;
global uniform float night;
varying vec3 p;
varying vec3 no;
void vertex(){ p=VERTEX; no=NORMAL; }
float hash(vec3 q){ return fract(sin(dot(q,vec3(12.99,78.23,37.72)))*43758.55); }
float hex(vec2 q){ q=abs(q); return max(q.x*.866+q.y*.5,q.y); }
void fragment(){
	int k=int(UV2.x+.5);
	vec3 c=COLOR.rgb;
	float rough=UV.y;
	float metal=UV.x;
	vec3 N=normalize(no);
	vec3 e=vec3(0.);
	float near=smoothstep(2.2,.5,length(VERTEX));
	float lamps=max(night,beams);
	if(k==1){ vec2 q=fract(vec2(p.x*46.,p.y*20.))-.5; N.x+=q.x*.9; N.y+=q.y*.5; e=vec3(1.,.94,.82)*lamps*.9; }
	if(k==2){ vec2 q=fract(p.xy*vec2(70.,70.)+p.z*50.)-.5; N+=vec3(q*.7,0.); e=vec3(1.,.03,.015)*(.05+night*.55+brake*3.2); }
	if(k==3){ vec2 q=fract(p.xy*80.)-.5; N+=vec3(q*.8,0.); e=vec3(.92,.96,1.)*(reverse*2.2+(p.x<0.?strobe.z:strobe.w)*7.); }
	if(k==4){ vec2 q=fract(vec2(p.x*60.+p.z*60.,p.y*60.))-.5; N.xy+=q*.7; e=vec3(1.,.42,.04)*(.05+lamps*.5); }
	if(k==5)e=vec3(1.,.015,.02)*strobe.x*14.;
	if(k==6)e=vec3(.03,.13,1.)*strobe.y*16.;
	if(k==7)e=vec3(1.,.97,.9)*(lamps*2.8*(1.-UV2.y)+UV2.y*strobe.z*9.);
	if(k==8)e=vec3(1.,.97,.9)*(lamps*2.8*(1.-UV2.y)+UV2.y*strobe.w*9.);
	if(k==10){ N+=(vec3(hash(floor(p*900.)),hash(floor(p*900.)+7.),hash(floor(p*900.)+3.))-.5)*.16*near; }
	if(k==11){ float w=sin(p.x*1500.)*sin((p.y+p.z)*1500.); c*=1.+.25*w*near; c*=.92+.16*hash(floor(p*260.)); N+=vec3(w)*.10*near; }
	if(k==12){ c*=.65+.7*hash(floor(p*420.)); }
	if(k==13){
		// Tyre: four grooves round the tread with angled sipes between them
		float a=atan(p.z,p.y)*11.;
		float x=p.x;
		if(length(p.yz)>.322){
			float g=min(abs(abs(x)-.022),abs(abs(x)-.064));
			float sipe=abs(fract(a*1.9+abs(x)*14.)-.5);
			float cut=max(1.-smoothstep(.0045,.006,g),(1.-smoothstep(.05,.09,sipe))*.8*smoothstep(.03,.04,abs(x)));
			c*=1.-.85*cut; N.x+=cut*.3*sign(x);
		} else { float rr=length(p.yz); N.x+=.0; c*=.9+.2*step(.5,fract(rr*160.))*step(.300,rr); }
	}
	if(k==14){
		// Steel wheel: round vent holes with rolled edges
		float r=length(p.yz);
		float a=atan(p.z,p.y)/TAU*11.;
		vec2 h=vec2((fract(a)-.5)*TAU/11.*.142,r-.142);
		float d=length(h*vec2(1.,.82))-.0205;
		if(d<0.)discard;
		if(d<.006){ N+=vec3(0.,normalize(p.yz)*sign(h.y))*.5; }
	}
	if(k==15){
		vec2 s=vec2(1.,1.732);
		vec2 q=vec2(p.x,p.y*1.02)*52.;
		vec2 a=mod(q,s)-s*.5;
		vec2 b=mod(q-s*.5,s)-s*.5;
		vec2 g=dot(a,a)<dot(b,b)?a:b;
		float d=max(abs(g.x),dot(abs(g),vec2(.5,.866)));
		if(d<.405)discard;
		N.xy+=normalize(g+.0001)*.35*(1.-smoothstep(.405,.45,d));
	}
	if(k==16){ N+=vec3(sin(p.x*520.)*.35,0.,0.); }
	if(!FRONT_FACING)N=-N;
	NORMAL=normalize((VIEW_MATRIX*MODEL_MATRIX*vec4(N,0.)).xyz);
	ALBEDO=c;
	ROUGHNESS=rough;
	METALLIC=metal;
	SPECULAR=.5;
	EMISSION=e;
}
