shader_type spatial;
render_mode cull_disabled;
#include "res://relief.gdshaderinc"
// COLOR.a = 1 marks painted panels. UV = metallic, roughness. UV2 = kind of part, its style.
// CUSTOM0 = place on the part, in metres.
uniform vec3 paint : source_color = vec3(.5,.1,.1);
uniform bool batch=false;
// Openings cut in the shell for lamps, grilles and intakes: four corners, how far back they reach, which end.
uniform int cut_count=0;
uniform vec4 cut_a[8];
uniform vec4 cut_b[8];
uniform vec2 cut_z[8];
uniform sampler2D glyphs : filter_linear_mipmap,repeat_disable;
instance uniform float brake : instance_index(0)=0.;
instance uniform float reverse : instance_index(1)=0.;
instance uniform float beams : instance_index(2)=0.;
instance uniform vec4 dent0 : instance_index(3)=vec4(0.);
instance uniform vec4 dent1 : instance_index(4)=vec4(0.);
instance uniform vec4 dent2 : instance_index(5)=vec4(0.);
instance uniform vec4 dent3 : instance_index(6)=vec4(0.);
instance uniform float burnt : instance_index(7)=0.;
varying float bent;
#include "res://dents.gdshaderinc"
global uniform float night;
global uniform float rain_wet;
varying vec3 coat;
varying vec3 p;
varying vec3 no;
varying vec3 tx;
varying vec2 q;
varying flat float turned;
float hash(vec3 v){ return fract(sin(dot(v,vec3(12.99,78.23,37.72)))*43758.55); }
float glyph(vec2 uv,float i,float lod){
	// One of 36 letters and digits from the strip.
	if(uv.x<.02||uv.x>.98||uv.y<.02||uv.y>.98)return 0.;
	return textureLod(glyphs,vec2((clamp(floor(i+.5),0.,35.)+uv.x)/36.,uv.y),lod).r;
}
float inside(vec2 v,vec4 a,vec4 b){
	vec2 c[4]={a.xy,a.zw,b.xy,b.zw};
	float d=9.;
	for(int i=0;i<4;i++){ vec2 e=c[(i+1)%4]-c[i]; vec2 w=v-c[i]; d=min(d,e.x*w.y-e.y*w.x); }
	return d;
}
void vertex(){
	coat=batch?INSTANCE_CUSTOM.rgb:paint;
	p=VERTEX;
	no=NORMAL;
	bent=crush(VERTEX,NORMAL);
	q=CUSTOM0.xy;
	turned=determinant(mat3(MODEL_MATRIX))<0.?1.:0.;
}
void fragment(){
	float gl=clamp(log2(length(fwidth(q))*(1600.)*.9),0.,6.);
	int k=int(UV2.x+.5);
	float st=UV2.y;
	if(k==9){
		for(int i=0;i<cut_count;i++){
			if((p.z-cut_z[i].x)*cut_z[i].y>0.&&inside(vec2(abs(p.x),p.y),cut_a[i],cut_b[i])>0.)discard;
		}
	}
	float body=step(.5,COLOR.a);
	vec3 c=mix(COLOR.rgb,coat*COLOR.rgb,body);
	if(COLOR.a>.5&&COLOR.a<.9){
		// Livery: the second colour. On white aircraft it is one of four deep tones, else the coat or cream.
		int tone=int(COLOR.r*4.);
		vec3 deep=tone==0?vec3(.010,.028,.13):(tone==1?vec3(.24,.008,.010):(tone==2?vec3(.006,.075,.045):vec3(.018,.020,.024)));
		bool white=dot(coat,vec3(.33))>.45;
		c=white?deep:(COLOR.a>.7?coat:vec3(.72,.71,.67));
	}
	float metal=UV.x;
	float rough=UV.y;
	float spec=.5;
	float gloss=0.;
	float gloss_rough=.03;
	vec3 e=vec3(0.);
	// Tilts in the plane of the part, for fine relief.
	vec3 N=NORMAL;
	vec3 dx=dFdx(VERTEX);
	vec3 dy=dFdy(VERTEX);
	vec2 qx=dFdx(q);
	vec2 qy=dFdy(q);
	float det=qx.x*qy.y-qx.y*qy.x;
	vec3 T=vec3(1.,0.,0.);
	vec3 B=vec3(0.,1.,0.);
	if(abs(det)>1e-12){ T=normalize((dx*qy.y-dy*qx.y)/det+vec3(1e-6,0.,0.)); B=normalize((dy*qx.x-dx*qy.x)/det+vec3(0.,1e-6,0.)); }
	float dist=length(VERTEX);
	float close=1.-smoothstep(3.,11.,dist);
	float lamps=max(night,beams);
	// Sitting inside: eyes adapt to the cabin, and daylight bounces off everything in it.
	float cab=1.-smoothstep(1.35,2.3,dist);
	vec2 bump=vec2(0.);
	if(FRONT_FACING==(turned>.5)){
		c=vec3(.012,.0125,.014);
		metal=0.; rough=.95; spec=.1; body=0.; k=0;
		// Seen from the seat, the inside of the shell is a pale woven lining.
		c=mix(c,mix(vec3(.10,.10,.105),vec3(.30,.29,.275),smoothstep(.95,1.25,p.y))*(.93+.07*soft(p.xz*260.)),cab);
	}else if(body>.5){
		// Car paint: coloured base with fine metal flake under a glossy clear coat, dusty near the road.
		float flake=hash(floor(p*520.));
		float near_road=smoothstep(.62,.16,p.y);
		float grime=soft(p.zy*vec2(3.,7.));
		float dust=near_road*(.25+.75*grime)*(1.-rain_wet*.8);
		float facing=clamp(dot(N,VIEW),0.,1.);
		float light1=dot(coat,vec3(.33));
		c*=mix(.80,1.06,facing)*mix(1.,.80,smoothstep(.55,.85,light1));
		c*=.96+flake*.10*close;
		c=mix(c,vec3(.12,.105,.088),dust*.36);
		metal=mix(mix(.46,.12,smoothstep(.35,.75,light1)),0.,dust);
		rough=mix(.115,.8,dust);
		spec=.65;
		gloss=1.-dust*.8;
		gloss_rough=mix(.025,.35,dust)+.05*soft(p.zy*9.)*soft(p.xz*5.)*(1.-rain_wet);
		if(k==9){
			// Pressed creases along the flanks: a sharp shoulder line and a hollow above the sill.
			float flank=smoothstep(.55,.85,abs(no.x));
			float a=(p.y-.80-.035*p.z)/.055;
			float b=(p.y-.44+.030*p.z)/.10;
			float lift=(-a*exp(-a*a)*.62-b*exp(-b*b)*.42)*flank*smoothstep(26.,8.,dist);
			N=normalize(N+(VIEW_MATRIX*MODEL_MATRIX*vec4(0.,1.,0.,0.)).xyz*lift);
		}
		// Shade gathers under the bumpers and sills.
		c*=mix(.45,1.,smoothstep(.12,.42,p.y+.10*clamp(no.y,0.,1.)));
		// Faint waviness of real sprayed panels
		N=normalize(N+(vec3(soft(p.zy*38.),soft(p.xz*38.),soft(p.xy*38.))-.5)*.010*close);
	}else if(k==0){
		float worn=soft(p.zy*21.+p.x*13.);
		rough=clamp(rough+(worn-.5)*.10,.02,1.);
	}
	if(body<.5&&(k==0||k==16||k==18)){
		if(FRONT_FACING!=(turned>.5))c=mix(c,c*2.1+.010,cab*(1.-smoothstep(.10,.25,c.g)));
		e+=c*cab*mix(.42,.03,night)*(1.-metal);
	}
	if(k==1)e=vec3(1.,.95,.84)*(.12+lamps*5.);
	if(k==2)e=vec3(1.,.04,.02)*(.06+night*2.2+brake*4.);
	if(k==3){
		// Instruments and the centre screen
		e=vec3(.02,.03,.04);
		if(st<1.5){
			vec2 g=vec2(fract(q.x*2.)-.5,(q.y-.5)*.62);
			float r=length(g);
			float a=atan(g.x,g.y);
			float tick=step(.86,cos(a*24.))*step(.22,r)*step(r,.27)*step(-2.4,a)*step(a,2.4);
			float needle=step(abs(g.x*.55+g.y*.83),.012)*step(r,.21)*step(g.x,.05);
			e+=vec3(.75,.85,.95)*(tick+smoothstep(.012,.0,abs(r-.29)))+vec3(1.,.15,.05)*needle;
		}else{
			float road=smoothstep(.03,.015,abs(q.x-.5-.12*sin(q.y*5.)))+smoothstep(.02,.01,abs(q.y-.45-.2*q.x));
			e+=vec3(.10,.17,.21)+vec3(.25,.55,.95)*road*.8+vec3(.3)*step(.88,q.y);
		}
		e*=.35+night*.55;
	}
	if(k==4)e=vec3(1.,.42,.03)*(.25+1.6*smoothstep(.2,1.,sin(TIME*7.)));
	if(k==5)e=vec3(1.,.02,.02)*.12;
	if(k==6)e=vec3(.03,.10,1.)*.12;
	if(k==10){
		// Inside a headlamp: black housing, chrome bowls or LED modules, a running light
		vec2 size=vec2(1.);
		vec2 u=q;
		c=vec3(.020,.021,.024); metal=.4; rough=.35;
		float lum=0.;
		float day=0.;
		vec2 g=vec2(9.);
		float R=.05;
		if(st<.5){ g=u-vec2(.085,.055); if(u.x>.17)g=u-vec2(.245,.055); R=.050; day=smoothstep(.006,.003,abs(u.y-.010)); }
		else if(st<1.5){ g=vec2(mod(u.x,.062)-.031,u.y-.030); R=.024; day=smoothstep(.005,.002,abs(u.y-.056)); }
		else if(st<2.5){ g=vec2(mod(u.x,.075)-.0375,u.y-.034); R=.030; day=smoothstep(.006,.003,abs(u.y-.078)); }
		else if(st<3.5){ g=vec2(mod(u.x,.185)-.0925,u.y-.082); R=.070; }
		else if(st<4.5){ g=vec2(u.x-.125,mod(u.y,.15)-.075); R=.066; }
		else { float a=q.x/R; R=1.; g=vec2(q.y/max(q.y+.0001,.0001)); lum=1.-smoothstep(.0,.03,q.y); c=vec3(.75,.77,.79); metal=.95; rough=.12; bump=vec2(sin(q.x*420.)*.25,0.); e=vec3(1.,.95,.84)*(lum*(.5+lamps*14.)+lamps*1.6); }
		if(st<4.5){
			float r=length(g)/R;
			if(r<1.){
				c=vec3(.80,.82,.84); metal=.95; rough=.10;
				bump=-g/R*1.2*step(.32,r);
				// Flutes in the bowl
				bump+=vec2(sin(atan(g.y,g.x)*22.))*.10*step(.4,r);
				lum=1.-smoothstep(.22,.34,r);
				if(lum>0.){ c=mix(c,vec3(.10,.12,.15),lum); rough=.02; }
				e=vec3(1.,.95,.86)*(lum*(.10+lamps*16.)+lamps*1.1*(1.-r));
			}else if(r<1.10){ c=vec3(.45); metal=.95; rough=.15; bump=g/R; }
			e+=vec3(.92,.96,1.)*day*(.9+lamps*2.5);
			// Amber corner
			if(st<.5&&u.x>.42){ c=vec3(.75,.27,.02); e=vec3(1.,.35,.02)*.05; }
		}
	}
	if(k==11){
		// Inside a tail lamp: moulded red optics with lit bars, an amber and a clear cell
		vec2 cell=fract(q*vec2(85.))-.5;
		bump=cell*.8;
		c=vec3(.26,.006,.008); metal=.25; rough=.16;
		float lit=.0;
		if(st<.5){ lit=smoothstep(.030,.015,abs(fract(q.y*13.)-.5)*.1); if(q.x>.26&&q.x<.34){ c=vec3(.75,.76,.78); lit=0.; e=vec3(1.)*reverse*3.; } }
		else if(st<1.5)lit=smoothstep(.010,.006,abs(q.y-.036));
		else if(st<2.5)lit=max(smoothstep(.006,.003,abs(q.y-.022)),smoothstep(.006,.003,abs(q.y-.075-.02*sin(q.x*7.))));
		else if(st<3.5){ lit=smoothstep(.45,.25,abs(fract(q.y*6.)-.5)); if(q.y<.055){ c=vec3(.75,.76,.78); lit=0.; e=vec3(1.)*reverse*3.; } else if(q.y>.23){ c=vec3(.75,.27,.02); lit=0.; } }
		else if(st<4.5){ float r=length(vec2(q.x-clamp(q.x,.05,.26),q.y-.042)); lit=smoothstep(.006,.003,abs(r-.026)); }
		else lit=smoothstep(.12,.04,abs(q.y*16.-.55));
		e+=vec3(1.,.025,.012)*(lit*(.10+night*3.+brake*7.)+night*.20+brake*1.);
	}
	if(k==12){
		// Grilles: woven mesh, bars, uprights, egg-crate. Deep black between them.
		vec2 u=q;
		float bar=0.;
		vec2 tilt=vec2(0.);
		if(st<.5){ vec2 h=vec2(u.x+floor(u.y/.012)*.010,u.y); vec2 f=vec2(fract(h.x/.020)-.5,fract(h.y/.012)-.5); bar=step(.34,max(abs(f.x),abs(f.y))); tilt=f*1.2; }
		else if(st<1.5){ float f=fract(u.y/.034)-.5; bar=step(abs(f),.24); tilt=vec2(0.,f*3.5); }
		else if(st<2.5){ float f=fract(u.x/.032)-.5; bar=step(abs(f),.26); tilt=vec2(f*3.5,0.); }
		else if(st<3.5){ float f=fract(u.y/.075)-.5; bar=step(abs(f),.22); tilt=vec2(0.,f*3.); if(bar<.5){ vec2 h=fract(u/.014)-.5; bar=step(.36,max(abs(h.x),abs(h.y)))*.35; } }
		else { vec2 f=fract(u/.045)-.5; bar=step(.36,max(abs(f.x),abs(f.y))); tilt=f*1.4; }
		float far=smoothstep(4.,16.,dist);
		bar=mix(bar,.5,far);
		bump=tilt*bar*(1.-far);
		c=mix(vec3(.003),st>.5&&st<3.5&&COLOR.r<.031?vec3(.42,.43,.45):vec3(.032),bar);
		metal=mix(0.,st>.5&&st<3.5?.9:.2,bar); rough=mix(1.,.28,bar); spec=mix(.05,.5,bar);
	}
	if(k==13){
		// Tyre: grooves and sipes round the tread, raised rings on the wall
		float w=.29;
		float v=q.y/w;
		if(v>.27&&v<.75){
			float x=(v-.5)*4.;
			float g=min(abs(abs(x)-.22),abs(abs(x)-.68));
			float s1=abs(fract(q.x*(st>.5?18.:34.)+abs(x)*.9)-.5);
			float cut=max(1.-smoothstep(.055,.08,g),(1.-smoothstep(st>.5?.16:.06,st>.5?.20:.10,s1))*step(st>.5?.0:.30,abs(x)));
			cut*=close;
			c*=1.-.80*cut;
			bump.y=cut*.3*sign(x);
			c=mix(c,vec3(.050,.047,.043),.35*soft(q*vec2(6.,30.)));
		}else{
			c*=1.+.5*step(.55,fract(v*34.))*close;
			c=mix(c,vec3(.085,.078,.066),.40*soft(q*vec2(5.,9.)));
			rough=.80;
		}
	}
	if(k==14){
		// Number plate: embossed characters on reflective sheet
		vec2 u=q/vec2(.31,.155);
		if(st>1.5)u.x=1.-u.x;
		float edge=min(min(u.x,1.-u.x)*2.,min(u.y,1.-u.y));
		vec3 field=mix(vec3(.80,.82,.84),vec3(.62,.74,.88),smoothstep(.55,1.,u.y));
		float seed=dot(coat,vec3(91.7,47.3,13.9))+COLOR.r;
		vec2 t=vec2((u.x-.07)/.86*7.,1.-(u.y-.17)/.60);
		float ink=0.;
		float n=floor(t.x);
		if(n>=0.&&n<7.&&n!=3.&&t.y>0.&&t.y<1.){
			float r=fract(sin((n+1.)*78.233+seed*43.1)*43758.5);
			float gi=n<3.?floor(r*25.99):26.+floor(r*9.99);
			ink=glyph(vec2(fract(t.x),t.y),gi,gl);
		}
		c=mix(field,vec3(.03,.05,.12),ink);
		float rim=step(edge,.045);
		c=mix(c,vec3(.35),rim*.6);
		vec2 bolt=vec2(abs(u.x-.5)-.36,u.y-.90);
		if(length(bolt*vec2(2.,1.))<.035){ c=vec3(.35); metal=.9; }
		rough=.42;
		e=c*night*.10*step(.5,st)*step(st,1.5);
	}
	if(k==29){
		// Registration letters: colour holds place in the letter and which letter it is.
		float slot=floor(COLOR.b*8.+.5);
		float r=fract(sin((slot+1.)*78.233+dot(coat,vec3(91.7,47.3,13.9))*43.1)*43758.5);
		float gi=slot<.5?13.:(slot<3.5?26.+floor(r*9.99):floor(r*25.99));
		if(glyph(COLOR.rg,gi,clamp(log2(length(fwidth(COLOR.rg))*110.),0.,6.))<.5)discard;
		c=dot(coat,vec3(.33))>.22?vec3(.012,.014,.022):vec3(.74); rough=.3;
	}
	if(k==15){ N=normalize(N+(hash(vec3(floor(length(p.yz)*1400.)))-.5)*.10*close); c*=.8+.2*hash(vec3(floor(q.y*60.))); }
	if(k==16){ float w1=sin(p.x*1300.)*sin((p.y+p.z)*1300.); c*=1.+.3*w1*close; c*=.86+.28*soft(p.xz*17.+p.y*9.); spec=.2; }
	if(k==17){
		// Race number on a white disc
		vec2 u=q/.46;
		float r=length(u-.5);
		if(r>.49)discard;
		float ink=0.;
		vec2 t=vec2((u.x-.18)/.32,1.-(u.y-.20)/.60);
		if(tx.x<0.)t.x=t.x;
		vec2 m=vec2(p.x>0.?1.:-1.,1.);
		if(m.x>0.)t.x=2.-t.x;
		float n=floor(t.x);
		if(n>=0.&&n<2.&&t.y>0.&&t.y<1.)ink=glyph(vec2(fract(t.x),t.y),26.+(n<.5?floor(st/10.):mod(st,10.)),gl);
		c=mix(vec3(.80,.80,.78),vec3(.02),max(ink,step(.455,r)));
	}
	if(k==18){ N=normalize(N+(vec3(hash(floor(p*700.)),hash(floor(p*700.)+7.),hash(floor(p*700.)+3.))-.5)*.14*smoothstep(3.,.6,dist)); c=mix(c,vec3(.11,.10,.085),.30*soft(p.zy*vec2(4.,9.))*smoothstep(.7,.2,p.y)); }
	if(k==19){
		if(st>1.5){
			// Destination blind in amber dots
			vec2 u=vec2(1.-q.x/1.5,q.y/.24);
			const int word[8]={3,14,22,13,19,14,22,13};
			float t=(u.x-.2)/.6*8.;
			int n=int(floor(t));
			float ink=0.;
			if(n>=0&&n<8)ink=glyph(vec2(fract(t),1.-(u.y-.15)/.7),float(word[n]),gl);
			vec2 dot1=fract(q*110.)-.5;
			e=vec3(1.,.48,.05)*ink*step(length(dot1),.40)*(1.2+night*2.);
		}else{
			e=vec3(1.,.75,.35)*(.10+night*1.6);
			vec2 u=vec2(p.x/.40+.5,q.y/.15);
			const int word[4]={19,0,23,8};
			if(abs(NORMAL.z)>.0&&abs(no.z)>.8){
				float t=(no.z<0.?1.-u.x:u.x)*4.;
				int n=int(floor(t));
				float ink=0.;
				if(n>=0&&n<4)ink=glyph(vec2(fract(t),1.-(u.y-.14)/.72),float(word[n]),gl);
				c=mix(c,vec3(.02),ink); e*=1.-ink;
			}
		}
	}
	if(k==20){ if(mod(floor(q.x/.0425)+floor(q.y/.0425),2.)<.5)c=vec3(.75,.75,.73); }
	if(k==23&&st<.5){
		// Slots round a steel wheel
		float a=abs(fract(q.x/6.28318*12.)-.5)*.52;
		float v=q.y/UV.y;
		float r=abs(fract(q.x/6.28318*12.)-.5);
		float t=q.y;
		if(r<.22&&no.x*no.x<.97&&COLOR.r<.31)c*=.12;
		c=mix(c,vec3(.10,.085,.065),.35*soft(p.zy*31.));
	}
	if(k!=0&&k!=9)N=normalize(N+T*bump.x+B*bump.y);
	// Bent panels lose their paint; a burnt-out car is bare rusty steel and soot.
	if(body>.5&&bent>.02){
		float bare=smoothstep(.45,.75,soft(p.zy*23.+p.x*17.)+bent*1.6-.25);
		c=mix(c,vec3(.20,.19,.18),bare*.8); rough=mix(rough,.55,bare); gloss*=1.-bare;
		N=normalize(N+(vec3(soft(p.zy*9.),soft(p.xz*9.),soft(p.xy*9.))-.5)*min(.9,bent*3.5));
	}
	if(burnt>.5){
		// Mostly soot; fine rust blooms and grey ash on what faces up.
		float big1=soft(p.zy*1.7+p.x*1.3)*.5+soft(p.xz*2.3+p.y*1.9)*.5;
		float fine1=soft(p.zy*41.+p.x*37.)*.4+soft(p.xz*63.+p.y*51.)*.35+soft(p.xy*17.)*.25;
		c=vec3(.017,.015,.014)*(.6+.8*fine1);
		c=mix(c,vec3(.095,.046,.024)*(.6+.8*fine1),smoothstep(.45,.72,big1*.65+fine1*.35)*.75);
		c=mix(c,vec3(.17,.165,.16),smoothstep(.2,.9,no.y)*smoothstep(.42,.62,fine1)*.45);
		metal=.15; rough=.93; gloss=0.; spec=.2; e=vec3(0.);
	}
	NORMAL=N;
	ALBEDO=c;
	METALLIC=metal;
	ROUGHNESS=rough;
	SPECULAR=spec;
	CLEARCOAT=gloss;
	CLEARCOAT_ROUGHNESS=gloss_rough;
	EMISSION=e;
}
