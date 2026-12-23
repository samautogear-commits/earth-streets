shader_type spatial;
render_mode cull_disabled;
// Skin, faces and clothes. Everything is painted in resting-body space, so it moves with the body.
#include "res://person.gdshaderinc"
uniform sampler2DArray face : filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2DArray gear : filter_linear_mipmap_anisotropic,repeat_disable;
varying flat float blink;
varying flat int kind;
void vertex(){
	rest=CUSTOM0.xyz;
	extra=CUSTOM0.w;
	kind=int(UV2.x+.01);
	bone=int(UV2.y+.5);
	second=CUSTOM1.rgb;
	pick=CUSTOM2;
	VERTEX+=NORMAL*girth*plump(rest);
	blink=mood<.5?1.-step(.035,fract(TIME*(.19+pick.z*.11)+pick.z*7.)):0.;
	// Parts that were torn off are not drawn at all.
	if(torn(UV2))VERTEX=vec3(0.);
}
// Cloth sampled on the two or three sides it faces. Returns the slope; col.x shade, col.y height.
vec3 weave(float layer,float tile,float deep,vec3 w,vec3 dx,vec3 dy,out vec2 col){
	float s=1./tile;
	vec3 p=rest*s;dx*=s;dy*=s;
	float k=80.*deep*s;
	vec3 g=vec3(0.);
	col=vec2(0.);
	if(w.z>.02){vec4 t=textureGrad(cloth,vec3(p.xy,layer),dx.xy,dy.xy);g.xy+=(t.rg-.5)*k*w.z;col+=t.ba*w.z;}
	if(w.x>.02){vec4 t=textureGrad(cloth,vec3(p.zy,layer),dx.zy,dy.zy);g.zy+=(t.rg-.5)*k*w.x;col+=t.ba*w.x;}
	if(w.y>.02){vec4 t=textureGrad(cloth,vec3(p.xz,layer),dx.xz,dy.xz);g.xz+=(t.rg-.5)*k*w.y;col+=t.ba*w.y;}
	return g;
}
void fragment(){
	mat3 R=turn(VERTEX);
	vec3 N=normalize(NORMAL)*(FRONT_FACING?1.:1.);
	vec3 n=normalize(transpose(R)*N);
	vec3 w=pow(abs(n),vec3(5.));
	w=max(w/(w.x+w.y+w.z)-.02,0.);w/=w.x+w.y+w.z;
	vec3 dx=dFdx(rest),dy=dFdy(rest);
	// The small shift keeps full shade from wrapping round to full light
	float ao=clamp((fract(UV2.x+.01)-.01)/.98,0.,1.);
	float far=-VERTEX.z;
	vec3 base=COLOR.rgb;
	vec3 c=base;
	vec3 g=vec3(0.);
	float rough=.85,spec=.35,metal=0.;
	// lit: x wrap/blood glow of skin, y cloth fuzz, z oily second highlight
	lit=vec4(0.);
	// Neutral until cloth is sampled: far away it is skipped, but patterns still use it.
	vec2 t=vec2(.5);
	bool skin=kind<2;
	if(skin){
		g=weave(0.,.055,.00010,w,dx,dy,t);
		c*=1.+(t.x-.5)*.40;
		// Broad patches where the blood lies closer, as on real skin
		float patchy=lump(rest*34.)*.6+lump(rest*90.)*.4-.5;
		c*=1.+vec3(.10,-.13,-.12)*patchy;
		float dark=1.-smoothstep(.10,.42,dot(base,vec3(.3,.5,.2)));
		rough=.52;
		lit.x=1.;lit.z=.35;
		float red=0.;
		if(kind==0){
			float ax=abs(UV.x);
			// Runs straight across the face, then round the side of the head
			float s=ax+max(rest.z+.068,0.)*.75;
			vec2 at=vec2(.5+sign(UV.x)*s/.32,(1.79-UV.y)/.32);
			// Fear drops the jaw: what is below the lips slides down and the mouth shows
			float open=mood>1.5?.0035:(mood>.5?.0165:0.);
			float lineY=1.5795-ax*ax*1.0;
			float scared=step(.5,mood)*step(mood,1.5);
			// A round gasp, not a grin
			float wide=mix(1.-smoothstep(.012,.0235,ax),sqrt(max(1.-ax*ax/.00029,0.)),scared);
			// Brows go up in the middle
			at.y+=scared*(.0062*(1.-smoothstep(.012,.046,ax))+.0015)*smoothstep(1.650,1.656,UV.y)*smoothstep(1.700,1.680,UV.y)/.32;
			float drop=open*wide;
			float below=lineY+.0006-UV.y;
			float mouth=smoothstep(0.,.0008,below)*smoothstep(drop+.0004,drop-.0006,below)*step(.0005,open)*step(rest.z,-.05);
			if(below>0.)at.y-=min(below,drop*smoothstep(.055,.012,below))/.32;
			vec2 ex=vec2(dFdx(at.x),dFdx(at.y)),ey=vec2(dFdy(at.x),dFdy(at.y));
			if(max(length(ex),length(ey))>.03){ex=vec2(0.);ey=vec2(0.);}
			vec4 a=textureGrad(face,vec3(at,0.),ex,ey);
			vec4 b=textureGrad(face,vec3(at,1.),ex,ey);
			if(rest.z<.03)g+=vec3(b.xy-.5,0.)*vec3(2.,2.,0.)*.8;
			rough=b.z+.02;
			red=(a.a-.5)*2.;
			// Lips
			float lx=abs(UV.x);
			float ly=UV.y+(below>0.?min(below,drop):0.);
			float lc=1.-smoothstep(.0170,.0265,lx);
			float lup=smoothstep(.0006,-.0009,ly-(1.5795-lx*lx*1.0)-(.0072+.0009*exp(-pow((lx-.005)/.0035,2.))-.0011*exp(-pow(lx/.0026,2.)))*pow(max(lc,0.),.6));
			float ldn=smoothstep(-.0009,.0006,ly-(1.5795-lx*lx*1.0)+.0094*pow(max(lc,0.),.62));
			float lip=lup*ldn*step(lx,.0262)*step(rest.z,-.05);
			vec3 lc3=mix(base*vec3(.86,.50,.47),vec3(.46,.075,.075),COLOR.a>.5?(COLOR.a-.5)*1.1:0.);
			c=mix(c,lc3*(.9+.35*(t.x-.5)),lip*.82);
			c*=1.-.62*exp(-pow((ly-(1.5795-lx*lx*1.0))/.00085,2.))*step(lx,.0275)*step(rest.z,-.05);
			rough=mix(rough,.36,lip);
			// Beard, stubble, brows and the roots of the hair
			vec3 hair=second;
			float jaw=smoothstep(.016,-.012,rest.z);
			float bd=a.b*pick.x*1.35*jaw;
			c=mix(c,hair*(.55+.5*t.x),clamp(bd*smoothstep(.0,.6,pick.x),0.,.93));
			// Shaved skin: a broad cool tint with no edge
			float shade=textureLod(face,vec3(at,0.),5.5).b;
			c=mix(c,c*vec3(.74,.78,.84),smoothstep(.0,.62,shade)*(1.-pick.x)*smoothstep(.02,.12,pick.x)*.5*(1.-lip)*jaw);
			rough=mix(rough,.72,clamp(bd,0.,1.));
			float brow=mix(a.r,a.g,step(.5,fract(pick.w*2.)));
			c=mix(c,hair*.55,brow*.86);
			// Hair colour under the hair, ending in single short strands over the skin
			vec3 hd=rest-vec3(.012,1.76,.045);
			vec2 hq=vec2(atan(hd.x,hd.z)*1.5,(length(hd.xz)+max(1.72-rest.y,0.))*7.);
			vec2 hx=dFdx(hq),hy=dFdy(hq);
			if(max(abs(hx.x),abs(hy.x))>.5){hx.x=0.;hy.x=0.;}
			vec4 hs=textureGrad(cloth,vec3(hq,6.),hx,hy);
			float nap=lump(rest*vec3(900.,900.,900.));
			float scalp=smoothstep(-.004,.006,-extra+(hs.a-.5)*.016+.001);
			scalp*=pick.y>.7?1.:pick.y*(.62+.38*nap);
			c=mix(c,hair*(.30+.50*hs.b+.12*nap),scalp);
			spec*=1.-.8*scalp;
			rough=mix(rough,.7,scalp*.6);
			// Age: blotches and sunken eyes
			float old=floor(pick.w*2.+.001)*0.+pick.w;
			// ---- Eyes: drawn on the bulge of the lids, so they stay sharp ----
			vec2 e=vec2(ax-.0318,UV.y-1.6475);
			if(rest.z<-.045&&abs(e.x)<.024&&abs(e.y)<.018){
				float lid=mood>1.5?.30:(mood>.5?1.38:1.);
				lid*=1.-blink*.97;
				float x=e.x/.0152;
				float in_=1.-x*x;
				float tilt=e.x*.055;
				float up=(.0040*lid+.0004)*pow(max(in_,0.),.66)*(1.-.10*x)+tilt-.0003;
				float dn=-(.0036*mix(lid,1.,.5))*pow(max(in_,0.),.80)*(1.+.12*x)+tilt-.0004;
				float px=max(length(vec2(dFdx(UV.y),dFdy(UV.y))),.00012);
				float eye=smoothstep(-px,px,up-e.y)*smoothstep(-px,px,e.y-dn)*step(0.,in_);
				// Shade in the socket, the crease, and the lashes
				float soc=exp(-dot(e*vec2(48.,85.)-vec2(-.15,.35),e*vec2(48.,85.)-vec2(-.15,.35)));
				c*=mix(vec3(1.),vec3(.72,.62,.62),soc*.55);
				c*=1.-.40*exp(-pow((e.y-up-.0030)/.0009,2.))*smoothstep(-.1,.35,in_);
				float lash=smoothstep(.0011+px,.0002,abs(e.y-up-.0004-.0004*x))*smoothstep(-.12,.05,in_);
				float low=smoothstep(.0008+px,.0,abs(e.y-dn+.0002))*smoothstep(-.05,.25,in_)*.38;
				float fem=step(.5,fract(pick.w*2.));
				lash=max(lash*(.72+.25*fem),low);
				float liner=fem*smoothstep(.0022,.0008,abs(e.y-up-.0010-max(x,0.)*.0010))*smoothstep(-.35,.1,in_)*.45;
				c=mix(c,vec3(.018,.012,.010),clamp(max(lash,liner),0.,.94));
				if(eye>.001){
					vec2 look=vec2((mood>1.5?.0010:0.)*1.,mood>1.5?.0022:(mood>.5?.0004:.0002));
					vec2 q=vec2((ax-.0314)*sign(UV.x),e.y)-look;
					float r=length(q)/.0061;
					float a1=atan(q.y,q.x);
					float ray=lump(vec3(a1*9.,r*2.,pick.z*20.))*.6+lump(vec3(a1*22.,r*3.,4.))*.4;
					// Pale eyes only go with pale skin
					float tone=fract(pick.z*3.7)*step(.30,base.g);
					vec3 iris=tone<.62?mix(vec3(.055,.022,.009),vec3(.15,.062,.020),ray):(tone<.8?mix(vec3(.10,.13,.07),vec3(.26,.24,.10),ray):mix(vec3(.10,.17,.25),vec3(.30,.42,.50),ray));
					iris=mix(iris*1.5,iris,smoothstep(.35,.75,r))*(1.-.75*smoothstep(.80,1.,r));
					vec3 white=mix(vec3(.50,.47,.44),vec3(.44,.28,.25),smoothstep(.5,1.,abs(x))*.75);
					white*=1.-.18*lump(vec3(q*900.,3.));
					vec3 ec=mix(iris,white,smoothstep(.94,1.05,r));
					ec=mix(vec3(.004),ec,smoothstep(.36,.43,r));
					// The lid throws a shadow on the ball
					ec*=.30+.70*smoothstep(0.,.0036,up-e.y);
					ec*=.75+.25*smoothstep(0.,.0012,e.y-dn);
					c=mix(c,ec,eye);
					// Shape of the ball, with the clear bulge over the iris
					vec3 en=normalize(vec3((ax-.0318)*sign(UV.x),e.y,-.0110)+vec3(q,0.)*.35*(1.-smoothstep(.7,1.2,r)));
					n=normalize(mix(n,en,eye));
					g*=1.-eye;
					red*=1.-eye;
					rough=mix(rough,.06,eye);
					spec=mix(spec,.32,eye);
					lit.x*=1.-eye*.6;
					lit.w=eye;
					ao=mix(ao,.85,eye);
				}
			}
			if(mouth>0.){
				float teeth=smoothstep(.0034,.0026,below-.0002)*smoothstep(.0135,.0105,ax)*step(1.,2.-mood);
				vec3 in3=mix(vec3(.045,.006,.006),vec3(.30,.255,.21)*(.65+.35*abs(sin(ax*560.))),teeth);
				in3=mix(in3,vec3(.22,.05,.045),smoothstep(drop*.62,drop*.80,below)*(1.-teeth)*.8);
				c=mix(c,in3,mouth);
				rough=mix(rough,.22,mouth);
				red*=1.-mouth;
			}
		}else{
			// Hands: red knuckles, paler palms
			float hand=bone==7||bone==13?1.:0.;
			float in_=-sign(rest.x)*n.x;
			red=.12+hand*.25*(t.y-.3)+hand*.25*smoothstep(.2,.8,-in_)*exp(-pow((rest.y-.785)/.012,2.));
			c=mix(c,c*vec3(1.45,1.25,1.15)+vec3(.05,.025,.02),hand*smoothstep(.45,.9,in_)*(.25+.6*dark));
		}
		c*=mix(vec3(1.),vec3(1.14,.80,.76),clamp(red,-1.,1.)*(1.-dark*.55));
		c=clamp(c,0.,1.);
	}else if(kind==11){
		// Raw flesh over a stump: fat at the rim, muscle, bone in the middle
		float d=length(rest.xz);
		float l=lump(rest*vec3(4.5,2.,4.5)+3.);
		float fine=lump(rest*14.);
		c=mix(vec3(.20,.008,.007),vec3(.38,.035,.026),l);
		c=mix(c,vec3(.36,.12,.055),smoothstep(.84,.96,d+l*.12)*.35);
		c*=.55+.6*fine;
		float b=COLOR.a;
		c=mix(c,mix(vec3(.62,.50,.36),vec3(.30,.03,.02),smoothstep(.45,.75,l)*.8),b);
		g=vec3(l-.5,fine-.5,.5-l)*.8;
		rough=.13+.25*b;spec=.6;
		ao=.9;
	}else{
		float layer=1.,tile=.040,deep=.00028,fuzz=.35;
		float edge=UV.x;
		if(kind==3){layer=2.;tile=.045;deep=.00028;fuzz=.18;}
		if(kind==4){layer=3.;tile=.026;deep=.00012;fuzz=.14;}
		if(kind==5){layer=4.;tile=.085;deep=.00045;fuzz=0.;rough=.48;}
		if(kind==6){layer=5.;tile=.105;deep=.0011;fuzz=.6;}
		if(kind==8){layer=0.;tile=.05;deep=.0002;fuzz=0.;rough=.68;}
		if(kind==10){layer=3.;tile=.052;deep=.0004;fuzz=.65;}
		if(kind==13){layer=4.;tile=.05;deep=.0003;fuzz=.05;rough=.60;}
		// Ribbed bands at the hem and cuffs of hooded tops and jackets
		if((kind==2&&pick.x>.10&&pick.x<.16||kind==5&&pick.x>.2&&pick.x<.3)&&edge<.052){layer=5.;tile=.075;deep=.0009;}
		if(far<16.){
			g=weave(layer,tile,deep,w,dx,dy,t);
			float lightness=mix(.55,1.15,t.y);
			c*=mix(1.,lightness,kind==3?.35:.6);
			c*=.72+.56*t.x;
			if(kind==3)c=mix(c,vec3(.34,.38,.43),clamp((t.x-.62)*1.5,0.,.5));
		}
		vec2 fold;
		if(kind!=8&&kind!=13)g+=weave(7.,kind==4||kind==2?.46:.62,kind==5?.016:.018,w,dx,dy,fold)*(kind==6?.5:1.);
		else fold=vec2(.5);
		c*=.80+.40*fold.x;
		ao*=.80+.32*fold.y;
		// Woven or printed patterns
		int pat=int(pick.y*8.+.5);
		if(pat==1){float y=fract(rest.y*22.+.15);float m=smoothstep(.0,.03,y)*smoothstep(.36,.33,y);c=mix(c,second*(.72+.56*t.x),m);}
		if(pat==2){
			vec2 q=vec2(w.x>w.z?rest.z:rest.x,rest.y)*vec2(17.,17.);
			vec2 a=abs(fract(q)-.5),b=abs(fract(q*2.+.25)-.5);
			vec2 band=smoothstep(.24,.21,a);
			vec2 thin=smoothstep(.055,.03,b);
			float tw=.5+.5*step(.5,fract((q.x+q.y)*7.));
			c=mix(c,second*(.72+.56*t.x),band.x*.5*tw+band.y*.5*(1.5-tw));
			c=mix(c,vec3(.75,.72,.62),max(thin.x,thin.y)*.30);
		}
		if(pat==3)c*=.72+.62*lump(rest*vec3(900.,260.,900.))*.7+.25*lump(rest*vec3(300.,120.,300.));
		if(pat==4)c=mix(c,second*(.72+.56*t.x),smoothstep(1.262,1.265,rest.y));
		if(pat==5){float x=fract((w.x>w.z?rest.z:rest.x)*58.);c=mix(c,second,smoothstep(.10,.05,abs(x-.5))*.55);}
		// Double stitching round hems
		if(far<9.&&kind!=8&&kind!=13&&kind!=6&&edge<.05){
			float s=min(abs(edge-.0185),abs(edge-.0225));
			float line_=smoothstep(.0011,.0003,s);
			c*=1.-.22*exp(-pow((edge-.0205)/.004,2.));
			c=mix(c,kind==3?vec3(.42,.22,.07):c*1.35,line_*step(.35,fract((rest.x+rest.z)*240.))*.7);
		}
		c*=mix(.55,1.,smoothstep(-.002,.004,edge));
		// Pockets, buttons and zips
		if(pick.x>.01&&abs(n.z)>.12){
			int l=int(pick.x*16.+.5)-1;
			bool low=l>=5;
			vec2 at=vec2(rest.x/.6+.5,(low?1.06:1.56)-rest.y);
			if(n.z>0.)at.x=1.-at.x;
			float arm=bone==5||bone==6||bone==11||bone==12?0.:1.;
			vec4 q=textureGrad(gear,vec3(at,float(l*2+(n.z>0.?1:0))),vec2(dx.x/.6,-dx.y),vec2(dy.x/.6,-dy.y));
			float f=smoothstep(.12,.35,abs(n.z))*arm;
			vec2 sl=(q.rg-.5)/.35*f;
			if(n.z>0.)sl.x=-sl.x;
			g.xy+=sl;
			float sh=(q.b-.5)*2.*f;
			if(l==5){
				// Indigo rubs off to grey-white where it wears
				c=mix(c,vec3(dot(c,vec3(.3,.5,.2)))*vec3(1.9,2.15,2.4)+vec3(.035,.04,.045),clamp(sh*1.9,0.,.75)*step(sh,.62));
				c=mix(c,vec3(.48,.25,.08),smoothstep(.62,.85,sh));
			}else c*=1.+min(sh,.35)*1.1;
			if(l==5){}
			else c=mix(c,vec3(.80,.78,.73),smoothstep(.55,.9,sh));
			metal=q.a*f;
			if(metal>.05){c=mix(c,l==5?vec3(.55,.38,.20):vec3(.62,.62,.60),metal);rough=mix(rough,.32,metal);}
		}
		// Zip down the open front
		if(kind==5&&UV.y<.007&&UV.y>-.02){
			float zp=smoothstep(.0048,.0036,UV.y);
			float th=.35+.65*step(.4,fract(rest.y*330.));
			c=mix(c,mix(vec3(.03),vec3(.6),th),zp);metal=max(metal,zp*th);rough=mix(rough,.35,zp);
		}
		if(kind==5)c=mix(c,c*1.5+.012,(1.-t.y)*.0+pow(1.-abs(dot(n,vec3(0.,0.,1.))),4.)*.10);
		if(kind==8)c*=.80+.3*lump(rest*vec3(60.,240.,60.));
		if(kind==13){
			// Trainers: laces over the tongue, stitched panels, toe cap
			vec3 q=vec3(abs(rest.x)-.088,rest.y-.082,rest.z-.026);
			float topside=smoothstep(.35,.75,n.y);
			float lace=smoothstep(.0135,.0115,abs(q.x+.003))*smoothstep(-.104,-.100,q.z)*smoothstep(-.030,-.036,q.z)*topside;
			float zig=abs(fract(q.z*78.+abs(q.x+.003)*14.)-.5);
			float cord=smoothstep(.27,.20,zig)*lace;
			c=mix(c,second*.0+vec3(.60,.59,.56)*(.75+.5*t.y),cord*.95);
			c*=1.-.45*lace*(1.-cord);
			float s1=min(abs(abs(q.x+.003)-.0165)+step(q.z,-.105)*1.,min(abs(q.z+.118+q.x*q.x*14.)+step(.030,abs(q.x))*0.,abs(q.z-.030-q.y*.5)));
			c*=1.-.40*smoothstep(.0016,.0006,s1);
			g.z+=.6*smoothstep(.0025,.0,s1);
		}
		if(kind==8||kind==13)c=mix(c,vec3(.16,.13,.10),smoothstep(.045,.0,rest.y)*.35*lump(rest*70.));
		lit.y=fuzz;
		lit.z=kind==5?.6:0.;
	}
	// Rain darkens cloth and beads on skin; snow settles on shoulders and hats
	float water1=max(rain_wet,damp);
	c*=mix(1.,skin?.94:mix(.68,.52,damp),water1);
	rough=mix(rough,skin?.28:rough*mix(.72,.42,damp),water1*.8);
	vec3 up=transpose(mat3(VIEW_MATRIX))*N;
	c=mix(c,vec3(.80,.84,.90),smoothstep(.62,.92,up.y+.25*lump(rest*60.)-.12)*snow_cover*(skin?.15:.75));
	if(kind!=11&&wounded()){
		vec3 h=wounds();
		float wet=lump(rest*150.);
		// Blood in cloth goes dark and matt at the edge, wet in the middle; on skin it stays a film
		vec3 stain=skin?mix(vec3(.30,.012,.009),vec3(.14,.004,.004),wet):c*vec3(.30,.035,.030)+vec3(.075,.0025,.002);
		c=mix(c,stain,h.z*(skin?.90:.94));
		// Cloth drinks it and goes dark and matt; only thick wet patches shine
		float thick=smoothstep(.88,1.,h.z)*smoothstep(.42,.62,wet);
		rough=mix(rough,skin?mix(.40,.20,wet):mix(.80,.24,thick),h.z);
		spec=mix(spec,skin?.45:mix(.25,.5,thick),h.z);
		lit.xy*=1.-h.z*.8;
		// Rim: frayed threads or swollen skin
		c=mix(c,skin?vec3(.24,.018,.014):mix(c*1.6+.03,vec3(.05,.004,.003),wet),h.y*.8);
		vec3 flesh=mix(vec3(.17,.005,.005),vec3(.40,.040,.030),lump(rest*vec3(260.,120.,260.)));
		c=mix(c,flesh*(.45+.8*wet),h.x);
		rough=mix(rough,.10,h.x);
		ao*=1.-.45*h.x;
		metal*=1.-h.z;
		g=mix(g,vec3(wet-.5,lump(rest*190.+4.)-.5,.5-wet)*1.6,h.x)+vec3(lump(rest*420.)-.5)*h.y;
	}
	n=normalize(n-(g-n*dot(g,n)));
	NORMAL=normalize(R*n);
	if(any(isnan(NORMAL)))NORMAL=N;
	if(!FRONT_FACING){c*=.25;}
	// Not too dark under the arms: they move, the baked shade does not
	ALBEDO=c*mix(vec3(skin?.62:.66,skin?.48:.65,skin?.46:.65),vec3(1.),ao);
	AO=mix(skin?.35:.50,1.,ao);
	ROUGHNESS=clamp(rough,.05,1.);
	SPECULAR=spec;
	METALLIC=metal;
}
void light(){
	float nl=dot(NORMAL,LIGHT);
	vec3 h=normalize(LIGHT+VIEW);
	float nv=max(dot(NORMAL,VIEW),0.);
	// Light bleeds through skin: red reaches furthest round the edge
	vec3 wrap=vec3(.36,.13,.08)*lit.x+vec3(.10)*step(.01,lit.y);
	vec3 d=max(vec3(0.),(vec3(nl)+wrap)/(1.+wrap));
	d/=1.+wrap*.6;
	// Fades out before the shadow map cuts in, or its edge shows as a straight line
	d*=smoothstep(vec3(-.30,-.10,-.06)*lit.x-.02,vec3(.24),vec3(nl));
	// Loose fibres catch light along the outline of cloth
	d+=lit.y*pow(1.-nv,3.5)*max(0.,nl*.6+.4)*.55*smoothstep(.0,.3,nl);
	DIFFUSE_LIGHT+=d*ATTENUATION*LIGHT_COLOR/PI*(1.-METALLIC);
	float up=max(nl,0.);
	float f=pow(1.-max(dot(VIEW,h),0.),5.);
	vec3 f0=mix(vec3(.08*SPECULAR_AMOUNT),ALBEDO,METALLIC);
	float a=gloss(NORMAL,h,ROUGHNESS);
	if(lit.x>0.)a=mix(a,gloss(NORMAL,h,min(ROUGHNESS*1.7,1.)),.45);
	float r=ROUGHNESS;
	float k=r*r*.5+.02;
	float vis=.25/((up*(1.-k)+k)*(nv*(1.-k)+k));
	SPECULAR_LIGHT+=(f0+(1.-f0)*f*(1.-r*.7))*a*vis*up*ATTENUATION*LIGHT_COLOR*(lit.y>.05?.45:1.);
}
