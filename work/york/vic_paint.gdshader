shader_type spatial;
render_mode cull_disabled;
// Bodywork of the Crown Victoria. Panel gaps, openings and trims are worked out per pixel,
// so they stay perfectly sharp however close the camera gets.
// UV2 = (position around the car, height) on the lower body; x is -1 on bonnet, boot and roof.
uniform vec3 paint : source_color = vec3(.018,.019,.023);
uniform bool simple=false;
uniform vec2 lamp[4];
uniform vec2 grille[4];
uniform vec2 intake[4];
uniform vec2 tail[4];
uniform float tail_glow=0.;
global uniform float night;
global uniform float rain_wet;
varying vec3 p;
varying vec3 no;
varying float glassy;
void vertex(){ p=VERTEX; no=NORMAL; glassy=UV.x; }
float quad_d(vec2 q,vec2 c[4]){
	float d=-9.;
	for(int i=0;i<4;i++){ vec2 a=c[i]; vec2 e=c[(i+1)%4]-a; vec2 w=q-a; d=max(d,(e.y*w.x-e.x*w.y)/length(e)); }
	return d;
}
float seg(vec2 q,vec2 a,vec2 b){ vec2 e=b-a; vec2 w=q-a; return length(w-e*clamp(dot(w,e)/dot(e,e),0.,1.)); }
float poly4(vec2 q,vec2 a,vec2 b,vec2 c,vec2 d){ vec2 k[4]={a,b,c,d}; return quad_d(q,k); }
float side_glass(vec2 q){
	float a=max(poly4(q,vec2(-.80,.985),vec2(.105,.995),vec2(.105,1.40),vec2(-.17,1.40)),q.y-1.352-.02*q.x);
	float b=max(poly4(q,vec2(.205,.997),vec2(1.075,1.008),vec2(.80,1.40),vec2(.205,1.40)),q.y-1.362+.055*q.x*q.x);
	b=max(b,.011-abs(q.x-mix(.795,.655,(q.y-1.)/.36)));
	return min(a,b);
}
float shield(vec3 v){ float ax=abs(v.x); return max(max(ax-mix(.835,.565,clamp((v.y-1.0)/.385,-.2,1.2)),1.015-.03*ax-v.y),v.y-1.388+.03*ax*ax); }
float back_glass(vec3 v){ float ax=abs(v.x); return max(max(ax-mix(.745,.555,clamp((v.y-1.07)/.30,-.2,1.2)),1.085-v.y),v.y-1.366); }
float glass(vec3 v,vec3 n){
	if(abs(n.x)>.62)return side_glass(v.zy);
	return v.z<0.?shield(v):back_glass(v);
}
void fragment(){
	vec3 N=normalize(no);
	float ax=abs(p.x);
	float px=max(length(fwidth(p)),.0004);
	vec3 col=paint;
	float rough=.055;
	float metal=0.;
	float gap=9.;
	vec3 glow=vec3(0.);
	bool side=abs(N.x)>.55;
	if(glassy>.5){
		// Cabin
		float g=glass(p,N);
		if(g<0.){
			if(!simple)discard;
			col=vec3(.012,.016,.018); rough=.05;
		} else if(g<.016){ col=vec3(.012); rough=.34; }
		if(abs(N.x)>.62&&p.y<1.0&&p.y>.972&&p.z>-.84&&p.z<1.10){ col=vec3(.62,.63,.65); metal=.9; rough=.16; }
		// Roof drip channels
		if(p.y>1.33)gap=min(gap,abs(ax-.605+.05*(p.z-.2)*(p.z-.2))+.0012);
		if(p.y>.99&&side)gap=min(gap,min(abs(p.z-.157),9.));
	} else {
		vec2 q=UV2;
		if(q.x>=0.){
			for(int i=0;i<2;i++){
				vec2 w=vec2(i==0?-1.64:1.273,.352);
				float d=length(p.zy-w)-.402;
				if(ax>.55&&d<0.)discard;
			}
			float l=quad_d(q,lamp);
			float gr=quad_d(q,grille);
			float it=quad_d(q,intake);
			float tl=quad_d(q,tail);
			if(simple){
				if(l<0.){col=vec3(.62,.65,.66);rough=.1;metal=.5;glow=vec3(1.,.95,.84)*night*2.2;}
				if(min(gr,it)<0.){col=vec3(.01);rough=.7;}
				if(tl<0.){col=vec3(.42,.012,.014);rough=.1;glow=vec3(1.,.03,.02)*(night*.9+tail_glow);}
			} else if(min(min(l,gr),min(it,tl))<0.)discard;
			if(gr>0.&&gr<.02){ N.y+=.35*(1.-gr/.02); }
			// Door outlines
			vec2 z=p.zy;
			if(side){
				gap=min(gap,seg(z,vec2(-.845,.96),vec2(-.905,.62)));
				gap=min(gap,seg(z,vec2(-.905,.62),vec2(-.885,.292)));
				gap=min(gap,seg(z,vec2(.157,1.0),vec2(.150,.292)));
				gap=min(gap,seg(z,vec2(-.885,.292),vec2(.79,.292)));
				gap=min(gap,seg(z,vec2(1.090,1.0),vec2(1.064,.86)));
				float arc=abs(length(z-vec2(1.273,.352))-.470);
				if(z.x<1.045&&z.x>.80&&z.y<.80)gap=min(gap,arc);
				gap=min(gap,seg(z,vec2(1.064,.86),vec2(1.042,.762)));
				// Raised side moulding
				float m=max(abs(z.y-.545)-.036,max(-.86-z.x,z.x-.86));
				if(m<.012&&m>-.012)N.y+=sign(z.y-.545)*.55*(1.-abs(m)/.012);
				// Bumper covers meet the wings
				if(z.x<-2.02)gap=min(gap,abs(z.y-.566)+.0006);
				if(z.x>1.66)gap=min(gap,abs(z.y-.572)+.0006);
				if(z.x>1.62&&z.x<1.72)gap=min(gap,seg(z,vec2(1.655,.40),vec2(1.67,.572)));
				// Fuel door
				if(p.x<0.)gap=min(gap,abs(length(z-vec2(1.66,.80))-.078));
				// Black sill
				if(z.y<.283&&z.x>-1.25&&z.x<.88){col=vec3(.014);rough=.55;}
			}
			// Grooves round both bumpers
			if(p.z<-1.98||p.z>1.70)for(int i=0;i<2;i++){
				float e=p.y-(i==0?.508:.486);
				if(abs(e)<.007)N.y-=e/.007*.5;
			}
			// Boot lid edge on the tail
			if(p.z>2.3&&p.y>.60&&p.y<1.){ gap=min(gap,abs(ax-mix(.625,.70,(p.y-.6)/.35))+.0004); gap=min(gap,abs(p.y-.618)+.0008+step(.62,ax)); }
			// Lower body is always slightly dusty; rain washes it.
			float dust=smoothstep(.55,.20,p.y)*.35*(1.-rain_wet);
			col=mix(col,vec3(.10,.09,.075),dust*.30);
			rough=mix(rough,.5,dust);
		} else {
			if(p.z<-1.06){
				gap=min(gap,abs(ax-mix(.700,.775,smoothstep(-2.5,-1.1,p.z)))+step(-1.09,p.z));
				float cowl=p.z+1.165-.10*ax*ax;
				if(cowl>0.){col=vec3(.013);rough=.62;gap=min(gap,cowl);if(ax<.62&&fract(ax*55.)<.45&&cowl>.02&&cowl<.05)col=vec3(.002);}
				else if(ax<.70)gap=min(gap,abs(p.z+2.462-.16*ax*ax));
			}
			if(p.z>1.6){ gap=min(gap,abs(ax-.70)+step(p.z,1.72)); gap=min(gap,abs(p.z-1.725+.12*ax*ax)+step(.70,ax)); }
		}
	}
	// Panel gaps: a dark slot with softly rolled edges
	float slot=1.-smoothstep(.0022,.0022+px*1.2,gap);
	float roll=smoothstep(.010,.003,gap)*(1.-slot);
	col=mix(col,vec3(.002),slot);
	rough=mix(rough,.8,slot);
	rough=mix(rough,.16,roll);
	// The very slight ripple real paint has
	N+=.0025*sin(p.zxy*vec3(310.,270.,290.)+sin(p*140.)*2.);
	if(!FRONT_FACING){ col=p.y>1.02?vec3(.36,.35,.335):vec3(.10,.098,.095); rough=.92; metal=0.; N=normalize(no); }
	NORMAL=normalize((VIEW_MATRIX*MODEL_MATRIX*vec4(N,0.)).xyz)*(FRONT_FACING?1.:-1.);
	ALBEDO=col;
	ROUGHNESS=rough;
	METALLIC=metal;
	SPECULAR=slot>.5?.1:.62;
	EMISSION=glow;
}
